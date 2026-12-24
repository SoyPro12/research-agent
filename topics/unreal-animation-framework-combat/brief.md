# Brief: Unreal Animation Framework (UAF) for a free-flow combat game

**Question:** What is the Unreal Animation Framework (UAF, formerly AnimNext), how does it work, and how far
can a combat-heavy game on Unreal Engine 5.9 rely on it today? Which parts of clean, heavy-feeling free-flow
melee combat can UAF carry now, which parts still need the Animation Blueprint stack, and how should the
game adopt UAF over time?

**Why:** Jonas is building an animation-heavy game with free-flow combat (RobotRoguelite, UE 5.9, C++ logic,
built with Claude Code). UAF looks like the future of animation in Unreal, so the animation architecture should
be chosen with a real understanding of UAF: its design, its state per engine version, and its gaps.

**Scope:**
- What UAF is and its status per engine version (5.6 to 5.9), with Epic's own statements on readiness and roadmap.
- Architecture and authoring workflow: modules, animation graphs, traits, RigVM, workspaces, variables,
  threading, Mover, and how this differs from Animation Blueprints.
- Combat coverage: one-shot attack animations (the montage question), root motion, motion warping, motion
  matching, layering, notifies, IK, hit reactions, paired animations, and the Gameplay Ability System.
- Working on UAF from C++ and from an AI coding agent (Claude Code, Unreal MCP): APIs, asset formats, tests.
- Counter-evidence: criticism, instability, missing features, and the case for staying on Animation Blueprints.
- Evidence priority: Epic documentation, release notes, forum answers from Epic staff, engine source and API
  reference first; talks and community write-ups as support.
- Time window: 2024 to 2026-12-23, with weight on 2026 (UE 5.8 and 5.9). Older sources only for stable facts.

**Out of scope:** Cinematics and Sequencer, MetaHuman facial animation, DCC pipelines (Maya, Blender),
other engines, and a full combat design for the game.

**Audience:** A solo developer who knows Unreal's gameplay framework and C++, is new to UAF, and builds with
Claude Code.

**Assumptions (no scoping questions were asked, the request was clear enough):** the game is RobotRoguelite on
UE 5.9 with Arkham-style free-flow combat; "UAF" means the Unreal Animation Framework; the report should end
in a usable recommendation, not only a description.
