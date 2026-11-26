# Brief: How to improve this research agent

**Question:** Which concrete changes to this repo's research engine (the `/research` skill, the `researcher`
subagent, `engine/evals.md` and `scripts/`) would most improve report quality - accuracy, citation
faithfulness, coverage and honesty about gaps - at reasonable cost?

**Why:** Feed a ranked, evidence-backed backlog into `/upgrade-engine` (engine v1.0.0 as of 2026-11-26).

**Scope:**
- Orchestrator/subagent research patterns (planning, fan-out, effort scaling, synthesis).
- Source quality, citation verification and hallucination control.
- Evaluating research output (LLM-as-judge, rubrics, benchmarks) and closing the loop.
- Claude Code mechanics that could enforce quality (hooks, skills, subagent config, model choice).
- Known failure modes and criticism of multi-agent / deep-research setups.
- Evidence priority: vendor docs and engineering posts (Anthropic, OpenAI, Google) first; papers and
  practitioner reports as support.
- Time window: roughly mid-2025 to 2026-11.

**Out of scope:** Building a new app or paid SaaS tools; non-Claude-Code agent frameworks except as ideas;
general "how to use ChatGPT" advice.

**Audience:** The repo owner (junior IT, Windows/PowerShell), deciding what to implement next.
