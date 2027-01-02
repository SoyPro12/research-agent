<#
.SYNOPSIS
  Saves the subtitles of one YouTube video as a text file with timestamps, for a researcher to read.
.DESCRIPTION
  Uses yt-dlp for the subtitles only: never video or audio, never cookies or a login, no yt-dlp config or plugins.
  Only a YouTube video URL (or its 11-character id) is accepted, and yt-dlp gets a URL rebuilt from the id.
  Track choice: uploaded subtitles in the spoken language, then automatic ones in that language, then any
  other uploaded track (English first), then any other automatic track.
  The file goes to -OutDir, by default 'research-subtitles' in the system temp folder. A folder inside this
  repository is refused: subtitles are other people's text and the repository is public.
  The first word of the output says what happened:
    OK            exit 0  file written; the line gives the track, the size and the path
    NO SUBTITLES  exit 0  the video has none (a transcript service will not have them either)
    UNAVAILABLE   exit 0  private, removed, members-only or age-restricted: nobody can read it without a login
    MISSING       exit 3  yt-dlp is not installed
    FAILED        exit 3  yt-dlp could not read the video (blocked, network); the line gives its error
    ERROR         exit 1  bad arguments
  Install yt-dlp from its official package: uv tool install "yt-dlp[default]"
  Keep this file pure ASCII (Windows PowerShell 5.1).
.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File scripts/get-subtitles.ps1 -Url "https://www.youtube.com/watch?v=jNQXAC9IVRw"
#>
param(
    [string]$Url = '',
    [string]$OutDir = (Join-Path ([System.IO.Path]::GetTempPath()) 'research-subtitles'),
    [int]$TimeoutSeconds = 55
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'source-keys.ps1')

$id = Get-YouTubeId $Url
if (-not $id) { Write-Output "ERROR: -Url '$Url' is not a YouTube video URL"; exit 1 }
$videoUrl = "https://www.youtube.com/watch?v=$id"

$sep = [string][System.IO.Path]::DirectorySeparatorChar
$repo = [System.IO.Path]::GetFullPath((Split-Path -Parent $PSScriptRoot)).TrimEnd($sep) + $sep
$OutDir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutDir)
$OutDir = [System.IO.Path]::GetFullPath($OutDir)
if (($OutDir.TrimEnd($sep) + $sep).StartsWith($repo, [System.StringComparison]::OrdinalIgnoreCase)) {
    Write-Output "ERROR: -OutDir '$OutDir' is inside the repository; subtitles must not be committed"
    exit 1
}

$tool = Get-Command 'yt-dlp.exe' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $tool) {
    Write-Output 'MISSING: yt-dlp is not installed (or not on PATH). Install: uv tool install "yt-dlp[default]"'
    exit 3
}

# Every call gets these. None of them downloads media, and no option here reads a login.
$SafeArgs = @(
    '--ignore-config', '--no-plugin-dirs', '--no-cookies', '--no-cookies-from-browser', '--no-exec', '--no-update',
    '--no-playlist', '--skip-download', '--ignore-no-formats-error', '--no-progress', '--socket-timeout', '20',
    '--extractor-args', 'youtube:skip=translated_subs'
)

# Runs yt-dlp in $WorkDir. A Process object, because 2>&1 on a native command throws under 'Stop' in PS 5.1.
function Invoke-YtDlp([string[]]$MoreArgs, [string]$WorkDir) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $tool.Source
    $psi.Arguments = (@($SafeArgs) + @($MoreArgs) + @('--', $videoUrl) | ForEach-Object { '"' + $_ + '"' }) -join ' '
    $psi.WorkingDirectory = $WorkDir
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $p = [System.Diagnostics.Process]::Start($psi)
    $out = $p.StandardOutput.ReadToEndAsync()
    $err = $p.StandardError.ReadToEndAsync()
    if (-not $p.WaitForExit($TimeoutSeconds * 1000)) {
        try { $p.Kill(); $null = $p.WaitForExit(5000) } catch { }
        return @{ Code = -1; Out = ''; Err = "ERROR: no answer within $TimeoutSeconds seconds" }
    }
    return @{ Code = $p.ExitCode; Out = $out.Result; Err = $err.Result }
}

# yt-dlp's own reason, on one ASCII line. Its advice to use --cookies is cut off: this project never does.
function Get-Reason($run) {
    $all = @($run.Err -split "\r?\n")
    $line = @($all | Where-Object { $_ -match '^ERROR' }) | Select-Object -First 1
    if (-not $line) { $line = @($all | Where-Object { $_ -match '^WARNING: \[youtube\]' }) | Select-Object -First 1 }
    if (-not $line) { $line = @($all | Where-Object { $_ -match 'PO Token' }) | Select-Object -First 1 }
    if (-not $line) { $line = "yt-dlp stopped with exit code $($run.Code)" }
    $line = $line -replace '^(ERROR|WARNING):\s*', '' -replace '^\[debug\]\s*', '' -replace '\s*Use --cookies.*$', ''
    return ($line -replace '[^\x20-\x7E]+', "'")
}

# Reports a video yt-dlp could not open and ends the script. 'try again later' is YouTube's rate limit, not a dead video.
function Exit-Unreadable($run) {
    $reason = Get-Reason $run
    $gone = 'private video|video (is )?unavailable|has been removed|no longer available|been terminated|members-only|members on level|confirm your age|live event will begin|premieres in'
    if ($reason -match $gone -and $reason -notmatch 'try again later') { Write-Output "UNAVAILABLE: ${videoUrl}: $reason"; exit 0 }
    Write-Output "FAILED: ${videoUrl}: $reason"
    exit 3
}

# 'en-orig, en' -> @('en-orig', 'en'). Only plain language codes: they go back to yt-dlp as an argument.
function Get-Tracks([string]$text, [string]$label) {
    $m = [regex]::Match($text, "(?m)^$label (.*?)\r?$")
    if (-not $m.Success -or $m.Groups[1].Value -eq 'NA') { return @() }
    return @($m.Groups[1].Value -split ',\s*' | Where-Object { $_ -match '^[A-Za-z0-9][A-Za-z0-9_-]*$' -and $_ -ne 'live_chat' })
}

# First track that is $lang itself, else a variant of it (en -> en-US).
function Find-Track([string[]]$tracks, [string]$lang) {
    if (-not $lang) { return $null }
    $base = ($lang -split '-')[0]
    foreach ($wanted in "^$lang$", "^$base$", "^$base-") {
        $hit = @($tracks | Where-Object { $_ -match $wanted }) | Select-Object -First 1
        if ($hit) { return $hit }
    }
    return $null
}

function Format-Time([int]$s) {
    if ($s -ge 3600) { return '{0}:{1:00}:{2:00}' -f [math]::Floor($s / 3600), [math]::Floor(($s % 3600) / 60), ($s % 60) }
    return '{0:00}:{1:00}' -f [math]::Floor($s / 60), ($s % 60)
}

# WebVTT -> lines '[mm:ss] text', one per ~30 seconds. Automatic subtitles scroll: each cue repeats the
# previous line, so for those a line equal to the one before it is dropped.
function Convert-Vtt([string]$vtt, [bool]$auto) {
    $lines = New-Object System.Collections.Generic.List[string]
    $words = New-Object System.Collections.Generic.List[string]
    $blockStart = -1; $inCue = $false; $last = ''; $time = 0
    foreach ($raw in ($vtt -split "\r?\n")) {
        $cue = [regex]::Match($raw, '^(?:(\d+):)?(\d{2}):(\d{2})[.,]\d{3}\s+-->')
        if ($cue.Success) {
            $hours = 0
            if ($cue.Groups[1].Success) { $hours = [int]$cue.Groups[1].Value }
            $time = $hours * 3600 + [int]$cue.Groups[2].Value * 60 + [int]$cue.Groups[3].Value
            $inCue = $true
            continue
        }
        if ($raw -eq '') { $inCue = $false; continue }
        if (-not $inCue) { continue }
        $text = [System.Net.WebUtility]::HtmlDecode(($raw -replace '<[^>]*>', ''))
        $text = ($text -replace '\s+', ' ').Trim()
        if (-not $text) { continue }
        if ($auto -and $text -ceq $last) { continue }
        $last = $text
        if ($blockStart -lt 0 -or $time -ge $blockStart + 30) {
            if ($words.Count) { $lines.Add("[$(Format-Time $blockStart)] " + ($words -join ' ')) }
            $words.Clear()
            $blockStart = $time
        }
        $words.Add($text)
    }
    if ($words.Count) { $lines.Add("[$(Format-Time $blockStart)] " + ($words -join ' ')) }
    return ,$lines
}

$work = Join-Path ([System.IO.Path]::GetTempPath()) ('ra-subs-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $work | Out-Null
try {
    # 1. What is there? The JSON is ASCII (yt-dlp escapes the rest), so the console code page does not matter.
    # -v, because yt-dlp mentions subtitles it drops for want of a PO token only there. -f and -S make 'language'
    # that of the original audio: a dubbed video has one audio track, and one '-orig' caption track, per language.
    $list = Invoke-YtDlp @('-v', '-f', 'bestaudio/best', '-S', 'lang', '--print', 'META %(.{id,title,channel,upload_date,duration,language})j',
        '--print', 'MANUAL %(subtitles)l', '--print', 'AUTO %(automatic_captions)l') $work
    $metaLine = [regex]::Match($list.Out, '(?m)^META (\{.*\})\r?$')
    if ($list.Code -ne 0 -or -not $metaLine.Success) { Exit-Unreadable $list }
    $meta = $metaLine.Groups[1].Value | ConvertFrom-Json
    $manual = @(Get-Tracks $list.Out 'MANUAL')
    $autoTracks = @(Get-Tracks $list.Out 'AUTO')
    if ($manual.Count -eq 0 -and $autoTracks.Count -eq 0) {
        # --ignore-no-formats-error turns 'not a bot' and 'private video' into warnings with exit code 0.
        if ($list.Err -match 'No video formats found|subtitles require a PO Token|missing subtitles languages') { Exit-Unreadable $list }
        Write-Output "NO SUBTITLES: $videoUrl has no uploaded or automatic subtitles"
        exit 0
    }

    # 2. Pick one track. '<lang>-orig' is speech recognition of an audio track, not a translation of its text.
    $origs = @($autoTracks | Where-Object { $_ -match '-orig$' } | ForEach-Object { $_ -replace '-orig$', '' })
    $spoken = "$($meta.language)"
    if (-not $spoken -and $origs.Count -eq 1) { $spoken = $origs[0] }
    $isAuto = $false
    $track = Find-Track $manual $spoken
    if (-not $track) {
        $track = Find-Track $origs $spoken
        if ($track) { $track = "$track-orig" } else { $track = Find-Track $autoTracks $spoken }
        $isAuto = [bool]$track
    }
    if (-not $track -and $manual.Count) {
        $track = Find-Track $manual 'en'
        if (-not $track) { $track = $manual[0] }
    }
    if (-not $track) {
        $track = Find-Track $autoTracks 'en'
        if (-not $track) { $track = $autoTracks[0] }
        $isAuto = $true
    }

    # 3. Fetch that track.
    $kindArg = '--write-subs'; $kind = 'uploaded'
    if ($isAuto) { $kindArg = '--write-auto-subs'; $kind = 'automatic' }
    $get = Invoke-YtDlp @($kindArg, '--sub-langs', $track, '--sub-format', 'vtt', '-o', 'sub.%(ext)s') $work
    $file = Get-ChildItem $work -Filter 'sub*.vtt' -File | Select-Object -First 1
    if (-not $file) { Write-Output "FAILED: ${videoUrl}: $kind subtitles ($track) not saved: $(Get-Reason $get)"; exit 3 }
    $text = Convert-Vtt ([System.IO.File]::ReadAllText($file.FullName, [System.Text.Encoding]::UTF8)) $isAuto
    if ($text.Count -eq 0) { Write-Output "NO SUBTITLES: $videoUrl has a $kind track ($track) without text"; exit 0 }

    # 4. Write the text file.
    $published = 'undated'
    if ("$($meta.upload_date)" -match '^(\d{4})(\d{2})(\d{2})$') { $published = "$($Matches[1])-$($Matches[2])-$($Matches[3])" }
    $length = 'unknown'
    if ($meta.duration) { $length = Format-Time ([int]$meta.duration) }
    $note = "$kind ($track)"
    if ($isAuto) { $note += ', made by speech recognition: names and numbers are often wrong' }
    $head = @("Video: $videoUrl", "Title: $("$($meta.title)" -replace '\s+', ' ')", "Channel: $("$($meta.channel)" -replace '\s+', ' ')",
        "Published: $published", "Length: $length", "Subtitles: $note", '')
    New-Item -ItemType Directory -Force $OutDir | Out-Null
    $target = Join-Path $OutDir "$id.txt"
    $body = ((@($head) + @($text)) -join "`n") + "`n"
    [System.IO.File]::WriteAllText($target, $body, (New-Object System.Text.UTF8Encoding($false)))
    Write-Output "OK: $kind subtitles ($track), length $length, $([math]::Ceiling([System.Text.Encoding]::UTF8.GetByteCount($body) / 1024)) KB -> $target"
    exit 0
} finally {
    Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
}
