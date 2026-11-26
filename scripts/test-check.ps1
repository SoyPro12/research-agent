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

# Cases for stop-hook.ps1: stdin JSON, expected exit code, change to a fresh good project.
$hook = Join-Path $PSScriptRoot 'stop-hook.ps1'
$breakVersion = { param($r) Write-File $r 'engine\VERSION' "1.3.0`n" }
$hookCases = @(
    @{ Name = 'good project lets Claude stop';      Expect = 0; Stdin = '{"stop_hook_active":false}'; Break = { param($r) } },
    @{ Name = 'failing check blocks the stop';      Expect = 2; Stdin = '{"stop_hook_active":false}'; Break = $breakVersion },
    @{ Name = 'second stop is let through (guard)'; Expect = 0; Stdin = '{"stop_hook_active":true}';  Break = $breakVersion },
    @{ Name = 'empty stdin still runs the check';   Expect = 2; Stdin = '';                           Break = $breakVersion },
    @{ Name = 'invalid JSON still runs the check';  Expect = 2; Stdin = 'not json';                   Break = $breakVersion }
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

    # stop-hook.ps1: gets the Stop hook JSON on stdin, exits 2 (block the stop) when check.ps1 fails.
    # Start-Process with file redirects, because 2>&1 on a native command throws under 'Stop' in PS 5.1.
    foreach ($h in $hookCases) {
        $i++
        $root = Join-Path $base "case$i"
        New-GoodProject $root
        & $h.Break $root
        $inFile  = Join-Path $base "case$i.stdin"
        $outFile = Join-Path $base "case$i.stdout"
        $errFile = Join-Path $base "case$i.stderr"
        [System.IO.File]::WriteAllText($inFile, $h.Stdin, (New-Object System.Text.UTF8Encoding($false)))
        $p = Start-Process -FilePath 'powershell' -Wait -PassThru -NoNewWindow `
            -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$hook`"", '-Root', "`"$root`"") `
            -RedirectStandardInput $inFile -RedirectStandardOutput $outFile -RedirectStandardError $errFile
        $code = $p.ExitCode
        $err = [System.IO.File]::ReadAllText($errFile)
        $ok = ($code -eq $h.Expect) -and (($h.Expect -ne 2) -or ($err -match 'Done-check failed'))
        if ($ok) {
            Write-Output "PASS  hook: $($h.Name) (exit $code)"
        } else {
            $failed++
            Write-Output "FAIL  hook: $($h.Name): expected exit $($h.Expect), got $code"
            ($err + [System.IO.File]::ReadAllText($outFile)) -split "`n" | ForEach-Object { Write-Output "        $_" }
        }
    }
} finally {
    Remove-Item -Recurse -Force $base -ErrorAction SilentlyContinue
}

$total = $cases.Count + $hookCases.Count
Write-Output ""
Write-Output "$($total - $failed)/$total cases passed"
if ($failed) { exit 1 } else { exit 0 }
