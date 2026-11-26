# Rust vs Go for CLI tools in 2026
**Engine:** v1.17.0 · **Run:** 2026-11-26 · **Type:** new

## Summary
- **Neither language wins by default. Pick by the kind of work the tool does and who will maintain it.** Teams that chose Go for recent CLIs cited easy porting of existing code, goroutines for parallel network I/O, cross-compiling every target from one machine, and quick onboarding of contributors [1][2][3]. Teams that chose Rust cited compile-time correctness, no garbage collector, a zero-dependency install, and sharing code with other Rust projects [6][7][8]. Rule of thumb: Go for network-bound or contributor-heavy tools, Rust for CPU-heavy text or parsing work, the smallest binary, or code that must be right on every OS (my synthesis of [1][8][19]).
- **Startup time and the garbage collector are not deciding factors for a CLI.** Hello-world startup is under a millisecond in both languages [15]. Appwrite's Go CLI answers `--help` in about 11 ms on macOS, against about 208 ms for the TypeScript CLI it replaced [1]. Go's GC has a 4 MiB minimum heap target, so small, short-lived programs run few or no GC cycles [22].
- **Big speed gaps come from libraries and tuning, not the language itself.** In ripgrep's 2016 benchmark, Go search tools tied ripgrep on literal search but took about 22-26 s against 0.4 s on a regex with no literal [19]. A tuned Go version of Tim Bray's topfew beat its Rust port [41]. No rigorous, current benchmark of the same CLI in both languages was found (see Open questions).
- **Rust binaries are smaller, but the gap rarely decides.** Appwrite estimated 8-15 MB for Rust against 20-25 MB for Go and chose Go anyway [1]. One Go-to-Rust port went from 11 MB to 5.8 MB [48].
- **Both languages power major new CLIs, and the reasons are about fit, not speed.** Microsoft ported the TypeScript compiler to Go after finding Rust infeasible for its cyclic data structures [2][4]. OpenAI rewrote Codex CLI in Rust for a zero-dependency install and sandboxing [6], and uv is written in Rust [5]. Go is still mainly used for CLIs and API services, according to its 2025 survey [11].
- **Rust's main cost is build time and a learning curve; Go's is Windows and cgo edge cases.** Rust developers rate build performance 6/10 [31]. One maintainer's release builds went from 10.4 s in Go to 52.5 s in Rust, though the Rust version had more features [42]. Go's Windows pitfalls include file locking and cgo needing a separate C toolchain [43][26]. Release tooling is not a differentiator: GoReleaser also builds Rust, and Rust has its own `dist` [37][39].

## Findings

### Performance and binary size
- **Startup.** A documented benchmark (1000 runs) measured hello-world startup at 0.41 ms for Go and 0.51 ms for Rust on an i5-2400S [15]. The data is from 2018 (Go 1.8/1.9, Rust 1.21/1.22), so use it only as a stable order of magnitude [15].
- In a real CLI, process spawn and the code's own initialization matter more. Appwrite's Go CLI ran `--help` in about 10-11 ms on an Apple M2 Pro and 5.6 ms on Linux (hyperfine), while `/usr/bin/true` alone took 2.65 ms on macOS [1]. Appwrite put Rust startup at about 1 ms against 2-3 ms for Go and called it a tie [1].
- **Binary size, Go.** A Go hello world is about 1.9 MB by default and about 1.3-1.4 MB with `-ldflags="-s -w"` (unverified: snippet only) [16]. `-s -w` cut the `go` tool's binary by 28% (12.5 MB to 8.9 MB) in a 2016 test [17]. UPX packing shrinks Go binaries further but added about 15 ms to a packed hello world's startup and about 160 ms to a packed `go` tool [17].
- **Binary size, Rust.** The community guide min-sized-rust lists the knobs: `strip`, `opt-level="z"`, `lto`, `codegen-units=1` and `panic="abort"` [18]. Nightly `build-std` brings a binary down to tens of kilobytes [18]. The guide gives no sizes for a typical CLI built with only the stable flags [18].
- **Real CLIs.** Appwrite estimated a Rust build of its CLI at 8-15 MB against 20-25 MB for Go, and it says the gap did not change the decision [1]. The mcpzip port from Go to Rust cut the binary from 11 MB to 5.8 MB, by its own promotional account [48].
- **Text search.** Against Go's sift and pt on the Linux kernel tree, ripgrep tied on literal search (0.349 s vs 0.352 s for sift). On a regex with no literal, ripgrep (with ignore rules, ASCII mode) took 0.416 s against 25.6 s for sift and 22.1 s for pt [19]. For pt's slow case-insensitive searches, the author points to Go's `regexp` lacking a DFA (a fast regex-matching technique), which makes this a library gap rather than a language limit [19]. The benchmark is from 2016 and written by ripgrep's author, so treat it as a direction rather than a current ratio [19].
- **File walking.** fd (Rust) searched about 4M files in 855 ms against 11-20 s for GNU `find` [20]. That compares Rust with C, not Go [20].
- **JSON.** Go's experimental `encoding/json/v2` (Go 1.25) claims Unmarshal up to 10x faster than v1 [21]. No reliable Go-vs-Rust JSON measurement was found in this run.
- **Memory.** Appwrite's Go CLI peaked at 28 MB on a 40 MB archive upload, against 283.5 MB for the old TypeScript version [1]. That is Go against TypeScript, not Rust [1].
- **GC and runtime.** Go's GC has a minimum total heap target of 4 MiB, so a program with a small heap triggers few collections, and the guide calls the fixed cost per GC cycle typically small [22]. The guide says not to bake a memory limit into a CLI, because the input size is unknown; let users set `GOMEMLIMIT` [22]. The Green Tea GC lowered GC CPU cost by 10-40% in Go's benchmark suite, even before its vector enhancements [23]. Profile-guided optimization gave 2-14% on representative programs as of Go 1.22 [24].
- For network-bound CLIs, language speed barely changes wall-clock time because network waits dominate [1].

### Real-world adoption and teams' reasons
- **TypeScript compiler (to Go, 2025).** Hejlsberg said the team tried Rust and it was not feasible, because the borrow checker rejects the compiler's many cyclic data structures [2]. The maintainers' "Why Go?" discussion adds that Go is structurally close to the existing code, which makes a port rather than a rewrite possible, and that GC costs little in a batch compiler [3]. Microsoft reports about 10x faster builds (VS Code from 77.8 s to 7.5 s) [4].
- **Appwrite CLI (TypeScript to Go, 2026).** Appwrite weighed Rust and chose Go for these reasons [1]:
  - parallel network I/O maps directly onto goroutines;
  - it already had a first-party Go SDK, while Rust would have meant two projects: making the Rust client SDK production-ready and rewriting the CLI;
  - GOOS/GOARCH cross-compiles all six targets, including windows-arm64, without extra toolchains;
  - in the author's words, Rust's lifetimes and async are a permanent cost for every contributor.
- **Codex CLI (TypeScript to Rust, 2025).** OpenAI cited these reasons, as InfoQ reports them [6]:
  - a zero-dependency install (the old CLI needed Node 22+);
  - existing Rust bindings for Linux sandboxing;
  - no GC, so lower memory use.
- **uv and Ruff (Rust).** Charlie Marsh mentions performance, Rust's tooling (rustup, Cargo), and keeping about 15-20 build variants manageable across Linux, macOS and Windows [5]. He also started Ruff partly to learn Rust [5].
- **Go to Rust, older but clear cases.** Both are from 2023, before the time window:
  - Railway moved its CLI from Go to Rust for typed GraphQL and because Cobra let code reference flags that don't exist [7]. Building release pipelines for every target was among the hardest parts, and the rollout broke some users' CI [7].
  - Turborepo moved from Go to Rust for compile-time correctness, for platform-specific code (Go silently accepted Unix file permissions on Windows), and to avoid CGO friction with C libraries [8]. It ported incrementally to avoid a feature freeze and accepted slower early velocity [9].
- **Other rewrites into Rust (not from Go).** Bun moved from Zig to Rust (2026) for memory safety [10], and ScyllaDB rewrote cqlsh from Python to Rust to simplify packaging [49].
- **Surveys.** The 2025 Go Developer Survey (5,379 respondents) found CLIs and API services the top uses, unchanged since 2024, with 55% building both [11]. The State of Rust posts for 2024 and 2025 give no CLI share in the post text; the 2025 domain chart is in a PDF that was not read [12][13]. Rust was the most admired language (72%) in the 2025 Stack Overflow survey, which measures admiration, not CLI use (unverified: snippet only) [14].

### Developer speed, libraries, cross-compilation and distribution
- **Cross-compilation, Go.** Go builds for another platform by setting GOOS and GOARCH, and the docs say "you are always cross-compiling" [25]. cgo is disabled by default when cross-compiling, so a pure-Go CLI (CGO_ENABLED=0) can build every target on one machine [26]. As of Go 1.25, macOS 12 or later is required, and the 32-bit windows/arm port is removed in Go 1.26 [27].
- **Cross-compilation, Rust.** Tier 1 targets (with host tools) include x86_64 and aarch64 Linux (glibc), x86_64 and aarch64 Windows (MSVC), x86_64 Windows (GNU), aarch64 macOS and i686 Linux [28]. The musl Linux target used for fully static binaries is Tier 2 ("guaranteed to build") [28]. On Windows, the default MSVC target needs a Visual Studio build tools install for the linker [29]. cargo-zigbuild uses Zig as the linker, supports only Linux and macOS targets, and cannot make fully static glibc binaries [30]. Many Rust projects instead build each OS on a native CI runner, which is what `dist` generates [39].
- **Compile times.** In the Rust project's 2025 compiler performance survey, average satisfaction with build performance was 6 out of 10, and incremental rebuilds were the most common complaint [31]. About 45% of former Rust users named long compile times as at least one reason they stopped [31].
- **Learning curve.** The 2025 State of Rust survey shows persistent worry that the language is becoming more complex [12]. A secondary source cites 62% of 2024 survey respondents agreeing that Rust takes notably more effort to learn (unverified: snippet only) [32]. No rigorous head-to-head productivity study was found.
- **CLI libraries.** clap (Rust, 4.6.x) has derive and builder APIs and generates help; shell completions come from `clap_complete` [33]. cobra (Go) generates completions for bash, zsh, fish and PowerShell and is used by Kubernetes, Hugo and the GitHub CLI [34]. urfave/cli v3 has dynamic completions and is run by unpaid volunteers [35]. kong is a stable, struct-tag based alternative [36].
- **Release tooling.** GoReleaser has builders for Go, Rust, Zig and others and publishes to Homebrew, winget and Scoop, with Linux packages through nFPM [37]. Its winget support opens a PR to winget-pkgs but cannot open it from a fork [38]. Rust's `dist` (formerly cargo-dist) generates a GitHub Actions release workflow with shell, PowerShell, Homebrew, npm and MSI installers [39]. It is actively developed, with v0.34.0 released at the start of November 2026 (headed 2026-11-01, timestamped Nov 2 UTC) [40].

### Counter-evidence: where the common claims don't hold
- **"Rust is faster" is not universal.** In Tim Bray's topfew, the original Go took 27.2 s against 4.96 s for a Rust port [41]. After dropping regex and tuning I/O, Go ran in 4.16-4.23 s, beating the Rust time, and the author concluded Rust is not magically faster [41]. This is 2020 data on one tool [41].
- **Rust costs build time and dependencies.** When Viddy moved from Go to Rust in 2024, these numbers changed [42]:
  - release build time went from 10.4 s to 52.5 s;
  - incremental builds went from 1.3 s to 6.8 s;
  - direct dependencies went from 13 to 38.
  
  The author's main motive was rebuilding a proof-of-concept codebase from scratch, with applying Rust to a real project as a second reason, not speed [42]. The author also says the comparison is not fully fair, because the Rust version has more features [42]. Adding Tokio alone is reported to pull in 141 dependencies, while sudo-rs pruned about 135 transitive dependencies down to 3, so bloat is a choice (unverified: snippet only) [46].
- **"Go is easy to ship" has Windows and cgo caveats.** DoltHub reports that open file handles block deletes and renames on Windows, hardcoded path separators break, and cgo needs a Windows C toolchain such as MSYS2 [43]. Cross-compiled binaries that silently lost cgo code can build fine and break at runtime (unverified: snippet only) [44]. Windows Defender false positives on Go binaries are widely reported in forums (unverified: snippet only) [45][50].
- **Go's error handling is a measured pain point.** It ranked as the second challenge (13%) in the 2024 H1 Go survey (unverified: snippet only) [51]. Railway counted about 120 repetitive `err != nil` checks in its Go CLI [7].
- **Rewrites carry review risk.** Mergify's Python-to-Rust CLI port was mostly AI-written, review took 3-4 weeks, and the author admits the code may not be idiomatic Rust [47].

## Where sources disagree
- **Whether binary size matters.** Appwrite and mcpzip agree that Rust binaries are smaller, but Appwrite says the gap did not matter for its decision [1][48]. Neither is a controlled benchmark.
- **Startup.** Blog posts claiming tens or hundreds of milliseconds of startup difference conflict with the documented sub-millisecond measurement [15]. They were excluded because their method was not documented.
- **Rust cross-compilation.** Old forum reports disagree on whether cargo-zigbuild handles Windows targets; its README says Linux and macOS only [30]. I followed the README.
- **Go to Rust vs Rust to Go.** Both directions happen. Railway, Turborepo and Viddy moved to Rust and were satisfied [7][8][42]. The TypeScript team and Appwrite evaluated Rust and chose Go [2][1]. No first-hand "we abandoned Rust for Go" post-mortem for a CLI was found.

## Open questions
- No rigorous, current (2024-2026) benchmark of the same CLI built in both Rust and Go (startup, peak memory, binary size) was found. A small self-run benchmark of a file-walk or JSON tool in both languages would settle it for a given workload.
- The ripgrep-vs-Go-tools search comparison is from 2016. Whether Go's `regexp` gap has narrowed was not checked.
- No measured release-binary size was found for a typical Rust CLI (clap, serde, regex) built with `lto`/`strip`.
- Go 1.26 (Green Tea GC on by default, per search summaries) was not read directly.
- The State of Rust 2025 domain chart (CLI share) and the JetBrains Rust posts (HTTP 403) were not read.
- Whether Windows Defender flags Rust binaries as often as Go binaries is unknown; evidence exists only for Go.
- Go's lack of a Windows toolchain requirement for pure-Go code is well known but was not confirmed from a primary Go source in this run.
