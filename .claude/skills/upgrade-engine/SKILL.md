---
name: upgrade-engine
description: Improve the research engine (the research skill, researcher agent or evals) in a controlled, versioned way. Use when the user runs /upgrade-engine or asks to improve, tune or change how research is done.
argument-hint: <idea, or empty to pick from engine/ideas.md>
---

# Upgrade the research engine

One upgrade = one idea = one commit. Never mix an engine change with topic research in the same commit.

1. **Pick the idea.** Use the argument, or show the user the list in `engine/ideas.md` plus recent
   Notes from `topics/*/runs.md` and let them choose.
2. **Baseline.** Find the benchmark topic: the topic named in `engine/benchmark.txt` if it exists, otherwise
   ask the user which topic to use and write its slug to `engine/benchmark.txt`. Note its latest eval score from its `runs.md`.
3. **Branch.** `git switch -c engine/<short-name>` from the current branch.
4. **Change** only the files the idea needs: `.claude/skills/research/SKILL.md`, `.claude/agents/researcher.md`,
   `engine/evals.md`, or `scripts/` (if check.ps1 changes, add test cases to `scripts/test-check.ps1` first).
5. **Version.** Bump `engine/VERSION` (MAJOR new workflow/format, MINOR new step/rule, PATCH wording) and add a
   `## vX.Y.Z - YYYY-MM-DD` entry to `engine/CHANGELOG.md`: what changed and why.
6. **Test.**
   - `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\test-check.ps1` must pass.
   - Re-run the research skill on the benchmark topic as an update run.
   - `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\check.ps1` must print PASS.
7. **Judge.** Compare the new eval score, the `counts:` line in runs.md Notes (read share, verify verdicts,
   merges, drops, tokens) and the report with the baseline. Show the user both scores, both counts lines and
   2-3 concrete differences. Keep the change only if it is not worse; otherwise `git switch -` and delete the branch.
8. **Commit** (when kept): `engine vX.Y.Z: <idea>`. Remove the idea from `ideas.md`. Tell the user how to merge the branch.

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
  `git status --porcelain` is empty; `engine/benchmark.txt` exists; `gh pr list --state open --json headRefName`
  shows no branch starting with `engine/` (the user merges each round before the next).
- **Step 1:** pick the idea you recommend from `engine/ideas.md` and the recent runs.md Notes: best expected
  quality gain per effort. Skip ideas that need the user's decision: a new benchmark or holdout topic, scheduling,
  model or cost choices, anything outside `engine/` and `scripts/`.
  **Skip ideas that need edits under `.claude/`** (the research SKILL.md, agent files): `.claude` is a protected
  path, so a headless session can't write there and allow rules can't change that. Those ideas are for an
  interactive `/upgrade-engine` run. If no idea fits, end with `RESULT: blocked no idea fits unattended mode`.
  Write down why you picked it; it goes in the PR.
- **Step 3:** `git fetch origin`, then `git switch -c engine/<short-name> origin/main` (not the current branch).
- **Step 6:** the benchmark run follows the research skill as usual (agents get the "First Read researcher.md" preface).
- **Step 7:** if the change is worse: `git switch main`, `git branch -D engine/<short-name>`, push nothing,
  and end with `RESULT: dropped <one-line reason, both scores>`.
- **Step 8** (kept): two commits, engine first (`engine vX.Y.Z: <idea>`, with `ideas.md`), then the topic run
  (`<slug>: update run with engine vX.Y.Z`). Run `scripts/check.ps1` and `scripts/test-check.ps1` once more.
  **Do not push or open the PR** (headless sessions can't push; `run-upgrade.ps1` does it after you finish).
  Write the PR body to `logs/pr-body.md` (Write tool): why this idea, what changed, both eval scores, both
  counts lines, 2-3 concrete differences, the check output, and any caveat a reviewer needs. Stay on the
  `engine/<short-name>` branch with a clean tree. Last line: `RESULT: kept engine/<short-name>`.
- On any unexpected failure (a check that won't pass): leave the branch as it is and end with
  `RESULT: blocked <what failed>`.
