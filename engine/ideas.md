# Engine upgrade ideas

Backlog for `/upgrade-engine`. Add ideas from the Notes column in `topics/*/runs.md`. Strike through or remove when done (and mention the version).

- Source-quality score per source (primary / reputable secondary / weak) shown in sources.md.
- Scheduled update runs for chosen topics (`/schedule` or `/loop`).
- HTML report artifact for sharing a finished report.
- Try `model: opus` vs `sonnet` for the researcher agent and compare eval scores and cost.
- (from improving-research-agent) Effort tiers in SKILL.md (1 / 2-4 / 5+ researchers by complexity) plus a fixed delegation template (objective, format, sources, boundaries, budget) and `maxTurns` on researcher.
- (from improving-research-agent) Tell researchers which shared canonical sources another researcher already covers, to avoid 4x re-reading the same page.
- (from improving-research-agent) Separate `scripts/check-urls.ps1` URL-liveness check (not part of the offline done-check).
- (from improving-research-agent v1.4.0 run) Measure the verifier's false-positive rate: hand-check its `partly` / `not-supported` verdicts over a few runs before trusting it to rewrite claims.
- (from improving-research-agent v1.5.0 run) The 11/11 checklist is saturated (5 runs in a row). Log judge-free counts per run (sources read, verifier verdicts, duplicates merged, tokens) and add harder or more benchmark topics.
- (from improving-research-agent v1.5.0 run) check.ps1 dedup only sees same arXiv id / DOI / URL; the same document on another host or locale (docs vs raw GitHub file, /it/ vs English page) still needs synthesis. Consider stripping locale segments like `/it/` before comparing.
- (from improving-research-agent v1.7.0 run) Stop hook fires on every pause of the session (while waiting for subagents, and probably after /research is finished, since skill hooks persist for the session). Only block when a run is in progress: write a marker file (e.g. `topics/<slug>/.running`) in step 1, delete it in step 7, and exit 0 when no marker exists. Also: fail closed if check.ps1 is missing, keep an own block counter (stop_hook_active reported unreliable), and add a canary test of the real hook command.
- (from improving-research-agent v1.7.0 run) check.ps1 checks repo-wide things (engine VERSION vs CHANGELOG) during a topic run, so an unrelated engine edit blocks a research run. Consider a topic-only mode for the hook (`check.ps1 -Topic <slug>`), with the full check kept for commits.
