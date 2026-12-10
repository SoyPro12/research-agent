# Report quality checklist

Every report is scored pass/fail on each item. Score = passed / total, logged in `runs.md`.
`scripts\check.ps1` checks the mechanical parts; the rest is judged by Claude during the self-check.
When you add or change an item, bump the engine MINOR version (scores across versions are then not fully comparable; note it in the changelog).

1. **Answers the brief.** The Summary directly answers the question in `brief.md`.
2. **Every claim cited.** Each factual sentence in Summary and Findings ends with [n].
3. **Citations resolve.** Every [n] is listed in `sources.md` (checked by check.ps1).
4. **Source spread.** At least 6 distinct sources, from at least 4 different publishers/sites.
5. **Primary sources.** At least half of the key claims are backed by a primary source.
6. **Dated.** Every source has a date or is marked "undated"; time-sensitive claims say "as of <date>".
7. **Counter-evidence.** "Where sources disagree" is filled in, or says explicitly that none was found after looking.
8. **Honest gaps.** "Open questions" lists what could not be confirmed.
9. **Readable.** Summary is 3-6 bullets; a reader gets the answer in under a minute; `report.md` is under 30 KB
   (checked by check.ps1), with older or superseded detail in `archive.md`.
10. **Update runs only:** "What changed since last run" is present and specific.
11. **Access honesty.** Every source in `sources.md` is tagged `read` or `snippet-only`, with an `Access:` count line;
    no Summary bullet rests only on snippet-only sources; snippet-only claims in Findings are marked as unverified.
