---
title: "Unreal Animation Framework (UAF) for free-flow combat"
date: 2026-12-23
language: en
about: "RobotRoguelite (UE 5.9 game)"
kind: research summary
claude_doc: https://claude.ai/artifact/FE483Brqkms7kV28mvCqpT
cited_report: topics/unreal-animation-framework-combat/report.md
---

# Unreal Animation Framework (UAF) for free-flow combat

## Where this leaves RobotRoguelite

Keep the combat on Animation Blueprint, montages and Motion Warping through the free-flow phases, and keep UAF running beside it as a tested side track. Your decision of 15 December 2026 (not now, later) holds up against everything Epic has published.

- **UAF is still Experimental in UE 5.9.** Epic’s [FAQ](https://dev.epicgames.com/community/learning/knowledge-base/nWWx/unreal-engine-unreal-animation-framework-uaf-faq) said in June 2025 that production readiness would take several years. In May 2026 [Epic staff](https://forums.unrealengine.com/t/general-questions-on-uaf/2729521) still did not recommend it to teams.
- **It will probably stay Experimental for the rest of Unreal Engine 5.** Epic staff called 5.9 the [last release before 6.0](https://forums.unrealengine.com/t/any-roadmap-updates-on-mover/2833898), and Epic targets [Unreal Engine 6 Early Access](https://www.unrealengine.com/news/the-road-to-ue-6) for the end of 2027.
- **Montage combat gains nothing from UAF today.** In 5.9 a plain `UAnimInstance` still advances the montage and UAF only builds the pose, as [your own trial](https://github.com/SoyPro12/curly-octo-sniffle/pull/10) found.
- **No performance gain at your scale.** Your trial measured parity on screen and more than twice the CPU cost for characters off screen.
- **UAF can pay off later** in the parts 5.9 rebuilt on the new runtime: layer stacks per robot level, Motion Matching and Chooser. That is the phase 7 trial you already planned.

## What UAF is and where it stands

UAF is the node-based animation runtime that Epic intends to replace Animation Blueprints with, and it carried the name AnimNext until after 5.6. It runs on RigVM, the virtual machine of Control Rig, and almost all of its work happens on worker threads instead of the game thread.

| Version | Status | What changed |
| --- | --- | --- |
| 5.6 (June 2025) | Experimental | First public look. Epic’s [FAQ](https://dev.epicgames.com/community/learning/knowledge-base/nWWx/unreal-engine-unreal-animation-framework-uaf-faq): features follow Epic’s internal needs, strongly advised against production use |
| 5.7 (late 2025) | Experimental | Sample content was planned and [not shipped](https://www.unrealengine.com/tech-blog/explore-the-updates-to-the-game-animation-sample-project-in-ue-5-7) |
| 5.8 (mid 2026) | Experimental | No UAF section found in the release notes. Epic staff in May 2026: core still changing, no docs or samples planned |
| 5.9 (December 2026) | Experimental | [Release notes](https://dev.epicgames.com/documentation/unreal-engine/unreal-engine-5-9-release-notes): Motion Matching, Choosers, State Tree, Montages and Layer Stacks rebuilt on the runtime, new Anim Tree editor, Variable Watch window, deeper Rewind Debugger integration |

Three things follow from Epic’s own statements.

- **The roadmap to production is long.** Before Beta Epic wants tooling, performance, Control Rig integration and Verse integration. Production-ready comes only after parts of Fortnite’s Animation Blueprint setup are ported.
- **Animation Blueprints are not going away soon.** Epic says both systems will coexist for a prolonged period and expects some interoperability, without details. No deprecation date exists.
- **Nobody has shipped a game on it.** The known uses are the [Witcher 4 tech demo](https://press.cdprojektred.com/en/news/1778/cd-projekt-red-and-epic-games-present-the-witcher-4-unreal-engine-5-tech-demo-at-the-state-of-unreal-2025) of June 2025 and Epic’s MetaHuman Crowd in 5.8.

5.9 also contains two generations of the runtime. Graphs are now anim trees built from anim nodes, and the trait graph that 5.6 and 5.7 tutorials describe is hidden by default. Class names are still half AnimNext. Most tutorials from before 5.9 are wrong for 5.9, which your trial notes already found.

## How UAF is built

A UAF character is a component that runs a system asset on a worker thread; the system evaluates an anim tree and writes the pose to a skeletal mesh whose own animation is switched off. Game code pushes values in, because the system cannot read the character the way an Animation Blueprint does.

| Part | What it is | Animation Blueprint equivalent |
| --- | --- | --- |
| `UUAFComponent` | Hosts the system on the actor and names the mesh it animates | The Anim Class slot on the mesh |
| System (`UUAFSystem`) | Root asset: logic, tick point and variables, executed by RigVM. Called Module before the rename | `UAnimInstance` and its event graph |
| Shared Variables | Bundles of variables. Only Input scope can be set from outside, through `SetVariable` or `WriteVariable` | Anim instance properties read in `NativeUpdateAnimation` |
| Output variables | Read-only state that animation hands back to gameplay | Reading the anim instance from game code |
| Anim tree | Tree of anim nodes: sequence, blend space and montage players, blends, blend layers, apply additive with a mask, cached poses, play-rate scaling, root-bone offset | The AnimGraph |
| Anim ops | What nodes emit: small operations that push and pop poses on an evaluation stack | Node evaluation on the proxy |
| Transition nodes | Simple, timed, inertial, dead blend, freeze and blend-profile transitions, with a blend stack helper | State machine transitions and inertialization |
| State Tree, Chooser, Pose Search | State logic and animation selection. No Animation Blueprint style state machine was found | State machines, Chooser and Motion Matching nodes |
| Montage Slot and Montage Player nodes | Build the pose of a montage whose time is advanced from outside the node | Slot node |
| Notify dispatcher and Notify Handler | UAF point and span notifies, dispatched to RigVM handlers for notify, begin, tick and end. Blueprint notify events do not fire under UAF | `UAnimNotify` and `UAnimNotifyState` |
| Phase tracks | Synchronisation data per sequence, mapping time to phase per marker type | Sync groups and markers |

Four design choices matter for combat.

- **Root motion is an attribute of the pose.** It travels down the graph and can be blended and warped, and Epic wants it to be a first-class feature. UAF works with both Character Movement and Mover.
- **A graph can run at several points in the frame**, for example again after physics for IK fix-up. Tick order against gameplay is declared with module event dependencies.
- **Graphs can be generated.** 5.9 adds an asset that plays a node tree built in code, and a system factory for procedurally generated systems.
- **Skeletons are meant to become abstract**, so one graph can serve several skeletons. The 5.9 classes for this still carry TODO remarks.

Sources: [UAF class index](https://dev.epicgames.com/documentation/unreal-engine/API/Plugins/UAF), [UAF Anim Node class index](https://dev.epicgames.com/documentation/unreal-engine/API/Plugins/UAFAnimNode), [UAF FAQ](https://dev.epicgames.com/community/learning/knowledge-base/nWWx/unreal-engine-unreal-animation-framework-uaf-faq), [your trial report](https://github.com/SoyPro12/curly-octo-sniffle/blob/main/docs/specs/uaf-proef.md).

## What free-flow combat needs and what UAF covers in 5.9

Everything your combat uses today works on a UAF character, and it works because those parts still run on the old path. The parts UAF rebuilt natively are the ones you have not tested yet.

| Need | State on UAF in 5.9 | Tested in your project |
| --- | --- | --- |
| Attack, counter and takedown montages | Works through a hybrid path: UAF nodes build the pose, a legacy `UAnimInstance` advances the montage on the game thread | Yes |
| Root motion to Character Movement | Works for montages on that legacy path, 0.00 cm difference against an equivalent Animation Blueprint | Yes |
| Motion Warping to the target | Works unchanged with the standard plugin’s notify window | Yes |
| Hit and cancel windows | Notifies fire once, windows begin and end once. Two differences, listed below | Yes |
| Motion Matching and Chooser | Rebuilt on UAF | No |
| Layers per class and robot level | Layer Stacks rebuilt on UAF, with a UAF Layering plugin | No |
| Foot IK | A Control Rig node exists in the UAF Control Rig plugin | No, plugin was off |
| Jump, fall and land | Has to be built with State Tree or blend nodes | No |
| Skipping work off screen | Not automatic, has to be built | Measured as missing |
| Paired counters and takedowns | No UAF-specific support found. Contextual Animation plays montages, so it may work through the legacy path | No |
| Physics hit reactions, ragdoll | No UAF integration found | No |
| Gameplay Ability System | No source either way. Montage tasks should work while the legacy instance exists | No |

The differences that can break combat code:

- **Notify windows tick once per frame on UAF** and twice per frame in a root-motion montage on an Animation Blueprint. Hit detection must not count ticks.
- **Restarting the same montage back to back does not reopen its notify window on UAF.** In your measurement of 22 December the second hit’s window was open 0 of 66 frames and missed every target. Give each move its own montage, or test restarts.
- **`InitAnim` does nothing on a UAF-driven mesh**, so a running montage survives it. There is also no `AnimInstance` during the first frames.
- **Blueprint notify events do not fire under UAF.** A UAF notify needs a Notify Handler, so keep notify logic in C++ or in the combat component.

The statement by Epic staff in May 2026 that UAF does not support montages is out of date. 5.9 ships [Montage Slot](https://dev.epicgames.com/documentation/unreal-engine/API/Plugins/UAFAnimNode/FUAFMontageSlotNode) and [Montage Player](https://dev.epicgames.com/documentation/unreal-engine/API/Plugins/UAFAnimNode/FUAFMontagePlayerNode) nodes, and the player’s remark confirms that the montage time is supplied from outside the node.

Two neighbours of UAF are not ready for this combat either. Mover missed its 5.8 Beta goal and did not support montage jump sections in August 2026. A community answer says Contextual Animation is built around standard Character classes and montages.

The 5.9 Motion Warping plugin itself gained options you can use now, independent of UAF: a socket as warp point, a new offset direction, caching the warp target at the start of the notify, and a fix for overlapping warp notifies on different tracks.

Weight in free-flow comes mostly from outside the animation runtime. A [breakdown of an Arkham-style system](https://www.therookies.co/blog/breakdowns/building-a-cinematic-combat-system-in-unreal-engine-5) credits warping so hits connect, hit stop scaled by attack strength, impact audio and camera work. A [hit-stop write-up](https://www.ahmadmohammadnejad.com/sandbox/a-more-realistic-hitstop) adds play-rate curves on both characters, with particles and camera kept at normal speed.

## Working on UAF from C++ and Claude Code

UAF is workable from C++ and from scripts, and it is the part of Unreal where Claude Code has the least public material to lean on.

**The C++ surface is small.** Gameplay code talks to UAF through `UUAFComponent`. [`SetVariable`](https://dev.epicgames.com/documentation/unreal-engine/API/Plugins/UAF/UUAFComponent/SetVariable) takes an Input variable reference and a value. [`WriteVariable`](https://dev.epicgames.com/documentation/unreal-engine/API/Plugins/UAF/UUAFComponent/WriteVariable) writes large values without a copy. Native structs can also act as Input variable providers.

**One pitfall cost you time already.** In your trial `SetVariable` reported success while the anim tree never read the value. The fix was to attach the Shared Variables asset to the system as well. Nothing appeared in the log. Write a test for every new input.

**Custom nodes have no guide.** The 5.6 trait runtime is documented by one [community write-up](https://remremremre.github.io/posts/My-understanding-of-Unreal-Animation-Framework-in-5.6/): a C++ trait with stateless logic, shared data and instance data. For 5.9 anim nodes there is no authoring guide. The engine headers are the reference, which is my inference from the bare API pages.

**Assets can be built by script.** Python has factories such as [`unreal.UAFSystemFactory`](https://dev.epicgames.com/documentation/en-us/unreal-engine/python-api/class/UAFSystemFactory), and a controller call [adds unit nodes](https://dev.epicgames.com/documentation/unreal-engine/BlueprintAPI/UAF/Controller/AddUnitNodeOfClass) to a UAF graph. Your trial already builds its UAF assets with a repeatable Python script that runs without an editor window. That script is the best asset you have for a second trial.

**Epic’s AI tooling does not cover UAF yet.**

| Tool | What it offers | UAF |
| --- | --- | --- |
| [Epic’s Claude Code plugin](https://github.com/EpicGames/unreal-engine-skills-for-claude-code-plugin) | One skill that drives the running editor over MCP and can run Python in it | Not mentioned. Lists Control Rig, State Tree and Behavior Tree under animation |
| [Unreal MCP](https://dev.epicgames.com/documentation/unreal-engine/unreal-mcp-in-unreal-editor?application_version=5.8) | Experimental. Accepts custom tools in Python or as C++ functions marked `AICallable` | No UAF toolset in a [catalogue of the 5.8.0 toolsets](https://tc-imba.github.io/ue-official-mcp/references/toolsets/) |
| AnimationAssistantToolset in 5.9 | Experimental, no public tool list | Unknown |

Running Python in the editor is the practical route for UAF assets, because the Python API exposes the UAF factories. A [hands-on test from July 2026](https://www.pugetsystems.com/blog/2026/07/09/unreal-engine-mcp-hands-on-testing-ai-inside-the-editor/) found Unreal MCP good at modifying existing systems and much weaker at designing complex ones. It did not test animation.

**Tests carry over.** Epic ships a UAF Tests plugin. Automation tests [run from the command line](https://dev.epicgames.com/documentation/unreal-engine/run-automation-tests-in-unreal-engine) with a report export path. In your project the same six combat tests already run against both the normal and the UAF character. That dual run is what makes UAF safe to keep around.

The stable stack has years of public C++ examples, and UAF has almost none. For a coding agent that difference means more reading of engine source and more guesses. That is my judgement, not a measured result.

## Risks, criticism and where sources disagree

The main risk is churn, and the performance case for a game of this size is unproven.

**Churn.** Core concepts were renamed between releases. Module became System, and class names are still half AnimNext. Epic staff said in [May 2026](https://forums.unrealengine.com/t/general-questions-on-uaf/2729521) that much of the core is changing, which can put a project at risk. [Preview coverage of 5.9](https://digitalproduction.com/2026/11/16/unreal-engine-5-9-preview-agents-canvas-and-a-browser-sized-ambition/) reports further layering and notification changes weeks before release.

**Documentation.** Epic said in [July 2025](https://forums.unrealengine.com/t/how-to-play-a-solo-animation-sequence-in-uaf-unreal-animation-framework-in-ue5-6/2652322) that it did not recommend the technology to projects and had no documentation. In May 2026 no documentation or sample content was planned. The API reference lists classes with one-line remarks and no method documentation.

**Outside advice.** A [studio blog from the 5.8 preview](https://lunarlizard.bg/blog/ue58-livelink-animation-framework/) advises keeping shipping projects on Animation Blueprints while learning UAF alongside. That matches your own decision.

**Crashes.** The crash reports found are from the 5.6 period. No 5.8 or 5.9 crash reports were found.

**The stable stack moves too.** A [July 2026 thread](https://forums.unrealengine.com/t/mirrored-root-motion-sequences-not-working-properly-since-ue-5-8/2736623) reports mirrored root-motion sequences flashing a wrong orientation in 5.8, with no Epic reply. Mirrored attacks are worth a test of their own.

### Performance

Your own measurement is the only one found that gives both sides in numbers.

| 50 characters, CPU only | UAF | Equivalent Animation Blueprint |
| --- | --- | --- |
| Standing still | 4.1 to 4.2 ms | 4.5 to 4.8 ms |
| All attacking | 7.1 to 7.8 ms | 8.2 ms |
| Off screen | 4.1 to 4.3 ms | 1.9 ms |

The engine skips bone updates for an unrendered Animation Blueprint mesh, and the trial’s UAF system kept evaluating. With rendering on, the GPU was the limit and the runtime made no difference to frame rate. The figures include character movement, and they come from one laptop and one afternoon.

Epic’s stated benefit is architectural: nearly all of the cost of animating a mesh moves to worker threads. A 5.7 preview video claims a clear win with 200 characters, but its description gives no Animation Blueprint figure, and I did not watch the video. The Witcher 4 demo also used Mass and other systems, so it does not isolate UAF.

### Where sources disagree

- **Montages.** Epic staff said in May 2026 that UAF does not support montages. The 5.9 notes and API say montages are rebuilt on the runtime. Your trial found that montages still advance on a legacy `UAnimInstance`. These fit together as a change over time plus a hybrid implementation. The legacy path is your project’s reading of engine code, not an Epic statement.
- **Performance.** Epic’s design claim and a community video point to a UAF advantage. Your measurement shows parity on screen and a loss off screen.
- **The 5.8 sample character.** Epic [announced](https://www.unrealengine.com/tech-blog/explore-the-updates-to-the-game-animation-sample-project-in-ue-5-7) a UAF character for the 5.8 Game Animation Sample. Staff said in May 2026 that nothing was slated for 5.8, and the [5.8 sample post](https://www.unrealengine.com/tech-blog/download-the-latest-game-animation-sample-project-now-updated-for-ue-5-8) is silent on UAF.
- **“Introduce”.** The 5.9 notes say Epic introduces UAF with 5.9, although it has existed as an experimental plugin since at least 5.6.

### Unreal Engine 6

Epic says Actors and Blueprints will be in early Unreal Engine 6 versions and [deprecated once the new framework is mature](https://www.unrealengine.com/news/the-road-to-ue-6). It does not name Animation Blueprints. A [community reading](https://forums.unrealengine.com/t/community-tutorial-how-ue6-splits-animation-between-verse-and-uaf-animnext/2730571) of an experimental branch says animation there is split between UAF and Verse. A reply questions its quality, so treat it as low confidence.

## Recommendation and adoption path for the game

Keep the combat on Animation Blueprint, montages and Motion Warping, and keep UAF as a tested side track. This matches the decision you recorded on 15 December. The steps below are my synthesis of the findings.

**Now, through the free-flow phases.** Use the Animation Blueprint for locomotion, montages for attacks, counters and takedowns, the Motion Warping plugin for target snapping, and C++ for selection and rules. Montages, notifies and warping are exactly the parts that still run on the legacy path under UAF. Switching gives no benefit there.

**Keep the probe alive.** The UAF trial character and the dual-runtime tests already exist. Run them on every engine hotfix and at every phase, so regressions show up early.

**Six rules that keep a later switch cheap.**

1. Push animation inputs from C++ through one small interface. Do not let the Animation Blueprint read the character.
2. Put notify logic in C++ classes or the combat component. Blueprint notify events do not fire under UAF.
3. Never count notify ticks, and keep the already-hit list.
4. Do not rely on `InitAnim` to reset a montage.
5. Give each move its own montage, or test same-montage restarts.
6. Keep the combat component free of anything only an Animation Blueprint can do.

**A second trial where UAF could pay off.** Test layering per robot level, Motion Matching and Chooser on UAF, plus foot IK, air states and off-screen skipping. Those are the features 5.9 rebuilt on the new runtime, and none of them was in the first trial. Your roadmap’s later phases are the natural moment, once the combat itself is stable.

**The off-screen cost blocks UAF for enemies.** An arena puts many enemies behind the camera. Until the UAF system skips work for unrendered characters, enemies stay on Animation Blueprints.

**Plan the real switch around Unreal Engine 6.** Epic staff called 5.9 the [“current last release before 6.0”](https://forums.unrealengine.com/t/any-roadmap-updates-on-mover/2833898), and Epic targets [Unreal Engine 6 Early Access for the end of 2027](https://www.unrealengine.com/news/the-road-to-ue-6). A project that stays on 5.9 stays on Experimental UAF. That last step is my inference from those two sources.

What gives free-flow its weight is yours to build on the current stack today: warping so hits connect, hit stop scaled by attack strength, play-rate curves, impact audio and camera work. None of it waits on UAF.

## Open questions and sources

Seven questions stayed open after this research. The first four can be answered in your own editor.

- Does 5.9 contain a native montage path that does not need the legacy `UAnimInstance`? Is the back-to-back notify behaviour a bug Epic knows about?
- What exactly do UAF Warping and UAF Layering offer? Their class pages did not load, and their plugin pages give one line each.
- Is there a UAF character in the 5.9 Game Animation Sample? Opening the project is the only way to be sure.
- Do the Gameplay Ability System’s montage task and Contextual Animation work on a UAF character? Neither was tested or documented.
- How does UAF perform with 100 or more characters once off-screen skipping is built? No rigorous public benchmark was found.
- When will Animation Blueprints be deprecated, and is there a migration tool? Epic has given no date and no tool.
- The 5.8 release notes were read only in part, and no Unreal Fest talk on UAF was read.

### How this was researched

Five researchers covered status, architecture, combat coverage, criticism, and C++ with Claude Code. The report rests on 61 sources, of which 60 were read in full or in the relevant part. Two independent checkers reopened the sources for 16 key claims. Fifteen were confirmed. The sixteenth cites Epic’s FAQ, which the checker could not load, and I read that page in full myself.

Three of the sources are your own game repository. They are the best evidence for this project, and they are not independent. The numbered, fully cited report with all 61 sources is in the research repository under `topics/unreal-animation-framework-combat/`.

### Main sources

- [Unreal Engine 5.9 release notes](https://dev.epicgames.com/documentation/unreal-engine/unreal-engine-5-9-release-notes), Epic Games
- [Unreal Animation Framework FAQ](https://dev.epicgames.com/community/learning/knowledge-base/nWWx/unreal-engine-unreal-animation-framework-uaf-faq), Epic Games, June 2025
- [General questions on UAF](https://forums.unrealengine.com/t/general-questions-on-uaf/2729521), Epic staff answer, May 2026
- [Any roadmap updates on Mover?](https://forums.unrealengine.com/t/any-roadmap-updates-on-mover/2833898), Epic staff answer, August 2026
- [The road to Unreal Engine 6](https://www.unrealengine.com/news/the-road-to-ue-6), Epic Games
- [UAF class index](https://dev.epicgames.com/documentation/unreal-engine/API/Plugins/UAF) and [UAF Anim Node class index](https://dev.epicgames.com/documentation/unreal-engine/API/Plugins/UAFAnimNode), Epic API reference for 5.9
- [Game Animation Sample updates in 5.7](https://www.unrealengine.com/tech-blog/explore-the-updates-to-the-game-animation-sample-project-in-ue-5-7), Epic tech blog
- [UAF trial pull request](https://github.com/SoyPro12/curly-octo-sniffle/pull/10) and its trial report `docs/specs/uaf-proef.md`, your game repository
- [My Understanding of the Unreal Animation Framework in 5.6](https://remremremre.github.io/posts/My-understanding-of-Unreal-Animation-Framework-in-5.6/), community write-up of the runtime
- [Motion Warping documentation](https://dev.epicgames.com/documentation/unreal-engine/motion-warping-in-unreal-engine), Epic Games
- [Unreal MCP documentation](https://dev.epicgames.com/documentation/unreal-engine/unreal-mcp-in-unreal-editor?application_version=5.8) and [Epic’s Claude Code plugin](https://github.com/EpicGames/unreal-engine-skills-for-claude-code-plugin)
- [Freeflow Arena breakdown](https://www.therookies.co/blog/breakdowns/building-a-cinematic-combat-system-in-unreal-engine-5), The Rookies, October 2025
