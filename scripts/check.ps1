<#
.SYNOPSIS
  Pass/fail "done" check for the research agent.
.DESCRIPTION
  Exits 0 when everything is valid, 1 when any problem is found (each problem is printed).
  -Root lets the tests point it at a fixture folder instead of the real project.
  -Topic <slug> checks only that topic's files (skips the engine checks); the Stop hook uses it
  during a /research run so an unrelated engine edit can't block the run.
#>
param(
    [string]$Root = (Split-Path -Parent $PSScriptRoot),
    [string]$Topic = ''
)

$ErrorActionPreference = 'Stop'
$MaxReportBytes = 30720   # 30 KB cap on topics\<slug>\report.md (engine v2.0.0)
$problems = New-Object System.Collections.Generic.List[string]

function Add-Problem([string]$msg) { $problems.Add($msg) }

# Get-SourceKey / $SourceUrlPattern: same-document keys, shared with match-sources.ps1.
. (Join-Path $PSScriptRoot 'source-keys.ps1')
# Get-RunsCsv: counts lines of topics\*\runs.md as CSV text, shared with runs-csv.ps1.
. (Join-Path $PSScriptRoot 'runs-data.ps1')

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

function Test-RepoPath([string]$root, [string]$rel) {
    # True when $rel (forward slashes) names a file or folder under $root with exactly this casing.
    # Test-Path ignores case on Windows, while the same link on GitHub would be broken.
    $dir = $root
    foreach ($part in ($rel -split '/')) {
        if (-not $part -or $part -eq '.') { continue }
        if ($part -eq '..') { return $false }
        if (-not (Test-Path -LiteralPath $dir -PathType Container)) { return $false }
        $hit = Get-ChildItem -LiteralPath $dir -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -ceq $part }
        if (-not $hit) { return $false }
        $dir = Join-Path $dir $part
    }
    return $true
}

if ($Topic -and ($Topic -notmatch '^[a-z0-9][a-z0-9-]*$')) {
    Add-Problem "-Topic '$Topic' is not a topic slug (lowercase letters, digits, dashes)"
}
elseif ($Topic -and -not (Test-Path (Join-Path $Root "topics\$Topic") -PathType Container)) {
    Add-Problem "-Topic '$Topic': folder topics\$Topic does not exist"
}

if (-not $Topic) {
# 1. Skill and agent definitions
$researchSkill = Join-Path $Root '.claude\skills\research\SKILL.md'
Test-Frontmatter $researchSkill
Test-Frontmatter (Join-Path $Root '.claude\skills\upgrade-engine\SKILL.md')
Test-Frontmatter (Join-Path $Root '.claude\agents\researcher.md')

# The Stop hook command in the research skill's frontmatter must point at a script that exists.
if (Test-Path $researchSkill) {
    $fm = [regex]::Match((Read-Text $researchSkill), '^---\r?\n(.*?)\r?\n---', 'Singleline')
    if ($fm.Success -and $fm.Groups[1].Value -match 'stop-hook\.ps1') {
        if (-not (Test-Path (Join-Path $Root 'scripts\stop-hook.ps1'))) {
            Add-Problem "research SKILL.md hooks: point at scripts\stop-hook.ps1, which does not exist"
        }
    }
}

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

}   # end of engine checks (skipped with -Topic)

# 3. Topics (all of them, or only -Topic)
$topicsDir = Join-Path $Root 'topics'
if ((Test-Path $topicsDir) -and ($problems.Count -eq 0 -or -not $Topic)) {
    $topicDirs = Get-ChildItem $topicsDir -Directory
    if ($Topic) { $topicDirs = $topicDirs | Where-Object { $_.Name -eq $Topic } }
    foreach ($topicDir in $topicDirs) {
        $name = $topicDir.Name
        if (-not (Test-Path (Join-Path $topicDir.FullName 'brief.md'))) { Add-Problem "Topic '$name' has no brief.md" }

        # runs.md rows from engine v1.10.0 on start their Notes with a judge-free counts line
        # ("counts: researchers R, sources +N (T total), read X/N, verify S/P/N/U, ..."), because the
        # pass/fail checklist is saturated and can't show whether a change helped.
        $runs = Join-Path $topicDir.FullName 'runs.md'
        if (Test-Path $runs) {
            foreach ($line in ((Read-Text $runs) -split "\r?\n")) {
                $row = [regex]::Match($line, '^\s*\|\s*(\d{4}-\d{2}-\d{2})\s*\|\s*v?(\d+\.\d+\.\d+)\s*\|[^|]*\|[^|]*\|(.*)$')
                if (-not $row.Success) { continue }
                if ([version]$row.Groups[2].Value -lt [version]'1.10.0') { continue }
                $notes = $row.Groups[3].Value.Trim()
                if ($notes -notmatch '^counts:.*\bread \d+/\d+.*\bverify \d+/\d+/\d+/\d+') {
                    Add-Problem "Topic '$name': runs.md row $($row.Groups[1].Value) (v$($row.Groups[2].Value)) Notes must start with 'counts: ... read X/Y ... verify S/P/N/U ...'"
                }
            }
        }

        $report = Join-Path $topicDir.FullName 'report.md'
        if (-not (Test-Path $report)) { continue }   # brief only = topic not run yet, that's fine
        $reportText = Read-Text $report

        # report.md is the current answer, not a history (engine v2.0.0): older or superseded findings move to archive.md.
        $reportBytes = (Get-Item $report).Length
        if ($reportBytes -gt $MaxReportBytes) {
            Add-Problem "Topic '$name': report.md is $([math]::Ceiling($reportBytes / 1024)) KB, over the $($MaxReportBytes / 1024) KB limit; move older or superseded findings to archive.md"
        }

        if ($reportText -notmatch '(?m)^\s*\*{0,2}Engine:?\*{0,2}:?\s*v?\d+\.\d+\.\d+') {
            Add-Problem "Topic '$name': report.md has no 'Engine: vX.Y.Z' line"
        }

        # "New" labels ("**New:**", "**New (v1.8.0 run):", "- New:") only in "What changed since last run",
        # otherwise they pile up across update runs and have to be stripped by hand.
        $outsideChanged = [regex]::Replace($reportText, '(?ms)^##\s*What changed.*?(?=^##\s|\z)', '')
        $newLabel = [regex]::Match($outsideChanged, '(?m)\*\*New(\s*\([^)\r\n]*\))?\s*:|^\s*[-*]\s+New(\s*\([^)\r\n]*\))?\s*:')
        if ($newLabel.Success) {
            Add-Problem "Topic '$name': report.md has a 'New' label ('$($newLabel.Value.Trim())') outside 'What changed since last run'; list new items there instead"
        }

        $cited = [regex]::Matches($reportText, '\[(\d+)\]') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique
        if (-not $cited) { Add-Problem "Topic '$name': report.md has no [n] citations" }

        $sources = Join-Path $topicDir.FullName 'sources.md'
        if (-not (Test-Path $sources)) { Add-Problem "Topic '$name': report.md exists but sources.md is missing"; continue }
        $sourcesText = Read-Text $sources
        $listed = [regex]::Matches($sourcesText, '(?m)^\s*[-*]?\s*\[(\d+)\]') | ForEach-Object { $_.Groups[1].Value }
        foreach ($n in $cited) {
            if ($listed -notcontains $n) { Add-Problem "Topic '$name': citation [$n] is not listed in sources.md" }
        }

        # archive.md (optional) cites the same sources.md numbers, so its citations must resolve as well.
        $archive = Join-Path $topicDir.FullName 'archive.md'
        if (Test-Path $archive) {
            $archiveCited = [regex]::Matches((Read-Text $archive), '\[(\d+)\]') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique
            foreach ($n in $archiveCited) {
                if ($listed -notcontains $n) { Add-Problem "Topic '$name': archive.md citation [$n] is not listed in sources.md" }
            }
        }

        # One entry per document: same arXiv paper (abs/html/pdf, any version), same DOI or same URL twice.
        $seen = @{}
        foreach ($line in ($sourcesText -split "\r?\n")) {
            $num = [regex]::Match($line, '^\s*[-*]?\s*\[(\d+)\]')
            if (-not $num.Success) { continue }
            $keys = @()
            foreach ($u in [regex]::Matches($line, $SourceUrlPattern)) { $keys += Get-SourceKey $u.Value }
            foreach ($k in ($keys | Sort-Object -Unique)) {
                if ($seen.ContainsKey($k)) {
                    Add-Problem "Topic '$name': sources [$($seen[$k])] and [$($num.Groups[1].Value)] are the same document ($k); list it once"
                } else { $seen[$k] = $num.Groups[1].Value }
            }
        }
    }
}

# 4. engine\runs.csv (all topics, also with -Topic): one row per counts line, written by runs-csv.ps1.
#    Must exist once any run has a counts line, and must match what runs-csv.ps1 would write now.
if (-not $Topic -or $problems.Count -eq 0) {
    $runsCsv = Get-RunsCsv $Root
    foreach ($p in $runsCsv.Problems) { Add-Problem $p }
    $csvFile = Join-Path $Root 'engine\runs.csv'
    if (Test-Path $csvFile) {
        $have = (Read-Text $csvFile) -replace "\r\n", "`n"
        if ($have.TrimEnd() -ne $runsCsv.Text.TrimEnd()) {
            Add-Problem "engine\runs.csv is out of date with topics\*\runs.md; run scripts\runs-csv.ps1"
        }
    }
    elseif ($runsCsv.Rows -gt 0) {
        Add-Problem "engine\runs.csv is missing; run scripts\runs-csv.ps1"
    }
}

# 5. INDEX.md: the list other projects read to find a document. Every topics\<slug>\report.md and every
#    docs\*.md needs a link in it, and its relative links must point at files that exist.
#    With -Topic only that topic's link is checked, so a /research run cannot finish without its line.
if (-not $Topic -or $problems.Count -eq 0) {
    $needed = @()
    if (Test-Path $topicsDir) {
        $indexTopics = Get-ChildItem $topicsDir -Directory
        if ($Topic) { $indexTopics = $indexTopics | Where-Object { $_.Name -eq $Topic } }
        foreach ($indexTopic in $indexTopics) {
            if (Test-Path (Join-Path $indexTopic.FullName 'report.md')) { $needed += "topics/$($indexTopic.Name)/report.md" }
        }
    }
    $docsDir = Join-Path $Root 'docs'
    if (-not $Topic -and (Test-Path $docsDir -PathType Container)) {
        foreach ($doc in (Get-ChildItem $docsDir -File | Where-Object { $_.Extension -eq '.md' })) { $needed += "docs/$($doc.Name)" }
    }

    $indexFile = Join-Path $Root 'INDEX.md'
    if (-not (Test-Path $indexFile)) {
        if ($needed.Count -gt 0) {
            Add-Problem "INDEX.md is missing; it must link to every topics\<slug>\report.md and every docs\*.md"
        }
    }
    else {
        # Link targets inside the repo, as written: "](path)". Web links, mailto: and #anchors are skipped.
        $targets = @()
        foreach ($link in [regex]::Matches((Read-Text $indexFile), '\]\(\s*<?([^)\s>]+)')) {
            $target = $link.Groups[1].Value
            if (($target -match '^[A-Za-z][A-Za-z0-9+.-]*:') -or $target.StartsWith('#')) { continue }
            $target = [uri]::UnescapeDataString(($target -replace '[#?].*$', ''))
            $target = ($target -replace '\\', '/') -replace '^(\./)+', ''
            if ($target -and ($targets -cnotcontains $target)) { $targets += $target }
        }
        foreach ($path in $needed) {
            if ($targets -cnotcontains $path) {
                Add-Problem "INDEX.md has no link to $path; add a line that says what it answers and when to read it"
            }
        }
        if (-not $Topic) {
            foreach ($target in $targets) {
                if (-not (Test-RepoPath $Root $target)) {
                    Add-Problem "INDEX.md links to '$target', which does not exist (GitHub paths are case-sensitive)"
                }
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
