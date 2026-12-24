---
title: "RobotRoguelite combat code against the six UAF rules"
date: 2026-12-23
language: en
about: "RobotRoguelite (UE 5.9 game)"
kind: code check
claude_doc: https://claude.ai/artifact/UMu74jJ9YjreV1EVT3ucZa
---

# RobotRoguelite combat code against the six UAF rules

## Verdict

The combat code already follows five of the six rules, and nothing has to change before you keep building. The one real gap is rule 1, and it sits in locomotion, not in combat: the animation side still fetches its own inputs from the character.

Three small changes would make the later switch cheaper. None is urgent, and the first two fit best just before phase 5 and the phase 7 trial.

This is a read of [the game repository](https://github.com/SoyPro12/curly-octo-sniffle/tree/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74) at commit 83619ec (23 December 2026, after phase 4). Nothing was built or run, and no game file was changed. The six rules come from [Unreal Animation Framework (UAF) for free-flow combat](2026-12-23-uaf-free-flow-combat.md).

## Scorecard

| Rule | Verdict | In one line |
| --- | --- | --- |
| 1. Push animation inputs from C++ through one small interface | Partly | C++ computes every value the player’s graph reads, but the animation instance pulls them from the character instead of receiving them |
| 2. Notify logic in C++ or the combat component | Fits | Two C++ notify classes forward to the combat component, and the montages are built by script with only those and the engine’s Motion Warping notify |
| 3. Never count notify ticks, keep the already-hit list | Fits | Hits come from a sweep between the bone’s last and current position, with one hit per target per strike |
| 4. Do not rely on InitAnim to reset a montage | Fits | The game module never calls it, and every stop is explicit or caught by a safety net |
| 5. Own montage per move, or test same-montage restarts | Fits | Two places can repeat a montage, and both restart tests run on both runtimes |
| 6. Combat component free of Animation Blueprint only features | Fits | It uses nothing a graph owns, and 90 of its 91 test scenarios are also registered for the UAF character |

## Rule by rule

### 1. Push animation inputs from C++ through one small interface

The player’s graph holds no logic, and the inputs are already one small struct. What is missing is the direction: the animation instance pulls where UAF needs a push.

What fits:

- Every dynamic pin in `ABP_PlayerMotionMatching` reads a property that [`URRLocomotionAnimInstance`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Source/RobotRoguelite/Animation/RRLocomotionAnimInstance.h#L151) computes in C++. The graph is written out as text in [`motion_matching_assets.py`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Tools/EditorScripts/motion_matching_assets.py#L38).
- The inputs are five values in `FRRLocomotionInput`, and the state choice `URRLocomotionSet::SelectState` is a pure function with its own test.
- The UAF trial already pushes: [`URRUAFProefLocomotionComponent`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Source/RobotRogueliteUAFProef/RRUAFProefLocomotionComponent.cpp) sets the `Speed` variable every frame.

What does not fit yet:

- The animation instance fetches its own inputs. [`NativeUpdateAnimation`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Source/RobotRoguelite/Animation/RRLocomotionAnimInstance.cpp#L100) calls `TryGetPawnOwner` and reads the Character Movement Component. A UAF system runs on a worker thread and cannot do that.
- It asks the animation system whether a montage is playing, with [`IsSlotActive("DefaultSlot")`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Source/RobotRoguelite/Animation/RRLocomotionAnimInstance.cpp#L160). On UAF that answer has to come from game code.
- The last node of the graph, the Pose History collector, has `bGenerateTrajectory` on, so the node itself builds the trajectory from the character.
- Enemies use `ABP_Unarmed`, the stock third-person template. Epic’s template reads the character in its Blueprint event graph. I could not open this copy to confirm it.

The enemy point can wait. The UAF research keeps enemies on Animation Blueprints until UAF skips work for characters off screen.

### 2. Notify logic in C++ or the combat component

All notify logic is in C++, and the notify classes are thin.

- [`URRAnimNotifyState_ComboWindow` and `URRAnimNotifyState_HitWindow`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Source/RobotRoguelite/Combat/RRCombatNotifies.cpp) only find the owner’s `URRCombatComponent` and call it to open, update or close a window.
- The montages are generated. `fase1_assets.py`, `fase2_assets.py` and `fase4_assets.py` add three kinds of notify and no others: the engine’s Motion Warping window, the hit window and the combo window.
- The GASP import scripts remove every notify track from the imported animations.
- The enemy’s warning and the counter window run on C++ state and timers in the brain and the combat component, not on notifies.

One detail matters for a native UAF notify later. The notify classes tell strikes apart by the legacy montage instance id, in [`GetMontageInstanceID`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Source/RobotRoguelite/Combat/RRCombatNotifies.cpp#L24) and the Branching Point payload. A UAF Notify Handler would need another way to say which strike a window belongs to. The logic behind it stays the same.

### 3. Never count notify ticks, keep the already-hit list

Hit detection follows the position of the bone and never counts ticks.

- [`SweepHitWindow`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Source/RobotRoguelite/Combat/RRCombatComponent.cpp#L661) sweeps a sphere from the bone’s previous location to its current one. The notify’s delta time is ignored and nothing counts ticks.
- A second tick in the same frame gives a sweep of zero length. The comment in the code names the double tick of root-motion montages.
- `HitActors` gives each target one hit per strike, and [`BeginStrike`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Source/RobotRoguelite/Combat/RRCombatComponent.cpp#L179) empties it for every new strike.

### 4. Do not rely on InitAnim to reset a montage

No game code calls `InitAnim`, and no clean-up depends on the animation restarting.

- Every stop is explicit: `AbortStrike`, `FinishStagger` and `Revive` go through [`StopMontage`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Source/RobotRoguelite/Combat/RRCombatComponent.cpp#L534).
- A montage that disappears without a callback is caught three ways: [`FinishLostAttack`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Source/RobotRoguelite/Combat/RRCombatComponent.cpp#L1028), the stagger timer and the counter timer.
- The scenario `AttackInterruptionFreesCharacter` calls `InitAnim` on purpose and expects a different outcome per runtime: the montage stops on an Animation Blueprint and keeps playing on UAF.
- The missing animation instance in UAF’s first frames is handled: `TryAttack` returns false until it exists.

### 5. Own montage per move, or test same-montage restarts

Every move has its own montage, with two exceptions that the tests cover.

- `DA_Moveset_Unarmed` uses 11 montages over three steps, and the counter has its own.
- `AM_Attack_Opener_01` sits in the first two steps of the combo for targets beyond 300 cm, so two openers in a row are possible.
- `DA_Moveset_Enemy_Basic` has one step with `AM_Attack_01`, so every enemy attack is the same montage.
- `ComboSameMontageTwice` and `HitSameMontageBackToBack` are registered for both runtimes. On UAF the second one only reports what it measures, by design.

Neither exception seems to match the UAF failure measured on 22 December. That failure needs a window open in the old instance one frame and in the new instance the next. The opener’s hit window opens 0.60 s into the new montage, and an enemy waits 0.6 s between attacks. This is my reading of the timings in the scripts, not a measurement.

Hit reactions also restart the same montage when a staggered character is hit again. They carry no windows today, so nothing can be lost. A reaction that ever gets a window falls under this rule.

### 6. Combat component free of Animation Blueprint only features

The component uses nothing that a graph owns. It does lean on the montage functions of `UAnimInstance`, which UAF 5.9 still provides through its legacy montage instance.

- No cast to an Animation Blueprint class, no read of a graph variable, no state machine query and no linked layers.
- The game module has no UAF dependency, and the trial module does not touch the game module.
- 91 combat scenarios are registered for the normal character and 90 of them for the UAF character too. Only `RealTurnAttackPerSector` is missing on UAF, with no note saying why.
- [`RRCombatComponent.cpp`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Source/RobotRoguelite/Combat/RRCombatComponent.cpp) makes 12 montage calls on the animation instance, and [`RRTrainingDummy.cpp`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Source/RobotRoguelite/Combat/RRTrainingDummy.cpp#L115) makes 2. Those are the lines that change if Epic ships montage playback without the legacy instance.
- [`ForceBoneRefresh`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Source/RobotRoguelite/Combat/RRCombatComponent.cpp#L743) makes the mesh update its bones off screen during a strike. Once off-screen skipping is built for UAF, hit detection needs the same guarantee there.

## What to change

Three changes are worth making, listed by value. All three are C++ or test changes that the existing scenarios guard, and none changes how the game plays.

| Change | Rule | Best moment | Size |
| --- | --- | --- | --- |
| Let game code push the locomotion inputs. A component on the character fills `FRRLocomotionInput` and a montage-playing flag and hands them to the animation instance, which stops calling `TryGetPawnOwner` and `IsSlotActive`. On UAF the same component calls `SetVariable` instead. | 1 | Before the phase 7 trial | One new component, one animation instance |
| Put the montage calls behind one seam. A small helper with play, stop, is-playing, the blend-out callback and a strike id replaces the 12 calls in the combat component and the 2 in the training dummy. | 6 | Before phase 5 adds paired takedowns | Two files, no new behaviour |
| Register `RealTurnAttackPerSector` for the UAF character, or note in the test file why it cannot run there. | 6 | Any time | One test registration |

Four things are better left alone until the phase 7 trial:

- Enemies on `ABP_Unarmed`. They stay on Animation Blueprints until UAF skips work off screen.
- The Pose History trajectory. Motion Matching on UAF is the subject of that trial.
- The Level 1 character. Its visible mesh copies the mannequin’s pose through `ABP_LV01_Volger`, and the trial has to show that this follows a mesh driven by UAF.
- The enemy’s single-montage moveset. Check it on UAF before the switch, as the trial report already says.

New animation features keep the switch cheap the same way the current ones do. Add the scenarios for paired counters, takedowns and hit stop to `RRCombatTestScene.cpp`, so they run on both runtimes.

## What could not be checked

The Blueprint, montage and animation assets are binary files in Git LFS, and this session was not allowed to download them. Every statement above about an asset comes from the scripts and specs that build it, not from the asset.

| Not checked | Why it matters | How to check in the editor |
| --- | --- | --- |
| Event graphs of `ABP_PlayerMotionMatching`, `ABP_Unarmed`, `ABP_TrainingDummy` and `ABP_LV01_Volger` | A Blueprint node that reads the character breaks rule 1, and a notify event handled in a graph breaks rule 2 | Open each Event Graph, and search Find in Blueprints for `AnimNotify_` |
| Whether the saved montages match the scripts | A notify added by hand does not show in a script | Rerun `fase2_assets.py` and `fase4_assets.py` for their own three tracks, and open each montage to look for a notify on any other track, which the scripts do not compare |
| Graphs of `BP_ThirdPersonCharacter`, `BP_Enemy_Basic`, `BP_Level1Character` and the warning widget | A Play Montage node in a Blueprint would bypass the combat component | Search Find in Blueprints for `Montage` |
| Notifies inside the template’s source animations for attacks, hit reactions and deaths | A Blueprint notify in a source animation would not fire under UAF | Open the notify tracks of the animations behind each montage |
| Test results | I read which tests are registered and did not build the project or run them | `Tools/build-and-test.ps1` |

The engine behaviour behind the rules, such as the legacy montage instance and the merged notify on UAF, comes from the trial report of 15 and 22 December. I did not read engine source.

## Sources

All files are from [the game repository](https://github.com/SoyPro12/curly-octo-sniffle/tree/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74) at commit 83619ec.

- Combat: [`RRCombatComponent.h`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Source/RobotRoguelite/Combat/RRCombatComponent.h), [`RRCombatComponent.cpp`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Source/RobotRoguelite/Combat/RRCombatComponent.cpp), [`RRCombatNotifies.cpp`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Source/RobotRoguelite/Combat/RRCombatNotifies.cpp), [`RRMoveset.h`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Source/RobotRoguelite/Combat/RRMoveset.h), [`RRTrainingDummy.cpp`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Source/RobotRoguelite/Combat/RRTrainingDummy.cpp)
- Animation: [`RRLocomotionAnimInstance.h`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Source/RobotRoguelite/Animation/RRLocomotionAnimInstance.h), [`RRLocomotionAnimInstance.cpp`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Source/RobotRoguelite/Animation/RRLocomotionAnimInstance.cpp), [`RRUAFProefLocomotionComponent.cpp`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Source/RobotRogueliteUAFProef/RRUAFProefLocomotionComponent.cpp)
- Enemy: [`RREnemyBrainComponent.cpp`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Source/RobotRoguelite/AI/RREnemyBrainComponent.cpp)
- Tests: [`RRCombatComponentTests.cpp`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Source/RobotRogueliteTests/Private/Combat/RRCombatComponentTests.cpp), [`RRUAFProefTests.cpp`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Source/RobotRogueliteTests/Private/UAFProef/RRUAFProefTests.cpp), [`RRCombatTestScene.h`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Source/RobotRogueliteTests/Private/Combat/RRCombatTestScene.h)
- Asset scripts: [`fase2_assets.py`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Tools/EditorScripts/fase2_assets.py), [`fase4_assets.py`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Tools/EditorScripts/fase4_assets.py), [`motion_matching_assets.py`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Tools/EditorScripts/motion_matching_assets.py), [`level1_personage.py`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/Tools/EditorScripts/level1_personage.py)
- Specs: [`uaf-proef.md`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/docs/specs/uaf-proef.md), [`gasp-motion-matching.md`](https://github.com/SoyPro12/curly-octo-sniffle/blob/83619ece6df4b12b1d8a9dd7a049a0d7f2bb7f74/docs/specs/gasp-motion-matching.md)
- The six rules: [Unreal Animation Framework (UAF) for free-flow combat](2026-12-23-uaf-free-flow-combat.md)
