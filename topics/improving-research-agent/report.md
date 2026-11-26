# How to improve this research agent
**Engine:** v1.5.0 · **Run:** 2026-11-26 · **Type:** update

## Summary
- **The biggest quality gap is still checking that each claim matches its source, not just that the link works.** In one 14-model study, links worked in over 94% of cases for 12 models, but the cited page supported the claim only 24-77% of the time [9]. Claim accuracy also fell as agents searched more: GPT-5.4 dropped from about 79% at 2 tool calls to about 17% at 150, while link and relevance metrics stayed above 92% [9]. DeepTRACE shows the same gap, with citation accuracy from 31% to 79% across systems in its Table 1 (its abstract says 40-80%) [8].
- **Use a claim-level verifier as a reviewer, not a judge, and put a cheap quote check in front of it.** In one ablation, removing the Verifier dropped citation accuracy from 88% to 30% [34], and a strong agentic verifier reached 83-87% accuracy at about $1.16 per claim in its GPT-4.1 run [38]. But cheap verifiers are noisy: one agreed with humans on only 46% of 50 citations [60], and verifiers disagree several-fold on what to flag [26][36]. **New:** a verbatim quote is not proof of support either: claude-opus-5 attached verbatim quotes to 98.0% of clinical claims, yet only 37.1% were fully substantiated [86]. A practical order is: normalized quote match first (cheap, catches fabricated quotes), then the LLM verifier on numbers and on anything that did not match, and flag rather than delete [86][87][36][75].
- **The 11/11 self-score has hit the ceiling, so it no longer tells you whether a change helped.** A suite where every attempt scores the maximum is "no longer informative" [80], and nearly half of 60 public benchmarks saturated [82]. Keep the checklist as a regression gate, and add measures that still move, such as cost, tool calls and verifier counts [81]. Grade with a different model than the one that wrote the report [79], since judges favour their own model family (unverified: snippet only) [83]. Judges are also unreliable on single runs: pairwise verdicts flipped 13.6% of the time [31] and the best judges caught under 55% of inserted failures [39].
- **Use Claude Code hooks to enforce checks, and make them fail closed.** A Stop hook can block the run until a check passes, and a Stop hook in the researcher's frontmatter becomes a SubagentStop hook that bounces incomplete output back [16][12]. After 8 consecutive blocks Claude Code ends the turn anyway [16]. **New:** a hook whose script is missing counts as a non-blocking error, so a typo in the path silently lets everything through [16]. **New:** agent files in `.claude/agents/` are watched, and edits apply to the next delegation without a restart [12].
- **Keep the current shape, and lean towards fewer subagents.** Anthropic's October 2026 article says a single agent with skills often matched or beat subagent designs at lower cost, and keeps subagents for context overload or throwaway parallel work [93]. A practitioner rule is 2-4 agents per wave [94]. Letting researchers read each other's findings mid-run caused early wrong consensus in one study [42]. So keep disjoint scopes in the brief and deduplicate at synthesis [1][42][94].

## Findings

### 1. Orchestration: planning, fan-out and synthesis
- Anthropic's research system uses an orchestrator-worker pattern [1]. A lead agent plans, launches parallel subagents and synthesizes the results, then a separate CitationAgent places citations [1]. The lead saves its plan to memory early, so the plan survives context truncation [1]. This engine matches all but the citation pass.
- Effort-scaling rules are written into the lead prompt because agents misjudge effort [1]:
  - Simple fact-finding: 1 agent, about 3-10 tool calls.
  - Direct comparisons: 2-4 subagents with about 10-15 calls each.
  - Complex research: more than 10 subagents with clearly divided responsibilities.
  Early versions spawned about 50 subagents for simple queries [1]. The current SKILL.md always asks for 3-5 sub-questions. No newer official tier table was found this run; secondary pages only restate the 2025 rule (unverified: snippet only) [98].
- **2026 guidance pushes towards fewer subagents.**
  - The Opus 5 prompting guide says Opus 5 delegates more readily than earlier models, and that delegation multiplies cost on small tasks [53]. It recommends delegating only large, independent, parallel work and keeping spawn counts low [53].
  - **New:** Anthropic's October 2026 article on folding subagents back into the main loop found that a single agent with skills often matched or beat subagent designs on quality, usually at lower cost and latency [93]. It keeps a subagent only for context overload, parallel throwaway contexts or tool-choice confusion, and recommends folding in one subagent at a time and checking the result against an eval [93]. It says to split by context, not by problem type, and warns that handoffs lose fidelity like a game of "telephone" [93].
  - **New:** a practitioner article on martinfowler.com sets standing rules of 2-4 agents per wave and consolidation before 5 or more [94]. In its example, two of four subagents each rebuilt the same understanding of one area; the author calls this "cognitive locality" and keeps tasks that need the same mental model together [94]. Briefs should point to skill files rather than paste them, because subagents don't inherit the parent's skills [94]. The thresholds were calibrated on one workflow with Claude Sonnet 5 [94].
  - OpenAI's multi-agent API caps parallel subagents at 6 by default and keeps short or dependent tasks in the main agent [55].
  - Prompt rules only steer. The hard limits are settings: spawn depth 3, 20 concurrent subagents, `maxTurns` per subagent and a dollar budget in the SDK [54][12].
- Each delegation needs an objective, an output format, tool and source guidance, and clear boundaries [1]. In Anthropic's example, a vague brief led two subagents to duplicate the same research [1]. No vendor publishes a complete brief template (checked again this run) [15][55][93]. Anthropic's 2026 guidance adds three rules [15]:
  - Split work by context boundary, not by role.
  - Have subagents return compact summaries.
  - Give a verification subagent only the artifact, the criteria and its tools, and guard it against declaring "early victory".
- A subagent sees only its prompt string plus its own system prompt, so every path, constraint and decision must be in that string [54]. LangChain's Open Deep Research keeps the full scope with the supervisor, has each sub-agent distil its findings, and writes the report in one pass because parallel writing gave disjointed reports [56].
- **Avoiding re-reading the same sources.** No vendor documents a shared "already-read" cache, and no study tests a shared "already covered" list (searched again this run) [1][93]. Related work:
  - **New:** Argus reports that parallel rollouts "often duplicate rather than complete" the needed evidence, and adds a shared evidence graph; it reports +12.7 points with 8 parallel searchers against +5.5 with one, averaged over 8 benchmarks [97]. It gives no overlap rate, and it is the authors' own system [97].
  - DeLM uses a shared task queue so agents don't pick the same work. It beat Claude Code's native subagents, but on coding benchmarks only [41].
  - ArcticSwarm lets agents post findings without reading each other's. Without that gate, teams kept a wrong first candidate in 32.2% of runs instead of 22.3%, and accuracy dropped 3.8 points on BrowseComp-Plus [42].
  - Stateless Language Agents names duplicated work as a failure mode and fixes it with a central Advisor that assigns work to parallel Workers [58].
  The safer default for this engine stays: disjoint scopes assigned by the orchestrator, plus deduplication at synthesis (my synthesis of [42][58][94][97]).
- **Cost.** Multi-agent costs about 15x the tokens of a chat [1], and 3-10x a single agent [15]. **New:** one practitioner reported about 436k tokens of fixed overhead per Claude Code subagent [95]. A commenter pointed out that cache reads, billed at about a tenth of input price, were counted at face value; the author appended a correction but had not yet split cache reads from cache writes, so treat it as a token count, not a dollar cost [95]. A secondary summary relays a Google result that multi-agent variants degraded strictly sequential tasks by 39-70% (secondary, medium-low confidence) [96].
- Plan checks before the expensive fan-out are standard:
  - Gemini's Deep Research has a `collaborative_planning` mode [14].
  - OpenAI's archived cookbook has a clarify-then-rewrite chain [24].
  - NVIDIA's AI-Q blueprint has optional plan approval with a limited number of revisions (unverified: snippet only) [52].
  This engine's brief step already covers clarification.
- Claude Code subagent settings that matter here [12]:
  - `maxTurns` caps a runaway researcher; its output is marked partial and can be resumed.
  - `effort` (low to max) overrides the session effort. `model` sets cost.
  - Unknown frontmatter fields are silently ignored, so a typo fails quietly.
  - Background subagents keep WebFetch, WebSearch and Read [12].
- A concrete brief template: SearchSwarm has the lead write each brief as if onboarding a newcomer, covering the subtask, why it matters, what is established, what is uncertain, ruled-out leads, the division of labour and the result needed back [69]. Single preprint with a trained model, medium confidence.
- Claude's subagents blog (2026-04-07) says to scope tasks narrowly, say what should be returned, and run in parallel only when pieces are independent [70]. NVIDIA's AI-Q Deep Researcher plans one query per worker up front and uses a separate writer that does no new research [71].
- Confidence: high for [1][12][15][53][54][70][93]. Medium for [69][71][94][97]. Low to medium for [41][42][58][95][96].

### 2. Citation faithfulness and verification
- Measured error rates come from different papers with different judges, so they are not comparable across papers [26]:
  - DeepTRACE, citation accuracy per system [8]: GPT-5 deep research 79.1%, YouChat 72.3%, Copilot Think Deeper 62.1%, Perplexity 58.0%, Gemini 50.3%, GPT-5 plain web search 31.4%. Unsupported statements vary independently: 12.5% for GPT-5 deep research and 97.5% for Perplexity [8]. The paper's text gives 40.3% for Gemini against 50.3% in the table. Medium confidence.
  - "Cited but Not Verified": link validity above 94% for 12 of 14 models, but Fact Check accuracy only 24.4-76.8% [9]. Claim accuracy falls as tool calls rise (GPT-5.4 about 79% to about 17%; Claude Opus 4.6 about 80% to 58%) while link and relevance metrics stay above 92% [9].
  - Rao et al.: 3-13% of URLs hallucinated and 5-18% not resolving; the urlhealth tool cut non-resolving URLs by 6-79x to under 1%, depending on the model's tool-use competence [10]. It fixes link existence only.
  - DeepResearch Bench's FACT judge gave 78-94% accuracy, using a lenient binary judge [5].
- FACT is a ready template for a verifier: extract statement-URL pairs, fetch each page, and judge whether it supports the statement [5].
- **Measured verifier effects:**
  - Ptah: removing the Verifier dropped citation accuracy from 87.5% to 30.3% [34]. Only 68 tasks finished without it, and the authors tested their own system. Treat this as an upper bound.
  - LegalCiteTrust: full checking raised Trust from 0.743 to 0.888, but evidence support fell from 0.486 to 0.422 because the reviser removed claims instead of fixing them [35].
  - DeepFact's agentic verifier reached 83.4% accuracy with GPT-4.1 and 87.2% with GPT-5, against 58.5% for the best traditional fact-checker [38]. The GPT-4.1 run cost about $1.16 per claim; cheaper grouped variants reached 76-78% at $0.21-0.30 [38]. Unassisted PhD experts scored only 60.8% on the same claims before audit rounds [38].
- **Counter-evidence about verifiers:**
  - Verifier strictness alone moved the unsupported rate from about 3% to 18% on the same outputs [26]. **New (unverified: snippet only):** the same paper reports that a threshold tuned on easy distractors caught far fewer human-labelled hard negatives, and that truncating the cited passage inflated the unsupported rate [26].
  - HALLMARK: verifier false-positive rates ranged from 4% to 70%, and at a 2% bad-citation rate even the best verifiers raise 6-10 flags per real error [36]. The authors recommend human review of flags [36].
  - A structured first-stage verifier agreed with blind human labels on only 46% of a 50-citation sample [60]. In the same study, post-training raised fabrication from 4.8% to 56.7% in one condition, and a grader trained on surface citation features preferred the fabricating output 86% of the time [60].
  - Eight judges from 3 model families were statistically indistinguishable on factual support but differed substantially in false-positive and false-negative rates [74]. Report a verifier's false positives and false negatives separately, not just accuracy.
  - A deterministic claim-to-evidence checker had over 90% precision against blinded annotators; an LLM verifier recovered more claims but accepted about 3x as many misattributed ones [75]. The authors recommend using both [75].
- **New: evidence quotes are a filter, not proof.**
  - In a clinical-claims study, most models attached verbatim quotes to over 90% of claims from prompting alone; claude-opus-5 did so for 98.0%, yet only 37.1% of its claims were fully substantiated [86]. Lightweight models such as claude-haiku-4.5 were the exception [86]. The paper matches quotes at three levels: exact, normalized (case and minor symbols) and elided (ellipsis allowed) [86].
  - CAMS ties each claim to a verbatim quote span; attribution accuracy rose from 38% to 64% and verification time fell 3.4x, in news summarization [76].
- **New: how to match quotes cheaply.**
  - An engineering post describes a cheapest-first pipeline: check citation markers, then a normalized substring match, then drop or downgrade unverified citations, then a gated model check [87]. Normalization is NFKC plus folding smart quotes, dashes and non-breaking spaces, collapsing whitespace and lowercasing, with no stemming or synonyms [87]. Claims with numbers always go to the model [87].
  - In that system, requiring every citation to match (instead of at least one) falsely downgraded about 10-12% of cases, and each check took about 5-10 ms [87]. So an unmatched quote should send the claim to the verifier, not fail it.
  - Text differs between renderings: PubMed kept typographic punctuation in only 0.6% of eligible abstracts, and Crossref returned an abstract for only 75.4% of papers [88]. A quote copied from an arXiv HTML page may not match the abstract page or PDF text, so normalize both sides (applying this to web pages is my inference) [88]. The v1.4.0 run saw exactly this: 2 quotes were not found on abstract pages although the numbers checked out.
  - The `citefact` tool classifies quotes as verified, modified, not found or unattributed using a normalized and fuzzy match; it publishes no accuracy figures [89]. No source gives a measured fuzzy-match threshold.
- **New: canonical citation of preprints.** An arXiv DOI has no version suffix and always points to the latest version [90], so `https://arxiv.org/abs/<id>` is a natural single key for a paper. Matching on DOI or arXiv id first, with title matching only as a fallback, is the usual approach (unverified: snippet only) [91]. Preprint and published versions can differ, so record which version a quote came from (unverified: snippet only; 2016 study) [92]. Engine v1.5.0 now does this.
- Correction systems can damage correct claims (about 6% for edit-based repair) (unverified: snippet only) [62]. Most final-report errors in one audited system entered at the orchestrator [27].
- Confidence: high that claim-level checking is the main gap [8][9][10][26]. Medium that a verifier helps [34][35][38][75]. High that it needs a cheap pre-filter, calibration and human review of its flags [36][60][74][75][86][87].

### 3. Evaluating output and improving over time
- Anthropic graded its research system with one LLM-judge call on five criteria, and about 20 queries were enough to show large effects [1].
- Anthropic's 2026 eval guidance [2]: mix code graders, model graders and human review; start with 20-50 tasks drawn from real failures; track pass@k or pass^k; run several trials in clean environments; calibrate model graders against humans and give them an "Unknown" option.
- **New:** the Claude docs page on test cases says it is generally best practice to grade with a different model than the one that generated the output, and favours many automatically graded items over a few hand-graded ones [79]. Its grader examples are a Likert scale with defined anchors and a binary check with a precise definition [79]. No newer vendor guidance on grading long-form research was found this run [79].
- **New: ceiling effects.**
  - A practitioner's self-improvement loop sat on a suite where 31 of 35 recent attempts scored 1.0; nothing was committed until the saturated suite was retired and a harder one added [80]. Single blog post, low confidence.
  - Across 60 benchmarks, nearly half showed saturation, rising with benchmark age; expert curation resisted it better than hiding test data [82].
  - The CORE-Bench case study argues against retiring saturated benchmarks and suggests measuring efficiency and reliability instead [81].
  - For this engine: every run since v1.1.0 scored 11/11, so the score cannot show improvement. Keep it as a regression gate and track numbers that still move: sources read, verifier counts, duplicates merged, tokens (my synthesis of [80][81][82]).
- ResearchRubrics: best systems met under 68% of 2,593 rubric criteria [29]. Short human-written criteria raised judge-human agreement by 2-4 points; verbose LLM-expanded rubrics cut it by 15-20 points [29]. DEER adds expert guidance because judges miss expert-level errors [30]. **New:** Rulers names three failure modes of frozen LLM judges (criteria applied inconsistently, unauditable scores, poor mapping to human scales) and uses a locked rubric with evidence-citing judgments [84].
- **Judge reliability:**
  - "The Coin Flip Judge?": pairwise verdicts flipped 13.6% of the time on average, up to 56% on single questions; temperature 0 cut flips to 2.8-7.9% but did not remove them; about 11 majority-vote trials matched a 50-trial verdict [31]. Only two small OpenAI judges were tested.
  - "Pinned and Still Unstable": temperature-0 frontier judges flipped about 5% of items on re-runs and about 40% of close calls [33].
  - REFLECT: 472 instances with one inserted failure each, 14 judges; the best reached under 55%, weakest on groundedness and faithfulness [39].
  - **New (unverified: snippet only):** judges favour outputs from their own model family even with rubrics; the size of the effect is disputed [83]. A Claude judge scoring Claude-written reports is not fully independent.
  - The "Reliability without Validity" preprint [32] was withdrawn by arXiv on 2026-11-03. Its numbers are not used.
- **Statistics for small paired comparisons.**
  - For per-item pass/fail on paired runs, use McNemar on the items that changed; treating paired runs as unpaired mis-sizes the needed sample by about 2x [65].
  - Under 100 items, statistics run directly on judge scores inflate false positives; the evalstats authors suggest prediction-powered inference and warn against bootstrap intervals [66].
  - Judge error depends on the agent version, and reusing old judge calibration raised comparison error from 3.8 to 19.5 points on SWE-bench [72].
  - Calibrating a judge against humans takes on the order of 200 labels by one blog's arithmetic (unverified: snippet only) [85], more than a one-person project can afford. Use a judge for paired, relative comparisons plus spot-checks.
- **New: judge-free checks.** URL resolve rate is cheap and scriptable [10], and a quote-match rate is a natural middle layer [87]. No study was found that correlates these with human quality ratings, so treat them as hygiene checks, not quality scores (searched this run).
- Practical upshot for this engine (my synthesis of [2][29][31][39][65][79][80][82]):
  - Grow the fixed benchmark from 1 to 3-5 topics and refresh them over time.
  - Grade with a different model in a fresh context; judge A/B in both orders and in small chunks.
  - Repeat close calls 3 or more times, and hand-check a few verdicts yourself.
  - Report per-topic win/loss/tie and judge-free counts alongside the checklist score.
- Confidence: high for [1][2][29][31][39]. Medium for [33][65][66][72][79][81][82][84]. Low for [80][83][85].

### 4. Claude Code enforcement levers, and the case against multi-agent
- **Hooks** [16]:
  - Stop and SubagentStop block with exit code 2 or `{"decision":"block","reason":...}`. On SubagentStop, the reason goes to the subagent as its next instruction.
  - Check `stop_hook_active` to avoid infinite loops. After stop hooks continue the turn 8 times in a row, Claude Code ends it anyway; the count resets when Claude calls a tool and can be raised with `CLAUDE_CODE_STOP_HOOK_BLOCK_CAP`.
  - **Still open:** the docs speak of "stop hooks" in general and the SubagentStop section neither applies nor exempts the cap [16]. Only a live test can settle it. The cap was once undocumented (unverified: snippet only) [99].
  - **New:** `continue: false` takes precedence over exit code 2, and `onFailure: "block"` has no effect on Stop or SubagentStop [16]. A hook that exits 2 with empty output and a "No such file" error is treated as a non-blocking error, so a missing checker script fails open [16]. A done-check hook should verify that its script exists.
  - Returning `additionalContext` from Stop also keeps the conversation going [16].
  - A Stop hook in a subagent's frontmatter becomes SubagentStop [16][12]. For the built-in `web-fetch` subagent, only managed-settings SubagentStop hooks run, so use PostToolUse on WebFetch instead [16][44].
  - `prompt` hooks run a single Claude evaluation (30 s default). Experimental `agent` hooks can read files to check a condition (60 s default) [16]. **New:** at most 12 prompt or agent hooks run at once [16].
- **Subagents** [12]:
  - `maxTurns` returns output marked partial that can be resumed (v2.1.246+). `effort` overrides the session effort but not `CLAUDE_CODE_EFFORT_LEVEL`. `model` resolves from the per-call parameter, then frontmatter, then `CLAUDE_CODE_SUBAGENT_MODEL`, then the parent model [12].
  - **New:** Claude Code watches `.claude/agents/` and picks up an added or edited agent within seconds, so the next delegation uses the new definition; only `--add-dir` folders and sessions with `--disable-slash-commands` need a restart [12]. This contradicts this engine's earlier assumption (in the v1.2.0-v1.4.0 run notes) that agent definitions are cached at session start.
  - Leaving `Agent` out of `tools` stops a subagent from spawning its own; this engine's researcher already does that [12].
- **Skills** [17]: keep SKILL.md under 500 lines. Bundled scripts run without being loaded. `allowed-tools` pre-approves tools but doesn't restrict them.
- **Changelog** [67]: 2.1.331 makes SubagentStop hooks wait for the last reply when reading the transcript. **New:** 2.1.332 adds a `PreSkillShellCommand` hook event that can refuse a skill's inline shell commands, and shortens hook text over about 50,000 characters [67]. Keep check output short.
- **WebFetch and WebSearch** [44]:
  - A separate model call reads the page and answers Claude's question about it. WebFetch reads the first 100,000 characters, and v2.1.290 or later can fetch the next part. The built-in `web-fetch` subagent runs on the haiku alias.
  - WebFetch caches a page for 15 minutes, and a redirect to another host returns the new URL with no content.
  - WebSearch has a 200-call session cap in interactive mode, and subagent searches count against the same limit. With 4 researchers at up to 15 searches each plus a verifier, one run uses about a third of it (my arithmetic).
  - Each window is summarized by a model, so reading one window doesn't prove the rest was read. The engine's "which part was read" tag stays useful.
- **Criticism:**
  - Cognition's 2025 critique [19] narrowed in 2026 to "single-threaded writes, clean-context reviewers" [20].
  - Tran and Kiela: at equal thinking-token budget, single agents matched or beat multi-agent on multi-hop reasoning; multi-agent caught up only when context was heavily corrupted [22].
  - **New (now read):** at equal inference cost, a multi-agent team scored 0.769 against 0.754 for a single agent on ALFWorld, a difference that was not significant (p = 0.80), at 1.8x the evaluation calls [78]. The authors conclude the structure adds cost without clear benefit [78]. ALFWorld is a household-task game, not web research.
  - "The Illusion of Multi-Agent Advantage" found that automatically designed multi-agent systems usually lost to one agent with self-consistency, at up to 10x the cost [47]. This engine is hand-designed, so the paper is a warning rather than a verdict.
  - "The Collaboration Tax": decentralised agent teams lose accuracy to coordination failures, a loss that shrinks with model capability [43].
  - MAST: 14 failure modes; adding verification improved one system by 15.6% [21]. "Why Your Deep Research Agent Fails?": early hallucinations propagate through the pipeline [23].
  - **New, self-verification (unverified: snippet only):** Self-Correction Bench reports that models failed to correct 64.5% of their own errors on average while fixing the same errors from external sources [101]; a 2026 preprint attributes the blind spot to shared training data [102]. This supports a fresh-context verifier that re-fetches sources over asking the writer to re-check itself.
  - DRIFT, DEFT and LiveResearchBench add failure taxonomies (unverified: snippet only) [48][49][50].
- Confidence: high for hooks, subagent and tools docs [12][16][44]. Medium for [22][43][47][67][78]. Low for [48]-[50][99]-[102].

### Ranked backlog for `/upgrade-engine`
Ranked by expected quality gain per effort. This ranking is my synthesis of the findings above.
- *(done in v1.1.0)* Tag sources `read` / `snippet-only`.
- *(done in v1.2.0)* Researcher output format (one source per line) and long-page handling with `offset`.
- *(done in v1.3.0)* Never cite a search engine's summary as a source.
- *(done in v1.4.0)* Evidence quotes + a sampled fresh-context verifier on the synthesized report [5][27][34][38].
- *(done in v1.5.0, this run)* One source entry per document, canonical arXiv URL, and a `check.ps1` duplicate check [90].
1. **Quote-match pre-check + URL liveness.** A separate `scripts/check-urls.ps1` that checks links resolve [10] and that each evidence quote appears on the page after NFKC-style normalization; unmatched quotes go to the verifier rather than failing [86][87][88].
2. **Discriminative evals.** The checklist is saturated at 11/11 [80][82]. Add 2-4 more benchmark topics, a different-model judge in fresh context, both-order A/B and 3 repeats on close calls, and log judge-free counts (sources read, verifier verdicts, duplicates merged) [2][29][31][65][79][81].
3. **Delegation template + effort tiers.** A fixed brief (objective, why, what is established, ruled-out leads, format, boundaries, budget), fewer researchers for narrow topics, and `maxTurns` [1][12][53][69][93][94].
4. **Hooks.** A Stop hook that blocks until `check.ps1` passes and fails closed if the script is missing; a SubagentStop hook that rejects untagged sources and gives up after a few retries [12][16].
5. **Model/effort experiment** on the benchmark set [1][12].

## Where sources disagree
- **Does multi-agent help?** Anthropic reports a 90.2% gain on breadth research [1]. Its October 2026 article says a single agent with skills often matches subagent designs [93]. Critics find no gain at equal budget [22][78], coordination losses [43], and losses for automatically designed systems [47]. Both camps endorse read-only helpers with a single writer [15][20]. For breadth web research I still trust the 2025 result, with the caveat that its gain includes extra token spend [1]; the 2026 article is about agent design in general [93].
- **Should a subagent verify the work?** Anthropic's 2026 guidance describes a verification subagent [15], and Ptah and DeepFact show measured gains [34][38]. The Opus 5 prompting guide's example prompt says not to use subagents to verify your own work [53]. I read that as a warning against a model re-checking its own reasoning; self-correction research supports the distinction [101], but that is snippet-only and my interpretation.
- **Do verifiers fix reports?** Ptah shows +57 points against a weak baseline [34]. DeepFact shows high accuracy at high cost [38]. HALLMARK, the conformal-guard paper and the fake-citation study show cheap verifiers are noisy [26][36][60]. One study finds cheaper judges competitive on factual support [74], while HALLMARK finds smaller models don't reach the frontier operating point [36]. I expect a real but smaller gain, measured locally.
- **How strict should quote matching be?** An all-quotes-must-match rule falsely downgraded about 10-12% of cases [87], and `citefact` treats near matches as errors [89]. Neither gives a measured threshold. I favour flag-and-verify over auto-fail [87].
- **Retire a saturated eval?** One practitioner and the saturation study suggest retiring or refreshing it [80][82]; the CORE-Bench study suggests keeping it and measuring other dimensions [81]. I lean towards keeping the checklist as a regression gate and adding measures that move.
- **Share findings between researchers?** DeLM says shared context helps on coding [41]; Argus reports gains from a shared evidence graph [97]. ArcticSwarm says reading peers' findings causes early wrong consensus [42]. Stateless Language Agents favours central assignment [58]. They tested different tasks.
- **How accurate are citations?** Estimates span 24-77% [9], 31-79% [8] and 78-94% [5], depending on the judge [26]. Treat them as relative.
- **Small-sample statistics:** one paper recommends paired tests and bootstrap for graded scores [65]. Another warns against bootstrap intervals under 100 items [66]. With this engine's sample size, a per-item win/loss/tie table is the honest summary (my synthesis).

## Open questions
- No controlled, human-labelled before/after study of a verifier on finished research reports (checked again this run) [34][35][38][75].
- No measured rate of how often LLM-written verbatim quotes fail to match live web pages because of rendering or Unicode; only bibliographic-API data [88].
- No study correlates judge-free checks (URL resolve rate, quote match, source diversity) with human ratings.
- No test of a shared "already covered" source list for parallel researchers [93][97].
- Whether the 8-block cap applies to SubagentStop; only a live test can settle it [16].
- The verifier's own false-positive rate on this engine's reports is unmeasured [36][74].
- Claude Code subagent token cost per run is still unmeasured here; the only figure counts cache reads at face value [95].
- The changelog was read only to 2.1.332 (first 100k characters) [67].

## What changed since last run
The last run was the same day (2026-11-26, engine v1.4.0). This run used engine v1.5.0, which lists each document once.
- **Sources deduplicated:** all 25 arXiv entries that pointed at html or pdf pages now use the canonical `arxiv.org/abs/<id>` URL, with the version read in the tag. The changelog, listed twice ([67] docs page and [79] raw file), is now one entry [67]. Researchers re-found 10 papers already in the list under abs URLs; these were merged into the existing entries.
- **New:** Anthropic's October 2026 article on folding subagents back into one loop [93]; a practitioner 2-4-agents-per-wave rule [94]; subagent token overhead [95]; Argus on duplicated evidence [97]; quotes present but claims unsupported (98.0% vs 37.1%) [86]; a cheapest-first quote-match pipeline and its false-downgrade rate [87]; Unicode loss between renderings [88]; arXiv DOI behaviour [90]; benchmark saturation [80][81][82]; grading with a different model [79]; hooks fail open on a missing script [16]; agent definitions hot-reload [12]; changelog 2.1.332 [67].
- **Upgraded from snippet-only to read:** [78] (abstract page, now with numbers).
- **Verified:** 18 new or changed claims checked by 2 fresh-context verifiers: 16 supported, 2 partly, 0 not-supported, 0 unreachable. Fixed: the subagent-overhead caveat comes from a commenter and the author's correction, not the article itself [95]; the equal-cost multi-agent paper's abstract does not say "frozen 7B", "Planner-Executor-Critic" or "boundary result", so those were removed [78]. The Anthropic article [93] was switched from the Italian-locale copy to the English page (same document).
- **Corrected:** the engine's own assumption that agent definitions are cached at session start does not match the current sub-agents docs [12].
- The backlog now ranks a normalized quote-match pre-check first, and discriminative evals second because the 11/11 checklist is saturated.
