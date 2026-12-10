<#
.SYNOPSIS
  Writes engine\runs.csv: one row per research run, taken from the counts lines in topics\*\runs.md.
.DESCRIPTION
  Run it after appending a row to a topic's runs.md (research skill step 7); check.ps1 fails while
  engine\runs.csv is missing or out of date. Open the file in Excel, or use -Show to print a table here,
  to compare engine versions on numbers (read share, verify verdicts, merges, drops, tokens).
  Exit 0 when written, 1 when a counts line does not match the fixed format.
  -Root lets the tests point it at a fixture folder. Keep this file pure ASCII (Windows PowerShell 5.1).
.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File scripts\runs-csv.ps1 -Show
#>
param(
    [string]$Root = (Split-Path -Parent $PSScriptRoot),
    [switch]$Show
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'runs-data.ps1')

$result = Get-RunsCsv $Root
if ($result.Problems.Count -gt 0) {
    $result.Problems | ForEach-Object { Write-Output "ERROR: $_" }
    exit 1
}

$engineDir = Join-Path $Root 'engine'
if (-not (Test-Path $engineDir)) { New-Item -ItemType Directory $engineDir | Out-Null }
$out = Join-Path $engineDir 'runs.csv'
[System.IO.File]::WriteAllText($out, $result.Text, (New-Object System.Text.UTF8Encoding($false)))
Write-Output "Wrote $out ($($result.Rows) runs)"

if ($Show) {
    $result.Text | ConvertFrom-Csv |
        Select-Object topic, date, engine, evals, researchers, sources_new, read, read_of,
            verify_supported, verify_partly, verify_not_supported, verify_unreachable, merged, dropped, tokens_k |
        Format-Table -AutoSize | Out-String -Width 220
}
exit 0
