<#
.SYNOPSIS
  Shared "same document" keys for sources. Dot-sourced by check.ps1 (duplicate check) and
  match-sources.ps1 (map researcher URLs to existing sources.md entries), so both agree.
.DESCRIPTION
  Get-SourceKey <url>: 'arXiv <id>' for any arXiv abs/html/pdf URL (any version) and for the
  arXiv mirrors huggingface.co/papers/<id> and alphaxiv.org/abs|overview/<id>,
  'DOI <doi, lowercase>' for doi.org links, otherwise 'URL <host/path, lowercase>' without
  scheme, 'www.', trailing '/' and a trailing '.md' (docs sites serve page.md = page).
  A YouTube video is 'YouTube <id>' for every URL form (watch, youtu.be, shorts, live, embed, with or without &t=).
  Before keying, a '#fragment' and tracking parameters (utm_*, gclid, fbclid) are dropped:
  they never name a different document. Other query parameters are kept.
  A URL key also drops one language segment among the first two path segments (/it/post = /post,
  /docs/en-US/costs = /docs/costs; not on github.com) and keys raw.githubusercontent.com/<o>/<r>/<ref>/<file>
  and github.com/<o>/<r>/raw/<ref>/<file> as the blob page github.com/<o>/<r>/blob/<ref>/<file>.
  Host aliases ($HostAliases) map another host serving the same document to one key:
  developers.google.cn = developers.google.com, claudeissues.com/issue/<n>-... = the GitHub issue.
#>

$SourceUrlPattern = 'https?://[^\s)>\]]+'
# Common web language codes, optionally with a region (en, it, en-US, zh-cn, pt_BR). id/no/hi only with a
# region, since /id/, /no/ and /hi/ are often ordinary path words.
# Host aliases (regex on host/path -> replacement), applied before the language step. Each pair was
# merged by hand in a benchmark run; add a line when a run finds a new one.
$HostAliases = [ordered]@{
    # Country-code copy of Google's developer docs.
    '(?i)^developers\.google\.cn/' = 'developers.google.com/'
    # Mirror of anthropics/claude-code issues: claudeissues.com/issue/<n>-<title slug>.
    '(?i)^claudeissues\.com/issue/(\d+)(-[^/]*)?$' = 'github.com/anthropics/claude-code/issues/$1'
}
$LocaleSegmentPattern ='(?i)^((en|de|fr|es|it|pt|nl|ja|ko|zh|ru|pl|sv|da|fi|nb|tr|cs|uk|ar|he|vi|th)([-_][a-z]{2,4})?|(id|no|hi)[-_][a-z]{2,4})$'

# The 11-character video id in a YouTube URL (or a bare id), else ''. Also used by get-subtitles.ps1.
function Get-YouTubeId([string]$url) {
    $m = [regex]::Match($url, '(?i)^(?:https?://)?(?:(?:www|m|music)\.)?(?:youtube\.com/(?:watch/?\?(?:[^#\s]*&)?v=|shorts/|live/|embed/)|youtu\.be/)([a-z0-9_-]{11})(?:[?&#/]\S*)?$')
    if (-not $m.Success) { $m = [regex]::Match($url, '^([A-Za-z0-9_][A-Za-z0-9_-]{10})$') }
    if ($m.Success) { return $m.Groups[1].Value }
    return ''
}

function Get-SourceKey([string]$url) {
    $url = $url.TrimEnd('.', ',', ';', '/', '`', '"', "'")
    $url = $url -replace '#.*$', ''
    if ($url -match '(?i)^https?://') {
        $video = Get-YouTubeId $url
        if ($video) { return 'YouTube ' + $video }
    }
    $q = $url.IndexOf('?')
    if ($q -ge 0) {
        $kept = @($url.Substring($q + 1) -split '&' | Where-Object { $_ -and ($_ -notmatch '(?i)^(utm_[^=]*|gclid|fbclid)(=|$)') })
        $url = $url.Substring(0, $q).TrimEnd('/')
        if ($kept.Count -gt 0) { $url += '?' + ($kept -join '&') }
    }
    $url = $url.TrimEnd('/')
    $arxiv = [regex]::Match($url, '(?i)(?:arxiv\.org/(?:abs|html|pdf)|huggingface\.co/papers|alphaxiv\.org/(?:abs|overview))/(\d{4}\.\d{4,5})')
    $doi   = [regex]::Match($url, '(?i)doi\.org/(10\.\S+)')
    if ($arxiv.Success)  { return 'arXiv ' + $arxiv.Groups[1].Value }
    if ($doi.Success)    { return 'DOI ' + $doi.Groups[1].Value.ToLower() }
    $path = ($url -replace '(?i)^https?://(www\.)?', '').TrimEnd('/') -replace '(?i)\.md$', ''
    # GitHub raw file = the blob page of the same file.
    $path = $path -replace '(?i)^raw\.githubusercontent\.com/([^/]+)/([^/]+)/', 'github.com/$1/$2/blob/'
    $path = $path -replace '(?i)^github\.com/([^/]+)/([^/]+)/raw/', 'github.com/$1/$2/blob/'
    # Host aliases: another host serving the same document (see $HostAliases).
    foreach ($alias in $HostAliases.GetEnumerator()) { $path = $path -replace $alias.Key, $alias.Value }
    # Drop one language segment among the first two path segments (/it/post, /docs/en-US/costs).
    # Not on github.com, where those segments are owner and repo.
    if ($path -notmatch '(?i)^github\.com/') {
        $parts = [System.Collections.ArrayList]@($path -split '/')
        foreach ($n in 1, 2) {
            if ($parts.Count -gt $n + 1 -and $parts[$n] -match $LocaleSegmentPattern) { $parts.RemoveAt($n); break }
        }
        $path = $parts -join '/'
    }
    return 'URL ' + $path.ToLower()
}
