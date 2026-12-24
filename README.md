# Research agent

A research agent for Claude Code. `/research <topic>` splits a question into sub-questions, sends out
parallel researchers, has an independent verifier check the key claims against the cited pages, and
writes a cited report to `topics/<slug>/`.

## Reading the research from another project

[INDEX.md](INDEX.md) lists every report and document in this repository, with a line on when to read
each one. The repository is public, so another project needs no access to it. Give that project this
instruction (in its `CLAUDE.md` or its project instructions):

```markdown
## Research library
Earlier research is in the public repository SoyPro12/research-agent. Before you research a topic,
compare tools or choose an architecture, read its index:
https://raw.githubusercontent.com/SoyPro12/research-agent/main/INDEX.md
Open the files the index lists (same base URL plus the path) and build on them instead of repeating
the work. Check the date of a report before relying on it. The library is read-only from here: new
research is requested in the Research Agent project.
```

## Layout

- `topics/<slug>/`: one folder per researched topic (`brief.md`, `report.md`, `sources.md`, `runs.md`,
  and `archive.md` for older findings).
- `docs/`: single write-ups outside the engine format, such as a tools overview or a code check.
- `INDEX.md`: the list of both, kept complete by `scripts/check.ps1`.
- `.claude/skills/research/`, `.claude/agents/`, `engine/`: the research engine, its version and its
  changelog.
- `scripts/`: the done-check and its tests (Windows PowerShell 5.1).
- `vault-updates/`: notes waiting to be moved into the owner's Obsidian vault.

Working rules for Claude Code are in [CLAUDE.md](CLAUDE.md).
