# Research library index

Everything the research agent has written, one line per document. If you work in another project,
start here: find the line that fits your question, open the file, and build on it instead of repeating
the research.

- To read a file without cloning, put its path after
  `https://raw.githubusercontent.com/SoyPro12/research-agent/main/`.
- A cited report follows the engine format: every claim ends in `[n]`, and `sources.md` in the same
  folder lists the numbered sources. The second line of the report gives the date of its last run.
  Check that date before relying on a fast-moving subject.
- A document in `docs/` is a single write-up outside the engine format. Its date is in the file name
  and it is not updated afterwards.
- This repository is public. Anyone can read what is listed here.

## Cited reports

- [Unreal Animation Framework (UAF) for a free-flow combat game](topics/unreal-animation-framework-combat/report.md)
  (English). What UAF is, its status in Unreal Engine 5.6 to 5.9, and how much of a montage-driven
  melee game it can carry today. Read it before choosing an animation architecture in UE 5.9 or
  researching UAF again. Sources: [sources.md](topics/unreal-animation-framework-combat/sources.md).
- [How to improve this research agent](topics/improving-research-agent/report.md) (English).
  Which changes to a Claude Code research agent improve accuracy, citation faithfulness and coverage:
  orchestrator and subagent patterns, verification, evals, hooks, and what a claim check misses
  (omissions, weak sources, prompt injection). Read it when you build or tune an
  agent that researches and cites. It is also the engine's benchmark topic, so it gets rerun often.
  Sources: [sources.md](topics/improving-research-agent/sources.md); older findings:
  [archive.md](topics/improving-research-agent/archive.md).
- [Rust vs Go for CLI tools in 2026](topics/rust-vs-go-cli-tools/report.md) (English).
  Rust or Go for a new cross-platform command-line tool, and when the answer flips. Read it when you
  pick a language for a CLI. It is the engine's holdout topic (see the holdout rule in
  `.claude/skills/upgrade-engine/SKILL.md` before opening it during an engine upgrade).
  Sources: [sources.md](topics/rust-vs-go-cli-tools/sources.md); older findings:
  [archive.md](topics/rust-vs-go-cli-tools/archive.md).
- [How to write a motivation letter for a job application](topics/motivation-letters-job-applications/report.md)
  (English). What a motivation letter (cover letter, motivatiebrief) has to do, how to build and word it,
  how much it still matters, what changes per country (Belgium and the Netherlands first) and how to use AI
  without hurting the application. It ends in an eight-step method. Read it before writing or reviewing an
  application letter, or before building a tool that drafts one.
  Sources: [sources.md](topics/motivation-letters-job-applications/sources.md).

## Documents

### RobotRoguelite (Unreal Engine 5.9 game)

- [Hulpmiddelen voor de robot-roguelite (UE 5.9)](docs/2026-12-15-robot-roguelite-hulpmiddelen.md)
  (Dutch, 2026-12-15). Repositories, Claude Code tools, plugins, asset packs and official
  documentation for a free-flow combat game in C++, sorted by roadmap phase. Read it before looking
  for Unreal tooling, sample projects or animation packs.
- [Unreal Animation Framework (UAF) for free-flow combat](docs/2026-12-23-uaf-free-flow-combat.md)
  (English, 2026-12-23). The reader's version of the UAF report, written as advice for this game:
  stay on Animation Blueprint, montages and Motion Warping, keep UAF as a tested side track, and six
  rules that keep a later switch cheap. For the numbered sources use the cited report above.
- [RobotRoguelite combat code against the six UAF rules](docs/2026-12-23-robotroguelite-combat-code-uaf-rules.md)
  (English, 2026-12-23). A read of the game's combat and animation code at commit 83619ec against
  those six rules, with three proposed changes and a list of what could not be checked. Read it before
  touching `URRCombatComponent` or the locomotion animation instance with UAF in mind.

### This repository

- [Doorlichting research-agent repo](docs/2026-12-10-doorlichting-research-agent.md)
  (Dutch, 2026-12-10). Audit of this repository at engine v1.19.0 with a six-step plan. Steps 1, 2
  and 5 are done since. Useful as history of why the engine looks the way it does.
- [Prompt-audit research-agent](docs/2026-12-31-prompt-audit.md)
  (Dutch, 2026-12-31). Audit of this repository's instruction files (`CLAUDE.md`, skills, agents) at
  engine v2.1.0, against Claude Fable 5.2 and Claude Sonnet 5.6: eleven findings and a proposed diff,
  none of it applied. Read it before editing `CLAUDE.md` or the engine prompts, or when picking the
  next `/upgrade-engine` idea.

## Adding to this index

Every report in `topics/` and every file in `docs/` needs a link here; `scripts/check.ps1` fails when
one is missing or when a link points at a file that does not exist. Write the line for a reader in
another project: what the document answers and when to open it. The rule for new documents is in
`CLAUDE.md` under "Research library".
