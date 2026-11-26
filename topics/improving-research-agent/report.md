# How to improve this research agent
**Engine:** v1.2.0 · **Run:** 2026-11-26 · **Type:** update

## Summary
- **The biggest quality gap is still checking that each claim matches its source, not just that the link works.** In one 14-model study, links worked in over 94% of cases for 12 models, but the cited page supported the claim only 24-77% of the time [9]. DeepTRACE's per-system table shows the same gap: citation accuracy ranges from 31% to 79% across deep-research and search systems [8].
- **There is now direct evidence that a verifier step helps, but also that verifiers are noisy.** In one ablation, removing the Verifier dropped citation accuracy from 88% to 30% [34]. A legal-research benchmark found that checking what a citation says beats checking only that it exists [35]. On the other hand, verifiers disagree with each other several-fold [26] and can raise many false alarms [36]. So add a fresh-context verifier on the synthesized report, calibrate it on a few hand-checked claims, and treat its flags as prompts for review, not automatic deletions [26][27][36].
- **Replace the self-score with an independent judge, run more than once.** Anthropic used one LLM-judge call scoring five criteria on about 20 queries [1], and recommends 20-50 tasks from real failures with several trials each [2]. Judges are unreliable on single runs: pairwise verdicts flip about 14% of the time [31], temperature-0 judges still flip about 5% of items [33], and the best judges catch under 55% of known research-agent failures [39]. Use both answer orders, short human-written rubric items and 3+ repeats on close calls [29][31][33].
- **Use Claude Code hooks to enforce checks instead of just asking for them.** A Stop hook can block the run until a check passes, and a Stop hook in the researcher's frontmatter becomes a SubagentStop hook that can bounce incomplete output back [16][12]. After 8 consecutive blocks on Stop, Claude Code ends the turn, so the block message must say exactly what to fix [16].
- **Keep the current shape: read-only researchers, disjoint scopes, one writer.** Anthropic's 2026 guidance says to start simple and split work by context boundary [15]. Cognition now endorses one writer plus clean-context reviewers [20]. Sharing findings between researchers mid-run is risky: one study found it pushes agents into early wrong consensus [42]. So split by scope in the brief and deduplicate at synthesis [1][42].

## Findings

### 1. Orchestration: planning, fan-out and synthesis
- Anthropic's research system uses an orchestrator-worker pattern [1]. A lead agent plans, launches parallel subagents and synthesizes the results, then a separate CitationAgent places citations [1]. The lead saves its plan to memory early, so the plan survives context truncation [1]. This engine matches all but the citation pass.
- Effort-scaling rules are written into the lead prompt because agents misjudge effort [1]:
  - Simple fact-finding: 1 agent, about 3-10 tool calls.
  - Direct comparisons: 2-4 subagents with about 10-15 calls each.
  - Complex research: more than 10 subagents with clearly divided responsibilities.
  Early versions spawned about 50 subagents for simple queries [1]. The current SKILL.md always asks for 3-5 sub-questions.
- Each delegation needs an objective, an output format, tool and source guidance, and clear boundaries [1]. In Anthropic's example, a vague brief led two subagents to duplicate the same research [1]. Anthropic's 2026 guidance adds three rules [15]:
  - Split work by context boundary, not by role.
  - Have subagents return compact summaries.
  - Give a verification subagent only the artifact, the criteria and its tools, and guard it against declaring "early victory".
- **New this run: avoiding re-reading the same sources.** No vendor documents a shared "already-read" cache. Anthropic's only documented fix is explicit boundaries in the brief [1]. Two 2026 preprints pull in opposite directions:
  - DeLM uses a shared task queue so agents don't pick the same work. It beat Claude Code's native subagents on coding benchmarks [41].
  - ArcticSwarm found that agents who read each other's findings converge early on wrong answers. Keeping findings separate until a gathering point was worth 3.8 accuracy points on BrowseComp-Plus [42].
  Both are single preprints on different tasks. The safer default for this engine is disjoint scopes in the brief plus deduplication at synthesis. A shared read-URL list could save tokens, but it may make researchers' errors more alike (my synthesis).
- Multi-agent costs more: about 15x the tokens of a chat [1], and 3-10x a single agent [15]. These use different baselines, so they don't conflict.
- Plan checks before the expensive fan-out are standard:
  - Gemini's Deep Research has a `collaborative_planning` mode [14].
  - OpenAI's archived cookbook has a clarify-then-rewrite chain [24].
  - NVIDIA's AI-Q blueprint has optional plan approval with a limited number of revisions before it auto-approves (unverified: snippet only) [52].
  This engine's brief step already covers clarification. An optional "approve the sub-questions" pause would add the plan check.
- Claude Code subagent settings that matter here [12]:
  - `maxTurns` caps a runaway researcher, and its output is marked partial.
  - `effort` (low to max) overrides the session effort. `model` sets cost.
  - Up to 20 subagents run at once by default.
  - Subagents can nest 3 levels deep unless `Agent` is left out of `tools`. This engine's researcher cannot nest.
  - **New:** unknown frontmatter fields are silently ignored, so a typo fails quietly.
  - **New:** subagents see no conversation history, so every constraint must be in the brief.
- Confidence: high for [1][12][15]. Low to medium for the overlap preprints [41][42].

### 2. Citation faithfulness and verification
- Measured error rates come from different papers with different judges, so they are not comparable across papers [26]:
  - **DeepTRACE, per-system numbers (new this run)** [8]. Citation accuracy:
    - GPT-5 deep research: 79.1%
    - YouChat deep research: 72.3%
    - Copilot Think Deeper: 62.1%
    - Perplexity deep research: 58.0%
    - Gemini deep research: 50.3%
    - GPT-5 plain web search: 31.4%
    Unsupported statements vary independently of accuracy: 12.5% for GPT-5 deep research and 97.5% for Perplexity deep research [8]. The table was read through WebFetch's summary, and the paper's text gives 40.3% for Gemini against 50.3% in the table. Medium confidence.
  - "Cited but Not Verified": link validity above 94% for 12 of 14 models, but claim-vs-source accuracy only 24.4-76.8%, and support fell as tool calls rose [9].
  - Rao et al.: 3-13% of URLs fabricated. Their urlhealth liveness tool cut non-resolving URLs to under 1%, for example from 4.9% to 0.8% for Claude Sonnet 4.5 [10]. It fixes link existence only.
  - DeepResearch Bench's FACT judge gave 78-94% accuracy across commercial systems, using a lenient binary judge [5].
- FACT is a ready template for a verifier: extract statement-URL pairs, fetch each page, and judge whether it supports the statement [5].
- **New: measured verifier effects.**
  - In the Ptah harness on DeepResearch Bench, removing the Verifier dropped citation accuracy from 87.5% to 30.3% [34]. Caveats:
    - Only 68 tasks finished without the Verifier.
    - The Verifier also more than doubled search calls.
    - The authors tested their own system with an automated metric.
    Treat this as an upper bound.
  - LegalCiteTrust: checking only that citations exist raised Trust from 0.743 to 0.813. A full check of existence, fidelity and applicability reached 0.888 [35]. But evidence support fell from 0.486 to 0.422, because the reviser removed claims instead of fixing them [35].
- **New: counter-evidence about verifiers.**
  - Verifier strictness alone moved the unsupported rate from about 3% to 18% on the same outputs [26]. Verifiers agreed on only 0.27-0.30 of negatives [26].
  - HALLMARK: false positives, not missed errors, limit deployment [36]. Verifier false-positive rates ranged from 4% to 70% [36]. When 2% of citations are bad, even the best verifiers raise 6-10 flags per real error [36]. The authors recommend human review of flags [36].
  - Using the same general LLM as generator and verifier did worse than a dedicated checker (unverified: snippet only) [37].
- Where to aim the verifier: most final-report errors in one audited system entered at the orchestrator, the agent that writes the report [27]. That points at the synthesis step [27].
- Anthropic's Citations API returns supporting passages for documents passed to the API, but not through Claude Code's WebFetch [7]. The usable idea is to have researchers return a short evidence quote per claim. No isolated test of that rule was found.
- Confidence: high that claim-level checking is the main gap [8][9][10][26]. Medium that a verifier helps [34][35]. High that it needs calibration and human review of its flags [26][36].

### 3. Evaluating output and improving over time
- Anthropic graded its research system with one LLM-judge call on five criteria, and about 20 queries were enough to show large effects [1].
- Anthropic's 2026 eval guidance [2]:
  - Mix code graders, model graders and human review.
  - Start with 20-50 tasks drawn from real failures.
  - Track pass@k or pass^k.
  - Graduate capability evals into a regression suite.
  - Run several trials in clean environments.
- Anthropic's skill-creator has a benchmark mode, a blind comparator and fresh-context evals [3]. OpenAI recommends trace grading [4]. BrowseComp-Plus uses a fixed corpus for reproducibility [6].
- **Now confirmed (previously snippet only):**
  - ResearchRubrics: best systems met under 68% of 2,593 rubric criteria across 101 prompts [29].
    - Judge-human agreement is moderate: macro F1 0.72-0.76 for binary grading, 0.53-0.57 for ternary [29].
    - Short human-written criteria raised agreement by 2-4 points. Verbose LLM-expanded rubrics cut it by 15-20 points [29].
  - DEER: LLM judges may miss errors that need domain expertise. DEER adds expert guidance per task [30]. The abstract gives no judge-accuracy numbers [30].
- **Judge reliability, now with titles and numbers:**
  - "The Coin Flip Judge?" [31]:
    - Pairwise verdicts flipped 13.6% of the time on average.
    - One judge chose position A 72% of the time.
    - Rewording the prompt template changed the majority verdict in 25% of cases.
    - About 11 trials were needed to recover the 50-trial verdict.
    The tested judges were small GPT models, so medium confidence.
  - "Pinned and Still Unstable": temperature-0 judges flipped about 5% of items on re-runs, and about 40% of close calls [33]. The authors recommend re-running the judge, reporting intervals, and using two judges from different model families [33].
  - REFLECT: the best LLM judges reached under 55% accuracy at spotting labelled failures in research-agent outputs. They were weakest on evidence verification [39].
  - The "Reliability without Validity" preprint [32], cited last run, was **withdrawn by arXiv on 2026-11-03**. Its numbers are no longer used.
- Practical upshot for this engine (my synthesis of [2][29][31][33]):
  - Keep a small fixed topic set.
  - Score paired runs on the same topics.
  - Judge A/B in both orders.
  - Repeat close calls 3 or more times.
  - Spot-check the judge yourself, especially on citations.
  - Expect a small set to detect only large changes [33].
- Confidence: high for [1][2][3][29]. Medium for [31][33][39], which were read at abstract level.

### 4. Claude Code enforcement levers, and the case against multi-agent
- **Hooks** [16]:
  - Stop and SubagentStop block with exit code 2 or `{"decision":"block","reason":...}`. On SubagentStop, the reason goes to the subagent as its next instruction.
  - Check `stop_hook_active` to avoid infinite loops. After 8 consecutive continuations, Claude Code ends the turn anyway. The cap resets when Claude calls a tool and can be raised with `CLAUDE_CODE_STOP_HOOK_BLOCK_CAP`.
  - **Still open:** the docs don't say whether the cap applies to SubagentStop. A hook should give up on its own after a few retries.
  - A Stop hook in a subagent's frontmatter becomes SubagentStop [16][12].
  - Five handler types exist. A `prompt` hook can return `{"ok": false, "reason": ...}`. An experimental `agent` hook can read files for up to 50 turns. Either could check a report for tagged sources.
  - **New:** to pass context back to the parent after a subagent returns, the docs recommend a PostToolUse hook on the `Agent` tool rather than SubagentStop.
- **Skills** [17]: keep SKILL.md under 500 lines. Bundled scripts run without being loaded. `allowed-tools` pre-approves tools but doesn't restrict them.
- **WebFetch, now partly documented:**
  - The official tools reference says that for most pages Claude doesn't see the full text. A separate model call reads the page and answers Claude's question about it [44].
  - The ~100k-character truncation is not in the docs [44]. A GitHub issue asks for it to be documented (unverified: snippet only) [45].
  - The tool itself reports which character range it covered and accepts an `offset` to read further. A researcher used this to reach the Stop section at 200k+ characters this run [16].
- **Criticism:**
  - Cognition's 2025 critique [19] narrowed in 2026 to "single-threaded writes, clean-context reviewers" [20].
  - Tran and Kiela, full text now read: at equal thinking-token budget, single agents matched or beat multi-agent on multi-hop reasoning [22]. Multi-agent only caught up when context was heavily corrupted [22]. Breadth web research was not tested.
  - **New:** "The Collaboration Tax" (EMNLP 2026) measured losses from decentralised agent teams across 32 tasks and 11 models [43]. Agents made ungrounded claims, failed to ask, failed to integrate, and accepted answers without checking [43]. The loss shrinks with model capability, and a prompt fix recovers much of it [43].
  - MAST: 14 failure modes; adding verification improved one system by 15.6% [21].
  - "Why Your Deep Research Agent Fails?": early hallucinations propagate through the pipeline, and the authors recommend auditing the whole trajectory [23].
  - DRIFT localises errors in individual spans across 2,790 trajectories, arguing that final-answer scoring can't show which step failed (unverified: snippet only) [48].
  - DEFT lists 14 deep-research failure modes (unverified: snippet only) [49].
  - LiveResearchBench finds that most systems collect information rather than reason over it (unverified: snippet only) [50].
- Confidence: high for hooks and WebFetch docs [16][44]. Medium for [22][43]. Low for [48]-[50].

### Ranked backlog for `/upgrade-engine`
Ranked by expected quality gain per effort. This ranking is my synthesis of the findings above.
- *(done in v1.1.0)* Tag sources `read` / `snippet-only`.
- *(done in v1.2.0)* Researcher output format (one source per line) and long-page handling with `offset`.
1. **Evidence quotes + verifier on the synthesized report.** Researchers return a short evidence quote per claim. A fresh-context, read-only `verifier` re-fetches claims in the draft and flags unsupported ones [5][27][34][35]. Calibrate it on about 10 hand-checked claims, and show flags rather than auto-deleting, because of false positives [26][36].
2. **Benchmark set + independent judge.** Use 3-5 fixed topics with short human-written rubric items. Judge each A/B in both orders with 3 repeats, and spot-check the judge yourself [1][2][29][31][33].
3. **Delegation template + effort tiers.** A fixed brief (objective, format, sources, boundaries, budget) with disjoint scopes, tiered sub-question counts and `maxTurns` [1][12][15][42].
4. **Hooks.** A Stop hook that blocks until `check.ps1` passes. A SubagentStop hook that rejects untagged sources and gives up after a few retries [12][16].
5. **URL liveness script.** A separate `scripts/check-urls.ps1` [10].
6. **Model/effort experiment** on the benchmark set [1][12].

## Where sources disagree
- **Does multi-agent help?** Anthropic reports a 90.2% gain on breadth research [1]. Critics find no gain at equal budget on reasoning tasks [22] and a measurable coordination loss [43]. Both camps endorse read-only helpers with a single writer [15][20]. For breadth web research I trust Anthropic, with the caveat that its gain includes extra token spend [1].
- **Do verifiers fix reports?** Ptah shows +57 points [34], but against a weak baseline. LegalCiteTrust shows a moderate gain that cost some evidence [35]. HALLMARK and the conformal-guard paper show verifiers are noisy and raise many false alarms [26][36]. I expect a real but smaller gain, measured locally.
- **Share findings between researchers?** DeLM says shared context helps [41]. ArcticSwarm says it causes early wrong consensus [42]. They tested different tasks.
- **How accurate are citations?** Estimates span 24-77% [9], 31-79% [8] and 78-94% [5], depending on the judge [26]. Treat them as relative.
- **Position bias in judges:** one study finds it large for one judge [31]. A conference paper calls it item-specific and large (unverified: snippet only) [40]. Measure it with both orders rather than trusting either.

## Open questions
- No controlled, human-labelled before/after study of a verifier on finished reports. Ptah and LegalCiteTrust use automated metrics [34][35].
- Whether the 8-block cap applies to SubagentStop. Only a live test can settle it [16].
- WebFetch's truncation limit and summarizer model are not documented [44].
- DEER judge-accuracy numbers, and full texts of [31][33][39], were not read.
- Whether background subagents keep WebSearch/WebFetch: the docs say background subagents get a smaller tool set without listing it [12].
- Claude Code subagent token cost per run is still unmeasured.

## What changed since last run
The last run was the same day (2026-11-26, engine v1.1.0). This run used engine v1.2.0.
- **Corrected:** "Reliability without Validity" [32] was withdrawn by arXiv on 2026-11-03. Its claims (including "verbosity bias is small") were removed.
- **Confirmed (were snippet-only):** ResearchRubrics <68% [29], the DEER judge caveat [30], and the judge-reliability numbers with titles [31][33].
- **New:** DeepTRACE per-system table [8]. Ptah verifier ablation [34]. LegalCiteTrust [35]. HALLMARK false-positive limits [36]. REFLECT judge accuracy <55% [39].
- **New:** source-overlap evidence (DeLM vs ArcticSwarm) [41][42]. Collaboration Tax [43]. Tran & Kiela full text [22].
- **New:** official WebFetch docs confirm separate-model summarization [44]. The `offset` workaround for long pages [16]. PostToolUse on `Agent` for passing context back [16].
- **Dropped from the Summary:** the 84.7% orchestrator figure, which is still in Findings [27]. The 3-10x / 15x cost figures, also still in Findings.
- Previously snippet-only sources that were now read: [29][30][31][33].
