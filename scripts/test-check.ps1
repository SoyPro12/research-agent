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
        Write-File $r 'topics\demo\sources.md' "- [1] A - https://a.example/page - read`n- [2] A again - https://www.a.example/page/ - read`n" } }
)

$failed = 0
$i = 0
try {
    foreach ($c in $cases) {
        $i++
        $root = Join-Path $base "case$i"
        New-GoodProject $root
        & $c.Break $root
        $out = & powershell -NoProfile -ExecutionPolicy Bypass -File $check -Root $root
        $code = $LASTEXITCODE
        if ($code -eq $c.Expect) {
            Write-Output "PASS  $($c.Name) (exit $code)"
        } else {
            $failed++
            Write-Output "FAIL  $($c.Name): expected exit $($c.Expect), got $code"
            $out | ForEach-Object { Write-Output "        $_" }
        }
    }
} finally {
    Remove-Item -Recurse -Force $base -ErrorAction SilentlyContinue
}

Write-Output ""
Write-Output "$($cases.Count - $failed)/$($cases.Count) cases passed"
if ($failed) { exit 1 } else { exit 0 }
