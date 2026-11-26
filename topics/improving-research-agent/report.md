# How to improve this research agent
**Engine:** v1.0.0 · **Run:** 2026-11-26 · **Type:** new

## Summary
- **The biggest quality gap is checking that each claim matches its source, not just that the link works.** In studies of AI research tools, links are usually valid but the cited page supports the claim only 39-77% of the time [9], and citation accuracy ranges 40-80% across deep-research systems [8]. Add a separate verifier step, run in a fresh context, that re-reads each cited page against its claim, as Anthropic's CitationAgent and the FACT benchmark method do [1][5][20].
- **Replace the self-score with an independent judge plus a small fixed benchmark set.** Anthropic recommends a single LLM-judge call. It scores accuracy, citation accuracy, completeness, source quality and efficiency, and is run against about 20 real queries [1]. Re-run the same set after every engine change to catch regressions, and run each topic more than once because results vary [2][3].
- **Tighten what the orchestrator gives each subagent, and scale the effort.** Every delegation should state an objective, an output format, source guidance and boundaries. Researchers should search broad first, then narrow. The number of subagents should follow topic complexity, not a fixed 3-5 [1][12].
- **Use Claude Code hooks to enforce checks instead of just asking for them.** A Stop hook can block the run from finishing until a check passes [16]. A SubagentStop hook can bounce a researcher's report back for fixing when it lacks sources [16]. A `prompt` or `agent` hook can act as a cheap built-in judge [16].
- **Keep the current shape: read-only researchers and one writer. Don't add more agents for the sake of it.** Critics show that multi-agent gains often shrink at equal token budget [19][22]. Even critics agree that read-only subagents plus a clean-context reviewer work well [20]. Multi-agent runs cost about 15x the tokens of a chat, so log cost per run [1].

## Findings

### 1. Orchestration: planning, fan-out and synthesis
- Anthropic's research system uses an orchestrator-worker pattern [1]. A lead agent plans, launches parallel subagents and synthesizes the results, then a separate CitationAgent attaches sources to claims [1]. This engine already matches the first three steps. It lacks the citation pass.
- Effort-scaling rules go in the lead prompt [1]:
  - Simple fact-finding: 1 agent, about 3-10 tool calls.
  - Comparisons: 2-4 subagents with about 10-15 calls each.
  - Complex research: more than 10 subagents with clearly divided tasks.
  Without such rules, early versions spawned about 50 subagents for simple queries [1]. The current SKILL.md always asks for 3-5 sub-questions. A tier rule would cut cost on small topics and add depth on big ones.
- Vague subagent tasks caused duplicated searches and gaps [1]. Each delegation needs an objective, an output format, tool and source guidance, and clear boundaries [1].
- Claude Code subagents do not see the conversation, so the delegation message must be self-contained [12]. They see only their system prompt, the delegation message, CLAUDE.md and a git status snapshot [12].
- Researchers should start with short, broad queries and then narrow [1]. They should be told explicitly to prefer primary sources over SEO content farms, because early agents favoured content farms [1].
- The lead should judge the returned findings and launch a second round only for named gaps [1]. It should not keep searching once it has enough, because agents chasing nonexistent sources was a documented failure [1].
- OpenAI's deep-research models expect a fully formed prompt and do not ask questions [13]. OpenAI recommends a clarify-then-rewrite step first [13], and Gemini offers a review-and-approve-the-plan mode before research starts [14]. The engine's brief step already covers this. An optional "approve the sub-questions" pause would add Gemini's plan check.
- Claude Code knobs per subagent [12]:
  - `maxTurns` caps a runaway researcher.
  - `effort` (low to max) sets thinking depth.
  - `model` picks opus, sonnet or haiku.
  - The default concurrency limit is 20 [12]. Anthropic's own practice is 3-5 parallel subagents per wave [1].
- Confidence: high for the Anthropic items, which come from a primary source read by four researchers. Medium for the OpenAI and Gemini items, which were partly seen via search summaries.

### 2. Citation faithfulness and source quality
- Measured error rates (all preprints or papers, with different models and benchmarks, so the numbers are not directly comparable):
  - DeepTRACE found citation accuracy of 40-80% across generative search and deep-research systems, with one-sided answers on debate questions [8].
  - "Cited but Not Verified" found link validity above 94% even for the best models, but claim-vs-source accuracy of only 39-77% [9]. In the same study, accuracy fell about 42% as tool calls rose from 2 to 150 [9]. More searching did not make citations more accurate.
  - Rao et al. found 3-13% of cited URLs were fabricated and 5-18% did not resolve, with deep-research agents among the worst [10]. A simple URL-liveness check tool cut non-resolving URLs 6-79x, to under 1% [10].
- What this means for the engine: `check.ps1` confirms each [n] is listed, but not that the URL exists or supports the claim. A liveness check catches fabricated links cheaply [10]. Unsupported claims behind real links are the larger failure [9], and catching them needs a model to re-read the source [5][9].
- The FACT method in DeepResearch Bench is a ready template for that verifier step [5]. It extracts each statement-URL pair, fetches the page and judges whether the page supports the statement [5].
- Anthropic's Citations API returns guaranteed-valid quote spans from documents you pass in [7]. It is an API feature, not available to WebFetch inside Claude Code. A valid span still does not prove the claim follows from it [7]. The usable idea here is to make researchers return a short evidence quote per claim, so a verifier can check it.
- OpenAI's own system card warns that polished, cited reports can look more reliable than they are [11].
- Confidence: high that claim-level checking is the main gap, since three independent studies agree [8][9][10]. Low on how much a verifier step actually reduces errors, because no source measured that.

### 3. Evaluating output and improving over time
- Anthropic graded its research system with one LLM-judge call [1]. The call returned a 0-1 score plus pass/fail on factual accuracy, citation accuracy, completeness, source quality and tool efficiency [1]. This was the most consistent setup and the closest to human judgment [1].
- Start small: about 20 real queries were enough to show the large effects of early prompt changes [1]. Anthropic's 2026 guidance says 20-50 tasks drawn from real failures is enough to start [2].
- Grader types and how to use them [2]:
  - Code graders (like `check.ps1`) are cheap and reproducible but brittle.
  - Model graders are flexible but need calibration against humans.
  - Human review is the gold standard.
  - Use all three, and grade outcomes rather than exact steps.
- Regression suites should pass close to 100% [2]. Capability evals start low and "graduate" into the regression suite [2]. Results vary run to run, so run each task several times and track pass^k (all k runs pass) when consistency matters [2].
- Humans caught failures the judge missed, such as a bias toward SEO content farms [1]. The current self-scored checklist cannot catch that kind of problem, because the same model grades its own work.
- Anthropic's skill-creator has three features this engine could copy [3]:
  - A benchmark mode that tracks pass rate, time and tokens across skill versions.
  - Blind A/B comparisons between the old and new skill version.
  - Running each eval in a clean context.
- The fixed-corpus idea from BrowseComp-Plus helps make comparisons repeatable [6]. Freezing the sources of a benchmark topic would separate search luck from synthesis quality.
- OpenAI recommends grading full traces when debugging, as part of an "evaluation flywheel" (find failures, turn them into evals, improve) [4]. Its Evals platform is marked as being deprecated, so copy the ideas rather than the tooling [4].
- Confidence: high for the Anthropic material [1][2][3]. Medium for OpenAI [4] and the benchmarks [5][6], which were seen via search summaries.

### 4. Claude Code enforcement levers, and the case against multi-agent
- **Hooks** [16]:
  - A Stop hook can return `{"decision":"block","reason":...}` or exit with code 2, which forces Claude to keep working.
  - The `stop_hook_active` field prevents infinite loops, and Claude Code overrides the block after 8 consecutive blocks.
  - SubagentStop receives the subagent's `last_assistant_message`, so a script can check a researcher's report format and send it back with a reason.
  - Hook types include `command`, `prompt` (a single-turn LLM judge) and `agent` (an experimental verifier with read tools).
- Skills can bundle scripts that run without loading into context, and skill frontmatter can declare hooks [17]. Anthropic advises keeping SKILL.md under 500 lines and moving detail into linked files [17].
- WebFetch is lossy. The API version cannot render JavaScript pages and caches results [18]. In this run, Claude Code's WebFetch returned a summary and truncated large pages at 100k characters, so researchers may cite details they never saw in full.
- **Criticism:**
  - Cognition argues that parallel agents make conflicting implicit decisions and recommends a single-threaded agent by default [19].
  - Cognition's 2026 follow-up narrows this. Read-only subagents behave like tool calls, and reviewer loops with a clean context work, while parallel writers still fail [20].
  - Stanford researchers found single agents matched or beat multi-agent systems at an equal thinking-token budget on multi-hop reasoning [22]. They attribute the gap to information lost in summaries.
  - The MAST study catalogued 14 failure modes and attributes most failures to system design [21].
  - Planning errors and intermediate hallucinations compound and slip past end-to-end checks [23].
- Anthropic reports a 90.2% gain for multi-agent over single-agent on its internal research eval [1]. It also says token usage explains about 80% of performance variance, and multi-agent runs use about 15x chat tokens [1]. Anthropic's 2026 guidance says to start with the simplest pattern that works [15].
- Confidence: high for the hook and subagent mechanics, which come from the official docs [12][16]. Medium for the criticism, because several papers were read as abstracts only [21][22][23].

### Ranked backlog for `/upgrade-engine`
Ranked by expected quality gain per effort. This ranking is my synthesis of the findings above.
1. **Evidence quotes + verifier pass.** Researchers return a short evidence quote and URL per claim. A `verifier` subagent (fresh context, read-only) re-fetches a sample of the claims and flags unsupported ones before the report is saved [1][5][9][20].
2. **Benchmark topics + independent judge.** Add 3-5 fixed benchmark topics under `engine/bench/` and a judge prompt with the 5-criterion rubric [1][2]. Log judge score, tokens and time per engine version in `runs.md` [3].
3. **Delegation template + effort tiers.** Add a fixed delegation template to SKILL.md (objective, format, sources, boundaries, budget), tiered sub-question counts, broad-then-narrow search and source-quality heuristics. Set `maxTurns` on the researcher [1][12].
4. **Hooks.** A Stop hook that blocks until `check.ps1` passes (already in `ideas.md`), and a SubagentStop hook that rejects researcher output without sources or dates [16].
5. **URL liveness script.** A separate `scripts/check-urls.ps1` that flags dead or fabricated links [10]. Keep it out of the offline done-check.
6. **Model/effort experiment.** Compare researcher on sonnet vs opus, or a higher `effort`, using the benchmark from item 2 [1][12].

## Where sources disagree
- **Does multi-agent help?** Anthropic reports a large gain on research tasks [1], but the critics find gains small or gone at equal budget [19][21][22]. The tasks differ: broad web research parallelizes well, while the critics mostly studied coding and multi-hop reasoning. Both camps endorse read-only subagents with a single writer [15][20], which is this engine's design. I trust Anthropic for this use case, with the caveat that its eval is internal and confounded by extra token spend [1].
- **How often are links broken?** One study found link validity above 94% [9], another found 5-18% of URLs not resolving [10]. They used different models, domains and definitions. Both agree that whether the claim is supported matters more than whether the link exists [9][10].
- **One judge or two?** Anthropic uses one judge call covering all criteria [1]. DeepResearch Bench separates report quality (RACE) from per-claim citation support (FACT) [5]. These serve different purposes, so use both: an overall judge plus a claim-level verifier.
- **How many subagents?** Claude Code allows 20 concurrent subagents [12], but Anthropic used 3-5 per wave [1] and its later guidance says to start simple [15]. Follow the guidance, not the limit.

## Open questions
- No source measured how much a verifier or claim-checking step reduces unsupported claims. The effect has to be measured locally with the benchmark set.
- It is unconfirmed whether a `Stop` hook declared in subagent frontmatter acts as SubagentStop. Test this before relying on it.
- Claude Code's own WebFetch limits (summarization model, truncation, JS rendering) are not documented in the sources read. The limits above come from the API tool and one observation in this run.
- There is no official figure for the token cost of a Claude Code subagent run. Measure it per run.
- Several sources were seen only via search summaries or abstracts: OpenAI [4][11][13], Gemini [14], DeepResearch Bench [5], BrowseComp-Plus [6], MAST [21] and [22][23]. Their details are medium confidence.
- Per-system DeepTRACE numbers were not verified on the primary page [8]. One study's "11-57% citation hallucination" figure came only via a snippet, so it was left out.
