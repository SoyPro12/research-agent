# Engine upgrade ideas

Backlog for `/upgrade-engine`. Add ideas from the Notes column in `topics/*/runs.md`. Strike through or remove when done (and mention the version).

- Stop hook: block Claude from finishing a /research run until `scripts\check.ps1` passes (enforced, not just asked).
- Source-quality score per source (primary / reputable secondary / weak) shown in sources.md.
- Scheduled update runs for chosen topics (`/schedule` or `/loop`).
- HTML report artifact for sharing a finished report.
- Benchmark topic: a fixed topic re-run after every upgrade to compare eval scores fairly.
- Try `model: opus` vs `sonnet` for the researcher agent and compare eval scores and cost.
- A "skeptic" subagent that reviews the draft report and hunts for unsupported claims before saving.
