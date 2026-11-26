<#
.SYNOPSIS
  Shared "same document" keys for sources. Dot-sourced by check.ps1 (duplicate check) and
  match-sources.ps1 (map researcher URLs to existing sources.md entries), so both agree.
.DESCRIPTION
  Get-SourceKey <url>: 'arXiv <id>' for any arXiv abs/html/pdf URL (any version),
  'DOI <doi, lowercase>' for doi.org links, otherwise 'URL <host/path, lowercase>' without
  scheme, 'www.' and trailing '/'.
#>

$SourceUrlPattern = 'https?://[^\s)>\]]+'

function Get-SourceKey([string]$url) {
    $url = $url.TrimEnd('.', ',', ';', '/', '`', '"', "'")
    $arxiv = [regex]::Match($url, '(?i)arxiv\.org/(?:abs|html|pdf)/(\d{4}\.\d{4,5})')
    $doi   = [regex]::Match($url, '(?i)doi\.org/(10\.\S+)')
    if ($arxiv.Success)  { return 'arXiv ' + $arxiv.Groups[1].Value }
    if ($doi.Success)    { return 'DOI ' + $doi.Groups[1].Value.ToLower() }
    return 'URL ' + ($url -replace '(?i)^https?://(www\.)?', '').TrimEnd('/').ToLower()
}
