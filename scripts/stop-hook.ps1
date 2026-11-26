<#
.SYNOPSIS
  Claude Code Stop hook for /research runs: enforces the done-check for the topic being researched.
.DESCRIPTION
  Registered in the hooks: block of .claude/skills/research/SKILL.md. Skill hooks stay active for the
  rest of the session once the skill has run, so this script decides itself whether a run is in progress:
  - No .research-running marker      -> exit 0. No run in progress, never block.
  - stop_hook_active is true          -> exit 0. Claude was already blocked once this turn.
  - Blocked 3 times already this run  -> exit 0 with a note (backup in case stop_hook_active is unreliable).
  - Check script missing              -> exit 2 (fail closed: a broken setup must not look like PASS).
  - check.ps1 -Topic <slug> passes    -> exit 0, block counter reset.
  - check.ps1 -Topic <slug> fails     -> problems on stderr, exit 2: Claude Code blocks the stop and
                                         shows stderr to Claude, which must fix them first.
  The research skill writes .research-running (one line: the topic slug) in step 1 and deletes it in step 7.
  -Root lets the tests point it at a fixture folder; -CheckScript lets them simulate a missing check.ps1.
#>
param(
    [string]$Root = (Split-Path -Parent $PSScriptRoot),
    [string]$CheckScript = (Join-Path $PSScriptRoot 'check.ps1')
)

$ErrorActionPreference = 'Stop'
$maxBlocks = 3

$marker  = Join-Path $Root '.research-running'
$counter = Join-Path $Root '.research-running.blocks'

if (-not (Test-Path $marker)) { exit 0 }

# Read the hook input. Missing or invalid JSON is not fatal: just run the check.
$active = $false
try {
    if ([Console]::IsInputRedirected) {
        $raw = [Console]::In.ReadToEnd()
        if ($raw.Trim()) {
            $data = $raw | ConvertFrom-Json
            if ($data.stop_hook_active -eq $true) { $active = $true }
        }
    }
} catch {
    $active = $false
}
if ($active) { exit 0 }

$blocks = 0
if (Test-Path $counter) {
    $n = 0
    if ([int]::TryParse(([System.IO.File]::ReadAllText($counter)).Trim(), [ref]$n)) { $blocks = $n }
}
if ($blocks -ge $maxBlocks) {
    [Console]::Error.WriteLine("Stop hook: blocked $blocks times this run already, letting the stop through. The done-check still fails.")
    exit 0
}

function Block([string[]]$lines) {
    [System.IO.File]::WriteAllText($counter, ($blocks + 1).ToString())
    $lines | ForEach-Object { [Console]::Error.WriteLine("$_") }
    exit 2
}

$slug = ([System.IO.File]::ReadAllText($marker)).Trim()

if (-not (Test-Path $CheckScript)) {
    Block @("Done-check failed: check script not found: $CheckScript",
            "Restore scripts\check.ps1 before finishing the /research run.")
}

$out = & powershell -NoProfile -ExecutionPolicy Bypass -File $CheckScript -Root $Root -Topic $slug
if ($LASTEXITCODE -eq 0) {
    if (Test-Path $counter) { Remove-Item $counter -Force }
    exit 0
}

Block (@("Done-check failed for topic '$slug' (scripts\check.ps1 -Topic $slug). Fix these before finishing the /research run:") +
       @($out) +
       @("(If no /research run is in progress, delete .research-running in the project root.)"))
