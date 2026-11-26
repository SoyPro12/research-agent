---
name: research
description: Research a topic from the web and write a cited report into topics/<slug>/. Use when the user runs /research, asks to research or investigate a topic, or asks to update an existing topic's report.
argument-hint: <topic or existing topic slug>
---

# Research engine

Engine version: read `engine/VERSION`. Quality bar: `engine/evals.md`. Follow these steps in order.

## 1. Brief
- Turn the topic into a short kebab-case slug (e.g. `home-battery-storage`).
- **New topic** (no `topics/<slug>/`): ask the user 2-4 scoping questions in one AskUserQuestion call
  (goal / decision it supports, audience, time window, region, what's out of scope).
  Write `topics/<slug>/brief.md` from the answers: Question, Why, Scope, Out of scope, Audience.
- **Existing topic**: read `brief.md`, `report.md` and the last line of `runs.md`. This is an
  **update run**: focus on what is new or changed since that date, and keep still-valid findings.
- If the user says "no questions" or the brief is clear enough, skip the questions and state your assumptions in the brief.

## 2. Split
Break the question into 3-5 sub-questions that don't overlap and together cover the brief.
Include at least one sub-question that looks for counter-evidence or criticism.

## 3. Fan out
Launch one `researcher` subagent per sub-question, **all in one message** so they run in parallel.
Give each: the sub-question, the brief's scope and time window, and (for update runs) the last run date.

## 4. Synthesize
Merge the researchers' findings. Renumber sources into one list without duplicates.
Keep each source's access tag (`read` / `snippet-only`); if any researcher read a source, it is `read`.
If a researcher grouped several sources in one entry or left a tag off, split them into one line each
and tag any you can't verify as `snippet-only`. Note this in the run's Notes.
If a researcher cited a search engine's summary or "search synthesis" (or a search results URL), replace it
with the underlying page if you can fetch it; otherwise drop the source and any claim resting only on it.
Note this in the run's Notes too.
- A claim backed only by `snippet-only` sources is low confidence: say so in the text
  (e.g. "(unverified: snippet only)") and keep it out of the Summary unless you fetch and confirm it yourself.
- For important snippet-only sources, try one WebFetch yourself; if it works, upgrade the tag to `read`.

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

Write `topics/<slug>/sources.md`, one line per source:
`- [n] Title - Publisher - YYYY-MM-DD (or "undated") - URL - read | snippet-only - one-line note on what it supports / how reliable`

End `sources.md` with a line: `Access: X read, Y snippet-only.`

## 5. Self-check
- Score the report against each item in `engine/evals.md` (pass/fail each). Fix what fails, if you can.
- Run `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\check.ps1`. It must print PASS.

## 6. Log and report back
Append to `topics/<slug>/runs.md` (create with header `| Date | Engine | Type | Evals | Notes |` if missing):
`| YYYY-MM-DD | vX.Y.Z | new/update | passed/total | one-line note incl. "X/Y sources read": what was hard, what the engine missed |`

The Notes column is the input for engine upgrades: write down honestly what went wrong.
If you notice a reusable engine improvement, append it to `engine/ideas.md`.

Tell the user: the 3-6 summary bullets, eval score, check.ps1 result, and the report path.
