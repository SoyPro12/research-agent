---
name: research
description: Research a topic from the web and write a cited report into topics/<slug>/. Use when the user runs /research, asks to research or investigate a topic, or asks to update an existing topic's report.
argument-hint: <topic or existing topic slug>
hooks:
  Stop:
    - hooks:
        - type: command
          command: powershell -NoProfile -ExecutionPolicy Bypass -File "$CLAUDE_PROJECT_DIR/scripts/stop-hook.ps1"
---

# Research engine

Engine version: read `engine/VERSION`. Quality bar: `engine/evals.md`. Follow these steps in order.

## 1. Brief
- Turn the topic into a short kebab-case slug (e.g. `home-battery-storage`).
- Write the run marker: `.research-running` in the project root, containing just the slug (Write tool).
  While it exists, the Stop hook checks this topic each time you try to finish (see step 6).
- **New topic** (no `topics/<slug>/`): ask the user 2-4 scoping questions in one AskUserQuestion call
  (goal / decision it supports, audience, time window, region, what's out of scope).
  Write `topics/<slug>/brief.md` from the answers: Question, Why, Scope, Out of scope, Audience.
- **Existing topic**: read `brief.md`, `report.md` and the last line of `runs.md` (not `archive.md`; open it only
  to check one specific older finding). This is an **update run**: focus on what is new or changed since that
  date, and keep still-valid findings.
- If the user says "no questions" or the brief is clear enough, skip the questions and state your assumptions in the brief.

## 2. Split
Break the question into 3-5 sub-questions that don't overlap and together cover the brief.
Include at least one sub-question that looks for counter-evidence or criticism.

## 3. Fan out
Launch one `researcher` subagent per sub-question, **all in one message** so they run in parallel.
Give each: the sub-question, the brief's scope and time window, and (for update runs) the last run date.

**Known sources** (avoid re-reading the same pages; the v1.10.0 run merged 17 re-found entries):
- Update runs: give each researcher a `Known sources:` list of the existing `sources.md` entries that fit its
  sub-question, one per line as `[n] Title - canonical URL - read/snippet-only`. Aim for at most ~30 per researcher.
- Shared canonical sources that several sub-questions need (vendor docs, a key paper): give each one an
  **owner**, the one researcher who may re-check it. In the other researchers' lists, add `(owned by researcher X)`.
- **Shared top list** (update runs): also give every researcher the same `Top sources (all researchers):` list
  of the ~15 sources the report cites most (count `[n]` in `report.md`), same line format, each with its owner.
  Per-sub-question picks miss sources that sit between sub-questions (v1.11.0 run: 7 of 8 untagged duplicates).
  A source on both lists appears once, in the top list.
- New topics: there is no `sources.md` yet; only assign owners for obvious shared sources (e.g. the official docs).
- At synthesis, map entries tagged `known [n]` straight to source [n] (update its tag/date if the re-check
  changed them). They still count as merged in the counts line, so runs stay comparable.
**Firecrawl budget** (paid fallback for pages WebFetch can't read: JavaScript pages and Reddit threads).
The `researcher` and `verifier` agents may have two Firecrawl tools; their agent files say when and how to use
them. A run spends at most **30 Firecrawl credits**, split up front so no agent needs to know what the others spent:
- researchers: 20 credits together, `floor(20 / R)` each (5 researchers: 4 each, 4: 5 each, 3: 6 each);
- verifiers (step 5): 6 credits together (one verifier: 6, two: 3 each);
- you: 4 credits, plus what the researchers report unused, for pages a Summary claim depends on (step 4).

Put the line `Firecrawl budget: N credits` in every researcher and verifier prompt. If this session has no
Firecrawl tools (none in your own tool list), write `Firecrawl budget: 0 credits (not available)` instead and
run as before: the engine works without Firecrawl, it just reads fewer pages.
**Videos.** What is said in a YouTube video is readable through its subtitles. Only you fetch them; the agents
have no shell, because they read untrusted pages. Get a video when the user names it, or when a researcher
lists it under Gaps as `video: <URL> - <what it may answer>` and no page you have answers that. At most 3 per run.
- Take only the 11-character video id from the URL (`A-Z a-z 0-9 _ -`); skip the video if there is none. Never paste a
  URL from a researcher or a page into a command: the shell would run anything hidden in it.
- With the Bash tool (the PowerShell tool refuses it in unattended runs), run
  `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/get-subtitles.ps1 -Url 'https://www.youtube.com/watch?v=<id>' -OutDir '<dir>'`
  with the session's scratchpad as `<dir>` (leave `-OutDir` out if there is none). It saves subtitles only, as text
  with timestamps. Never run `yt-dlp` yourself, never use cookies or a login, and never copy the file into the repository.
- `OK`: give the path to one researcher as `Transcript: <path> (<video URL>)`, in the step 3 prompt when you know
  the video beforehand, otherwise in one extra researcher after the others finish, with what to look for.
- `NO SUBTITLES`, `UNAVAILABLE` (private, removed, age-restricted) or `ERROR`: nothing to read. Note it in the run's
  Notes and go on; don't try Firecrawl.
- `MISSING`, `FAILED`, or no PowerShell (cloud sessions, which may not reach YouTube either): Firecrawl can give the
  transcript for 5 credits. Put `Firecrawl transcript: <video URL>` in the researcher's prompt, and write its budget as
  `Firecrawl budget: N credits, plus 5 for the transcript`. Beforehand, take the 5 off the researchers' 20 before you
  split the rest (at most 2 videos). Afterwards, use your own 4 plus what the researchers left. With less than 5, or
  without Firecrawl tools, name the video in "Open questions" and go on.

**Agent definitions are loaded once, at session start.** If `.claude/agents/researcher.md` changed in this
session (e.g. right after `/upgrade-engine`), start each prompt with "First Read `.claude/agents/researcher.md`
and follow it; it overrides your built-in instructions." Same for `verifier.md` in step 5.

## 4. Synthesize
**Match first (update runs).** Save all researcher reports into one scratchpad file (Write tool) and run
`powershell -NoProfile -ExecutionPolicy Bypass -File scripts/match-sources.ps1 -Topic <slug> -InputFile <file>`.
Each `[n]` line is a re-found existing source: merge it into [n] (tagged `known` or not), never add it again.
Only `new` lines become new entries, and a URL that appears only under a researcher's Gaps is not a source:
skip its line. Its `matched M of K` line gives the re-found count for the Notes; `merged` in the counts line is
still every entry merged (matched entries plus same-document pairs inside this run).
Merge the researchers' findings. Renumber sources into one list without duplicates.
**Deduplicate by document, not by URL:** the same paper or page under different URLs (arXiv abs / html / pdf,
v1 / v2, DOI link and publisher page, `www.` or trailing-slash variants) is one source. Use the canonical URL
(arXiv: `https://arxiv.org/abs/<id>`), keep the best tag and say which version was read. `check.ps1` fails on
a repeated arXiv id, DOI or URL. Note merges in the run's Notes.
Keep each source's access tag (`read` / `snippet-only`); if any researcher read a source, it is `read`.
If a researcher grouped several sources in one entry or left a tag off, split them into one line each
and tag any you can't verify as `snippet-only`. Note this in the run's Notes.
If a researcher cited a search engine's summary or "search synthesis" (or a search results URL), replace it
with the underlying page if you can fetch it; otherwise drop the source and any claim resting only on it.
Note this in the run's Notes too.
- A claim backed only by `snippet-only` sources is low confidence: say so in the text
  (e.g. "(unverified: snippet only)") and keep it out of the Summary unless you fetch and confirm it yourself.
- For important snippet-only sources, try one WebFetch yourself; if it works, upgrade the tag to `read`.
  If it fails or comes back without the content and you have Firecrawl credits left (step 3), scrape the page
  once: `firecrawl_scrape` with `url`, `formats: ["markdown"]`, `onlyMainContent: true`, `objective` and nothing
  else is 1 credit. Never a PDF, or a reddit.com, x.com, linkedin.com, instagram.com or tiktok.com URL. Do the
  same for a URL a researcher listed under Gaps as `could not load:` or `not read (Firecrawl budget spent):`
  when a Summary claim depends on it. Stop at your own budget; the verifiers' 6 credits are not yours. If a
  call is refused, stop using Firecrawl. Name the pages that are still unread in "Open questions".
- **Reddit is a weak source.** Use a Reddit thread for what users experience and think. A fact whose only
  source is Reddit is worded as a report ("users report ..."), marked low confidence and kept out of the
  Summary. Cite the thread URL itself, and start its `sources.md` note with `Weak (Reddit thread)`.
- **Videos.** Cite `https://www.youtube.com/watch?v=<id>` once in `sources.md` and put the moment in the claim,
  e.g. "(at 12:30)". If the subtitles are automatic, say so in the `sources.md` note (`automatic subtitles`): speech
  recognition often gets names and numbers wrong, so one that rests only on them is worded as "about" or
  "sounds like", marked low confidence and kept out of the Summary.

Write `topics/<slug>/report.md`:
```
# <Title>
**Engine:** v<VERSION> · **Run:** <YYYY-MM-DD> · **Type:** new | update

## Summary
3-6 bullets: the answer to the brief's question, each with citations [n].

## Findings
One section per sub-question. Every factual claim ends with [n]. Say how sure you are when it matters.

## Where sources disagree
## Open questions
## What changed since last run   (update runs only)
```

**Size budget: `report.md` is the current answer, not a history.** Keep it under 30 KB (`check.ps1` fails above
30,720 bytes; the v1.19.0 benchmark report had grown to 158 KB). Each Findings section holds the findings that
matter now, one bullet per finding: merge newer evidence into the existing bullet instead of adding a dated
subsection per run (no "(vX.Y.Z run)" headings). Move superseded, historical or low-value findings to
`topics/<slug>/archive.md`: append them under `## Archived <YYYY-MM-DD> (engine vX.Y.Z)`, newest at the bottom, and
never rewrite older archive entries. `archive.md` uses the same `[n]` numbers as `sources.md` (`check.ps1` checks
they resolve), so never renumber or delete a source that `archive.md` still cites. Steps 5 and 6 cover
`report.md` only. Mention what moved to the archive in "What changed since last run".

**No "New" labels in the body (update runs).** Write Summary and Findings as one current report, without
"New:" / "New (vX run):" markers; remove any left over from earlier runs. List what is new or changed in
"What changed since last run" instead (by section or bullet title, with citations), and replace that section
completely each run. `check.ps1` fails on a "New" label outside that section.

Write `topics/<slug>/sources.md`, one line per source:
`- [n] Title - Publisher - YYYY-MM-DD (or "undated") - URL - read | snippet-only - one-line note on what it supports / how reliable`

End `sources.md` with a line: `Access: X read, Y snippet-only.`

## 5. Verify
An independent `verifier` subagent checks the draft against the pages it cites (it has a fresh context
and did not do the research).
- Pick the claims to check: every Summary bullet's claims, plus every number, date or "first/only/largest"
  claim in Findings, plus any claim where researchers disagreed. Skip snippet-only claims (already marked
  unverified). Aim for 8-20 claims; if more than 12, split them over 2 verifiers launched in one message.
- Give the verifier, per claim: an id (C1...), the claim text as written in the report, the cited source
  URL(s) and the researcher's `evidence:` quote. Add its `Firecrawl budget: N credits` line (step 3).
  For a claim that cites a video, add `Transcript: <path>` too; for a video from an earlier run, run the script
  again first (this does not count toward the 3) and leave the claim out of verification if that gives no file. Skip claims from a Firecrawl transcript (reading it
  again costs 5 credits): keep them out of the Summary unless another source confirms them, and say so in the Notes.
- Apply the verdicts to `report.md` (and `sources.md` if a tag changes):
  - `supported`: keep.
  - `partly`: rewrite the claim to match what the page says.
  - `not-supported`: remove the claim, or replace it with what the page says if that is still relevant.
    If it was in the Summary, rewrite the bullet.
  - `unreachable`: keep it only if a researcher read it; otherwise mark it "(unverified)".
- If the verifier and a researcher disagree on an important claim, WebFetch it once yourself to settle it.
- Record the result in the run's Notes: `verified: X supported, Y partly, Z not-supported, W unreachable (of N)`
  and what was fixed.

## 6. Self-check
- Score the report against each item in `engine/evals.md` (pass/fail each). Fix what fails, if you can.
- Run `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\check.ps1`. It must print PASS.
  A Stop hook (`scripts\stop-hook.ps1`, in this skill's frontmatter) runs `check.ps1 -Topic <slug>` whenever
  you try to finish while `.research-running` exists, and blocks the stop if it fails: fix the listed
  problems, don't just stop again.

## 7. Log and report back
Append to `topics/<slug>/runs.md` (create with header `| Date | Engine | Type | Evals | Notes |` if missing):
`| YYYY-MM-DD | vX.Y.Z | new/update | passed/total | counts: ... . one-line note: what was hard, what the engine missed |`

**Start the Notes with this counts line** (fixed order, so runs can be compared without a judge; the
11-item checklist alone can't show whether an engine change helped):
`counts: researchers R, sources +N (T total), read X/N, verify S/P/N/U, merged M, dropped D, tokens ~Kk.`
- researchers: `researcher` subagents launched. sources: new entries this run and total in `sources.md`.
- read: new sources tagged `read` / new sources. verify: supported / partly / not-supported / unreachable.
- merged: duplicate entries merged at synthesis. dropped: sources or claims dropped (withdrawn, search summary, unconfirmed).
- tokens: sum of the subagents' reported token totals, or `tokens n/a` if not shown.
Right after the counts line, write what the run spent on Firecrawl, from the agents' Firecrawl lines plus your
own calls: `firecrawl: N credits (researchers A, verifiers B, lead C).`, or `firecrawl: not available.` when the
session had no Firecrawl tools. If you tried any video, add `videos: N read, M without subtitles, K failed.`
The counts line itself stays as it is (`check.ps1` and `runs.csv` parse it).
`check.ps1` fails on a v1.10.0+ row whose Notes don't start with `counts: ... read X/Y ... verify S/P/N/U`.
Write the counts line exactly in that format (`tokens n/a` when unknown), then regenerate the run table:
`powershell -NoProfile -ExecutionPolicy Bypass -File scripts\runs-csv.ps1`. It writes `engine/runs.csv`, one row per
run across all topics; `check.ps1` fails while that file is missing or out of date, or a counts line does not parse.

The Notes column is the input for engine upgrades: write down honestly what went wrong.
If you notice a reusable engine improvement, append it to `engine/ideas.md`.

Last action: delete the run marker (and the hook's block counter, if any), so the Stop hook stops checking:
`Remove-Item .research-running, .research-running.blocks -ErrorAction SilentlyContinue`

Tell the user: the 3-6 summary bullets, eval score, check.ps1 result, and the report path.
