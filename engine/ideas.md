# Engine upgrade ideas

Backlog for `/upgrade-engine`. Add ideas from the Notes column in `topics/*/runs.md`. Strike through or remove when done (and mention the version).

- Stop hook: block Claude from finishing a /research run until `scripts\check.ps1` passes (enforced, not just asked).
- Source-quality score per source (primary / reputable secondary / weak) shown in sources.md.
- Scheduled update runs for chosen topics (`/schedule` or `/loop`).
- HTML report artifact for sharing a finished report.
- Benchmark topic: a fixed topic re-run after every upgrade to compare eval scores fairly.
- Try `model: opus` vs `sonnet` for the researcher agent and compare eval scores and cost.
- A "skeptic" subagent that reviews the draft report and hunts for unsupported claims before saving.
- (from improving-research-agent) Verifier subagent with fresh context re-fetches cited pages and checks claim support (FACT-style); researchers return a short evidence quote per claim. Ranked #1 in that report.
- (from improving-research-agent) Effort tiers in SKILL.md (1 / 2-4 / 5+ researchers by complexity) plus a fixed delegation template (objective, format, sources, boundaries, budget) and `maxTurns` on researcher.
- (from improving-research-agent) Tell researchers which shared canonical sources another researcher already covers, to avoid 4x re-reading the same page.
- (from improving-research-agent) Separate `scripts/check-urls.ps1` URL-liveness check (not part of the offline done-check).
- (from improving-research-agent v1.1.0 run) Researcher output format: one source per line, never grouped; tag in the Sources line. For long pages (>100k chars) use WebFetch offset / targeted prompts and report which part was read.
