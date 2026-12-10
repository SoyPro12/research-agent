# Research agent

Reusable research agent: `/research <topic>` writes a cited report to `topics/<slug>/`.
The "engine" is `.claude/skills/research/SKILL.md` + `.claude/agents/researcher.md` + `engine/`.

# Commands
- Done-check: `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\check.ps1` (must print PASS)
- Test the checker: `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\test-check.ps1`
- Run metrics per engine version: `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\runs-csv.ps1 -Show` (writes `engine/runs.csv`)
- Research: `/research <topic>` · Improve the engine: `/upgrade-engine`
- One unattended upgrade round (fresh headless session, opens a PR): `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\run-upgrade.ps1` (`-CheckOnly` to test the pre-checks). Merge its PR before the next round.

# Always
- Before saying a task is done, run the done-check (and test-check if `scripts/` changed); show command + output.
- Work on a branch; never commit to `main`. Small commits.
- Engine changes go through `/upgrade-engine`: bump `engine/VERSION` + `engine/CHANGELOG.md` in the same commit.
- Never mix an engine change and topic research in one commit.

# Gotchas
- Keep `scripts/*.ps1` pure ASCII. Windows PowerShell 5.1 reads BOM-less UTF-8 scripts as ANSI, so
  non-ASCII characters (even an invisible BOM in a regex) silently break them.
- `topics/<slug>/` with only `brief.md` is valid (topic scoped but not run yet).
- Don't write report text, long prose or scripts through a Git Bash heredoc: apostrophes break the
  quoting and backslashes can get mangled. Write the file with the Write tool (scripts go in the scratchpad), then run it.
