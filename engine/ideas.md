# Engine upgrade ideas

Backlog for `/upgrade-engine`. Add ideas from the Notes column in `topics/*/runs.md`. Strike through or remove when done (and mention the version).

- Stop hook: block Claude from finishing a /research run until `scripts\check.ps1` passes (enforced, not just asked).
- Source-quality score per source (primary / reputable secondary / weak) shown in sources.md.
- Scheduled update runs for chosen topics (`/schedule` or `/loop`).
- HTML report artifact for sharing a finished report.
- Try `model: opus` vs `sonnet` for the researcher agent and compare eval scores and cost.
- (from improving-research-agent) Effort tiers in SKILL.md (1 / 2-4 / 5+ researchers by complexity) plus a fixed delegation template (objective, format, sources, boundaries, budget) and `maxTurns` on researcher.
- (from improving-research-agent) Tell researchers which shared canonical sources another researcher already covers, to avoid 4x re-reading the same page.
- (from improving-research-agent) Separate `scripts/check-urls.ps1` URL-liveness check (not part of the offline done-check).
- (from improving-research-agent v1.4.0 run) Measure the verifier's false-positive rate: hand-check its `partly` / `not-supported` verdicts over a few runs before trusting it to rewrite claims.
- (from improving-research-agent v1.4.0 run) Register new agents before a benchmark run: agent definitions seemed cached at session start. v1.5.0 run: the sub-agents docs say `.claude/agents/` edits apply to the next delegation within seconds; test it, then drop the "Read researcher.md first" workaround.
- (from improving-research-agent v1.5.0 run) The 11/11 checklist is saturated (5 runs in a row). Log judge-free counts per run (sources read, verifier verdicts, duplicates merged, tokens) and add harder or more benchmark topics.
- (from improving-research-agent v1.5.0 run) check.ps1 dedup only sees same arXiv id / DOI / URL; the same document on another host or locale (docs vs raw GitHub file, /it/ vs English page) still needs synthesis. Consider stripping locale segments like `/it/` before comparing.
