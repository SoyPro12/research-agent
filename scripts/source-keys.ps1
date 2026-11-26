<#
.SYNOPSIS
  Shared "same document" keys for sources. Dot-sourced by check.ps1 (duplicate check) and
  match-sources.ps1 (map researcher URLs to existing sources.md entries), so both agree.
.DESCRIPTION
  Get-SourceKey <url>: 'arXiv <id>' for any arXiv abs/html/pdf URL (any version) and for the
  arXiv mirrors huggingface.co/papers/<id> and alphaxiv.org/abs|overview/<id>,
  'DOI <doi, lowercase>' for doi.org links, otherwise 'URL <host/path, lowercase>' without
  scheme, 'www.', trailing '/' and a trailing '.md' (docs sites serve page.md = page).
  Before keying, a '#fragment' and tracking parameters (utm_*, gclid, fbclid) are dropped:
  they never name a different document. Other query parameters are kept.
#>

$SourceUrlPattern = 'https?://[^\s)>\]]+'

function Get-SourceKey([string]$url) {
    $url = $url.TrimEnd('.', ',', ';', '/', '`', '"', "'")
    $url = $url -replace '#.*$', ''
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
    return 'URL ' + $path.ToLower()
}
