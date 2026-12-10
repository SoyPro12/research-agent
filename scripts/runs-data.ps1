<#
.SYNOPSIS
  Shared parser for the counts lines in topics\*\runs.md. Dot-sourced by check.ps1 (is engine\runs.csv
  up to date?) and runs-csv.ps1 (write engine\runs.csv), so both build the same text.
.DESCRIPTION
  Get-RunsCsv <root> returns @{ Text = <csv text>; Rows = <data row count>; Problems = <list> }.
  Every runs.md row from engine v1.10.0 on starts its Notes with a counts line in a fixed format:
    counts: researchers R, sources +N (T total), read X/Y, verify S/P/N/U, merged M, dropped D, tokens ~Kk.
  ("tokens n/a" when unknown). Each such row becomes one CSV row; topics in name order, rows in file order.
  The CSV has a header, '\n' line ends and no quoting: every field is a number, a date, a version or a
  short word (commas in the Type or Evals column are replaced by ';'). tokens_k is empty for "tokens n/a".
  A v1.10.0+ row whose counts line does not match the fixed format is reported in Problems.
  Keep this file pure ASCII (Windows PowerShell 5.1).
#>

$CountsPattern = '^counts:\s*researchers (\d+), sources \+(\d+) \((\d+) total\), read (\d+)/(\d+), verify (\d+)/(\d+)/(\d+)/(\d+), merged (\d+), dropped (\d+), tokens (?:~?(\d+)k|n/a)'
$RunsCsvHeader = 'topic,date,engine,type,evals,researchers,sources_new,sources_total,read,read_of,verify_supported,verify_partly,verify_not_supported,verify_unreachable,merged,dropped,tokens_k'

function Get-RunsCsv([string]$Root) {
    $lines = New-Object System.Collections.Generic.List[string]
    $problems = New-Object System.Collections.Generic.List[string]
    $lines.Add($RunsCsvHeader)
    $topicsDir = Join-Path $Root 'topics'
    if (Test-Path $topicsDir) {
        foreach ($dir in (Get-ChildItem $topicsDir -Directory | Sort-Object Name)) {
            $runs = Join-Path $dir.FullName 'runs.md'
            if (-not (Test-Path $runs)) { continue }
            $text = [System.IO.File]::ReadAllText($runs, [System.Text.Encoding]::UTF8).TrimStart([char]0xFEFF)
            foreach ($line in ($text -split "\r?\n")) {
                $row = [regex]::Match($line, '^\s*\|\s*(\d{4}-\d{2}-\d{2})\s*\|\s*v?(\d+\.\d+\.\d+)\s*\|([^|]*)\|([^|]*)\|(.*)$')
                if (-not $row.Success) { continue }
                if ([version]$row.Groups[2].Value -lt [version]'1.10.0') { continue }
                $c = [regex]::Match($row.Groups[5].Value.Trim(), $CountsPattern)
                if (-not $c.Success) {
                    $problems.Add("Topic '$($dir.Name)': runs.md row $($row.Groups[1].Value) (v$($row.Groups[2].Value)) counts line does not match 'counts: researchers R, sources +N (T total), read X/Y, verify S/P/N/U, merged M, dropped D, tokens ~Kk' (or 'tokens n/a')")
                    continue
                }
                $fields = @($dir.Name, $row.Groups[1].Value, $row.Groups[2].Value,
                    ($row.Groups[3].Value.Trim() -replace ',', ';'), ($row.Groups[4].Value.Trim() -replace ',', ';'))
                foreach ($g in 1..12) { $fields += $c.Groups[$g].Value }
                $lines.Add($fields -join ',')
            }
        }
    }
    return @{ Text = (($lines -join "`n") + "`n"); Rows = ($lines.Count - 1); Problems = $problems }
}
