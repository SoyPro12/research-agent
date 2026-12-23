# Unreal Animation Framework (UAF) for a free-flow combat game
**Engine:** v2.1.0 · **Run:** 2026-12-23 · **Type:** new

All statements are as of 2026-12-23 and Unreal Engine 5.9 unless a date or version is given. Sources [35], [36] and [37] are Jonas' own game repository: they are the best evidence for this project, and they are not independent.

## Summary
- **UAF is Epic's planned replacement for Animation Blueprints and is still Experimental in 5.9.** Epic's FAQ calls it the system intended to eventually replace Animation Blueprint and said in June 2025 that production readiness would take several years [2]. In May 2026 Epic staff still did not recommend it to teams and put general use about a year or more away [3]. The 5.9 release notes carry the Experimental label and call it an early look [1].
- **5.9 is the first release with a broad feature set, and it brings a second generation of the runtime.** The notes list Motion Matching, Choosers, State Tree, Montages and Layer Stacks rebuilt on the new runtime, plus a new Anim Tree editor [1]. Graphs are now built from anim nodes in an anim tree, and the older trait graph from 5.6 and 5.7 tutorials is hidden by default in the project's 5.9 trial [36]. Tutorials written before 5.9 are therefore often wrong for 5.9 [36].
- **Montage-driven combat runs on a UAF character today, and gains nothing from it yet.** In the project's trial the existing attack montage, its Motion Warping window, its notifies and the C++ combat component worked unchanged, with 23 of 23 automation tests passing [35]. The reason is that UAF in 5.9 lets a plain `UAnimInstance` advance the montage while UAF only builds the pose [36]. One real difference was found: restarting the same montage back to back did not reopen its notify window on UAF [36].
- **No performance gain is proven at this game's scale.** With 50 characters the trial measured UAF at about the cost of an equivalent Animation Blueprint on the CPU, and more than twice the cost for characters off screen [36]. Epic's stated benefit is architectural: nearly all of the cost of animating a mesh moves to worker threads [2].
- **UAF will probably not leave Experimental inside Unreal Engine 5.** Epic staff called 5.9 the "current last release before 6.0" in August 2026 [6], and Epic targets Unreal Engine 6 Early Access for the end of 2027 [5]. A project that stays on 5.9 therefore stays on Experimental UAF (my inference from [5] and [6]).
- **Recommendation: keep the combat on Animation Blueprint, montages and Motion Warping, and keep UAF as a tested side track.** This matches the decision already recorded in the project on 2026-12-15 [35]. The research adds design rules that keep a later switch cheap, listed under "Adoption path".

## Findings

### 1. What UAF is and where it stands
- UAF is a node-based animation runtime that used the name AnimNext until the module prefix changed to UAF on the main branch after 5.6 [9]. Why Epic renamed it was not found.
- Design goals in the FAQ: pay only for what you use, multi-threaded execution off the game thread, no need for nativization, modular and reusable assets, and one framework that integrates Control Rig and Sequencer [2].
- UAF runs on RigVM, the virtual machine of Control Rig, which Epic chose because it is closer to native speed than the Blueprint VM and runs sandboxed [2].
- Status per version: experimental in 5.6 with features driven by Epic's internal needs [2]; sample content planned for 5.7 and not shipped [4]; Experimental in 5.8 by Epic's own advance notice [4]; Experimental in 5.9 [1].
- Epic's roadmap in the FAQ: tooling and UX, performance, Control Rig integration, Verse API and SceneGraph integration before Beta, and porting parts of Fortnite's Animation Blueprint setup before UAF is called production-ready [2]. The FAQ dates from 5.6 and has not been updated [2].
- Animation Blueprints stay: Epic says the two systems will coexist for a prolonged period and expects some form of interoperability, without specifics [2]. No deprecation date for Animation Blueprints was found.
- Known users: the Witcher 4 tech demo of June 2025 [7] and Epic's MetaHuman Crowd in 5.8 [57]. No shipped commercial game using UAF was found.
- Epic announced a Game Animation Sample character built entirely with UAF for 5.8 [4]. The 5.8 sample announcement does not mention UAF [39], and the 5.9 sample documentation does not either [40], so whether that character shipped is unconfirmed.

### 2. How UAF is built
- **Plugins.** UAF is a family of Experimental plugins under `Engine/Plugins/Experimental/UAF` [15][37]. The core plugin is described as a framework for defining functional data flow for animation systems [13]. UAF Anim Node is the node system, and Chooser, Pose Search, State Tree, Warping, Layering and Mover integration all depend on it [16].
- **System.** A `UUAFSystem` is the root asset, represented by a component when instantiated [18]. In the trial the system runs the anim tree each frame before physics and writes the pose to the mesh [36]. Older write-ups call the same asset a Module [9].
- **Component.** `UUAFComponent` hosts the system on the actor and names the skeletal mesh component it animates [21]. The mesh's own animation is switched off, and the UAF component drives it [36]. A 5.7 community setup describes the same shape with older names: a workspace that groups a system and an animation graph, and animation disabled on the skeletal mesh component [10].
- **Variables.** Shared Variables assets are bundles of variables and their defaults [14]. Only Input-scope variables can be set from outside, they live on a system or a Shared Variables asset, and an anim tree cannot declare them [36]. Gameplay C++ sets them with `UUAFComponent::SetVariable` [20], or `WriteVariable` for copy-free writes of large values [19]. Native structs can also serve as Input variable providers [14]. Output variables give gameplay a read-only view of animation-authored state [14].
- **Push, not pull.** A UAF system runs on a worker thread, so it cannot read the character the way an Animation Blueprint does; game code pushes values in [36]. Epic staff describe the same direction: game data is passed to the thread where the graph runs [3].
- **Anim tree, anim nodes, anim ops.** A graph is a tree of anim nodes: players for sequences, blend spaces, composites and montages, blends by bool or float, blend layers, apply additive with an optional blend mask, cached poses, play-rate scaling, steering and root-bone offset [15]. Each node has shared description data and a per-instance part [15]. Evaluation is expressed as anim ops that push and pop poses on an evaluation stack [15]. The 5.6 trait runtime works the same way in outline: update walks the graph, then evaluation produces a small program of tasks [9][58].
- **Transitions.** Blending between sources is done by transition nodes: simple, timed, inertial, dead blend, freeze and blend-profile transitions, with a blend stack node as helper [15].
- **Montages.** A Montage Slot node handles several montages in one slot through the transition system [29]. The Montage Player node differs from the sequence player because how far the animation advances each frame is supplied externally by the montage advance [28].
- **Notifies.** UAF has its own point notify and span notify classes, a Notify Handler asset, and a dispatcher component that stores and dispatches notifies [14]. Handlers are RigVM events for notify, begin, tick and end [14]. A `UUAFAnimNotifyState` subclasses `UAnimNotifyState`, and Blueprint event implementations on it are not fired by UAF [31]. A notify state can also spawn a modifier node at an injection site in the tree [15].
- **Sync.** Synchronisation uses phase tracks that map time to phase per marker type, replacing the sync group idea with explicit data per sequence [15].
- **State and selection.** There is no evidence of an Animation Blueprint style state machine. State logic goes through the UAF State Tree plugin [22], and animation selection through Chooser tables [23] and Pose Search [61]. A blend stack can follow a bound asset variable and blend as its value changes [15].
- **Scheduling.** Unlike an Animation Blueprint, a UAF graph can be scheduled at several points in the frame, for example after physics for IK fix-up [2]. Tick order against gameplay is declared with module event dependencies [14].
- **Skeletons.** Abstract skeletons are meant to decouple graphs from a specific skeleton; the FAQ said this was not in 5.6 [2], and 5.9 has abstract skeleton binding classes that are still marked TODO in their own remarks [14].
- **Root motion.** Root motion is an attribute of the pose that travels down the graph and can be blended and warped, and Epic intends it to be a first-class feature [2]. UAF supports both Character Movement and Mover [2]. For Mover, a mixer converts the graph's root motion to velocity and blends it into the Mover step [24][25].
- **Generated graphs.** 5.9 adds an asset that plays a node description tree built in code [1], and a system factory that creates or recycles programmatically generated systems [14].

### 3. Combat coverage in 5.9

| Need | State on UAF | Evidence |
|---|---|---|
| One-shot attacks (montages) | Works through a hybrid path: UAF nodes build the pose, a legacy `UAnimInstance` advances the montage on the game thread | [28][29][36] |
| Root motion to Character Movement | Works for montages through that same legacy path; the trial matched an equivalent Animation Blueprint to 0.00 cm | [36] |
| Motion Warping to a target | Works unchanged with the standard plugin's notify window on a montage | [35][42] |
| Hit and cancel windows (notifies) | Montage notifies fire once, and windows begin and end once; two behavioural differences listed below | [36] |
| Motion Matching, Chooser | Rebuilt on UAF in 5.9; not tested in the project | [1][36] |
| Layers (per class, per robot level) | Layer Stacks rebuilt on UAF, with a UAF Layering plugin; not tested in the project | [1][26][36] |
| Foot IK, Control Rig | A Control Rig node that outputs a full pose exists; the trial character had no foot IK because that plugin was off | [30][36] |
| Jump, fall, land states | Must be built with State Tree or blend nodes; missing in the trial | [36] |
| Skipping work off screen | Not automatic in the trial; has to be built | [36] |
| Paired animations (counters, takedowns) | No UAF-specific support found; Contextual Animation plays montages, so it may work through the legacy path (untested) | [36][41] |
| Physics hit reactions, ragdoll | No UAF integration found | [39] |
| Gameplay Ability System | No source either way; montage tasks should work if the legacy instance is present (my inference, untested) | [36] |

- The May 2026 staff statement that UAF does not support montages [3] is out of date: 5.9 lists montages as rebuilt on the runtime [1] and ships montage nodes [28][29].
- Differences from an Animation Blueprint found in the trial: notify windows tick once per frame where the Animation Blueprint ticks twice in a root-motion montage, `InitAnim` does nothing on a UAF-driven mesh so a running montage survives it, and there is no `AnimInstance` during the first frames [36]. The cause of the double tick was inferred from engine code, not measured separately [36]. Hit detection must not count ticks [36].
- The back-to-back bug: when the same montage restarts while its notify window was open the frame before, UAF sends no `NotifyBegin` for the new instance, and the second hit missed every target in the measurement [36]. This matters for a moveset with one montage, such as a basic enemy [36].
- Motion Warping itself gained useful options in 5.9 that do not depend on UAF: a socket as warp point, a new offset direction, caching the warp target at the start of the notify, and a fix for overlapping warp notifies on different tracks [1].
- Mover is not ready as a base for this combat: it missed its 5.8 Beta goal, and montage jump sections were not yet supported in Mover in August 2026 [6]. A community answer says Contextual Animation is built around standard Character classes and montages [41].
- What makes free-flow feel heavy is mostly outside the animation runtime: a student breakdown of an Arkham-style system credits motion warping so hits connect, hit stop scaled by attack strength, impact audio and camera work, on montages with notifies [43]. A hit-stop write-up adds play-rate curves on both characters and effects kept at normal speed [44]. A 2024 Unreal Fest talk covers melee hit detection that survives hitches [45].

### 4. Risks, criticism and performance
- **Churn.** Core concepts were renamed between releases: Module became System [9][18], and class names are still half AnimNext [36]. Epic staff said in May 2026 that much of the core is changing, which can put a project at risk [3].
- **Documentation.** Epic said in July 2025 it did not recommend the technology to projects and had no documentation [8]. In May 2026 no documentation or sample content was planned [3]. The API reference lists classes with one-line remarks and no method documentation [14][58].
- **Silent failures.** In the trial `SetVariable` reported success while the anim tree never read the value, until the Shared Variables asset was also attached to the system; nothing appeared in the log [36].
- **Outside advice.** A studio blog written during the 5.8 preview advises keeping shipping projects on Animation Blueprints while learning UAF alongside [12]. Preview coverage of 5.9 reports further layering and notification changes in UAF, so those two areas were still moving weeks before release [59].
- **Crashes.** Reports from the 5.6 period: a crash when double-clicking a module child node [33], and a crash when creating a module without the Anim Graph plugin enabled [34]. No 5.8 or 5.9 crash reports were found.
- **Performance, measured.** 50 characters, CPU only: standing still 4.1 to 4.2 ms for UAF against 4.5 to 4.8 ms for an equivalent Animation Blueprint; all attacking 7.1 to 7.8 ms against 8.2 ms; off screen 4.1 to 4.3 ms against 1.9 ms, because the engine skips bone updates for an unrendered Animation Blueprint mesh and the trial's UAF system kept evaluating [36]. With rendering on, the GPU was the limit and the runtime made no difference to frame rate [36]. The CPU figures include character movement, and they come from one laptop and one afternoon [36].
- **Performance, claimed.** A 5.7 preview video claims a clear UAF win with 200 characters; its description gives no Animation Blueprint figure (unverified: snippet only) [38]. The Witcher 4 demo also used Mass and other systems, so it does not isolate UAF [11].
- **The stable stack moves too.** A July 2026 thread reports mirrored root-motion sequences flashing a wrong orientation in 5.8, with no Epic reply [46].
- **Unreal Engine 6.** Epic says Actors and Blueprints will be in early Unreal Engine 6 versions and deprecated once the new framework is mature, without naming Animation Blueprints [5]. A community reading of an experimental branch says animation there is split between UAF and Verse; a reply questions its quality (low confidence) [60].

### 5. Working on UAF from C++ and Claude Code
- **C++ surface.** Gameplay code talks to UAF through `UUAFComponent`: `SetVariable` takes an Input variable reference and a value [20]. Custom behaviour in the trait runtime is a C++ trait derived from `FBaseTrait` or `FAdditiveTrait` with stateless logic, shared data and instance data [9][17]. For 5.9 anim nodes no authoring guide exists, so engine headers are the reference (my inference from [15][58]).
- **Assets by script.** Python has factories for UAF assets such as `unreal.UAFSystemFactory` [51], and a controller call adds unit nodes to a UAF graph [52]. The project already builds its UAF trial assets with a repeatable Python script that also runs without an editor window [35].
- **Epic's AI tooling.** Epic's Claude Code plugin ships one skill that drives the running editor over MCP and can run Python in it; its README lists Control Rig, State Tree and Behavior Tree work under animation and does not mention UAF [47]. Unreal MCP is Experimental and accepts custom tools written in Python or as C++ `UFUNCTION`s marked `AICallable` [48]. A catalogue of the 5.8.0 toolsets lists Sequencer, Control Rig and automation test toolsets and no UAF toolset [49]. 5.9 indexes an Experimental AnimationAssistantToolset without a public tool list [50], and its notes mention an `AnimBlueprintToolset` [1].
- **Agents in the editor.** A July 2026 hands-on test found Unreal MCP good at modifying existing systems and much weaker at designing complex ones; it did not test animation [54].
- **Tests.** Epic ships a UAF Tests plugin [32]. Automation tests run from the command line with a report export path [56], and the framework covers unit, feature and functional tests [55]. In the project the same six combat tests run against both the normal and the UAF character [36].
- **Stable stack for comparison.** Notifies on stable assets are scriptable through `unreal.AnimationLibrary` [53]. The stable stack has years of public C++ examples, and UAF has almost none, which matters for a coding agent (my judgement).

### 6. Adoption path for RobotRoguelite
This section is my synthesis of the findings above.
- **Now, through the free-flow phases:** Animation Blueprint for locomotion, montages for attacks, counters and takedowns, the Motion Warping plugin for target snapping, and C++ for selection and rules. Montages, notifies and warping are exactly the parts that still run on the legacy path under UAF [36], so switching gives no benefit there.
- **Keep the probe.** The UAF trial character and the dual-runtime tests already exist [36]. Run them on every engine hotfix and phase so regressions show up early.
- **Rules that keep a switch cheap:** push animation inputs from C++ through one small interface instead of letting the Animation Blueprint read the character [36]; put notify logic in C++ classes or the combat component, because Blueprint notify events do not fire under UAF [31]; never count notify ticks, and keep the already-hit list [36]; do not rely on `InitAnim` to reset a montage [36]; give each move its own montage, or test same-montage restarts [36]; keep the combat component free of anything only an Animation Blueprint can do [36].
- **Second trial where UAF could pay off:** layering per robot level, Motion Matching and Chooser on UAF, plus foot IK, air states and off-screen skipping [36]. Those are the features 5.9 rebuilt on the new runtime [1].
- **Treat the off-screen cost as a blocker for enemies** until the UAF system skips work for unrendered characters, since an arena puts many enemies behind the camera [36].
- **Plan the real switch around Unreal Engine 6**, where Epic intends UAF to replace Animation Blueprints and may put them on a deprecation path (inference from [2] and [5]).

## Where sources disagree
- **Montages.** Epic staff in May 2026: UAF does not support montages [3]. The 5.9 notes and API: montages are rebuilt on the runtime [1][28]. The trial: montages still advance on a legacy `UAnimInstance` [36]. These fit together as a change over time plus a hybrid implementation; the legacy path is the project's reading of engine code, not an Epic statement.
- **Performance.** Epic's design claim and a community video point to a UAF advantage [2][38]; the project's measurement shows parity on screen and a loss off screen [36]. The measurement is small and specific, and it is the only one with both sides in numbers.
- **5.8.** Epic announced a UAF sample character for 5.8 [4], staff said in May 2026 that nothing was slated for 5.8 [3], and the 5.8 sample post is silent on UAF [39].
- **Naming.** Module in 2025 sources [9][33], System in the 5.9 API [18].
- **"Introduce".** The 5.9 notes say Epic introduces UAF with 5.9 [1], although it existed as an experimental plugin since at least 5.6 [2].

## Open questions
- Does 5.9 contain a native montage path that does not need the legacy `UAnimInstance`, and is the back-to-back notify behaviour a bug Epic knows about?
- What exactly do UAF Warping and UAF Layering offer? Their class pages did not load, and their plugin pages give one line each [26][27].
- Is there a UAF character in the 5.9 Game Animation Sample? Opening the project is the only way to be sure.
- Does the Gameplay Ability System's montage task work on a UAF character, and does Contextual Animation? Neither was tested or documented.
- How does UAF perform with 100 or more characters once off-screen skipping is built? No rigorous public benchmark was found.
- When will Animation Blueprints be deprecated, and is there a migration tool? Epic has given no date and no tool.
- The 5.8 release notes were read only in their first 100k characters [57], and no Unreal Fest talk on UAF was read.
