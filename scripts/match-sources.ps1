<#
.SYNOPSIS
  Maps the sources in researcher output to existing sources.md entries, before synthesis.
.DESCRIPTION
  Reads every URL (and bare 'arXiv 2601.13217' / 'arXiv:2601.13217' id) in -InputFile, keys it the
  same way as check.ps1's duplicate check (source-keys.ps1: arXiv id, DOI, URL without scheme/www/
  trailing slash), and prints one line per distinct document:
    [12] URL docs.example.com/hooks <- https://docs.example.com/hooks/
    new  arXiv 2601.13217 <- https://arxiv.org/pdf/2601.13217v2
  and a last line 'matched M of K (N new)'. A [n] line = merge into source [n]; 'new' = add it.
  Exit 0 when it ran (even with 0 matches), 1 on bad arguments or missing files.
.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File scripts/match-sources.ps1 -Topic my-topic -InputFile C:\temp\researchers.txt
#>
param(
    [string]$Topic = '',
    [string]$InputFile = '',
    [string]$Root = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'source-keys.ps1')

function Read-Text([string]$path) {
    return [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8).TrimStart([char]0xFEFF)
}

if ($Topic -notmatch '^[a-z0-9][a-z0-9-]*$') { Write-Output "ERROR: -Topic '$Topic' is not a topic slug"; exit 1 }
if (-not $InputFile -or -not (Test-Path $InputFile -PathType Leaf)) { Write-Output "ERROR: -InputFile '$InputFile' not found"; exit 1 }
$sources = Join-Path $Root "topics\$Topic\sources.md"

# Existing entries: key -> [n]. A topic without sources.md (new topic) has none.
$known = @{}
if (Test-Path $sources) {
    foreach ($line in ((Read-Text $sources) -split "\r?\n")) {
        $num = [regex]::Match($line, '^\s*[-*]?\s*\[(\d+)\]')
        if (-not $num.Success) { continue }
        foreach ($u in [regex]::Matches($line, $SourceUrlPattern)) {
            $k = Get-SourceKey $u.Value
            if (-not $known.ContainsKey($k)) { $known[$k] = $num.Groups[1].Value }
        }
    }
}

# Researcher output: distinct keys in first-seen order, each with the first URL/id it was seen as.
$text = Read-Text $InputFile
$order = New-Object System.Collections.Generic.List[string]
$seenAs = @{}
foreach ($u in [regex]::Matches($text, $SourceUrlPattern)) {
    $k = Get-SourceKey $u.Value
    if (-not $seenAs.ContainsKey($k)) { $seenAs[$k] = $u.Value; $order.Add($k) }
}
foreach ($a in [regex]::Matches($text, '(?i)\barxiv[: ]\s*(\d{4}\.\d{4,5})')) {
    $k = 'arXiv ' + $a.Groups[1].Value
    if (-not $seenAs.ContainsKey($k)) { $seenAs[$k] = $a.Value; $order.Add($k) }
}

$matched = 0
foreach ($k in $order) {
    if ($known.ContainsKey($k)) { $matched++; Write-Output "[$($known[$k])] $k <- $($seenAs[$k])" }
    else { Write-Output "new  $k <- $($seenAs[$k])" }
}
Write-Output "matched $matched of $($order.Count) ($($order.Count - $matched) new)"
exit 0
