# Runs ONE unattended engine upgrade round in a fresh headless Claude Code session.
#   powershell -NoProfile -ExecutionPolicy Bypass -File scripts\run-upgrade.ps1
#   ... -Idea "text of an idea"   (optional; otherwise Claude picks the recommended idea)
#   ... -MaxBudgetUsd 15          (spending cap for the session)
#   ... -CheckOnly                (run the pre-checks only, spend nothing)
# Result: a ready PR from an engine/* branch, or a dropped/blocked message.
# Exit codes: 0 kept (PR opened), 1 dropped (change was worse), 2 blocked or error.
# Review and merge the PR before the next round; the script refuses to start while an engine/* PR is open.
# Keep this file pure ASCII (Windows PowerShell 5.1).
param(
    [string]$Idea = '',
    [double]$MaxBudgetUsd = 15,
    [switch]$CheckOnly
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

function Stop-Run([string]$Message) {
    Write-Host "BLOCKED: $Message"
    exit 2
}

# --- Pre-checks (no tokens spent) ---
if (-not (Test-Path (Join-Path $Root 'engine\benchmark.txt'))) { Stop-Run 'engine\benchmark.txt is missing; run /upgrade-engine once by hand to pick a benchmark topic.' }

$dirty = git status --porcelain
if ($LASTEXITCODE -ne 0) { Stop-Run 'git status failed; is this a git repository?' }
if ($dirty) { Stop-Run "the working tree has uncommitted changes; commit or stash them first:`n$($dirty -join "`n")" }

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
    'gh pr list', 'gh pr view', 'gh pr create', 'gh auth status',
    'python', 'cat', 'grep', 'sed -n', 'head', 'tail', 'wc', 'diff', 'cp'
)
$allowed = @('Read', 'Edit', 'Write', 'Glob', 'Grep', 'Skill', 'Agent', 'WebSearch', 'WebFetch',
    'PowerShell(Remove-Item .research-running:*)', 'Bash(rm -f .research-running:*)')
foreach ($p in $prefixes) { $allowed += "Bash(${p}:*)"; $allowed += "PowerShell(${p}:*)" }
# The project's check scripts: only this form works headless (tested 2026-11-26). The PowerShell tool refuses
# nested 'powershell -File', a backslash path never matches a rule, and a ':*' prefix stops at a word boundary.
$allowed += 'Bash(powershell -NoProfile -ExecutionPolicy Bypass -File scripts/*)'
# Same word-boundary problem for the push: 'engine/' is followed by the branch name with no space.
$allowed += 'Bash(git push -u origin engine/*)'
$allowed += 'PowerShell(git push -u origin engine/*)'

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
if ($result -match '^RESULT:\s*kept') { exit 0 }
if ($result -match '^RESULT:\s*dropped') { exit 1 }
exit 2
