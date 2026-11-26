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
