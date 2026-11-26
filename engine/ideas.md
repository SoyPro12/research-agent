# Engine upgrade ideas

Backlog for `/upgrade-engine`. Add ideas from the Notes column in `topics/*/runs.md`. Strike through or remove when done (and mention the version).

- Source-quality score per source (primary / reputable secondary / weak) shown in sources.md.
- Scheduled update runs for chosen topics (`/schedule` or `/loop`).
- HTML report artifact for sharing a finished report.
- Try `model: opus` vs `sonnet` for the researcher agent and compare eval scores and cost.
- (from improving-research-agent) Effort tiers in SKILL.md (1 / 2-4 / 5+ researchers by complexity) plus a fixed delegation template (objective, format, sources, boundaries, budget) and `maxTurns` on researcher.
- (from improving-research-agent) Separate `scripts/check-urls.ps1` URL-liveness check (not part of the offline done-check).
- (from improving-research-agent v1.4.0 run) Measure the verifier's false-positive rate: hand-check its `partly` / `not-supported` verdicts over a few runs before trusting it to rewrite claims.
- (from improving-research-agent v1.5.0 run) check.ps1 dedup only sees same arXiv id / DOI / URL; the same document on another host or locale (docs vs raw GitHub file, /it/ vs English page) still needs synthesis. Consider stripping locale segments like `/it/` before comparing.
- (from improving-research-agent v1.8.0 run) Stop hook: exit 0 while the hook input's `background_tasks` is non-empty, and write `${CLAUDE_SESSION_ID}` into `.research-running` so markers from another or crashed session are ignored.
- (from improving-research-agent v1.8.0 run) Step 5: apply verifier verdicts only to the flagged sentences and diff against the pre-verify draft (revision regression 16-28% in Mr Dre, arXiv 2601.13217).
- (from improving-research-agent v1.9.0 run) The Skill tool served the session-start SKILL.md after `/upgrade-engine` edited it (like agent files, v1.6.0). Extend the step 3 "Read the agent file first" rule: after an engine edit, Read `.claude/skills/research/SKILL.md` before running the benchmark.
- (from improving-research-agent v1.9.0 run) Add a holdout benchmark topic that is never used while designing a change (reward-hacking and optimizer-transfer evidence, arXiv 2609.28614, 2607.14004).
- (from improving-research-agent v1.12.0 run) The shared top-15 list stopped non-owner re-fetches (2 -> 0) but none of the 8 re-found existing sources was top-15. Add `scripts/match-sources.ps1`: given researcher source lines, map each URL / arXiv id / DOI to an existing `sources.md` [n] (same normalization as check.ps1 dedup), so synthesis merges are mechanical and counted exactly.
