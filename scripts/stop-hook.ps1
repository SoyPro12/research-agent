<#
.SYNOPSIS
  Claude Code Stop hook for /research runs: enforces the done-check.
.DESCRIPTION
  Claude Code runs this when Claude tries to end its turn while the research skill is active
  (see the hooks: block in .claude/skills/research/SKILL.md). It gets the hook input as JSON on stdin.
  - check.ps1 passes                -> exit 0, Claude may stop.
  - check.ps1 fails                 -> problems on stderr, exit 2: Claude Code blocks the stop and
                                       shows stderr to Claude, which must fix them first.
  - stop_hook_active is true        -> exit 0. Claude was already blocked once in this turn; letting
                                       the second stop through prevents an endless loop.
  -Root lets the tests point it at a fixture folder instead of the real project.
#>
param(
    [string]$Root = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'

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

$check = Join-Path $PSScriptRoot 'check.ps1'
$out = & powershell -NoProfile -ExecutionPolicy Bypass -File $check -Root $Root
if ($LASTEXITCODE -eq 0) { exit 0 }

[Console]::Error.WriteLine('Done-check failed (scripts\check.ps1). Fix these before finishing the /research run:')
$out | ForEach-Object { [Console]::Error.WriteLine("$_") }
exit 2
