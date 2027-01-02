<#
.SYNOPSIS
  Tests for check.ps1. Builds small fake projects in a temp folder and checks
  that check.ps1 passes the good one and fails each broken one.
  Exits 0 when every case behaves as expected.
#>
$ErrorActionPreference = 'Stop'
$check = Join-Path $PSScriptRoot 'check.ps1'
$base  = Join-Path ([System.IO.Path]::GetTempPath()) ("ra-check-tests-" + [guid]::NewGuid().ToString('N'))

function Write-File([string]$root, [string]$rel, [string]$content) {
    $path = Join-Path $root $rel
    New-Item -ItemType Directory -Force (Split-Path -Parent $path) | Out-Null
    [System.IO.File]::WriteAllText($path, $content, (New-Object System.Text.UTF8Encoding($false)))
}

# INDEX.md of the good project: one link per report (topics\not-run-yet has no report, so no line).
$goodIndex = "# Index`n`n- [Demo](topics/demo/report.md): a demo report.`n"

function New-GoodProject([string]$root) {
    $fm = "---`nname: x`ndescription: y`n---`nbody`n"
    Write-File $root '.claude\skills\research\SKILL.md' $fm
    Write-File $root '.claude\skills\upgrade-engine\SKILL.md' $fm
    Write-File $root '.claude\agents\researcher.md' $fm
    Write-File $root 'engine\VERSION' "1.2.0`n"
    Write-File $root 'engine\CHANGELOG.md' "# Changelog`n`n## v1.2.0 - 2026-11-26`n- new`n`n## v1.1.0`n- old`n"
    Write-File $root 'topics\demo\brief.md' "# Brief`n"
    Write-File $root 'topics\demo\report.md' "# Report`n**Engine:** v1.2.0`n`nA fact [1]. Another [2].`n"
    Write-File $root 'topics\demo\sources.md' "- [1] A - https://a.example - 2026`n- [2] B - https://b.example - 2025`n"
    Write-File $root 'topics\not-run-yet\brief.md' "# Brief`n"
    Write-File $root 'INDEX.md' $goodIndex
}

# Writes engine\runs.csv for a fixture project with the real runs-csv.ps1.
$writeRunsCsv = { param($r)
    $null = & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'runs-csv.ps1') -Root $r
}

# Each case: name, expected exit code, and a change applied to a fresh good project.
$cases = @(
    @{ Name = 'good project passes';            Expect = 0; Break = { param($r) } },
    @{ Name = 'files saved with BOM still pass'; Expect = 0; Break = { param($r)
        $p = Join-Path $r '.claude\skills\research\SKILL.md'
        [System.IO.File]::WriteAllText($p, "---`nname: x`ndescription: y`n---`n", (New-Object System.Text.UTF8Encoding($true)))
        [System.IO.File]::WriteAllText((Join-Path $r 'engine\VERSION'), "1.2.0", (New-Object System.Text.UTF8Encoding($true))) } },
    @{ Name = 'missing skill file';            Expect = 1; Break = { param($r) Remove-Item (Join-Path $r '.claude\skills\research\SKILL.md') } },
    @{ Name = 'agent without description';      Expect = 1; Break = { param($r) Write-File $r '.claude\agents\researcher.md' "---`nname: x`n---`n" } },
    @{ Name = 'no frontmatter';                 Expect = 1; Break = { param($r) Write-File $r '.claude\skills\upgrade-engine\SKILL.md' "just text`n" } },
    @{ Name = 'VERSION != changelog';           Expect = 1; Break = { param($r) Write-File $r 'engine\VERSION' "1.3.0`n" } },
    @{ Name = 'bad VERSION format';             Expect = 1; Break = { param($r) Write-File $r 'engine\VERSION' "v1`n" } },
    @{ Name = 'topic without brief';            Expect = 1; Break = { param($r) Remove-Item (Join-Path $r 'topics\demo\brief.md') } },
    @{ Name = 'report without engine line';     Expect = 1; Break = { param($r) Write-File $r 'topics\demo\report.md' "# Report`nA fact [1].`n" } },
    @{ Name = 'report without citations';       Expect = 1; Break = { param($r) Write-File $r 'topics\demo\report.md' "Engine: v1.2.0`nNo cites.`n" } },
    @{ Name = 'citation missing from sources';  Expect = 1; Break = { param($r) Write-File $r 'topics\demo\report.md' "Engine: v1.2.0`nFact [1] and [3].`n" } },
    @{ Name = 'report but no sources.md';       Expect = 1; Break = { param($r) Remove-Item (Join-Path $r 'topics\demo\sources.md') } },
    @{ Name = 'different arXiv papers pass';    Expect = 0; Break = { param($r)
        Write-File $r 'topics\demo\sources.md' "- [1] P - https://arxiv.org/abs/2506.11763 - read`n- [2] Q - https://arxiv.org/html/2506.11764v2 - read`n" } },
    @{ Name = 'same arXiv paper twice';         Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\sources.md' "- [1] P - https://arxiv.org/abs/2506.11763 - read`n- [2] P pdf - https://arxiv.org/pdf/2506.11763v2 - snippet-only`n" } },
    @{ Name = 'same DOI twice';                 Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\sources.md' "- [1] P - https://doi.org/10.1000/ABC.1 - read`n- [2] P - https://dx.doi.org/10.1000/abc.1 - read`n" } },
    @{ Name = 'same URL twice';                 Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\sources.md' "- [1] A - https://a.example/page - read`n- [2] A again - https://www.a.example/page/ - read`n" } },
    @{ Name = 'docs page with and without .md';   Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\sources.md' "- [1] A - https://a.example/docs/en/costs - read`n- [2] A md - https://a.example/docs/en/costs.md - read`n" } },
    @{ Name = 'Hugging Face papers mirror of arXiv'; Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\sources.md' "- [1] P - https://arxiv.org/abs/2506.11763 - read`n- [2] P HF - https://huggingface.co/papers/2506.11763 - read`n" } },
    @{ Name = 'alphaxiv mirror of arXiv';          Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\sources.md' "- [1] P - https://arxiv.org/abs/2506.11763 - read`n- [2] P ax - https://www.alphaxiv.org/abs/2506.11763v3 - read`n" } },
    @{ Name = 'different .md pages pass';          Expect = 0; Break = { param($r)
        Write-File $r 'topics\demo\sources.md' "- [1] A - https://a.example/docs/en/costs.md - read`n- [2] B - https://a.example/docs/en/hooks.md - read`n" } },
    # A #fragment and tracking parameters (utm_*, gclid, fbclid) never make a different document.
    @{ Name = 'page and page.md#section';          Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\sources.md' "- [1] A - https://a.example/docs/en/costs - read`n- [2] A sec - https://a.example/docs/en/costs.md#limits - read`n" } },
    @{ Name = 'page with tracking parameters';     Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\sources.md' "- [1] A - https://a.example/post?id=7 - read`n- [2] A ad - https://a.example/post/?utm_source=x&id=7&gclid=abc&fbclid=z#top - read`n" } },
    @{ Name = 'different query values pass';       Expect = 0; Break = { param($r)
        Write-File $r 'topics\demo\sources.md' "- [1] A - https://a.example/view?id=1&utm_medium=m - read`n- [2] B - https://a.example/view?id=2 - read`n" } },
    @{ Name = 'DOI with fragment';                 Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\sources.md' "- [1] P - https://doi.org/10.1000/abc.1 - read`n- [2] P sec - https://doi.org/10.1000/abc.1#sec2 - read`n" } },
    # A language segment (/it/, /en-us/) in the first two path segments and GitHub blob vs raw links name the same document.
    @{ Name = 'same page under two locales';       Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\sources.md' "- [1] A - https://a.example/engineering/post - read`n- [2] A it - https://a.example/it/engineering/post - read`n" } },
    @{ Name = 'docs page under en and en-US';      Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\sources.md' "- [1] A - https://a.example/docs/en/costs - read`n- [2] A us - https://a.example/docs/en-US/costs - read`n" } },
    @{ Name = 'GitHub blob and raw file';          Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\sources.md' "- [1] F - https://github.com/o/r/blob/main/docs/CHANGELOG.md - read`n- [2] F raw - https://raw.githubusercontent.com/o/r/main/docs/CHANGELOG.md - read`n" } },
    @{ Name = 'non-locale short segment kept';     Expect = 0; Break = { param($r)
        Write-File $r 'topics\demo\sources.md' "- [1] A - https://a.example/go/post - read`n- [2] B - https://a.example/post - read`n" } },
    @{ Name = 'locale deep in path kept';          Expect = 0; Break = { param($r)
        Write-File $r 'topics\demo\sources.md' "- [1] A - https://a.example/a/b/de/post - read`n- [2] B - https://a.example/a/b/post - read`n" } },
    # Host aliases: a country-code copy of a site and a mirror of GitHub issues name the same document.
    @{ Name = 'google.cn copy of a docs page';     Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\sources.md' "- [1] G - https://developers.google.com/search/docs/canon - read`n- [2] G cn - https://developers.google.cn/search/docs/canon - read`n" } },
    @{ Name = 'issue mirror and GitHub issue';     Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\sources.md' "- [1] I - https://github.com/anthropics/claude-code/issues/67730 - read`n- [2] I m - https://claudeissues.com/issue/67730-subagents-return-results - read`n" } },
    @{ Name = 'mirror of another issue passes';    Expect = 0; Break = { param($r)
        Write-File $r 'topics\demo\sources.md' "- [1] I - https://github.com/anthropics/claude-code/issues/67730 - read`n- [2] J m - https://claudeissues.com/issue/6773-other-bug - read`n" } },
    # "New" labels belong only in the "What changed since last run" section, so they can't pile up across runs.
    @{ Name = 'New: label in Findings fails';      Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\report.md' "Engine: v1.2.0`n`n## Findings`n- **New:** a fact [1].`n" } },
    @{ Name = 'New (run) label in Summary fails';  Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\report.md' "Engine: v1.2.0`n`n## Summary`n- **New (v1.8.0 run): x.** A fact [1].`n" } },
    @{ Name = 'plain New: bullet fails';           Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\report.md' "Engine: v1.2.0`n`n## Findings`n- New: a fact [1].`n" } },
    @{ Name = 'New label in What changed passes';  Expect = 0; Break = { param($r)
        Write-File $r 'topics\demo\report.md' "Engine: v1.2.0`n`n## Findings`nA fact [1].`n`n## What changed since last run`n- **New:** another [2].`n" } },
    @{ Name = 'section after What changed checked'; Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\report.md' "Engine: v1.2.0`n`n## What changed since last run`n- New: x [1].`n`n## Open questions`n- **New:** y [2].`n" } },
    @{ Name = 'New York / New results not labels'; Expect = 0; Break = { param($r)
        Write-File $r 'topics\demo\report.md' "Engine: v1.2.0`n`nA fact about **New York** [1]. New results: more [2].`n" } },
    # report.md is the current answer, capped at 30 KB; older findings move to archive.md, whose citations must resolve too.
    @{ Name = 'report under 30 KB passes';         Expect = 0; Break = { param($r)
        Write-File $r 'topics\demo\report.md' ("Engine: v1.2.0`nA fact [1].`n" + ('x' * 30000) + "`n") } },
    @{ Name = 'report over 30 KB fails';           Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\report.md' ("Engine: v1.2.0`nA fact [1].`n" + ('x' * 31000) + "`n") } },
    @{ Name = '-Topic checks report size';         Expect = 1; Args = @('-Topic', 'demo'); Break = { param($r)
        Write-File $r 'topics\demo\report.md' ("Engine: v1.2.0`nA fact [1].`n" + ('x' * 31000) + "`n") } },
    @{ Name = 'large archive with good cites passes'; Expect = 0; Break = { param($r)
        Write-File $r 'topics\demo\archive.md' ("# Archive`n`nAn older fact [2].`n" + ('y' * 40000) + "`n") } },
    @{ Name = 'archive citation missing from sources'; Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\archive.md' "# Archive`n`nAn older fact [5].`n" } },
    # runs.md rows from engine v1.10.0 on start their Notes with a judge-free counts line.
    @{ Name = 'runs row v1.10 with counts passes';  Expect = 0; Break = { param($r)
        Write-File $r 'topics\demo\runs.md' "| Date | Engine | Type | Evals | Notes |`n|------|--------|------|-------|-------|`n| 2026-11-26 | v1.10.0 | update | 11/11 | counts: researchers 5, sources +24 (188 total), read 18/24, verify 11/7/0/0, merged 1, dropped 3, tokens ~450k. Rest of notes. |`n"
        & $writeRunsCsv $r } },
    # engine\runs.csv: one row per counts line, written by runs-csv.ps1; check.ps1 fails when it is missing or stale.
    @{ Name = 'runs.csv missing fails';             Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\runs.md' "| Date | Engine | Type | Evals | Notes |`n|------|--------|------|-------|-------|`n| 2026-11-26 | v1.10.0 | update | 11/11 | counts: researchers 5, sources +24 (188 total), read 18/24, verify 11/7/0/0, merged 1, dropped 3, tokens ~450k. |`n" } },
    @{ Name = 'runs.csv stale after a new row fails'; Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\runs.md' "| Date | Engine | Type | Evals | Notes |`n|------|--------|------|-------|-------|`n| 2026-11-26 | v1.10.0 | update | 11/11 | counts: researchers 5, sources +24 (188 total), read 18/24, verify 11/7/0/0, merged 1, dropped 3, tokens ~450k. |`n"
        & $writeRunsCsv $r
        Add-Content -Path (Join-Path $r 'topics\demo\runs.md') -Value "| 2026-11-27 | v1.11.0 | update | 11/11 | counts: researchers 4, sources +10 (198 total), read 9/10, verify 12/2/0/0, merged 0, dropped 0, tokens n/a. |" } },
    @{ Name = '-Topic checks runs.csv';             Expect = 1; Args = @('-Topic', 'demo'); Break = { param($r)
        Write-File $r 'topics\demo\runs.md' "| Date | Engine | Type | Evals | Notes |`n|------|--------|------|-------|-------|`n| 2026-11-26 | v1.10.0 | update | 11/11 | counts: researchers 5, sources +24 (188 total), read 18/24, verify 11/7/0/0, merged 1, dropped 3, tokens ~450k. |`n" } },
    @{ Name = 'runs.csv with CRLF line ends passes'; Expect = 0; Break = { param($r)
        Write-File $r 'topics\demo\runs.md' "| Date | Engine | Type | Evals | Notes |`n|------|--------|------|-------|-------|`n| 2026-11-26 | v1.10.0 | update | 11/11 | counts: researchers 5, sources +24 (188 total), read 18/24, verify 11/7/0/0, merged 1, dropped 3, tokens n/a. |`n"
        & $writeRunsCsv $r
        $p = Join-Path $r 'engine\runs.csv'
        Write-File $r 'engine\runs.csv' (([System.IO.File]::ReadAllText($p)) -replace "`n", "`r`n") } },
    @{ Name = 'counts line in a loose format fails'; Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\runs.md' "| Date | Engine | Type | Evals | Notes |`n|------|--------|------|-------|-------|`n| 2026-11-26 | v1.10.0 | update | 11/11 | counts: researchers 5, sources +24, read 18/24, verify 11/7/0/0, merged 1, dropped 3, tokens lots. |`n" } },
    @{ Name = 'runs row v1.10 without counts fails'; Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\runs.md' "| Date | Engine | Type | Evals | Notes |`n|------|--------|------|-------|-------|`n| 2026-11-26 | v1.10.0 | update | 11/11 | 18/24 sources read. |`n" } },
    @{ Name = 'runs row v1.9 without counts passes'; Expect = 0; Break = { param($r)
        Write-File $r 'topics\demo\runs.md' "| Date | Engine | Type | Evals | Notes |`n|------|--------|------|-------|-------|`n| 2026-11-26 | v1.9.0 | update | 11/11 | 18/24 sources read. |`n" } },
    @{ Name = 'counts without verify fails';         Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\runs.md' "| Date | Engine | Type | Evals | Notes |`n|------|--------|------|-------|-------|`n| 2026-11-26 | v1.10.0 | update | 11/11 | counts: researchers 5, sources +24 (188 total), read 18/24, merged 1. |`n" } },
    @{ Name = 'any later row without counts fails';  Expect = 1; Break = { param($r)
        Write-File $r 'topics\demo\runs.md' "| Date | Engine | Type | Evals | Notes |`n|------|--------|------|-------|-------|`n| 2026-11-26 | v1.10.0 | update | 11/11 | no counts here |`n| 2026-11-27 | v1.11.0 | update | 11/11 | counts: researchers 4, sources +10 (198 total), read 9/10, verify 12/2/0/0, merged 0, dropped 0, tokens n/a. |`n" } },
    @{ Name = '-Topic checks runs.md counts';        Expect = 1; Args = @('-Topic', 'demo'); Break = { param($r)
        Write-File $r 'topics\demo\runs.md' "| Date | Engine | Type | Evals | Notes |`n|------|--------|------|-------|-------|`n| 2026-11-26 | v2.0.0 | update | 11/11 | 18/24 sources read. |`n" } },
    # -Topic <slug>: only that topic's files are checked (used by the Stop hook during a run).
    @{ Name = '-Topic ignores engine VERSION';     Expect = 0; Args = @('-Topic', 'demo'); Break = { param($r) Write-File $r 'engine\VERSION' "1.3.0`n" } },
    @{ Name = '-Topic ignores other topics';       Expect = 0; Args = @('-Topic', 'demo'); Break = { param($r) Remove-Item (Join-Path $r 'topics\not-run-yet\brief.md') } },
    @{ Name = '-Topic catches its own topic';      Expect = 1; Args = @('-Topic', 'demo'); Break = { param($r) Write-File $r 'topics\demo\report.md' "Engine: v1.2.0`nFact [1] and [3].`n" } },
    @{ Name = '-Topic unknown slug fails';         Expect = 1; Args = @('-Topic', 'nope'); Break = { param($r) } },
    @{ Name = '-Topic path-like slug fails';       Expect = 1; Args = @('-Topic', '..\demo'); Break = { param($r) } },
    # The Stop hook command in the research skill's frontmatter must point at a script that exists.
    @{ Name = 'skill hook script present passes';  Expect = 0; Break = { param($r)
        Write-File $r '.claude\skills\research\SKILL.md' "---`nname: x`ndescription: y`nhooks:`n  Stop:`n    - hooks:`n        - command: powershell -File scripts/stop-hook.ps1`n---`n"
        Write-File $r 'scripts\stop-hook.ps1' "exit 0`n" } },
    @{ Name = 'skill hook script missing fails';   Expect = 1; Break = { param($r)
        Write-File $r '.claude\skills\research\SKILL.md' "---`nname: x`ndescription: y`nhooks:`n  Stop:`n    - hooks:`n        - command: powershell -File scripts/stop-hook.ps1`n---`n" } },
    # INDEX.md is the list other projects read: every report and every docs\*.md needs a link in it,
    # and its relative links must point at files that exist, with the exact casing GitHub needs.
    @{ Name = 'INDEX.md missing fails';             Expect = 1; Break = { param($r) Remove-Item (Join-Path $r 'INDEX.md') } },
    @{ Name = 'report not linked in INDEX.md fails'; Expect = 1; Break = { param($r)
        Write-File $r 'INDEX.md' "# Index`n`nThe demo report is topics/demo/report.md, without a link.`n" } },
    @{ Name = 'no reports or docs: no INDEX.md needed'; Expect = 0; Break = { param($r)
        Remove-Item (Join-Path $r 'topics\demo\report.md'), (Join-Path $r 'topics\demo\sources.md'), (Join-Path $r 'INDEX.md') } },
    @{ Name = 'docs file not linked in INDEX.md fails'; Expect = 1; Break = { param($r)
        Write-File $r 'docs\2026-01-01-note.md' "# Note`n" } },
    @{ Name = 'docs file linked in INDEX.md passes';  Expect = 0; Break = { param($r)
        Write-File $r 'docs\2026-01-01-note.md' "# Note`n"
        Write-File $r 'INDEX.md' ($goodIndex + "- [Note](docs/2026-01-01-note.md): a note.`n") } },
    @{ Name = 'non-Markdown file in docs needs no line'; Expect = 0; Break = { param($r)
        Write-File $r 'docs\figure.svg' "<svg/>`n" } },
    @{ Name = 'INDEX.md link to a missing file fails'; Expect = 1; Break = { param($r)
        Write-File $r 'INDEX.md' ($goodIndex + "- [Gone](docs/gone.md): removed.`n") } },
    @{ Name = 'INDEX.md link with wrong casing fails'; Expect = 1; Break = { param($r)
        Write-File $r 'INDEX.md' ($goodIndex + "- [Sources](topics/demo/Sources.md)`n") } },
    @{ Name = 'INDEX.md link through a file fails';   Expect = 1; Break = { param($r)
        Write-File $r 'INDEX.md' ($goodIndex + "- [Odd](topics/demo/report.md/report.md)`n") } },
    @{ Name = 'report linked with wrong casing fails'; Expect = 1; Break = { param($r)
        Write-File $r 'INDEX.md' "# Index`n`n- [Demo](Topics/demo/report.md)`n" } },
    @{ Name = 'INDEX.md web links and anchors pass';  Expect = 0; Break = { param($r)
        Write-File $r 'INDEX.md' ($goodIndex + "- [Web](https://a.example/x) and [top](#index), [sources](./topics/demo/sources.md#list), [mail](mailto:a@a.example)`n") } },
    @{ Name = '-Topic checks its INDEX.md link';      Expect = 1; Args = @('-Topic', 'demo'); Break = { param($r)
        Write-File $r 'INDEX.md' "# Index`n" } },
    @{ Name = '-Topic fails without INDEX.md';        Expect = 1; Args = @('-Topic', 'demo'); Break = { param($r) Remove-Item (Join-Path $r 'INDEX.md') } },
    @{ Name = '-Topic ignores docs and other links';  Expect = 0; Args = @('-Topic', 'demo'); Break = { param($r)
        Write-File $r 'docs\2026-01-01-note.md' "# Note`n"
        Write-File $r 'INDEX.md' ($goodIndex + "- [Gone](docs/gone.md)`n") } },
    @{ Name = '-Topic without a report needs no link'; Expect = 0; Args = @('-Topic', 'not-run-yet'); Break = { param($r)
        Write-File $r 'INDEX.md' "# Index`n" } }
)

# Cases for stop-hook.ps1. Marker = slug written to .research-running (no marker = no run in progress).
# Expect = exit code per run; several codes = the hook runs that many times on the same project.
$hook = Join-Path $PSScriptRoot 'stop-hook.ps1'
$breakVersion = { param($r) Write-File $r 'engine\VERSION' "1.3.0`n" }
$breakDemo    = { param($r) Write-File $r 'topics\demo\report.md' "Engine: v1.2.0`nFact [1] and [3].`n" }
$noStop = '{"stop_hook_active":false}'
$hookCases = @(
    @{ Name = 'no run in progress: never blocks';     Marker = $null;  Stdin = $noStop; Expect = @(0); Break = $breakVersion },
    @{ Name = 'run in progress, topic ok: stops';     Marker = 'demo'; Stdin = $noStop; Expect = @(0); Break = { param($r) } },
    @{ Name = 'run in progress, topic broken: blocks'; Marker = 'demo'; Stdin = $noStop; Expect = @(2); Break = $breakDemo },
    @{ Name = 'engine edit does not block a run';     Marker = 'demo'; Stdin = $noStop; Expect = @(0); Break = $breakVersion },
    @{ Name = 'stop_hook_active lets it through';     Marker = 'demo'; Stdin = '{"stop_hook_active":true}'; Expect = @(0); Break = $breakDemo },
    @{ Name = 'empty stdin still runs the check';     Marker = 'demo'; Stdin = '';         Expect = @(2); Break = $breakDemo },
    @{ Name = 'invalid JSON still runs the check';    Marker = 'demo'; Stdin = 'not json'; Expect = @(2); Break = $breakDemo },
    @{ Name = 'gives up after 3 blocks per run';      Marker = 'demo'; Stdin = $noStop; Expect = @(2, 2, 2, 0); Break = $breakDemo },
    @{ Name = 'missing check script blocks';          Marker = 'demo'; Stdin = $noStop; Expect = @(2); Break = { param($r) };
       HookArgs = @('-CheckScript', '"C:\no\such\check.ps1"') }
)

# Cases for edit-guard.ps1 (PreToolUse / PostToolUse hooks in .claude/settings.json).
# Rel = file the tool touches; Tool + Input = the rest of the hook JSON; Setup = files written first.
# Expect = exit code (2 = blocked / flagged).
$guard = Join-Path $PSScriptRoot 'edit-guard.ps1'
$archive = "# Archive`n`n## Old finding`nA fact [1].`n"
$writeArchive = { param($r) Write-File $r 'topics\demo\archive.md' $archive }
$guardCases = @(
    @{ Name = 'runs.csv Edit blocked';              Mode = 'pre';  Rel = 'engine\runs.csv'; Tool = 'Edit';
       Input = @{ old_string = 'a'; new_string = 'b' }; Expect = 2; Setup = { param($r) } },
    @{ Name = 'runs.csv Write blocked';             Mode = 'pre';  Rel = 'engine\runs.csv'; Tool = 'Write';
       Input = @{ content = 'x' }; Expect = 2; Setup = { param($r) } },
    @{ Name = 'other engine file allowed';          Mode = 'pre';  Rel = 'engine\ideas.md'; Tool = 'Write';
       Input = @{ content = 'x' }; Expect = 0; Setup = { param($r) } },
    @{ Name = 'archive append by Edit allowed';     Mode = 'pre';  Rel = 'topics\demo\archive.md'; Tool = 'Edit';
       Input = @{ old_string = "A fact [1].`n"; new_string = "A fact [1].`n`n## New finding`nMore [2].`n" }; Expect = 0; Setup = $writeArchive },
    @{ Name = 'archive rewrite by Edit blocked';    Mode = 'pre';  Rel = 'topics\demo\archive.md'; Tool = 'Edit';
       Input = @{ old_string = "A fact [1]."; new_string = "A changed fact [1]." }; Expect = 2; Setup = $writeArchive },
    @{ Name = 'archive MultiEdit rewrite blocked';  Mode = 'pre';  Rel = 'topics\demo\archive.md'; Tool = 'MultiEdit';
       Input = @{ edits = @(@{ old_string = "# Archive"; new_string = "# Archive`nx" }, @{ old_string = "A fact"; new_string = "No fact" }) };
       Expect = 2; Setup = $writeArchive },
    @{ Name = 'archive append by Write allowed';    Mode = 'pre';  Rel = 'topics\demo\archive.md'; Tool = 'Write';
       Input = @{ content = $archive + "`n## New finding`nMore [2].`n" }; Expect = 0; Setup = $writeArchive },
    @{ Name = 'archive rewrite by Write blocked';   Mode = 'pre';  Rel = 'topics\demo\archive.md'; Tool = 'Write';
       Input = @{ content = "# Archive`n`nOnly new text.`n" }; Expect = 2; Setup = $writeArchive },
    @{ Name = 'new archive by Write allowed';       Mode = 'pre';  Rel = 'topics\demo\archive.md'; Tool = 'Write';
       Input = @{ content = "# Archive`n" }; Expect = 0; Setup = { param($r) } },
    @{ Name = 'ASCII script passes';                Mode = 'post'; Rel = 'scripts\x.ps1'; Tool = 'Write';
       Input = @{ content = '' }; Expect = 0; Setup = { param($r) Write-File $r 'scripts\x.ps1' "Write-Output 'ok'`n" } },
    @{ Name = 'non-ASCII script flagged';           Mode = 'post'; Rel = 'scripts\x.ps1'; Tool = 'Edit';
       Input = @{ old_string = 'a'; new_string = 'b' }; Expect = 2; Setup = { param($r)
        Write-File $r 'scripts\x.ps1' "# ok`n"
        $p = Join-Path $r 'scripts\x.ps1'
        [System.IO.File]::WriteAllBytes($p, [byte[]](35, 32, 0xC3, 0xA9, 10)) } },
    @{ Name = 'script with BOM flagged';            Mode = 'post'; Rel = 'scripts\x.ps1'; Tool = 'Write';
       Input = @{ content = '' }; Expect = 2; Setup = { param($r)
        Write-File $r 'scripts\x.ps1' "# ok`n"
        [System.IO.File]::WriteAllText((Join-Path $r 'scripts\x.ps1'), "# ok`n", (New-Object System.Text.UTF8Encoding($true))) } },
    @{ Name = 'non-ASCII outside scripts ignored';  Mode = 'post'; Rel = 'topics\demo\report.md'; Tool = 'Write';
       Input = @{ content = '' }; Expect = 0; Setup = { param($r)
        Write-File $r 'topics\demo\report.md' "# x`n"
        [System.IO.File]::WriteAllBytes((Join-Path $r 'topics\demo\report.md'), [byte[]](35, 32, 0xC3, 0xA9, 10)) } },
    @{ Name = 'empty stdin never blocks';           Mode = 'pre';  Rel = $null; Tool = $null; Input = $null; Expect = 0; Setup = { param($r) } }
)

# Cases for match-sources.ps1: maps researcher URLs / arXiv ids to existing sources.md [n] (same keys as
# the duplicate check). Want = lines the output must contain; Expect = exit code.
$match = Join-Path $PSScriptRoot 'match-sources.ps1'
$matchSources = "- [1] P - https://arxiv.org/abs/2506.11763 - read`n- [2] A - https://www.a.example/page/ - read`n- [3] D - https://doi.org/10.1000/ABC.1 - read`n"
$matchInput = "Sources:`n- P pdf - https://arxiv.org/pdf/2506.11763v2 - read`n- A - http://a.example/page - read`n- D - https://dx.doi.org/10.1000/abc.1.`n- B - https://b.example/x - read`nAlso arXiv:2506.11763 and arXiv 2601.13217.`n"
$matchCases = @(
    @{ Name = 'maps arXiv/URL/DOI variants to [n]'; Expect = 0; Sources = $matchSources; Input = $matchInput;
       Want = @('[1] arXiv 2506.11763 <- https://arxiv.org/pdf/2506.11763v2', '[2] URL a.example/page <-',
                '[3] DOI 10.1000/abc.1 <-', 'new  URL b.example/x <-', 'new  arXiv 2601.13217 <-', 'matched 3 of 5 (2 new)') },
    @{ Name = 'maps .md docs and arXiv mirrors to [n]'; Expect = 0; Sources = $matchSources;
       Input = "- A md - https://a.example/page.md - read`n- P HF - https://huggingface.co/papers/2506.11763 - read`n- Q ax - https://alphaxiv.org/abs/2601.13217 - read`n";
       Want = @('[2] URL a.example/page <- https://a.example/page.md', '[1] arXiv 2506.11763 <- https://huggingface.co/papers/2506.11763',
                'new  arXiv 2601.13217 <- https://alphaxiv.org/abs/2601.13217', 'matched 2 of 3 (1 new)') },
    @{ Name = 'drops #fragment and tracking params'; Expect = 0; Sources = $matchSources;
       Input = "- A sec - https://a.example/page.md#hooks - read`n- A ad - https://a.example/page?utm_source=news&gclid=1 - read`n- B - https://b.example/x?fbclid=2 - read`n";
       Want = @('[2] URL a.example/page <- https://a.example/page.md#hooks', 'new  URL b.example/x <- https://b.example/x?fbclid=2', 'matched 1 of 2 (1 new)') },
    @{ Name = 'maps locale and GitHub raw to [n]';  Expect = 0;
       Sources = "- [1] A - https://a.example/docs/en/costs - read`n- [2] F - https://github.com/o/r/blob/main/CHANGELOG.md - read`n";
       Input = "- A it - https://a.example/docs/it/costs.md - read`n- F raw - https://raw.githubusercontent.com/o/r/main/CHANGELOG.md - read`n";
       Want = @('[1] URL a.example/docs/costs <- https://a.example/docs/it/costs.md',
                '[2] URL github.com/o/r/blob/main/changelog <- https://raw.githubusercontent.com/o/r/main/CHANGELOG.md', 'matched 2 of 2 (0 new)') },
    @{ Name = 'maps host aliases to [n]';           Expect = 0;
       Sources = "- [1] G - https://developers.google.com/search/docs/canon - read`n- [2] I - https://github.com/anthropics/claude-code/issues/67730 - read`n";
       Input = "- G cn - https://developers.google.cn/search/docs/canon - read`n- I m - https://claudeissues.com/issue/67730-subagents-return-results - read`n";
       Want = @('[1] URL developers.google.com/search/docs/canon <- https://developers.google.cn/search/docs/canon',
                '[2] URL github.com/anthropics/claude-code/issues/67730 <- https://claudeissues.com/issue/67730-subagents-return-results', 'matched 2 of 2 (0 new)') },
    @{ Name = 'maps YouTube URL forms to [n]';      Expect = 0;
       Sources = "- [1] V - https://www.youtube.com/watch?v=jNQXAC9IVRw - read`n";
       Input = "- V t - https://www.youtube.com/watch?v=jNQXAC9IVRw&t=12s - read`n- V short - https://youtu.be/jNQXAC9IVRw?si=abc - read`n- W - https://www.youtube.com/shorts/QqNXf7DfSpA - read`n- C - https://www.youtube.com/@jawed - read`n";
       Want = @('[1] YouTube jNQXAC9IVRw <-', 'new  YouTube QqNXf7DfSpA <-', 'new  URL youtube.com/@jawed <-', 'matched 1 of 3 (2 new)') },
    @{ Name = 'no sources.md: everything new';      Expect = 0; Sources = $null; Input = $matchInput;
       Want = @('new  arXiv 2506.11763 <-', 'matched 0 of 5 (5 new)') },
    @{ Name = 'missing input file fails';           Expect = 1; Sources = $matchSources; Input = $null; Want = @('ERROR') }
)

# Cases for get-subtitles.ps1, with a stand-in yt-dlp.exe on PATH (no network). Mode = what the stand-in
# answers; Want = start of an output line; File / NotFile = text the saved file must / must not contain.
$subs = Join-Path $PSScriptRoot 'get-subtitles.ps1'
$zoo = 'https://www.youtube.com/watch?v=jNQXAC9IVRw'
$subsCases = @(
    @{ Name = 'automatic subtitles, no repeats';  Mode = 'auto';   Url = $zoo; Expect = 0; Want = 'OK: automatic subtitles (en-orig)';
       File = @("Video: $zoo", 'Published: 2005-04-24', 'Length: 00:19', 'speech recognition', "[00:01] all right so here we are & the elephants`n", '[00:35] later');
       NotFile = @('<c>', '-->', 'here we are all right') },
    @{ Name = 'uploaded beat automatic';          Mode = 'both';   Url = $zoo; Expect = 0; Want = 'OK: uploaded subtitles (en)';
       File = @('Subtitles: uploaded (en)', '[00:01] yes yes'); NotFile = @('speech recognition') },
    @{ Name = 'spoken language beats translation'; Mode = 'foreign'; Url = $zoo; Expect = 0; Want = 'OK: automatic subtitles (nl-orig)'; File = @(); NotFile = @() },
    @{ Name = 'dubbed video: the original audio'; Mode = 'dubbed'; Url = $zoo; Expect = 0; Want = 'OK: automatic subtitles (en-orig)'; File = @(); NotFile = @() },
    @{ Name = 'video that does not exist';        Mode = 'gone';   Url = $zoo; Expect = 0; Want = "UNAVAILABLE: ${zoo}: [youtube] This video is unavailable" },
    @{ Name = 'rebuilds the URL from the id';     Mode = 'auto';   Url = 'https://youtu.be/jNQXAC9IVRw?t=5&list=PL1'; Expect = 0; Want = 'OK:'; File = @("Video: $zoo`n"); NotFile = @() },
    @{ Name = 'no subtitles is not an error';     Mode = 'none';   Url = $zoo; Expect = 0; Want = 'NO SUBTITLES:' },
    @{ Name = 'bot check is not "no subtitles"';  Mode = 'bot';    Url = $zoo; Expect = 3; Want = "FAILED: ${zoo}: [youtube] Sign in to confirm you're not a bot."; Not = 'cookies' },
    @{ Name = 'dropped subtitles are a failure';  Mode = 'pot';    Url = $zoo; Expect = 3; Want = "FAILED: ${zoo}: [youtube] jNQXAC9IVRw: Some web client subtitles" },
    @{ Name = 'private video is unavailable';     Mode = 'private'; Url = $zoo; Expect = 0; Want = "UNAVAILABLE: ${zoo}: [youtube] Private video"; Not = 'cookies' },
    @{ Name = 'network error fails clearly';      Mode = 'fail';   Url = $zoo; Expect = 3; Want = "FAILED: ${zoo}: [youtube] Unable to download webpage" },
    @{ Name = 'subtitle download refused';        Mode = 'sub429'; Url = $zoo; Expect = 3; Want = "FAILED: ${zoo}: automatic subtitles (en-orig) not saved: Unable to download video subtitles" },
    @{ Name = 'only another language, long video'; Mode = 'other'; Url = $zoo; Expect = 0; Want = 'OK: uploaded subtitles (fr)'; File = @('[1:02:03] oui'); NotFile = @() },
    @{ Name = 'hanging yt-dlp is stopped';        Mode = 'hang';   Url = $zoo; Expect = 3; Want = "FAILED: ${zoo}: no answer"; Args = @('-TimeoutSeconds', '3') },
    @{ Name = 'yt-dlp not installed';             Mode = 'absent'; Url = $zoo; Expect = 3; Want = 'MISSING: yt-dlp' },
    @{ Name = 'other site refused';               Mode = 'auto';   Url = 'https://evil.example/watch?v=jNQXAC9IVRw'; Expect = 1; Want = 'ERROR: -Url'; NoCall = $true },
    @{ Name = 'option as URL refused';            Mode = 'auto';   Url = 'https://youtu.be/--exec=calc'; Expect = 1; Want = 'ERROR: -Url'; NoCall = $true },
    @{ Name = 'folder in the repository refused'; Mode = 'auto';   Url = $zoo; Expect = 1; Want = 'ERROR: -OutDir'; NoCall = $true;
       OutDir = (Join-Path (Split-Path -Parent $PSScriptRoot) 'topics\subs') }
)
$ytStub = @'
using System; using System.IO;
class Stub {
    static int Main(string[] a) {
        string mode = Environment.GetEnvironmentVariable("STUB_MODE");
        File.AppendAllText(Environment.GetEnvironmentVariable("STUB_LOG"), string.Join(" ", a) + "\n");
        if (mode == "fail") { Console.Error.WriteLine("WARNING: x"); Console.Error.WriteLine("ERROR: [youtube] Unable to download webpage"); return 1; }
        if (mode == "bot" || mode == "private") {
            string why = mode == "bot" ? "Sign in to confirm you\u2019re not a bot." : "Private video. Sign in if you\u2019ve been granted access to this video.";
            Console.Error.WriteLine("WARNING: [youtube] " + why + " Use --cookies-from-browser or --cookies for the authentication.");
            Console.Error.WriteLine("WARNING: No video formats found!");
        }
        if (mode == "gone") { Console.Error.WriteLine("WARNING: [youtube] This video is unavailable"); Console.Error.WriteLine("WARNING: No video formats found!"); }
        if (mode == "pot") { Console.Error.WriteLine("[debug] [youtube] jNQXAC9IVRw: Some web client subtitles require a PO Token which was not provided."); }
        if (mode == "hang") { System.Threading.Thread.Sleep(20000); return 0; }
        if (Array.IndexOf(a, "--print") >= 0) {
            if (mode == "bot" || mode == "private" || mode == "gone" || mode == "pot" || mode == "other") {
                Console.WriteLine("META {\"id\": \"jNQXAC9IVRw\", \"title\": \"youtube video #jNQXAC9IVRw\"}");
                Console.WriteLine("MANUAL " + (mode == "other" ? "fr, de" : "NA"));
                Console.WriteLine("AUTO NA");
                return 0;
            }
            string lang = mode == "foreign" ? "nl" : "en";
            if (mode == "dubbed") {
                string first = Array.IndexOf(a, "bestaudio/best") >= 0 ? "en-US" : "ar";
                Console.WriteLine("META {\"id\": \"jNQXAC9IVRw\", \"title\": \"Dubbed\", \"language\": \"" + first + "\"}");
                Console.WriteLine("MANUAL NA");
                Console.WriteLine("AUTO ar-orig, nl-NL-orig, en-orig, ar, en");
                return 0;
            }
            Console.WriteLine("META {\"id\": \"jNQXAC9IVRw\", \"title\": \"Me \\\"at\\\" the zoo \\u00fc\", \"channel\": \"jawed\", \"upload_date\": \"20050424\", \"duration\": 19, \"language\": \"" + lang + "\"}");
            Console.WriteLine("MANUAL " + (mode == "both" ? "de, en, live_chat" : mode == "foreign" ? "en" : "NA"));
            Console.WriteLine("AUTO " + (mode == "none" ? "NA" : "ar, " + lang + "-orig, " + lang));
            return 0;
        }
        string track = a[Array.IndexOf(a, "--sub-langs") + 1];
        if (mode == "sub429") { Console.Error.WriteLine("ERROR: Unable to download video subtitles for 'en-orig': HTTP Error 429: Too Many Requests"); return 1; }
        string head = "WEBVTT\nKind: captions\n\n";
        string auto = head + "00:00:01.200 --> 00:00:03.000 align:start\n \nall<00:00:01.500><c> right</c>\n\n"
            + "00:00:03.000 --> 00:00:03.010\nall right\n \n\n"
            + "00:00:03.010 --> 00:00:05.000\nall right\nso here we are &amp; the elephants\n\n"
            + "00:00:35.000 --> 00:00:36.000\nso here we are &amp; the elephants\nlater\n\n";
        string uploaded = head + "1\n00:01.000 --> 00:02.000\nyes\n\n2\n00:02.000 --> 00:03.000\nyes\n";
        if (mode == "other") { uploaded = head + "01:02:03.000 --> 01:02:04.000\noui\n"; }
        File.WriteAllText("sub." + track + ".vtt", Array.IndexOf(a, "--write-auto-subs") >= 0 ? auto : uploaded);
        return 0;
    }
}
'@

$failed = 0
$i = 0
try {
    foreach ($c in $cases) {
        $i++
        $root = Join-Path $base "case$i"
        New-GoodProject $root
        & $c.Break $root
        $extra = @()
        if ($c.Args) { $extra = $c.Args }
        $out = & powershell -NoProfile -ExecutionPolicy Bypass -File $check -Root $root @extra
        $code = $LASTEXITCODE
        if ($code -eq $c.Expect) {
            Write-Output "PASS  $($c.Name) (exit $code)"
        } else {
            $failed++
            Write-Output "FAIL  $($c.Name): expected exit $($c.Expect), got $code"
            $out | ForEach-Object { Write-Output "        $_" }
        }
    }

    foreach ($m in $matchCases) {
        $i++
        $root = Join-Path $base "case$i"
        Write-File $root 'topics\demo\brief.md' "# Brief`n"
        if ($m.Sources) { Write-File $root 'topics\demo\sources.md' $m.Sources }
        $inFile = Join-Path $root 'researchers.txt'
        if ($m.Input) { Write-File $root 'researchers.txt' $m.Input }
        $out = & powershell -NoProfile -ExecutionPolicy Bypass -File $match -Root $root -Topic demo -InputFile $inFile
        $code = $LASTEXITCODE
        $missing = @($m.Want | Where-Object { $w = $_; -not ($out | Where-Object { $_.StartsWith($w) }) })
        if (($code -eq $m.Expect) -and ($missing.Count -eq 0)) {
            Write-Output "PASS  match: $($m.Name) (exit $code)"
        } else {
            $failed++
            Write-Output "FAIL  match: $($m.Name): expected exit $($m.Expect), got $code; missing: $($missing -join ' | ')"
            $out | ForEach-Object { Write-Output "        $_" }
        }
    }

    $stubDir = Join-Path $base 'ytstub'
    New-Item -ItemType Directory -Force $stubDir | Out-Null
    Add-Type -TypeDefinition $ytStub -OutputAssembly (Join-Path $stubDir 'yt-dlp.exe') -OutputType ConsoleApplication
    $oldPath = $env:PATH
    foreach ($y in $subsCases) {
        $i++
        $outDir = Join-Path $base "case$i"
        if ($y.OutDir) { $outDir = $y.OutDir }
        $env:STUB_MODE = $y.Mode
        $env:STUB_LOG = Join-Path $base "case$i.log"
        $extra = @()
        if ($y.Args) { $extra = $y.Args }
        # Only Windows itself and the stand-in on PATH, so an installed yt-dlp is never used.
        $env:PATH = "$env:SystemRoot\System32;$env:SystemRoot\System32\WindowsPowerShell\v1.0"
        if ($y.Mode -ne 'absent') { $env:PATH += ";$stubDir" }
        $out = @(& powershell -NoProfile -ExecutionPolicy Bypass -File $subs -Url $y.Url -OutDir $outDir @extra)
        $code = $LASTEXITCODE
        $env:PATH = $oldPath
        $why = @()
        if ($code -ne $y.Expect) { $why += "expected exit $($y.Expect), got $code" }
        if (-not ($out | Where-Object { "$_".StartsWith($y.Want) })) { $why += "no line starting with '$($y.Want)'" }
        if ($y.Not -and "$out" -match $y.Not) { $why += "output mentions '$($y.Not)'" }
        $log = ''
        if (Test-Path $env:STUB_LOG) { $log = [System.IO.File]::ReadAllText($env:STUB_LOG) }
        if ($y.NoCall -and $log) { $why += 'yt-dlp was called' }
        foreach ($call in ($log -split "`n" | Where-Object { $_ })) {
            if ($call -notmatch '--skip-download' -or $call -notmatch '--ignore-config') { $why += 'a call without --skip-download or --ignore-config' }
            if ($call -match '(^|\s)--cookies') { $why += 'a call with cookies' }
            if (-not $call.EndsWith("-- $zoo")) { $why += "a call for another URL: $call" }
        }
        $saved = Join-Path $outDir 'jNQXAC9IVRw.txt'
        if ($y.ContainsKey('File')) {
            $content = ''
            if (Test-Path $saved) { $content = [System.IO.File]::ReadAllText($saved, [System.Text.Encoding]::UTF8) } else { $why += 'no file saved' }
            foreach ($t in $y.File) { if (-not $content.Contains($t)) { $why += "file misses '$t'" } }
            foreach ($t in $y.NotFile) { if ($content.Contains($t)) { $why += "file contains '$t'" } }
        } elseif (Test-Path $saved) { $why += 'a file was saved' }
        if ($why.Count -eq 0) {
            Write-Output "PASS  subtitles: $($y.Name) (exit $code)"
        } else {
            $failed++
            Write-Output "FAIL  subtitles: $($y.Name): $($why -join '; ')"
            $out | ForEach-Object { Write-Output "        $_" }
        }
    }
    Remove-Item Env:\STUB_MODE, Env:\STUB_LOG -ErrorAction SilentlyContinue

    # stop-hook.ps1: gets the Stop hook JSON on stdin, exits 2 (block the stop) when check.ps1 fails.
    # Start-Process with file redirects, because 2>&1 on a native command throws under 'Stop' in PS 5.1.
    foreach ($h in $hookCases) {
        $i++
        $root = Join-Path $base "case$i"
        New-GoodProject $root
        & $h.Break $root
        if ($h.Marker) { Write-File $root '.research-running' "$($h.Marker)`n" }
        $inFile  = Join-Path $base "case$i.stdin"
        $outFile = Join-Path $base "case$i.stdout"
        $errFile = Join-Path $base "case$i.stderr"
        [System.IO.File]::WriteAllText($inFile, $h.Stdin, (New-Object System.Text.UTF8Encoding($false)))
        $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$hook`"", '-Root', "`"$root`"")
        if ($h.HookArgs) { $argList += $h.HookArgs }
        $codes = @()
        $ok = $true
        $err = ''
        foreach ($want in $h.Expect) {
            $p = Start-Process -FilePath 'powershell' -Wait -PassThru -NoNewWindow -ArgumentList $argList `
                -RedirectStandardInput $inFile -RedirectStandardOutput $outFile -RedirectStandardError $errFile
            $codes += $p.ExitCode
            $err = [System.IO.File]::ReadAllText($errFile)
            if ($p.ExitCode -ne $want) { $ok = $false }
            if (($want -eq 2) -and ($err -notmatch 'Done-check failed')) { $ok = $false }
        }
        if ($ok) {
            Write-Output "PASS  hook: $($h.Name) (exit $($codes -join ','))"
        } else {
            $failed++
            Write-Output "FAIL  hook: $($h.Name): expected exit $($h.Expect -join ','), got $($codes -join ',')"
            ($err + [System.IO.File]::ReadAllText($outFile)) -split "`n" | ForEach-Object { Write-Output "        $_" }
        }
    }

    # edit-guard.ps1: hook JSON on stdin, exit 2 = blocked (pre) or flagged (post), reason on stderr.
    foreach ($g in $guardCases) {
        $i++
        $root = Join-Path $base "case$i"
        New-Item -ItemType Directory -Force $root | Out-Null
        & $g.Setup $root
        $stdin = ''
        if ($g.Rel) {
            $ti = @{ file_path = (Join-Path $root $g.Rel) }
            foreach ($k in $g.Input.Keys) { $ti[$k] = $g.Input[$k] }
            $stdin = (@{ tool_name = $g.Tool; tool_input = $ti } | ConvertTo-Json -Depth 6 -Compress)
        }
        $inFile  = Join-Path $base "case$i.stdin"
        $outFile = Join-Path $base "case$i.stdout"
        $errFile = Join-Path $base "case$i.stderr"
        [System.IO.File]::WriteAllText($inFile, $stdin, (New-Object System.Text.UTF8Encoding($false)))
        $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$guard`"", '-Mode', $g.Mode, '-Root', "`"$root`"")
        $p = Start-Process -FilePath 'powershell' -Wait -PassThru -NoNewWindow -ArgumentList $argList `
            -RedirectStandardInput $inFile -RedirectStandardOutput $outFile -RedirectStandardError $errFile
        $err = [System.IO.File]::ReadAllText($errFile)
        $ok = ($p.ExitCode -eq $g.Expect)
        if (($g.Expect -eq 2) -and -not $err.Trim()) { $ok = $false }
        if ($ok) {
            Write-Output "PASS  guard: $($g.Name) (exit $($p.ExitCode))"
        } else {
            $failed++
            Write-Output "FAIL  guard: $($g.Name): expected exit $($g.Expect), got $($p.ExitCode)"
            ($err + [System.IO.File]::ReadAllText($outFile)) -split "`n" | ForEach-Object { Write-Output "        $_" }
        }
    }
} finally {
    Remove-Item -Recurse -Force $base -ErrorAction SilentlyContinue
}

$total = $cases.Count + $hookCases.Count + $matchCases.Count + $guardCases.Count + $subsCases.Count
Write-Output ""
Write-Output "$($total - $failed)/$total cases passed"
if ($failed) { exit 1 } else { exit 0 }
