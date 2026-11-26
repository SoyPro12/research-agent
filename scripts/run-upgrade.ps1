# Runs ONE unattended engine upgrade round in a fresh headless Claude Code session.
#   powershell -NoProfile -ExecutionPolicy Bypass -File scripts\run-upgrade.ps1
#   ... -Idea "text of an idea"   (optional; otherwise Claude picks the recommended idea)
#   ... -MaxBudgetUsd 15          (spending cap for the session)
#   ... -CheckOnly                (run the pre-checks only, spend nothing)
#   ... -PublishOnly              (no session: publish the current engine/* branch, e.g. after a failed push)
# Result: a ready PR from an engine/* branch, or a dropped/blocked message.
# Exit codes: 0 kept (PR opened), 1 dropped (change was worse), 2 blocked or error.
# Review and merge the PR before the next round; the script refuses to start while an engine/* PR is open.
# The headless session cannot push (Claude Code refuses git push in -p mode, tested 2026-11-26), so this
# script pushes and opens the PR after the session ends with 'RESULT: kept', once Publish-Round's checks pass.
# Keep this file pure ASCII (Windows PowerShell 5.1).
param(
    [string]$Idea = '',
    [double]$MaxBudgetUsd = 15,
    [switch]$CheckOnly,
    [switch]$PublishOnly
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

function Stop-Run([string]$Message) {
    Write-Host "BLOCKED: $Message"
    exit 2
}

$PrBody = Join-Path $Root 'logs\pr-body.md'

# Push the current engine/* branch and open a ready PR, after checking it is safe to publish.
# Never pushes main, never force-pushes, never merges.
function Publish-Round {
    $branch = (git branch --show-current).Trim()
    if ($branch -notmatch '^engine/[A-Za-z0-9._-]+$') { Stop-Run "publish: current branch '$branch' is not an engine/* branch." }
    if (git status --porcelain) { Stop-Run "publish: $branch has uncommitted changes." }
    git fetch -q origin
    if ($LASTEXITCODE -ne 0) { Stop-Run 'publish: git fetch failed.' }
    $ahead = [int](git rev-list --count origin/main..HEAD)
    if ($ahead -lt 1) { Stop-Run "publish: $branch has no commits ahead of origin/main." }
    # Only engine data, scripts and topic files may change in an unattended round.
    $files = @(git diff --name-only origin/main...HEAD)
    $outside = @($files | Where-Object { $_ -notmatch '^(engine|scripts|topics)/' })
    if ($outside.Count -gt 0) { Stop-Run "publish: $branch changes files outside engine/, scripts/, topics/: $($outside -join ', ')" }
    foreach ($s in 'check.ps1', 'test-check.ps1') {
        $out = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Root "scripts\$s")
        if ($LASTEXITCODE -ne 0) { Stop-Run "publish: scripts\$s failed:`n$(($out | Select-Object -Last 10) -join "`n")" }
        Write-Host "$s : $($out | Select-Object -Last 1)"
    }
    $title = @(git log --format=%s origin/main..HEAD | Where-Object { $_ -like 'engine v*' }) | Select-Object -Last 1
    if (-not $title) { $title = "$branch (unattended upgrade round)" }
    $bodyFile = Join-Path $env:TEMP ('pr-body-' + [guid]::NewGuid().ToString('N') + '.md')
    $body = if (Test-Path $PrBody) { Get-Content $PrBody -Raw -Encoding UTF8 } else { "Unattended upgrade round; the session wrote no PR body.`n`nCommits:`n" + ((git log --format='- %s' origin/main..HEAD) -join "`n") }
    $body += "`n`nPushed and opened by scripts/run-upgrade.ps1 after the unattended session (headless sessions cannot push).`n`nGenerated with [Claude Code](https://claude.com/claude-code)`n"
    [System.IO.File]::WriteAllText($bodyFile, $body, (New-Object System.Text.UTF8Encoding($false)))
    git push -u origin $branch
    if ($LASTEXITCODE -ne 0) { Stop-Run "publish: git push of $branch failed." }
    $url = gh pr create --base main --head $branch --title $title --body-file $bodyFile
    $prExit = $LASTEXITCODE
    Remove-Item $bodyFile -ErrorAction SilentlyContinue
    if ($prExit -ne 0) { Stop-Run "publish: $branch was pushed, but gh pr create failed; open the PR by hand." }
    Write-Host "PR opened: $url"
}

if ($PublishOnly) {
    Publish-Round
    exit 0
}

# --- Pre-checks (no tokens spent) ---
if (-not (Test-Path (Join-Path $Root 'engine\benchmark.txt'))) { Stop-Run 'engine\benchmark.txt is missing; run /upgrade-engine once by hand to pick a benchmark topic.' }

$dirty = git status --porcelain
if ($LASTEXITCODE -ne 0) { Stop-Run 'git status failed; is this a git repository?' }
if ($dirty) { Stop-Run "the working tree has uncommitted changes; commit or stash them first:`n$($dirty -join "`n")" }

# Run only from a checkout that contains the latest origin/main. Otherwise this script itself (and the
# engine the session starts from) may be an old copy: on 2026-11-26 a stale main ran a version that
# could not push, so a kept round ended without a PR.
git fetch -q origin
if ($LASTEXITCODE -ne 0) { Stop-Run 'git fetch failed; check your network and GitHub sign-in.' }
$behind = [int](git rev-list --count HEAD..origin/main)
if ($behind -gt 0) {
    $here = (git branch --show-current).Trim()
    if (-not $here) { $here = 'detached HEAD' }
    Stop-Run "'$here' is $behind commit(s) behind origin/main, so this script may be out of date. Update first:`n  git switch main`n  git pull"
}

$null = gh auth status 2>&1
if ($LASTEXITCODE -ne 0) { Stop-Run 'gh is not signed in; run: gh auth login' }

$prJson = gh pr list --state open --json number,headRefName
if ($LASTEXITCODE -ne 0) { Stop-Run 'gh pr list failed.' }
# PowerShell 5.1 passes a JSON array down the pipeline as ONE object; assign it first so it is enumerated.
$prs = ($prJson -join "`n") | ConvertFrom-Json
$openEngine = @($prs | Where-Object { $_.headRefName -like 'engine/*' })
if ($openEngine.Count -gt 0) {
    $list = ($openEngine | ForEach-Object { "#$($_.number) ($($_.headRefName))" }) -join ', '
    Stop-Run "an engine PR is still open: $list. Review and merge (or close) it first."
}

# --- Find Claude Code: PATH first, then the copy that ships with the desktop app ---
$claude = $null
$cmd = Get-Command claude -ErrorAction SilentlyContinue
if ($cmd) { $claude = $cmd.Source }
else {
    $pattern = Join-Path $env:LOCALAPPDATA 'Claude-Data\*\claude-code\*\*\claude.exe'
    $found = @(Get-ChildItem $pattern -ErrorAction SilentlyContinue | Sort-Object {
        $v = $null
        if ([version]::TryParse($_.Directory.Parent.Name, [ref]$v)) { $v } else { [version]'0.0' }
    } -Descending)
    if ($found.Count -gt 0) { $claude = $found[0].FullName }
}
if (-not $claude) { Stop-Run 'Claude Code CLI not found. Install it (https://code.claude.com/docs/en/setup) or open the Claude desktop app once.' }

# The CLI keeps its own login (the desktop app's sign-in does not carry over). 'auth status' is free.
$null = & $claude auth status 2>&1
if ($LASTEXITCODE -ne 0) { Stop-Run "Claude Code CLI is not signed in. Sign in once with:`n  & `"$claude`" auth login" }

# --- Tools the unattended session may use without asking. Anything else is refused in -p mode. ---
# Deny rules for force-push, pushing main and merging live in .claude\settings.json and win over this list.
# On Windows the session may run commands through either the Bash or the PowerShell tool, so every
# command prefix is allowed for both (the first round was blocked on 'gh pr list' via PowerShell).
# 'prefix:*' = any command that starts with that prefix.
$prefixes = @(
    'git status', 'git diff', 'git log', 'git show', 'git rev-parse', 'git fetch', 'git switch',
    'git branch', 'git add', 'git commit',
    'gh pr list', 'gh pr view', 'gh auth status',
    'python', 'cat', 'grep', 'sed -n', 'head', 'tail', 'wc', 'diff', 'cp'
)
$allowed = @('Read', 'Edit', 'Write', 'Glob', 'Grep', 'Skill', 'Agent', 'WebSearch', 'WebFetch',
    'PowerShell(Remove-Item .research-running:*)', 'Bash(rm -f .research-running:*)')
foreach ($p in $prefixes) { $allowed += "Bash(${p}:*)"; $allowed += "PowerShell(${p}:*)" }
# The project's check scripts: only this form works headless (tested 2026-11-26). The PowerShell tool refuses
# nested 'powershell -File', a backslash path never matches a rule, and a ':*' prefix stops at a word boundary.
$allowed += 'Bash(powershell -NoProfile -ExecutionPolicy Bypass -File scripts/*)'
# No push or PR rules: the session never pushes (Publish-Round does, after the session).

$prompt = ('/upgrade-engine --unattended ' + $Idea).Trim()
Write-Host "Claude Code: $claude"
Write-Host "Prompt:      $prompt"
Write-Host "Budget cap:  `$$MaxBudgetUsd"
if ($CheckOnly) {
    Write-Host 'CHECK-ONLY: all pre-checks passed; nothing was run.'
    exit 0
}

$logDir = Join-Path $Root 'logs'
if (-not (Test-Path $logDir)) { New-Item -ItemType Directory $logDir | Out-Null }
$log = Join-Path $logDir ('upgrade-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.log')
Write-Host "Log:         $log"
Write-Host 'Running one round; this usually takes 15-30 minutes...'
Remove-Item $PrBody -ErrorAction SilentlyContinue   # never publish a PR body left over from an earlier round

$claudeArgs = @('-p', $prompt, '--permission-mode', 'acceptEdits', '--max-budget-usd', "$MaxBudgetUsd", '--output-format', 'text', '--allowedTools') + $allowed
# Tee-Object in PowerShell 5.1 writes UTF-16; write the log as UTF-8 line by line instead.
& $claude @claudeArgs | ForEach-Object { $_; Add-Content -Path $log -Value $_ -Encoding UTF8 }
$claudeExit = $LASTEXITCODE

$result = Get-Content $log -Encoding UTF8 | Where-Object { $_ -match '^\s*RESULT:' } | Select-Object -Last 1
if (-not $result) {
    Write-Host "No RESULT line (claude exit code $claudeExit). Check the log and 'git status'."
    exit 2
}
$result = $result.Trim()
Write-Host ''
Write-Host $result
if ($result -match '^RESULT:\s*kept') {
    Publish-Round
    exit 0
}
if ($result -match '^RESULT:\s*dropped') { exit 1 }
exit 2
