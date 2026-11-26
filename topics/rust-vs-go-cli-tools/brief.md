# Brief: Rust vs Go for CLI tools in 2026

**Question:** For a new cross-platform command-line tool started in late 2026, should you write it in Rust or
in Go, and under which conditions does the answer flip?

**Why:** Support a language choice for a new CLI tool with clear, evidence-backed trade-offs. Also the engine's
holdout benchmark topic (`engine/holdout.txt`): a topic in a different area from the benchmark topic.

**Scope:**
- Weighted most: performance and binary size (startup time, memory use, binary size, measured benchmarks of
  comparable CLIs) and real-world adoption (which notable CLIs use which language, and why teams chose or
  switched languages, with their own stated reasons).
- Also covered, more briefly: developer speed and learning curve, CLI libraries (clap, cobra and similar),
  cross-compilation and distribution, Windows support.
- Counter-evidence: where the common claims ("Rust is faster", "Go is easier") do not hold for CLI tools.
- Evidence priority: measured benchmarks and project write-ups (blog posts, issue threads, release notes by the
  tools' maintainers) and official language docs first; surveys and opinion pieces as support.
- Time window: roughly 2024 to 2026-11, with older sources only for stable facts.

**Out of scope:** Web servers, embedded and GUI apps; languages other than Rust and Go except as a reference
point (e.g. a port from Python); general "which language is best" debates.

**Audience:** A developer picking a language for a new CLI tool (assumed: comfortable programming, new to
at least one of the two languages). Assumptions where the user gave no answer: region-neutral, open-source
tool, Windows/macOS/Linux targets.
