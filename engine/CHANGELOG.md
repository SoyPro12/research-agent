# Engine changelog

Newest first. Every engine change bumps `VERSION` and adds an entry here.
Versioning: MAJOR = new workflow or report format, MINOR = new step or rule, PATCH = wording fix.

## v2.3.0 - 2027-01-02
- Subtitles of YouTube videos as a source. New `scripts/get-subtitles.ps1 -Url <video>` uses yt-dlp to save the subtitles of one video as text, one line per ~30 seconds with its time, under a header that says whether they were uploaded or automatic. It fetches subtitles only: no video or audio, no cookies or login, no yt-dlp config or plugins. It accepts only YouTube video URLs, and refuses an output folder inside this public repository. It prefers the spoken language over a translation (on a video with dubbed audio tracks: the original audio), and uploaded subtitles over automatic ones.
- A video without subtitles prints `NO SUBTITLES` and exits 0, so a run goes on; a private or removed one prints `UNAVAILABLE`. yt-dlp missing, blocked or failing prints `MISSING` or `FAILED`. yt-dlp itself reports a bot check as a warning with exit code 0, so the script reads its messages.
- Research skill: only the lead runs the script, at most 3 videos per run; `researcher` and `verifier` get the path of the text file and open it with Read. They still have no shell. Researchers name useful videos under Gaps. When yt-dlp is missing or fails, a researcher may make one Firecrawl transcript call (5 credits, inside the 30 per run).
- Claims cite the video URL with the time in the text. Names and numbers that rest only on automatic subtitles are marked low confidence and stay out of the Summary.
- `scripts/source-keys.ps1`: every URL form of one video (watch, youtu.be, shorts, live, embed, with or without a time) is the same source for `check.ps1` and `match-sources.ps1`.
- Why: the engine could not read what is said in a video. Request of 2027-01-01. Neither the benchmark nor the holdout topic cites a YouTube link (counted 2027-01-01), so those runs can only show that nothing got worse; the change is judged on two test videos (`jNQXAC9IVRw`, `QqNXf7DfSpA`).
- `test-check.ps1`: 19 new cases, 18 of them with a stand-in yt-dlp, so they need no network.
- Laptop test before the runs (yt-dlp 2026.12.12): `jNQXAC9IVRw` gave its uploaded English subtitles, `C0DPdy98e4c` gave `NO SUBTITLES` with exit 0, and the Firecrawl fallback returned a transcript for 5 credits. In a headless run the lead saved a transcript, and a researcher and a verifier both read it. `QqNXf7DfSpA` first came back in Arabic, because it has 21 dubbed audio tracks; the script now asks yt-dlp for the original audio, and a second test returned readable English.
- Benchmark run: 11/11 (same as v2.2.0). counts: researchers 5, sources +32 (430 total), read 32/32, verify 22/3/0/0, merged 20, dropped 5, tokens ~454k (v2.2.0: +27, read 27/27, verify 22/5/0/0, merged 14, dropped 2, ~526k). Firecrawl: 3 credits.
- Holdout run (rust-vs-go-cli-tools): 11/11 (same as v2.2.0). counts: researchers 4, sources +40 (161 total), read 40/40, verify 22/2/0/0, merged 7, dropped 8, tokens ~477k (v2.2.0: +35, read 32/35, verify 21/2/0/2, merged 13, dropped 13, ~482k). Firecrawl: 8 credits.
- Kept: neither topic got worse. Neither run listed or fetched a video, so the subtitle step is tested on its own but not yet inside a full research run.

## v2.2.0 - 2027-01-01
- Firecrawl as a paid fallback for pages WebFetch can't read. `researcher` and `verifier` get two Firecrawl tools: `firecrawl_scrape` (one page) and `alexandria_library_read` (Firecrawl's data library). Each is listed under the three names a session can give it: `mcp__Firecrawl__...` in a cloud session, `mcp__claude_ai_Firecrawl__...` in a terminal or headless session on the laptop, and `mcp__<connector id>__...` in the desktop app. A name that does not exist in a session is skipped.
- WebFetch stays first. An agent scrapes a page after one failed or empty WebFetch of a page that matters, once per URL, with markdown only (1 credit). PDFs (1 credit per page) and the sites Firecrawl bills at a higher rate are left for Gaps. Reddit goes straight to the data library (`scrapecreators`: `reddit/search-posts` and `reddit/post-comments`, always with `trim: true`), because WebFetch can't read reddit.com and a Firecrawl scrape of it is refused. No other provider or capability is allowed.
- Reddit is a weak source: it is used for what users experience and think, never as the only source for a fact. Such a fact is worded as a report, marked low confidence and kept out of the Summary. The thread URL itself is cited.
- Budget: at most 30 credits per run, split in step 3 of the research skill (researchers 20 together, verifiers 6, the lead 4 plus what researchers leave unused). Each prompt carries a `Firecrawl budget: N credits` line, each agent reports what it used, and pages left unread at the limit are listed under Gaps. The run's Notes give the total right after the counts line (`firecrawl: N credits (researchers A, verifiers B, lead C).`); the counts line and `runs.csv` are unchanged.
- Without Firecrawl (not connected, no permission, no credits, or a headless round whose allow list leaves it out) the agents carry on as before: the source stays `snippet-only` and the URL goes under Gaps.
- Why: researchers and the verifier could not open JavaScript-rendered pages or Reddit threads. In the Unreal Animation Framework run each researcher spent 39-57 tool uses searching around dev.epicgames.com pages that WebFetch returned empty, and the verifier's FAQ claim ended as unreachable (backlog idea from that run). The change and the 30-credit limit come from a request of 2027-01-01.
- Evals and scripts unchanged.
- Acceptance tests on the laptop (headless, 6 credits): a researcher returned two Reddit threads with their comments, the verifier checked a claim against one of them, and both agents read Epic's UAF FAQ with one scrape after WebFetch returned only its title. Without Firecrawl, a researcher and a verifier both finished and listed the unread pages.
- Benchmark run: 11/11 (same as v1.19.0, the last run with new research). counts: researchers 5, sources +27 (398 total), read 27/27, verify 22/5/0/0, merged 14, dropped 2, tokens ~526k (v1.19.0: +10, read 9/10, verify 10/1/0/0, merged 18, dropped 9, ~129k). Firecrawl: 5 credits, all Reddit; WebFetch read every page the researchers opened, so no scrape was needed.
- Holdout run (rust-vs-go-cli-tools): 11/11 (same as v1.19.0). counts: researchers 4, sources +35 (121 total), read 32/35, verify 21/2/0/2, merged 13, dropped 13, tokens ~482k (v1.19.0: +14, read 13/14, verify 8/5/0/0, merged 5, dropped 8, ~129k). Firecrawl: 11 credits (7 scrapes, 4 Reddit calls). The log shows the price of 5 of those calls; the other 6 are counted at 1 credit each.
- Kept: scores are equal and both runs read more new sources. Tokens are about four times v1.19.0 on both topics. Firecrawl calls do not explain that on the benchmark, where four of the five researchers made none and still used 55-116k each. The new-topic runs on v2.1.0, before Firecrawl, already used ~347k and ~420k. The cause is not established (follow-up idea in ideas.md).

## v2.1.0 - 2026-12-10
- Run metrics as data: new `scripts/runs-csv.ps1` writes `engine/runs.csv`, one row per research run across all topics (topic, date, engine, type, evals, researchers, new and total sources, read share, the four verify counts, merged, dropped, tokens in k), parsed from the `counts:` line in each `runs.md` row from v1.10.0 on. `-Show` prints the runs as a table. The parser lives in `scripts/runs-data.ps1`, shared with `check.ps1`, which now fails when a v1.10.0+ counts line does not match the fixed format, or when `engine/runs.csv` is missing or out of date (also with `-Topic`, so the Stop hook enforces it at the end of a run). Research skill step 7 runs the script after logging the run; `/upgrade-engine` step 7 can read the CSV, holdout rows included, since it holds only counts. 6 new test cases in `test-check.ps1`, plus one existing case now writes the CSV first.
- Why: the audit of 2026-12-10 found that engine rounds were compared by reading long Notes cells and adding numbers by hand. The counts lines already hold the numbers, so a derived file costs no extra work per run and makes trends (tokens, read share, verify verdicts) visible per version.
- No research run: the research steps and report format did not change, so a benchmark or holdout run could not show a difference (as in v1.17.0). All 13 existing counts lines parse; `engine/runs.csv` was generated from them.

## v2.0.0 - 2026-12-10
- Report format: `report.md` is the current answer, capped at 30 KB (`check.ps1` fails above 30,720 bytes). Findings are one bullet per finding, merged across runs instead of a dated subsection per run. Superseded, historical or low-value findings move to a new `topics/<slug>/archive.md` (append-only, `## Archived <date> (engine vX.Y.Z)` headings), which cites the same `sources.md` numbers; `check.ps1` checks that its citations resolve. Update runs read `report.md`, not `archive.md`; verify and self-check cover `report.md` only. Eval item 9 (Readable) now includes the size cap. 5 new test cases in `test-check.ps1` (report just under / over the cap, `-Topic` size check, a large archive with good citations, an archive citation missing from `sources.md`).
- Why: the benchmark report had grown to 158 KB (590 lines) with a dated subsection per engine run, because update runs kept still-valid findings and appended new ones. The audience (the repo owner) could no longer get the answer quickly, every update run re-read the whole file, and eval item 9 still passed because it only looked at the Summary. MAJOR because the report format changes (new file, size rule).
- No research run: the change is a format rule, so the benchmark topic was restructured by hand under the new rule (its own topic commit, no new sources) instead of a fresh update run. The holdout topic's `report.md` is 27 KB, already under the cap; it was not opened or changed. The next update run on each topic exercises the rule live.

## v1.19.0 - 2026-11-26
- Researcher "Fetch lean" rule (`.claude/agents/researcher.md`): every WebFetch prompt asks for the passages the sub-question needs (exact quotes, numbers, dates), never a general summary; fetch the smallest page that holds the claim (arXiv abstract before html/pdf, docs section before whole page, changelog entry before full changelog); budget of about 10 searches and 8 fetches (was "about 15 searches", no fetch limit), going over only for a key source or missing counter-evidence. Saved fetches must not turn into snippet citations.
- Why: the user asked for lower token use. Researchers are ~80% of the counted subagent tokens, and the v1.14.0 and v1.18.0 benchmark Notes both put their ~40% lower token totals down to abstract-page reads and partial docs reads, which the engine did not ask for.
- SKILL.md, verifier, evals and scripts unchanged.
- Benchmark run: 11/11 (same as v1.18.0). counts: researchers 5, sources +10 (371 total), read 9/10, verify 10/1/0/0, merged 18, dropped 9, tokens ~129k (v1.18.0: +18, read 12/18, verify 9/4/0/0, merged 15, dropped 9, ~129k). Tokens flat: the v1.18.0 baseline was already a lean abstract-page run, and researchers now cost ~20-25k each at 7-12 tool uses, which points at fixed prompt overhead (follow-up idea in ideas.md). Fewer new sources (+10 vs +18); two researchers stopped below the 3-search minimum.
- Holdout run (rust-vs-go-cli-tools): 11/11 (same as v1.18.0). counts: researchers 4, sources +14 (86 total), read 13/14, verify 8/5/0/0, merged 5, dropped 8, tokens ~129k (v1.18.0: +21, read 17/21, verify 8/10/0/0, merged 6, dropped 7, ~174k), so about 26% fewer tokens, mostly because no researcher or verifier read long docs pages in full. Kept: neither topic got worse on score or read share; the cost is fewer new sources per run.
- The benchmark run found that WebFetch ignores the prompt on pre-approved docs domains (issue #73514), so the targeted-prompt part cannot save tokens on Claude Code docs pages (follow-up idea in ideas.md).

## v1.18.0 - 2026-11-26
- Same-document keys (`scripts/source-keys.ps1`, used by `check.ps1` and `match-sources.ps1`): a small host-alias table (`$HostAliases`, regex on host/path) maps another host serving the same document to one key: `developers.google.cn` = `developers.google.com`, and `claudeissues.com/issue/<n>-<slug>` = `github.com/anthropics/claude-code/issues/<n>`. New pairs are one line each. 4 new test cases written first and seen failing (`test-check.ps1`: 67 in total), including one that keeps a mirror of a different issue number apart. The existing 343 sources still pass the duplicate check.
- Why: the v1.16.0 benchmark run merged both pairs by hand because the key could not see them (cross-host copies). Backlog idea from that run.
- Evals, SKILL.md and agent files unchanged.
- Benchmark run: 11/11 (same as v1.16.0). counts: researchers 5, sources +18 (361 total), read 12/18, verify 9/4/0/0, merged 15, dropped 9, tokens ~129k (v1.16.0: +19, read 11/19, verify 12/8/0/0, merged 36, dropped 5, ~242k). The alias rule fired live on 5 claudeissues.com links, keying them as GitHub issues; the one match among them ([99]) used the same mirror URL as the existing entry, so no merge depended on the new rule this run. Lower tokens come from abstract-page reads, not from the script.
- Holdout run (rust-vs-go-cli-tools): 11/11 vs 10/10 at baseline (first update run, so eval item 10 now applies; not directly comparable). counts: researchers 4, sources +21 (72 total), read 17/21, verify 8/10/0/0, merged 6, dropped 7, tokens ~174k (baseline new run: +51, read 43/51, verify 13/6/0/0, merged 5, dropped 9, ~156k). The alias rule did not fire there (no mirror or country-code links), so the run cannot show a gain or a loss from it. Kept: neither topic got worse.

## v1.17.0 - 2026-11-26
- Holdout topic: `engine/holdout.txt` names `rust-vs-go-cli-tools`, a tech comparison in a different area from the benchmark topic. `/upgrade-engine` never opens its report, sources or runs.md Notes while picking or designing a change and takes no ideas from them. MINOR and MAJOR bumps also run it as an update run, last and after the change is final, and keep a change only if neither topic gets worse; PATCH bumps skip it. Its report is not compared, only score and `counts:` line. Unattended mode: precondition that the holdout topic has a baseline `report.md`, one commit per topic run, holdout scores in the PR body.
- Why: the benchmark topic has scored 11/11 on every run since v1.1.0, and every change since v1.0.0 was designed and judged on that same topic, so a gain there can be overfitting (reward-hacking and optimizer-transfer evidence, arXiv 2609.28614, 2607.14004, found in the v1.9.0 run). Backlog idea from the v1.9.0 run. The user chose the topic type and the MINOR/MAJOR schedule.
- Research skill, agents, evals and scripts unchanged. No benchmark run: the research steps did not change, so a benchmark run could not show a difference. The holdout topic needs its baseline run (`/research rust-vs-go-cli-tools`, its own topic commit) before the next MINOR or MAJOR round; unattended rounds refuse to start until then.

## v1.16.0 - 2026-11-26
- Same-document keys (`scripts/source-keys.ps1`, used by `check.ps1` and `match-sources.ps1`): a URL key drops one language segment among the first two path segments (`/it/post` = `/post`, `/docs/en-US/costs` = `/docs/costs`), from a fixed list of common language codes with optional region (`id`, `no`, `hi` only with a region); not on github.com, where those segments are owner and repo. `raw.githubusercontent.com/<o>/<r>/<ref>/<file>` and `github.com/<o>/<r>/raw/<ref>/<file>` key as the blob page `github.com/<o>/<r>/blob/<ref>/<file>`. 6 new test cases written first and seen failing (`test-check.ps1`: 63 in total), including 2 that keep a non-language short segment and a language segment deeper in the path apart.
- Why: the v1.5.0 benchmark run merged by hand an Anthropic article under Italian vs English locale and the changelog under docs vs raw GitHub URLs; the v1.10.0 run merged the raw GitHub changelog into [67] by hand again. Backlog idea from the v1.5.0 run.
- Evals, SKILL.md and agent files unchanged (unattended round: `.claude/` is not writable headless).
- Benchmark run: 11/11 (same as v1.15.0). counts: researchers 5, sources +19 (343 total), read 11/19, verify 12/8/0/0, merged 36, dropped 5, tokens ~242k (v1.15.0: +17, read 15/17, verify 12/7/1/0, merged 25, dropped 7, ~199k). match-sources matched 34 of 58 distinct entries. The language rule fired live on `/en/` segments but no different-language pair or GitHub raw link came up, so the merges it targets were not exercised; two cross-host pairs (google.cn vs google.com, a GitHub issue vs its mirror) were still merged by hand (follow-up idea in ideas.md). The run also found that Google counts language versions as duplicates only when the primary content is in the same language, so the `/it/` = `/en/` merge goes beyond Google's definition (caveat and follow-up idea in ideas.md). The lower read share and higher tokens come from the researchers' snippet use and longer reads, not from the script, which costs no model tokens.

## v1.15.0 - 2026-11-26
- Same-document keys (`scripts/source-keys.ps1`, used by `check.ps1` and `match-sources.ps1`) now drop a `#fragment` and the tracking parameters `utm_*`, `gclid` and `fbclid` before keying; other query parameters are kept, so `?id=1` and `?id=2` stay different documents. A DOI link with a fragment now keys as the plain DOI. 5 new test cases written first and seen failing (`test-check.ps1`: 57 in total). The existing 307 sources still pass the duplicate check.
- Why: in the v1.14.0 benchmark run a `.md#section` docs link was not keyed to its page, and the report's own sources say fragments are never canonical and tracking parameters create duplicate URLs ([298], [294]).
- Evals, SKILL.md and agent files unchanged (unattended round: `.claude/` is not writable headless).
- Benchmark run: 11/11 (same as v1.14.0). counts: researchers 5, sources +17 (324 total), read 15/17, verify 12/7/1/0, merged 25, dropped 7, tokens ~199k (v1.14.0: +17, read 13/17, verify 11/5/1/0, merged 26, dropped 8, ~181k). match-sources matched 24 of 46 distinct entries, including 17 untagged re-finds; a Hugging Face papers `.md` link keyed to [69], the first live hit for the v1.14.0 rule. No researcher URL carried a fragment or tracking parameter, so the v1.15.0 rule was not exercised live; the run shows neither a gain nor a regression from it.

## v1.14.0 - 2026-11-26
- Same-document keys (`scripts/source-keys.ps1`, used by both `check.ps1` and `match-sources.ps1`): arXiv mirrors `huggingface.co/papers/<id>` and `alphaxiv.org/abs|overview/<id>` now key as `arXiv <id>`, and a URL key drops a trailing `.md` (docs sites serve `page.md` = `page`). 4 new test cases written first (`test-check.ps1`: 52 in total). The existing 290 sources still pass the duplicate check.
- Why: in the v1.13.0 benchmark run, match-sources missed `code.claude.com/docs/en/costs.md` (= [210]) and could not key two Hugging Face / alphaxiv mirror links, so they were merged by hand.
- Evals, SKILL.md and agent files unchanged (unattended round: `.claude/` is not writable headless).
- Benchmark run: 11/11 (same as v1.13.0). counts: researchers 5, sources +17 (307 total), read 13/17, verify 11/5/1/0, merged 26, dropped 8, tokens ~181k (v1.13.0: +26, read 24/26, verify 17/1/0/0, merged 11, dropped 8, ~306k). match-sources matched 25 of 47 distinct entries, including 9 untagged re-finds. No researcher cited a `.md` docs URL or an arXiv mirror this run, so the new keys were not exercised live; the run neither shows a gain nor a regression from them. The only `.md` link carried a `#fragment`, which the key does not strip; follow-up idea in ideas.md.

## v1.13.0 - 2026-11-26
- New `scripts/match-sources.ps1 -Topic <slug> -InputFile <file>`: maps every URL and arXiv id in the researchers' output to an existing `sources.md` [n] (or `new`) and prints `matched M of K (N new)`. SKILL.md step 4 runs it first on update runs, so merges of re-found sources are mechanical and counted exactly.
- Same-document keys (arXiv id, DOI, URL without scheme/`www.`/trailing slash) moved to `scripts/source-keys.ps1`, dot-sourced by both `check.ps1` and `match-sources.ps1`, so the merge list and the duplicate check agree. The key now also trims a trailing backtick or quote. 3 new test cases (`test-check.ps1`: 47 in total).
- Why: in the v1.12.0 benchmark run, 9 untagged researcher entries re-found 8 existing sources, all mid-frequency sources that neither the per-researcher nor the top-15 list reached; synthesis found them by eye.
- Evals unchanged.
- SKILL.md step 4 ("Match first"): on update runs, save the researchers' reports to one file and run match-sources.ps1 before merging; `[n]` lines merge into [n], only `new` lines become new entries.
- Benchmark run: 11/11 (same as v1.12.0). counts: researchers 5, sources +26 (290 total), read 24/26, verify 17/1/0/0, merged 11, dropped 8, tokens ~306k (v1.12.0: +26, read 22/26, verify 14/4/0/0, merged 34, dropped 7, ~183k). The script caught 4 of the 5 untagged re-finds (last run: 9 found by eye) and missed a docs URL ending in `.md`; follow-up idea in ideas.md. The token rise comes from long docs pages read by researchers and verifiers, not from the script.

## v1.12.0 - 2026-11-26
- Shared top list: on update runs every researcher also gets the same `Top sources (all researchers):` list of the ~15 sources the report cites most, each with its owner, on top of its per-sub-question `Known sources:` list (SKILL.md step 3). researcher.md applies the known-source rules to both lists.
- Why: in the v1.11.0 benchmark run, 7 of the 8 untagged duplicates were existing sources left off that researcher's list because they sat between sub-questions.
- Evals and check.ps1 unchanged.
- Benchmark run: 11/11 (same as v1.11.0). counts: researchers 5, sources +26 (264 total), read 22/26, verify 14/4/0/0, merged 34, dropped 7, tokens ~183k (v1.11.0: +27, read 21/27, verify 11/7/0/0, merged 18, dropped 5, ~163k). Non-owner re-fetches of top-list pages fell from 2 to 0, but 9 untagged entries still re-found 8 existing sources and none of them was top-15 (5 were on another researcher's list, 3 on none). Merged is higher mainly because one researcher listed 15 known sources it did not re-read. Researcher tokens rose (~155k vs ~138k), so the top list does not save tokens. Follow-up idea in ideas.md: a script that maps researcher URLs to existing sources before synthesis.

## v1.11.0 - 2026-11-26
- Known sources: in step 3, each researcher gets a `Known sources:` list of the existing `sources.md` entries that fit its sub-question. Shared canonical sources get one owner researcher who may re-check them (SKILL.md step 3).
- researcher.md: spend searches and fetches on sources not on the list. Re-open a known source only for a part not read before or a page that may have changed; never re-open one owned by another researcher. List cited known sources with `known [n]` so synthesis maps them straight to source [n].
- Why: the v1.10.0 benchmark run merged 17 re-found entries (the same docs pages, changelog and papers fetched again), which costs tokens and synthesis time without adding facts.
- Evals unchanged. check.ps1 unchanged; `known` re-checks still count as merged in the counts line, so runs stay comparable.
- Benchmark run: 11/11 (same as v1.10.0). counts: researchers 5, sources +27 (238 total), read 21/27, verify 11/7/0/0, merged 18, dropped 5, tokens ~163k (v1.10.0: +23, read 16/23, verify 16/5/0/0, merged 17, dropped 4, ~194k). Of the 18 merges, 10 were tagged `known` (6 not re-read, 4 owner re-checks) and only 2 were pages re-fetched by a non-owner; 7 of the 8 untagged duplicates were sources missing from that researcher's list. Researcher tokens stayed flat (~138k vs ~137k); the lower total comes from fewer verified claims. Follow-up idea in ideas.md: a short shared list of the most-cited sources for every researcher.

## v1.10.0 - 2026-11-26
- runs.md Notes start with a fixed judge-free counts line: `counts: researchers R, sources +N (T total), read X/N, verify S/P/N/U, merged M, dropped D, tokens ~Kk.` (SKILL.md step 7). `/upgrade-engine` step 7 compares these counts as well as the eval score.
- `check.ps1` fails on a runs.md row from engine v1.10.0 on whose Notes don't start with `counts: ... read X/Y ... verify S/P/N/U`; older rows are not checked. 6 new test cases (`test-check.ps1`: 44 in total).
- Why: the 11/11 checklist has been saturated for 6 benchmark runs, so it can't show whether a change helped. The counts were already in the free-text Notes but in a different shape each run.
- Evals unchanged.
- Benchmark run: 11/11 (same as v1.9.0). First counts line: researchers 5, sources +23 (211 total), read 16/23, verify 16/5/0/0, merged 17, dropped 4, tokens ~194k (summed from the subagent completion notifications). v1.9.0 equivalent, reconstructed from its free-text Notes: researchers 5, +24 (188), read 18/24, verify 11/7/0/0, merged 1, dropped 3, tokens not logged. The "harder or more benchmark topics" half of the idea stays in ideas.md as the holdout-topic idea.

## v1.9.0 - 2026-11-26
- Update runs: no "New:" / "New (vX run):" labels in Summary or Findings. The body is one current report; what is new goes only in "What changed since last run", which is replaced each run (SKILL.md step 4).
- `check.ps1` fails on a "New" label (`**New:`, `**New (...):`, `- New:`) outside the "What changed" section. 6 new test cases (`test-check.ps1`: 38 in total).
- Why: the v1.8.0 run had to strip the previous run's "New:" labels by hand with sed; they pile up across runs and blur which content is from which run.
- Evals unchanged.

## v1.8.0 - 2026-11-26
- Run marker: SKILL.md step 1 writes `.research-running` (the topic slug), step 7 deletes it. The Stop hook exits 0 when no marker exists, so it no longer blocks turns outside a run (gitignored, with the hook's `.research-running.blocks` counter).
- `check.ps1 -Topic <slug>`: checks only that topic's files and skips the engine checks; the hook uses it, so an unrelated engine edit (VERSION vs CHANGELOG) can't block a research run. The full check without `-Topic` is unchanged.
- Hook hardening: blocks (fails closed) when the check script is missing; its own block counter lets the stop through after 3 blocks per run, as a backup for `stop_hook_active`; `check.ps1` fails when the research skill's frontmatter points at a missing `scripts\stop-hook.ps1`.
- 11 new test cases (`test-check.ps1`: 32 in total), hook cases rewritten for the marker.
- Why: the v1.7.0 test run showed skill hooks stay active for the whole session once `/research` has run: the hook blocked unrelated turns (even "hi") and an engine edit blocked the research run.
- Evals unchanged.

## v1.7.0 - 2026-11-26
- New Stop hook for /research runs: the research skill's frontmatter registers `scripts\stop-hook.ps1`, which runs `check.ps1` when Claude tries to finish. If it fails, the stop is blocked (exit 2) and the problems are shown to Claude. A second stop in the same turn is let through (`stop_hook_active`) so it can't loop forever. Scoped to the skill, so normal work in the repo is never blocked.
- SKILL.md step 6 mentions the hook. 5 new test cases for the hook in `test-check.ps1`.
- Why: first idea in ideas.md; step 6 only asked for the done-check, now it's enforced.
- Evals unchanged.
- Test run (improving-research-agent update, 2026-11-26): the hook works. With `engine\VERSION` bumped to 1.7.1 and no changelog entry, it blocked stops with the mismatch and let the next stop through each time (no loop). But "scoped to the skill" is wrong: once `/research` has been invoked, the hook stays active for the rest of the session. It fired on every pause while subagents were running, and after the run had finished it still blocked unrelated turns (even a plain "hi"). Fix planned in ideas.md: only block while a run marker exists, plus a topic-only check mode.

## v1.6.0 - 2026-11-26
- SKILL.md step 3 (and step 5 for the verifier): if an agent definition changed in this session, start each subagent prompt with "First Read `.claude/agents/<name>.md` and follow it".
- Why: tested whether `.claude/agents/` edits reload mid-session (as the sub-agents docs say). They don't, at least in the desktop app: a canary line added to researcher.md was missing from the next researcher's instructions, which still showed the session-start version. The v1.2.0-v1.5.0 benchmark runs used this workaround by hand; now it's written down.
- Evals unchanged.

## v1.5.0 - 2026-11-26
- One source entry per document, not per URL: researchers list a paper once (canonical URL, e.g. `arxiv.org/abs/<id>`, best access tag, which version was read); synthesis merges abs/html/pdf, version, DOI and `www.`/trailing-slash variants into one source and notes merges in runs.md.
- `scripts\check.ps1` now fails when `sources.md` repeats an arXiv id, a DOI or a URL (4 new test cases in `test-check.ps1`).
- Why: in the v1.3.0 benchmark run one researcher listed the same paper under 2-3 URLs with different tags; it was only caught by hand at synthesis.
- Evals unchanged, so scores stay comparable with v1.4.0.
- Benchmark run: 11/11 (same as v1.4.0); 0 per-paper duplicates from researchers (all used canonical abs URLs), 25 existing arXiv entries canonicalized, 2 cross-host/locale duplicates merged by synthesis. Removed this idea and the done "benchmark topic" idea from ideas.md.

## v1.4.0 - 2026-11-26
- New step 5 "Verify": an independent `verifier` subagent (new `.claude/agents/verifier.md`, fresh context) re-fetches the cited pages for the key claims (Summary, numbers/dates/superlatives, disputed claims) and returns supported / partly / not-supported / unreachable per claim. Synthesis rewrites or removes claims accordingly and logs the counts in runs.md. Self-check and Log become steps 6 and 7.
- Researchers end each finding with `evidence: "<exact phrase under 15 words>"` from the read source, so the verifier can check it.
- Why: ranked #1 improvement (FACT-style verification) in the improving-research-agent report; in the v1.3.0 benchmark run a researcher wrongly "corrected" a verified figure and only a direct re-fetch caught it. Self-scoring can't catch unsupported claims.
- Evals unchanged, so scores stay comparable with v1.3.0.
- Benchmark run: 11/11 (same as v1.3.0); 17 claims verified (12 supported, 5 partly); 5 claims corrected that the self-score had passed. Removed the verifier and "skeptic" ideas from ideas.md (covered by this step).

## v1.3.0 - 2026-11-26
- Researchers must not cite a search engine's summary, answer box or "search synthesis" (or a search results URL) as a source: cite the underlying page or leave the claim out.
- Synthesis replaces any such entry with the underlying page if it can be fetched, otherwise drops it and claims resting only on it, and notes it in runs.md.
- Why: in the v1.2.0 benchmark run one researcher bundled two "search synthesis" entries as sources.
- Evals unchanged, so scores stay comparable with v1.2.0.

## v1.2.0 - 2026-11-26
- Researcher output rules: one source per line (never grouped), access tag at the end of the Sources line, not in Findings.
- Researchers always run at least 3 searches of their own.
- Long pages (>~100k chars, WebFetch truncates): use targeted prompts or more specific URLs and say which part was read (e.g. `read (sections 2-3 only)`); claims from unread parts are `snippet-only`.
- Synthesis splits grouped sources and tags unverifiable ones `snippet-only`.
- Why: in the v1.1.0 benchmark run one researcher grouped snippet sources into one entry with tags in the findings, one ran no searches, and long docs were silently truncated.
- Evals unchanged, so scores stay comparable with v1.1.0.

## v1.1.0 - 2026-11-26
- Researchers tag every source `read` or `snippet-only` and retry fetching key snippet-only sources once; snippet-only-only claims are capped at low confidence.
- Synthesis keeps the tags in `sources.md` (plus an `Access: X read, Y snippet-only.` line), marks snippet-only claims as unverified and keeps them out of the Summary.
- New eval item 11 "Access honesty". Scores now out of 10 for new runs / 11 for update runs, so not fully comparable with v1.0.0.
- Why: in the v1.0.0 benchmark run ~10 of 23 sources were cited from snippets despite the "open the pages" rule, and the self-score couldn't see it.
- Added `engine/benchmark.txt` (improving-research-agent).

## v1.0.0 - 2026-11-26
- First engine: brief -> split into 3-5 sub-questions -> parallel `researcher` subagents -> cited report -> self-check against `evals.md` + `check.ps1` -> log in `runs.md`.
- Update runs on existing topics focus on what changed since the last run.
