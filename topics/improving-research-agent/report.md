# How to improve this research agent
**Engine:** v1.3.0 · **Run:** 2026-11-26 · **Type:** update

## Summary
- **The biggest quality gap is still checking that each claim matches its source, not just that the link works.** In one 14-model study, links worked in over 94% of cases for 12 models, but the cited page supported the claim only 24-77% of the time [9]. Claim accuracy also fell as agents searched more: GPT-5.4 dropped from 78.6% at 2 tool calls to 16.7% at 150, while link and relevance metrics stayed above 92% [9]. DeepTRACE shows the same gap, with citation accuracy from 31% to 79% across systems [8].
- **A claim-level verifier can work, but it is costly and noisy, so use it as a reviewer, not a judge.** In one ablation, removing the Verifier dropped citation accuracy from 88% to 30% [34]. A strong agentic verifier reached 83-87% accuracy, but at about $1.16 per claim [38]. A cheap structured verifier agreed with humans on only 46% of 50 citations [60], and verifiers disagree several-fold on what to flag [26][36]. So check a sample of key claims with a fresh-context verifier, and show its flags for review instead of deleting claims automatically [26][36][60].
- **Replace the self-score with an independent judge, run more than once.** Anthropic used one LLM-judge call on five criteria over about 20 queries [1], and recommends 20-50 tasks from real failures with several trials each [2]. Judges are unreliable on single runs: pairwise verdicts flipped 13.6% of the time even on simple tasks [31], temperature-0 judges still flipped about 5% of items [33], and the best judges caught under 55% of inserted research-agent failures [39]. Use both answer orders, short human-written rubric items and 3+ repeats on close calls [29][31][33].
- **Use Claude Code hooks to enforce checks instead of just asking for them.** A Stop hook can block the run until a check passes, and a Stop hook in the researcher's frontmatter becomes a SubagentStop hook that can bounce incomplete output back [16][12]. After 8 consecutive blocks on Stop, Claude Code ends the turn anyway, so the block message must say exactly what to fix [16].
- **Keep the current shape: few read-only researchers, disjoint scopes, one writer.** Anthropic's 2026 guidance and its Opus 5 prompting guide both push for fewer subagents, used only for genuinely independent work [15][53]. OpenAI's default cap is 6 parallel subagents [55]. Letting researchers read each other's findings mid-run caused early wrong consensus in one study [42]. So split by scope in the brief and deduplicate at synthesis [1][42][58].

## Findings

### 1. Orchestration: planning, fan-out and synthesis
- Anthropic's research system uses an orchestrator-worker pattern [1]. A lead agent plans, launches parallel subagents and synthesizes the results, then a separate CitationAgent places citations [1]. The lead saves its plan to memory early, so the plan survives context truncation [1]. This engine matches all but the citation pass.
- Effort-scaling rules are written into the lead prompt because agents misjudge effort [1]:
  - Simple fact-finding: 1 agent, about 3-10 tool calls.
  - Direct comparisons: 2-4 subagents with about 10-15 calls each.
  - Complex research: more than 10 subagents with clearly divided responsibilities.
  Early versions spawned about 50 subagents for simple queries [1]. The current SKILL.md always asks for 3-5 sub-questions. This rubric was re-checked this run and is unchanged [1].
- **New: newer guidance pushes towards fewer subagents.**
  - The Opus 5 prompting guide says Opus 5 delegates more readily than earlier models, and that delegation multiplies cost on small tasks [53]. It recommends delegating only large, independent, parallel work and keeping spawn counts low [53].
  - OpenAI's multi-agent API caps parallel subagents at 6 by default and keeps short or dependent tasks in the main agent [55].
  - Prompt rules only steer. The hard limits are settings: spawn depth 3, 20 concurrent subagents, `maxTurns` per subagent and a dollar budget in the SDK [54][12].
- Each delegation needs an objective, an output format, tool and source guidance, and clear boundaries [1]. In Anthropic's example, a vague brief led two subagents to duplicate the same research [1]. No vendor publishes a complete brief template (checked this run for Anthropic, OpenAI and Google) [15][55]. Anthropic's 2026 guidance adds three rules [15]:
  - Split work by context boundary, not by role.
  - Have subagents return compact summaries.
  - Give a verification subagent only the artifact, the criteria and its tools, and guard it against declaring "early victory".
- **New:** a subagent sees only its prompt string plus its own system prompt, so every path, constraint and decision must be in that string [54]. LangChain's Open Deep Research keeps the full scope with the supervisor, has each sub-agent distil its findings, and writes the report in one pass because parallel writing gave disjointed reports [56].
- **Avoiding re-reading the same sources.** No vendor documents a shared "already-read" cache. Anthropic's only documented fix is explicit boundaries in the brief [1]. Preprints pull in different directions:
  - DeLM uses a shared task queue so agents don't pick the same work. It beat Claude Code's native subagents, but on coding benchmarks only [41].
  - ArcticSwarm lets agents post findings without reading each other's. Without that gate, teams kept a wrong first candidate in 32.2% of runs instead of 22.3%, and accuracy dropped 3.8 points on BrowseComp-Plus [42].
  - **New:** Stateless Language Agents names duplicated work as a failure mode and fixes it with a central Advisor that assigns work to parallel Workers [58].
  These are single preprints on different tasks. The safer default for this engine is disjoint scopes assigned by the orchestrator, plus deduplication at synthesis. Passing each researcher a short "already covered by another researcher" list is untested (my synthesis).
- Multi-agent costs more: about 15x the tokens of a chat [1], and 3-10x a single agent [15]. These use different baselines, so they don't conflict.
- Plan checks before the expensive fan-out are standard:
  - Gemini's Deep Research has a `collaborative_planning` mode [14].
  - OpenAI's archived cookbook has a clarify-then-rewrite chain [24].
  - NVIDIA's AI-Q blueprint has optional plan approval with a limited number of revisions (unverified: snippet only) [52].
  This engine's brief step already covers clarification. An optional "approve the sub-questions" pause would add the plan check.
- Claude Code subagent settings that matter here [12]:
  - `maxTurns` caps a runaway researcher, and its output is marked partial.
  - `effort` (low to max) overrides the session effort. `model` sets cost.
  - Unknown frontmatter fields are silently ignored, so a typo fails quietly.
  - **New (answers last run's open question):** background subagents get a reduced tool set that still includes WebFetch, WebSearch and Read, so this engine's researcher works in the background [12].
- Confidence: high for [1][12][15][53][54]. Low to medium for the overlap preprints [41][42][58].

### 2. Citation faithfulness and verification
- Measured error rates come from different papers with different judges, so they are not comparable across papers [26]:
  - DeepTRACE, citation accuracy per system [8]: GPT-5 deep research 79.1%, YouChat 72.3%, Copilot Think Deeper 62.1%, Perplexity 58.0%, Gemini 50.3%, GPT-5 plain web search 31.4%. Unsupported statements vary independently: 12.5% for GPT-5 deep research and 97.5% for Perplexity [8]. The paper's text gives 40.3% for Gemini against 50.3% in the table. Medium confidence.
  - "Cited but Not Verified": link validity above 94% for 12 of 14 models, but Fact Check accuracy only 24.4-76.8% (Table 1, re-verified this run) [9].
  - **New detail:** in the same paper, claim accuracy falls as tool calls rise. GPT-5.4 went from 78.6% at 2 calls to 16.7% at 150, and Claude Opus 4.6 from 80.0% to 57.9% [9]. Link and relevance metrics stayed above 92% [9]. Deeper searching can make claims worse while surface checks look fine.
  - Rao et al.: 3-13% of URLs fabricated, and the urlhealth liveness tool cut non-resolving URLs to under 1% [10]. It fixes link existence only.
  - DeepResearch Bench's FACT judge gave 78-94% accuracy, using a lenient binary judge [5].
- FACT is a ready template for a verifier: extract statement-URL pairs, fetch each page, and judge whether it supports the statement [5].
- **Measured verifier effects:**
  - Ptah: removing the Verifier dropped citation accuracy from 87.5% to 30.3% [34]. Only 68 tasks finished without it, the Verifier doubled search calls, and the authors tested their own system. Treat this as an upper bound.
  - LegalCiteTrust: full checking raised Trust from 0.743 to 0.888, but evidence support fell from 0.486 to 0.422 because the reviser removed claims instead of fixing them [35].
  - **New:** DeepFact's agentic verifier reached 83.4% accuracy with GPT-4.1 and 87.2% with GPT-5, against 58.5% for the best traditional fact-checker [38]. It cost about $1.16 per claim; cheaper grouped variants reached 76-78% at $0.21-0.30 [38]. Unassisted PhD experts scored only 60.8% on the same claims before audit rounds [38]. On a 20-claim report, a full check would cost about $20 at that rate (my arithmetic).
- **Counter-evidence about verifiers:**
  - Verifier strictness alone moved the unsupported rate from about 3% to 18% on the same outputs, with agreement of only 0.27-0.30 on what to flag [26].
  - HALLMARK: verifier false-positive rates ranged from 4% to 70%, and at a 2% bad-citation rate even the best verifiers raise 6-10 flags per real error [36]. The authors recommend human review of flags [36].
  - **New:** in a pre-registered study, a structured first-stage verifier agreed with blind human labels on only 46% of a 50-citation sample [60]. The same study found that asking for citations raised fabrication from 4.8% to 56.7% after post-training, and that a grader trained on surface citation features preferred the fabricating output 86% of the time [60]. A grader that only counts citations rewards fabrication.
  - Correction systems can damage correct claims (about 6% for edit-based repair) and need both repointing and removal (unverified: snippet only) [62].
- **Evidence quotes per claim:** no test on deep-research reports was found this run either. Older work found quote-first citation reached 95-100% precision (unverified: snippet only; outside the time window) [61]. A human evaluation found post-hoc citation slightly better than generation-time citation, but not in a research-agent setting [59]. So a quote rule is plausible and cheap, but unproven.
- Where to aim the verifier: most final-report errors in one audited system entered at the orchestrator, the agent that writes the report [27].
- Confidence: high that claim-level checking is the main gap [8][9][10][26]. Medium that a verifier helps [34][35][38]. High that it needs sampling, calibration and human review of its flags [26][36][60].

### 3. Evaluating output and improving over time
- Anthropic graded its research system with one LLM-judge call on five criteria, and about 20 queries were enough to show large effects [1].
- Anthropic's 2026 eval guidance [2]: mix code graders, model graders and human review; start with 20-50 tasks drawn from real failures; track pass@k or pass^k; run several trials in clean environments.
- Anthropic's skill-creator has a benchmark mode, a blind comparator and fresh-context evals [3]. OpenAI recommends trace grading [4]. BrowseComp-Plus uses a fixed corpus for reproducibility [6].
- ResearchRubrics: best systems met under 68% of 2,593 rubric criteria [29]. Short human-written criteria raised judge-human agreement by 2-4 points; verbose LLM-expanded rubrics cut it by 15-20 points [29]. DEER adds expert guidance because judges miss expert-level errors [30].
- **Judge reliability, now from full texts:**
  - "The Coin Flip Judge?" (full text read this run) [31]: pairwise verdicts flipped 13.6% of the time on average, up to 56% on single questions. Only two small OpenAI judges were tested, on 29 deliberately close pairs. Position bias was judge-specific: one judge chose the first answer 72% of the time, the other showed no significant bias. Temperature 0 cut flips to 2.8-7.9% but did not remove them. About 11 majority-vote trials matched a 50-trial verdict.
  - "Pinned and Still Unstable": temperature-0 frontier judges flipped about 5% of items on re-runs, about 40% of close calls, with a 40x spread between judges [33]. Overall rankings stayed mostly stable [33].
  - REFLECT (full text read this run) [39]: 472 instances with one inserted failure each, 14 judges including Claude Opus 4.7. The best judge reached under 55%, and judges were weakest on groundedness and faithfulness. Scoring small chunks beat holistic scoring for local errors, sometimes by more than 30 points. Rubrics helped at report level.
  - The "Reliability without Validity" preprint [32] was withdrawn by arXiv on 2026-11-03. Its numbers are not used.
- **New: statistics for small paired comparisons.**
  - For per-item pass/fail on paired runs, the right test is McNemar on the items that changed; treating paired runs as unpaired mis-sizes the needed sample by about 2x [65]. Its results come from large benchmarks [65].
  - Statistics run directly on judge scores inflate false positives in small samples; for under 100 items the evalstats authors suggest correcting the judge with a small human-labelled set (medium-low confidence: abstract only) [66].
  - With one benchmark topic, this engine cannot claim a measured improvement. A score that stays at the maximum (11/11) only shows the change did no visible harm (my synthesis of [2][65]).
- Practical upshot for this engine (my synthesis of [2][29][31][33][39][65]):
  - Grow the fixed benchmark from 1 to 3-5 topics.
  - Score paired runs on the same topics, and judge A/B in both orders.
  - Judge claims in small chunks, not the whole report at once.
  - Repeat close calls 3 or more times, and hand-check a few verdicts yourself.
- Confidence: high for [1][2][3][29][31][39]. Medium for [33][65]. Medium-low for [66].

### 4. Claude Code enforcement levers, and the case against multi-agent
- **Hooks** [16]:
  - Stop and SubagentStop block with exit code 2 or `{"decision":"block","reason":...}`. On SubagentStop, the reason goes to the subagent as its next instruction.
  - Check `stop_hook_active` to avoid infinite loops. After 8 consecutive continuations on Stop, Claude Code ends the turn anyway. The cap resets when Claude calls a tool and can be raised with `CLAUDE_CODE_STOP_HOOK_BLOCK_CAP`.
  - **Still open:** the cap is documented only in the Stop section. The SubagentStop section and the part of the changelog read this run don't mention it [16][67]. A hook should give up on its own after a few retries.
  - **New:** returning `additionalContext` from Stop also keeps the conversation going, under the same protections [16].
  - A Stop hook in a subagent's frontmatter becomes SubagentStop [16][12]. Project agent files need the workspace trust dialog accepted [12].
  - `prompt` hooks run a single Claude evaluation (30 s default). Experimental `agent` hooks can read files to check a condition (60 s default) [16]. Either could check a report for tagged sources.
- **Skills** [17]: keep SKILL.md under 500 lines. Bundled scripts run without being loaded. `allowed-tools` pre-approves tools but doesn't restrict them.
- **WebFetch:**
  - The official tools reference says a separate model call reads the page and answers Claude's question about it [44].
  - **New:** since Claude Code 2.1.290 (2026-10-05), pages over 100,000 characters are processed in windows; the tool reports the unread range and accepts an `offset` [68]. Earlier, text past 100k characters was silently dropped [68]. This is from a secondary release summary; the official docs still don't state the limit [44][67].
  - Each window is summarized by a model, so reading one window doesn't prove the rest was read. The engine's "which part was read" tag stays useful.
- **Criticism:**
  - Cognition's 2025 critique [19] narrowed in 2026 to "single-threaded writes, clean-context reviewers" [20].
  - Tran and Kiela: at equal thinking-token budget, single agents matched or beat multi-agent on multi-hop reasoning; multi-agent caught up only when context was heavily corrupted [22]. Breadth web research was not tested.
  - **New:** "The Illusion of Multi-Agent Advantage" found that automatically designed multi-agent systems usually lost to one agent with self-consistency, sometimes at up to 10x the cost [47]. Failure modes included agents agreeing almost immediately and verifiers with positional bias [47]. A hand-designed system did win on a benchmark built to favour multi-agent work [47]. This engine is hand-designed, so the paper is a warning rather than a verdict.
  - "The Collaboration Tax": decentralised agent teams lose accuracy to coordination failures, a loss that shrinks with model capability [43].
  - MAST: 14 failure modes; adding verification improved one system by 15.6% [21].
  - "Why Your Deep Research Agent Fails?": early hallucinations propagate through the pipeline [23].
  - DRIFT, DEFT and LiveResearchBench add failure taxonomies (unverified: snippet only) [48][49][50].
- Confidence: high for hooks and subagent docs [12][16]. Medium for the WebFetch window detail [68] and [22][43][47]. Low for [48]-[50].

### Ranked backlog for `/upgrade-engine`
Ranked by expected quality gain per effort. This ranking is my synthesis of the findings above.
- *(done in v1.1.0)* Tag sources `read` / `snippet-only`.
- *(done in v1.2.0)* Researcher output format (one source per line) and long-page handling with `offset`.
- *(done in v1.3.0)* Never cite a search engine's summary as a source.
1. **Evidence quotes + a sampled verifier on the synthesized report.** Researchers return a short evidence quote per claim. A fresh-context, read-only `verifier` re-fetches the Summary claims and a sample of Findings claims and flags unsupported ones [5][27][34][38]. Show flags for review rather than auto-deleting, because of false positives and cost [26][36][38][60].
2. **Benchmark set + independent judge.** Grow from 1 to 3-5 fixed topics with short human-written rubric items. Judge claims in chunks, A/B in both orders, 3 repeats on close calls, and spot-check the judge yourself [2][29][31][39][65].
3. **Delegation template + effort tiers.** A fixed brief (objective, format, sources, boundaries, budget) with disjoint scopes, fewer researchers for narrow topics, and `maxTurns` [1][12][15][53][54].
4. **Hooks.** A Stop hook that blocks until `check.ps1` passes. A SubagentStop hook that rejects untagged sources and gives up after a few retries [12][16].
5. **URL liveness script.** A separate `scripts/check-urls.ps1` [10].
6. **Model/effort experiment** on the benchmark set [1][12].

## Where sources disagree
- **Does multi-agent help?** Anthropic reports a 90.2% gain on breadth research [1]. Critics find no gain at equal budget on reasoning tasks [22], coordination losses [43], and losses for automatically designed systems [47]. Both camps endorse read-only helpers with a single writer [15][20]. For breadth web research I trust Anthropic, with the caveat that its gain includes extra token spend [1].
- **Should a subagent verify the work?** Anthropic's 2026 guidance describes a verification subagent [15], and Ptah and DeepFact show measured gains [34][38]. The Opus 5 prompting guide says not to use subagents to verify your own work [53]. I read the guide as warning against a model re-checking its own reasoning; a fresh-context verifier that re-fetches sources is a different check. That reading is my interpretation.
- **Do verifiers fix reports?** Ptah shows +57 points against a weak baseline [34]. DeepFact shows high accuracy at high cost [38]. HALLMARK, the conformal-guard paper and the fake-citation study show cheap verifiers are noisy [26][36][60]. I expect a real but smaller gain, measured locally.
- **Share findings between researchers?** DeLM says shared context helps on coding [41]. ArcticSwarm says reading peers' findings causes early wrong consensus [42]. Stateless Language Agents favours central assignment [58]. They tested different tasks.
- **How accurate are citations?** Estimates span 24-77% [9], 31-79% [8] and 78-94% [5], depending on the judge [26]. Treat them as relative.
- **Small-sample statistics:** one paper recommends paired tests and bootstrap for graded scores [65]. Another warns against bootstrap intervals under 100 items (abstract only) [66]. With this engine's sample size, neither gives a real significance test.

## Open questions
- No controlled, human-labelled before/after study of a verifier on finished research reports [34][35][38].
- No test of an evidence-quote-per-claim rule on research reports [59][61].
- Whether the 8-block cap applies to SubagentStop. Only a live test can settle it [16].
- WebFetch's 100k window and `offset` come from a secondary source; the official docs don't state them [44][68].
- The full text of "Pinned and Still Unstable" [33] could not be read (PDF unreadable).
- Claude Code subagent token cost per run is still unmeasured.

## What changed since last run
The last run was the same day (2026-11-26, engine v1.2.0). This run used engine v1.3.0.
- **Answered:** background subagents keep WebFetch, WebSearch and Read [12].
- **Re-verified:** the 24.4-76.8% Fact Check range [9]. A researcher claimed the paper does not report it; a direct fetch of Table 1 confirmed it does. ArcticSwarm [42], which one researcher could not find, was re-fetched and confirmed.
- **Corrected:** the Coin Flip Judge date (2026-06-15, not 2026-04-23) [31]. The fake-citation study is dated 2026-10-31 [60].
- **Confirmed from full text (were abstract-level):** Coin Flip Judge [31] and REFLECT [39]. DeepFact [38] and "The Illusion of Multi-Agent Advantage" [47] were read for the first time (were snippet-only).
- **New:** accuracy falls with tool calls [9]. DeepFact verifier accuracy and cost [38]. Fake-citation study, 46% verifier-human agreement [60]. Opus 5 delegation guidance [53]. SDK limits [54]. OpenAI's 6-subagent default [55]. Paired-test statistics [65][66]. WebFetch `offset` since 2.1.290 [68].
- Previously snippet-only sources now read: [38][47].
