# How to improve this research agent
**Engine:** v1.1.0 · **Run:** 2026-11-26 · **Type:** update

## Summary
- **The biggest quality gap is still checking that each claim matches its source, not just that the link works.** In one 14-model study, links worked in over 94% of cases for 12 models, but the cited page supported the claim only 24-77% of the time [9]. For two frontier models, support dropped sharply as tool calls rose while links stayed live [9]. Add a fresh-context verifier step that re-reads each cited page against its claim, as the FACT method does [5][20].
- **Point the verifier at the writer step, and calibrate it.** A 2026 study traced 84.7% of final-report errors in one deep-research system to the orchestrator that assembles the report [27]. Another found that verifier strictness alone moved the measured unsupported-citation rate from about 3% to 18% on the same outputs [26]. So check the synthesized report, and spot-check the verifier against a few human-labelled claims.
- **Replace the self-score with an independent judge plus a small fixed benchmark set.** Anthropic used one LLM-judge call scoring accuracy, citation accuracy, completeness, source quality and efficiency on about 20 queries [1]. Its 2026 guidance says 20-50 tasks from real failures is enough to start, run several trials per task, and grade in clean environments [2]. Blind A/B comparison between engine versions is built into skill-creator [3].
- **Use Claude Code hooks to enforce checks instead of just asking for them.** A Stop hook can block the run until a check passes, and a Stop hook declared in the researcher's frontmatter becomes a SubagentStop hook that can bounce incomplete reports back [16][12]. Claude Code ends a blocking loop after 8 consecutive blocks, so the hook's reason message must say exactly what to fix [16].
- **Keep the current shape: read-only researchers and one writer.** Anthropic's 2026 guidance says to start with the simplest pattern and use multi-agent only for context pollution, parallel work or specialization [15]. Cognition, the best-known critic, now endorses this shape: one writer, plus agents that contribute information and clean-context review [20].

## Findings

### 1. Orchestration: planning, fan-out and synthesis
- Anthropic's research system uses an orchestrator-worker pattern [1]. A lead agent plans, launches parallel subagents and synthesizes the results, then a separate CitationAgent places citations [1]. This engine matches all but the citation pass.
- Effort-scaling rules are written into the lead prompt because agents misjudge effort [1]:
  - Simple fact-finding: 1 agent, about 3-10 tool calls.
  - Direct comparisons: 2-4 subagents with about 10-15 calls each.
  - Complex research: more than 10 subagents with clearly divided responsibilities.
  Early versions spawned about 50 subagents for simple queries and searched endlessly for nonexistent sources [1]. The current SKILL.md always asks for 3-5 sub-questions.
- Each delegation needs an objective, an output format, tool and source guidance, and clear boundaries [1]. In Anthropic's example, vague tasks led two subagents to repeat the same research [1]. Anthropic's 2026 guidance adds a rule: split work by context boundary, not by role, because role splits lose context at each handoff [15].
- Researchers should start with short, broad queries and then narrow [1]. Early agents favoured SEO content farms until source-quality heuristics were added to the prompts [1].
- Multi-agent costs more. Anthropic's research post puts it at about 15x the tokens of a chat [1], and its 2026 blog at 3-10x a single agent [15]. These use different baselines, so they don't conflict.
- Plan checks before the expensive fan-out are now standard:
  - Gemini's Deep Research has a `collaborative_planning` mode. It returns a plan you refine over several turns before research starts [14].
  - OpenAI's clarify-then-rewrite pattern uses triage, clarifying and instruction-builder agents before the research agent. It lives in an archived cookbook [24], not in the current deep-research guide [13].
  This engine's brief step already covers clarification. An optional "approve the sub-questions" pause would add the plan check.
- Claude Code subagent settings that matter here [12]:
  - `maxTurns` caps a runaway researcher. Its output is marked partial when the cap is reached.
  - `effort` (low to max) and `model` set depth and cost.
  - Up to 20 subagents can run at once by default.
  - Subagents can spawn their own subagents, up to 3 levels deep, unless `Agent` is left out of their `tools`. This engine's researcher lists only WebSearch, WebFetch and Read, so it cannot.
- Confidence: high. All the sources here were re-read this run.

### 2. Citation faithfulness and source quality
- Measured error rates come from different papers with different judges, so the numbers are not comparable across papers [26]:
  - DeepTRACE: citation accuracy of 40-80% across generative search and deep-research systems, and one-sided answers on debate questions [8]. The per-system numbers were not on the abstract page.
  - "Cited but Not Verified" [9]:
    - Link validity was above 94% for 12 of 14 models.
    - Claim-vs-source accuracy ranged from 24.4% to 76.8%.
    - From 2 to 150 tool calls, support fell from 78.6% to 16.7% for one frontier model and from 80.0% to 57.9% for another, while links kept working.
  - Rao et al.: 3-13% of cited URLs were fabricated and 5-18% did not resolve [10]. Their urlhealth liveness tool cut non-resolving URLs 6-79x, to under 1% [10]. It fixes link existence only.
  - DeepResearch Bench's FACT judge gave much higher accuracy, 78-94% across commercial systems [5]. It uses a lenient binary judge [5].
- FACT is a ready template for a verifier [5]. It extracts statement-URL pairs, fetches each page and makes a binary judgment of whether the page supports the statement [5].
- **New this run:** two findings about where verification should aim.
  - Verifiers agree on what is supported but disagree on what to flag, so strictness drives the measured error rate [26]. A conformal "guard" calibrated on human labels can bound how many unsupported citations slip through [26].
  - A per-agent audit of three open-source deep-research systems put most final-report errors at the orchestrator, the agent that assembles the report [27]. Two simple fixes raised citation recall by 5% [27]. For this engine, that points at the synthesis step, not the researchers.
- No study yet measures how much a verifier step reduces unsupported claims in a finished report. The closest evidence is urlhealth (links only) [10], the 5% recall gain [27] and the conformal guard [26].
- Anthropic's Citations API returns the exact passages that support each claim, for documents passed to the API [7]. It is not available to WebFetch inside Claude Code. The usable idea is to have researchers return a short evidence quote per claim.
- Confidence: high that claim-level checking is the main gap, since four independent studies agree [8][9][10][26]. Low on the size of the gain from a verifier.

### 3. Evaluating output and improving over time
- Anthropic graded its research system with one LLM-judge call returning a 0-1 score plus pass/fail on five criteria [1]. About 20 real queries were enough to show the large effects of early prompt changes [1].
- Anthropic's 2026 eval guidance [2]:
  - Use code graders (cheap, reproducible, brittle), model graders (flexible, need calibration) and human review (gold standard).
  - Start with 20-50 simple tasks drawn from real failures.
  - Track pass@k (at least one of k runs passes) or pass^k (all k pass) when consistency matters.
  - Capability evals start low and graduate into a regression suite that should sit near 100%.
  - Run several trials per task in clean environments. A 0% pass rate across many trials may mean the task is broken, not the agent.
- Anthropic's skill-creator has three features this engine could copy [3]:
  - A benchmark mode that tracks pass rate, time and tokens.
  - A blind comparator agent that judges two versions without knowing which is which.
  - Each eval runs in its own fresh context.
- OpenAI recommends trace grading, which scores a run's full sequence of model and tool calls against criteria [4]. It needs a trace platform, so it is less useful here.
- BrowseComp-Plus uses a fixed, human-verified corpus because live search is dynamic and opaque, which hurts reproducibility [6]. Saving the source pages of a benchmark topic would separate search luck from synthesis quality.
- Rubric benchmarks for long reports: ResearchRubrics uses 2,500+ expert-written rubric items for grounding, reasoning and clarity [29]. A snippet says the best agents met under 68% of items (unverified: snippet only) [29]. DEER adds claim-level fact checks and warns that LLM judges miss errors that need domain expertise (unverified: snippet only) [30].
- Judge reliability: 2026 preprints report position bias in pairwise judging, fixable by swapping the order of the two answers and averaging. They also report run-to-run noise even at temperature 0 (unverified: snippet only) [31][32][33].
- Confidence: high for [1][2][3][6]. Low for [29]-[33], which were not read in full.

### 4. Claude Code enforcement levers, and the case against multi-agent
- **Hooks** [16]:
  - A Stop hook blocks with exit code 2 or `{"decision":"block","reason":...}`. The reason becomes Claude's next instruction.
  - Check `stop_hook_active` to avoid looping forever on a condition that never resolves. After 8 consecutive blocks Claude Code ends the turn anyway. The cap resets when Claude calls a tool and can be raised with `CLAUDE_CODE_STOP_HOOK_BLOCK_CAP`.
  - SubagentStop receives `last_assistant_message`. The docs recommend it over the transcript file, which may lag.
  - A Stop hook in a subagent's frontmatter is converted to SubagentStop and runs only while that subagent is active [16][12]. This settles last run's open question.
  - There are now five hook types: `command`, `http`, `mcp_tool`, `prompt` and `agent`. The default timeout is 30s for `prompt` hooks and 60s for `agent` hooks.
- **Skills** [17]:
  - Keep SKILL.md under 500 lines.
  - Bundled `scripts/` run without being loaded into context.
  - `allowed-tools` only pre-approves tools. It does not restrict them.
  - Skill frontmatter can declare hooks that persist for the session.
- **WebFetch** truncates long pages at about 100k characters and summarizes them with a small model. Several researchers hit this on the hooks, skills and arXiv pages this run. The API web fetch tool cannot render JavaScript [18]. No official limits page for Claude Code's WebFetch was found.
- **Criticism:**
  - Cognition argued in 2025 that parallel agents make conflicting implicit decisions, and offered examples but no benchmarks [19].
  - Cognition's 2026 follow-up narrows this. Multi-agent works when writes stay single-threaded and extra agents add intelligence, not actions [20]. A clean-context code reviewer found about 2 bugs per PR [20]. Unstructured swarms are "mostly a distraction" [20].
  - Tran and Kiela found single agents match or beat multi-agent systems at equal thinking-token budgets on multi-hop reasoning [22]. Breadth web research, where parallel agents add context, was not tested.
  - MAST analysed 1,642 traces and found 14 failure modes [21]. The largest were step repetition, reasoning-action mismatch and not knowing when to stop [21]. Adding an objective verification step improved one system by 15.6% [21]. The authors note that verifiers often check only surface properties [21].
  - "Why Your Deep Research Agent Fails?" names four hallucination types: grounding, intent, noise and propagation [23]. It also describes an anchor effect: over-reliance on evidence retrieved early [23]. It recommends auditing the whole plan-search-summarize trajectory, not only the final report [23].
- Confidence: high. All of these were re-read this run, though [21] and [23] only partly because of truncation, and [22] at abstract level.

### Ranked backlog for `/upgrade-engine`
Ranked by expected quality gain per effort. This ranking is my synthesis of the findings above.
- *(done in v1.1.0)* Tag sources `read` / `snippet-only`, and keep snippet-only claims out of the Summary.
1. **Evidence quotes + verifier on the synthesized report.** Researchers return a short evidence quote and URL per claim. A fresh-context, read-only `verifier` re-fetches the claims in the draft report and flags unsupported ones before saving [5][9][20][27]. Calibrate its strictness on about 10 hand-checked claims [26].
2. **Benchmark set + independent judge.** Use 3-5 fixed topics, a judge prompt with the 5-criterion rubric, several trials per topic, and blind A/B for engine versions [1][2][3].
3. **Delegation template + effort tiers.** A fixed delegation template (objective, format, sources, boundaries, budget), tiered sub-question counts, broad-then-narrow search, and `maxTurns` on the researcher [1][12][15].
4. **Hooks.** A Stop hook that blocks until `check.ps1` passes, and a SubagentStop hook (a Stop hook in the researcher's frontmatter) that rejects output without tagged, dated sources [12][16].
5. **URL liveness script.** A separate `scripts/check-urls.ps1`, kept out of the offline done-check [10].
6. **Model/effort experiment.** Run the researcher on sonnet vs opus, or at higher `effort`, and compare on the benchmark set [1][12].

## Where sources disagree
- **Does multi-agent help?** Anthropic reports a 90.2% gain on its internal research eval [1], while critics find little or no gain at equal budget [19][22]. The tasks differ: broad web research versus multi-hop reasoning. Both camps now endorse read-only helpers with a single writer [15][20]. I trust Anthropic for this use case, with the caveat that its gain is confounded by extra token spend [1].
- **How accurate are citations?** Estimates range from 24-77% [9] and 40-80% [8] up to 78-94% [5]. Verifier strictness alone moves the rate several-fold [26], so treat these as relative comparisons, not absolute rates.
- **How many subagents?** Anthropic's rules allow 10+ for complex research [1], but its 2026 guidance says to start simple [15], and Claude Code's limit of 20 is a ceiling, not a target [12].
- **Verbosity bias in judges:** some benchmark papers say judges are swayed by length, while a 2026 audit says the effect is small in newer judges (unverified: snippet only) [31]. It is safest to control for report length.

## Open questions
- No source measured how much a verifier reduces unsupported claims in a finished report. It has to be measured locally.
- Whether the 8-block cap applies the same way to SubagentStop is not stated in the docs [16].
- Claude Code's WebFetch limits (summarizer, truncation) are not officially documented. They come from observation in this run and the last one.
- Per-system DeepTRACE numbers and the full text of [22] were not read.
- The ResearchRubrics, DEER and judge-reliability numbers come from search snippets only [29][30][31][32][33].
- Claude Code subagent token cost per run is still unmeasured.

## What changed since last run
The last run was the same day (2026-11-26). This run re-read the cited pages under engine v1.1.0's read/snippet-only rule, and that surfaced corrections:
- **Corrected:** the claim that OpenAI's system card warns that polished reports overstate reliability is not on the page [11]. It was removed.
- **Corrected:** the claim that OpenAI's Evals platform is being deprecated is not on the agent-evals page [4]. It was removed.
- **Corrected:** clarify-then-rewrite comes from OpenAI's archived cookbook [24], not the deep-research guide [13].
- **Corrected:** claim-vs-source accuracy is 24.4-76.8% across 14 models, not 39-77% [9]. The "~42% drop" is an average over two frontier models [9].
- **Corrected:** the Claude multi-agent blog is dated 2026-01-23 [15].
- **New:** verifier strictness drives the measured error rate (3% to 18%) [26]. Most report errors enter at the orchestrator [27].
- **New:** Gemini's `collaborative_planning` plan-approval loop [14]. Anthropic's "split by context boundary, not role" rule [15].
- **New:** a frontmatter Stop hook becomes SubagentStop, which settles last run's open question [16][12]. There are now five hook types, and the block cap is configurable [16]. Subagents can nest 3 deep by default [12].
- **New:** MAST failure-mode rates and the 15.6% verification gain [21]. The PING taxonomy and anchor effect [23]. Rubric and judge-reliability work, low confidence [29]-[33].
- Previously snippet-only sources that were now read: [4][5][6][11][13][14][15][21][23].
