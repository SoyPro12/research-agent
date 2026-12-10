---
name: upgrade-engine
description: Improve the research engine (the research skill, researcher agent or evals) in a controlled, versioned way. Use when the user runs /upgrade-engine or asks to improve, tune or change how research is done.
argument-hint: <idea, or empty to pick from engine/ideas.md>
---

# Upgrade the research engine

One upgrade = one idea = one commit. Never mix an engine change with topic research in the same commit.

**Holdout rule.** `engine/holdout.txt` names a holdout topic that tests whether a change carries over beyond
the benchmark topic it was designed on (tuning to one test topic is reward hacking). While picking and designing
a change (steps 1-5), never open the holdout topic's `report.md`, `sources.md` or the Notes in its `runs.md`,
and never add ideas from them to `ideas.md`. Use only its eval score and `counts:` line, in step 7, and the
match count from the step 1 exercise check (a number, never the matching lines). When reading its `runs.md`,
use only the last row (`tail -n 1`), never `head` or `cat`.

1. **Pick the idea.** Use the argument, or show the user the list in `engine/ideas.md` plus recent
   Notes from `topics/*/runs.md` (not the holdout topic) and let them choose.
   **Exercise check** (before spending a round on it): if the idea targets specific inputs (hosts, URL shapes,
   source types, a kind of claim), count how often they already occur in each topic's `sources.md` with one
   regex, e.g. `grep -c -i -E 'claudeissues\.com|google\.cn' topics/<slug>/sources.md`. For the benchmark you
   may look at the matching lines; for the holdout run only `grep -c` (a number). Show both counts with the
   idea. If a count is 0, expect no signal from that topic: say so, and suggest an idea both topics will
   exercise instead (v1.18.0 was kept after a full round in which its rule never caused a merge). Counts are
   a hint, since a run also finds new sources. Ideas that change every run (verifier, synthesis, evals) skip
   this check.
2. **Baseline.** Find the benchmark topic: the topic named in `engine/benchmark.txt` if it exists, otherwise
   ask the user which topic to use and write its slug to `engine/benchmark.txt`. Note its latest eval score from its `runs.md`.
   Also note the holdout topic's latest score and `counts:` line (read only the last row's Score column and
   the `counts:` part of its Notes).
3. **Branch.** `git switch -c engine/<short-name>` from the current branch.
4. **Change** only the files the idea needs: `.claude/skills/research/SKILL.md`, `.claude/agents/researcher.md`,
   `engine/evals.md`, or `scripts/` (if check.ps1 changes, add test cases to `scripts/test-check.ps1` first).
5. **Version.** Bump `engine/VERSION` (MAJOR new workflow/format, MINOR new step/rule, PATCH wording) and add a
   `## vX.Y.Z - YYYY-MM-DD` entry to `engine/CHANGELOG.md`: what changed and why.
6. **Test.**
   - `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\test-check.ps1` must pass.
   - Re-run the research skill on the benchmark topic as an update run.
   - **MINOR or MAJOR bump:** then also re-run the research skill on the holdout topic as an update run. Run it
     last, once the change is final; after seeing its result, do not tune the change (keep it or drop it).
     PATCH bumps (wording only) skip the holdout run.
   - `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\check.ps1` must print PASS.
7. **Judge.** Compare the new eval score, the `counts:` line in runs.md Notes (read share, verify verdicts,
   merges, drops, tokens) and the report with the baseline. `engine/runs.csv` has the counts of every run side by
   side (`scripts\runs-csv.ps1 -Show` prints them as a table); it holds only counts, so reading the holdout's rows
   there is allowed. Show the user both scores, both counts lines and
   2-3 concrete differences. For the holdout topic compare only score and `counts:` line, not the report.
   Keep the change only if neither topic is worse; otherwise `git switch -` and delete the branch. A benchmark
   gain with a holdout loss is the overfitting signal: drop it, and in `ideas.md` note only "worse on holdout".
8. **Commit** (when kept): `engine vX.Y.Z: <idea>`. Remove the idea from `ideas.md`. Commit each topic run
   separately (`<slug>: update run with engine vX.Y.Z`). Tell the user how to merge the branch.

## Unattended mode

Used when the argument starts with `--unattended` (started by `scripts\run-upgrade.ps1` in a headless
`claude -p` session). Nobody is watching, so the steps above change as follows. Anything after `--unattended`
is the idea to use; if empty, you pick one.

- **Running commands headless:** one command per call, no `;` or `&&` chains. Run the project's scripts with the
  **Bash** tool, forward slashes, exactly like `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check.ps1`
  (also `scripts/test-check.ps1`, `scripts/check.ps1 -Topic <slug>`). The PowerShell tool refuses nested
  `powershell -File`, and backslash paths don't match the allow list.
- **Never ask questions** (no AskUserQuestion, no "should I?"). When a step needs a decision only the user can
  make, stop: print `RESULT: blocked <reason>` as the last line and end.
- **Preconditions** (check first, before spending tokens), else `RESULT: blocked <reason>`:
  `git status --porcelain` is empty; `engine/benchmark.txt` exists; if `engine/holdout.txt` exists, its topic
  has a `report.md` (a baseline run); `gh pr list --state open --json headRefName`
  shows no branch starting with `engine/` (the user merges each round before the next).
- **Step 1:** pick the idea you recommend from `engine/ideas.md` and the recent runs.md Notes: best expected
  quality gain per effort. Skip ideas that need the user's decision: a new benchmark or holdout topic, scheduling,
  model or cost choices, anything outside `engine/` and `scripts/`.
  **Skip ideas that need edits under `.claude/`** (the research SKILL.md, agent files): `.claude` is a protected
  path, so a headless session can't write there and allow rules can't change that. Those ideas are for an
  interactive `/upgrade-engine` run. If no idea fits, end with `RESULT: blocked no idea fits unattended mode`.
  Run the exercise check and prefer ideas with a nonzero count in both topics; pick one with a 0 count only if
  nothing better fits, and say so in the PR. Write down why you picked it (with both counts); it goes in the PR.
- **Step 3:** `git fetch origin`, then `git switch -c engine/<short-name> origin/main` (not the current branch).
- **Step 6:** the benchmark run follows the research skill as usual (agents get the "First Read researcher.md" preface).
  So does the holdout run (MINOR/MAJOR bumps), after the benchmark run.
- **Step 7:** if the change is worse: `git switch main`, `git branch -D engine/<short-name>`, push nothing,
  and end with `RESULT: dropped <one-line reason, both scores>`.
- **Step 8** (kept): engine commit first (`engine vX.Y.Z: <idea>`, with `ideas.md`), then one commit per topic
  run (`<slug>: update run with engine vX.Y.Z`; benchmark, then holdout if it ran). The PR body also gives the
  holdout's two scores and counts lines (or "PATCH: holdout skipped"). Run `scripts/check.ps1` and `scripts/test-check.ps1` once more.
  **Do not push or open the PR** (headless sessions can't push; `run-upgrade.ps1` does it after you finish).
  Write the PR body to `logs/pr-body.md` (Write tool): why this idea, what changed, both eval scores, both
  counts lines, 2-3 concrete differences, the check output, and any caveat a reviewer needs. Stay on the
  `engine/<short-name>` branch with a clean tree. Last line: `RESULT: kept engine/<short-name>`.
- On any unexpected failure (a check that won't pass): leave the branch as it is and end with
  `RESULT: blocked <what failed>`.
