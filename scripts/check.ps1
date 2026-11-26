<#
.SYNOPSIS
  Pass/fail "done" check for the research agent.
.DESCRIPTION
  Exits 0 when everything is valid, 1 when any problem is found (each problem is printed).
  -Root lets the tests point it at a fixture folder instead of the real project.
#>
param(
    [string]$Root = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'
$problems = New-Object System.Collections.Generic.List[string]

function Add-Problem([string]$msg) { $problems.Add($msg) }

function Read-Text([string]$path) {
    # Read as UTF-8 regardless of BOM; Windows PowerShell 5.1 defaults to ANSI otherwise.
    return [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::UTF8).TrimStart([char]0xFEFF)
}

function Test-Frontmatter([string]$path) {
    if (-not (Test-Path $path)) { Add-Problem "Missing file: $path"; return }
    $text = Read-Text $path
    $m = [regex]::Match($text, '^---\r?\n(.*?)\r?\n---', 'Singleline')
    if (-not $m.Success) { Add-Problem "No frontmatter (--- block) at top of: $path"; return }
    foreach ($key in 'name', 'description') {
        if ($m.Groups[1].Value -notmatch "(?m)^$key\s*:\s*\S") {
            Add-Problem "Frontmatter missing '$key' in: $path"
        }
    }
}

# 1. Skill and agent definitions
Test-Frontmatter (Join-Path $Root '.claude\skills\research\SKILL.md')
Test-Frontmatter (Join-Path $Root '.claude\skills\upgrade-engine\SKILL.md')
Test-Frontmatter (Join-Path $Root '.claude\agents\researcher.md')

# 2. Engine version matches newest changelog entry
$versionFile = Join-Path $Root 'engine\VERSION'
$changelog   = Join-Path $Root 'engine\CHANGELOG.md'
$version = $null
if (-not (Test-Path $versionFile)) { Add-Problem "Missing file: $versionFile" }
else {
    $version = (Read-Text $versionFile).Trim()
    if ($version -notmatch '^\d+\.\d+\.\d+$') { Add-Problem "engine\VERSION is not like 1.2.3: '$version'" }
}
if (-not (Test-Path $changelog)) { Add-Problem "Missing file: $changelog" }
elseif ($version) {
    $first = [regex]::Match((Read-Text $changelog), '(?m)^##\s*v?(\d+\.\d+\.\d+)')
    if (-not $first.Success) { Add-Problem "CHANGELOG.md has no '## vX.Y.Z' heading" }
    elseif ($first.Groups[1].Value -ne $version) {
        Add-Problem "engine\VERSION is $version but newest CHANGELOG entry is $($first.Groups[1].Value)"
    }
}

# 3. Topics
$topicsDir = Join-Path $Root 'topics'
if (Test-Path $topicsDir) {
    foreach ($topic in Get-ChildItem $topicsDir -Directory) {
        $name = $topic.Name
        if (-not (Test-Path (Join-Path $topic.FullName 'brief.md'))) { Add-Problem "Topic '$name' has no brief.md" }

        $report = Join-Path $topic.FullName 'report.md'
        if (-not (Test-Path $report)) { continue }   # brief only = topic not run yet, that's fine
        $reportText = Read-Text $report

        if ($reportText -notmatch '(?m)^\s*\*{0,2}Engine:?\*{0,2}:?\s*v?\d+\.\d+\.\d+') {
            Add-Problem "Topic '$name': report.md has no 'Engine: vX.Y.Z' line"
        }

        $cited = [regex]::Matches($reportText, '\[(\d+)\]') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique
        if (-not $cited) { Add-Problem "Topic '$name': report.md has no [n] citations" }

        $sources = Join-Path $topic.FullName 'sources.md'
        if (-not (Test-Path $sources)) { Add-Problem "Topic '$name': report.md exists but sources.md is missing"; continue }
        $sourcesText = Read-Text $sources
        $listed = [regex]::Matches($sourcesText, '(?m)^\s*[-*]?\s*\[(\d+)\]') | ForEach-Object { $_.Groups[1].Value }
        foreach ($n in $cited) {
            if ($listed -notcontains $n) { Add-Problem "Topic '$name': citation [$n] is not listed in sources.md" }
        }

        # One entry per document: same arXiv paper (abs/html/pdf, any version), same DOI or same URL twice.
        $seen = @{}
        foreach ($line in ($sourcesText -split "\r?\n")) {
            $num = [regex]::Match($line, '^\s*[-*]?\s*\[(\d+)\]')
            if (-not $num.Success) { continue }
            $keys = @()
            foreach ($u in [regex]::Matches($line, 'https?://[^\s)>\]]+')) {
                $url = $u.Value.TrimEnd('.', ',', ';', '/')
                $arxiv = [regex]::Match($url, '(?i)arxiv\.org/(?:abs|html|pdf)/(\d{4}\.\d{4,5})')
                $doi   = [regex]::Match($url, '(?i)doi\.org/(10\.\S+)')
                if ($arxiv.Success)  { $keys += 'arXiv ' + $arxiv.Groups[1].Value }
                elseif ($doi.Success) { $keys += 'DOI ' + $doi.Groups[1].Value.ToLower() }
                else { $keys += 'URL ' + ($url -replace '(?i)^https?://(www\.)?', '').ToLower() }
            }
            foreach ($k in ($keys | Sort-Object -Unique)) {
                if ($seen.ContainsKey($k)) {
                    Add-Problem "Topic '$name': sources [$($seen[$k])] and [$($num.Groups[1].Value)] are the same document ($k); list it once"
                } else { $seen[$k] = $num.Groups[1].Value }
            }
        }
    }
}

if ($problems.Count -eq 0) {
    Write-Output "PASS: research-agent check ($Root)"
    exit 0
}
Write-Output "FAIL: $($problems.Count) problem(s):"
$problems | ForEach-Object { Write-Output "  - $_" }
exit 1
