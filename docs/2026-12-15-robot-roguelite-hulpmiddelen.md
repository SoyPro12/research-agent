---
title: "Hulpmiddelen voor de robot-roguelite (UE 5.9)"
date: 2026-12-15
language: nl
about: "RobotRoguelite (UE 5.9 game)"
kind: tools overview
claude_doc: https://claude.ai/artifact/RAFnHMRJQrJcNFuRcEFAJo
---

# Hulpmiddelen voor de robot-roguelite (UE 5.9)

Overzicht van repo's, Claude Code-tools, assets, plugins en documentatie die passen bij de projectomschrijving (freeflow combat, C++ met Automation Tests, Motion Warping, contextuele animaties, GAS later, baked lighting). Niets is geïnstalleerd. Prijzen op Fab stonden niet in de opgehaalde pagina's; waar "prijs: zie Fab" staat, moet je het zelf nakijken.

## Eerst doen (top 6)

1. **Unreal MCP + Unreal Assistant in UE 5.9 aanzetten.** 5.9 (uit sinds 10 dec 2026) heeft een experimentele Unreal MCP-server die met de editor meestart, met toolsets voor gameplay testen, profiling en level building, en een FabToolset om Fab-assets te zoeken en toe te voegen. Unreal Assistant koppelt Claude Code aan de editor. Bron: [UE 5.9 is now available](https://www.unrealengine.com/news/unreal-engine-5-9-is-now-available), [forumpost](https://forums.unrealengine.com/t/unreal-engine-5-9-released/2880274).
2. **Epic's officiële Claude Code-plugin "Unreal Engine Skills".** MIT, gratis, \~1,7k sterren. Stuurt de draaiende editor via MCP (honderden tools in 30+ toolsets), met een SessionStart-hook. Vraagt de plugins ModelContextProtocol en AllToolsets in het project. [GitHub](https://github.com/EpicGames/unreal-engine-skills-for-claude-code-plugin) · [Claude-marketplace](https://claude.com/marketplace/plugins/unreal-engine-skills). Dit is de eerste keuze boven community-MCP-servers.
3. **Game Animation Sample Project (GASP)** van Epic, gratis, 500+ animaties, Motion Matching, Chooser. Laatste update voor UE 5.8 (aug 2026). [Blog 5.8](https://www.unrealengine.com/tech-blog/download-the-latest-game-animation-sample-project-now-updated-for-ue-5-8) · [docs](https://dev.epicgames.com/documentation/unreal-engine/game-animation-sample-project-in-unreal-engine).
4. **Tom Looman's Action Roguelike (C++)**, gratis sample, bijgewerkt sept 2026: abilities/buffs, melee-AI, pooling, significance manager. Het beste open C++-voorbeeld van projectstructuur voor een roguelike. [Pagina](https://tomlooman.com/unreal-engine-sample-game-action-roguelike/).
5. **Paragon-assets (gratis van Epic)** voor klassen als ridder, ninja en magiër: personages plus volledige animatiesets. [Paragon-update](https://www.unrealengine.com/blog/free-paragon-assets-get-an-update) · [gratis Epic-content](https://dev.epicgames.com/documentation/unreal-engine/free-epic-games-content-for-unreal-engine) · [Paragon-animaties al naar Manny geretarget (forum)](https://forums.unrealengine.com/t/kingboars-paragon-animations-retargeted-to-manny/2656824).
6. **Leesvoer over het ontwerp:** [Batman Arkham-combat analyse](https://gamedesignskills.com/game-design/batman-arkham-combat/), [Game Developer: Arkham design analysis 1](https://gamedeveloper.com/design/batman-arkham-design-analysis-part-1-) en [deel 2](https://gamedeveloper.com/design/batman-arkham-design-analysis-part-2-), [GDC: Punching Across the Room in Batman: Arkham Shadow](https://schedule.gdconf.com/session/punching-across-the-room-in-batman-arkham-shadow/914380), en de devlog [Making combat feel good](https://lghts.itch.io/iron-reclamation/devlog/1092177/making-combat-feel-good-fair-readable-and-responsive-ai) (attack-token-pool, positionering rond de speler, gelaagde animatie).

## 1. Claude Code: MCP, skills, plugins, hooks

| Wat | Licentie / prijs | Aanbeveling |
| --- | --- | --- |
| [Epic Unreal Engine Skills-plugin](https://github.com/EpicGames/unreal-engine-skills-for-claude-code-plugin) | MIT, gratis | Installeren. Officieel, onderhouden, werkt met de MCP van 5.9. |
| Unreal MCP + Unreal Assistant (ingebouwd in 5.9, experimenteel) | Gratis | Aanzetten; meer dan genoeg voor assets, levels en gameplay-tests vanuit Claude. |
| [quodsoler/unreal-engine-skills](https://claudemarketplaces.com/skills/quodsoler/unreal-engine-skills) | Gratis; licentie niet gecontroleerd | 27 kennisskills (C++-basis, animatie, GAS, StateTree, Niagara). Nuttig als naslag; kies enkel wat je nodig hebt (ue-cpp-foundations, ue-gameplay-abilities). |
| [runreal/unreal-mcp](https://github.com/runreal/unreal-mcp) | MIT, gratis | Alternatief zonder C++-plugin (Python remote execution), UE 5.4+. Alleen als de officiële route hapert. |
| [unreal-engine-mcp (PyPI)](https://pypi.org/project/unreal-engine-mcp/) | MIT, gratis | 162 tools, getest op 5.8. Zelfde rol als hierboven; niet nodig naast Epic's eigen MCP. |
| [unrealmcp (PyPI)](https://pypi.org/project/unrealmcp/) | Community gratis, niet meer actief; Pro betaald | Overslaan. |

**Voorstel voor hooks** (zelf te bouwen in `.claude/settings.json` van het gameproject):

- **Stop-hook die `Tools/build-and-test.ps1` draait**, zodat Claude pas klaar mag melden als de build en de Automation Tests groen zijn. Past bij je regel "eerst tests tonen".
- **PreToolUse-guard die bewerkingen van `*.uasset` en `*.umap` blokkeert**: binaire assets horen via de editor of MCP te veranderen, niet via tekstedits.
- **PostToolUse-check op `Source/**`** die waarschuwt als een nieuwe `.cpp` geen bijhorende test in `RobotRogueliteTests` heeft (eenvoudig naamcontrole-script).
- De SessionStart-hook van Epic's plugin geeft Claude bij elke start de MCP-context; niets extra nodig.

## 2. Open-source repo's en voorbeeldprojecten

| Repo | Wat erin zit | Licentie | Aanbeveling |
| --- | --- | --- | --- |
| [Tom Looman – Action Roguelike](https://tomlooman.com/unreal-engine-sample-game-action-roguelike/) | C++ roguelike, abilities, melee-AI, performance | Gratis (licentie op GitHub nakijken) | Referentie voor fase 4, 6 en 8. |
| [Lyra Starter Game](https://dev.epicgames.com/documentation/unreal-engine/lyra-sample-game-in-unreal-engine) | Epic's GAS-voorbeeld, modulaire game features | Gratis | Bekijken wanneer GAS komt; [Abilities in Lyra](https://dev.epicgames.com/documentation/unreal-engine/abilities-in-lyra-in-unreal-engine). Niet als basis gebruiken: te zwaar. |
| [tranek/GASDocumentation](https://deepwiki.com/tranek/GASDocumentation) | De standaarduitleg van GAS in C++ | Gratis | Verplichte lectuur vóór GAS. |
| [EveeGomes/slash-cpp-ue5](https://github.com/EveeGomes/slash-cpp-ue5) | C++-cursusproject: Motion Warping naar doelwit, montages, notifies, linked anim graphs | Licentie niet zichtbaar | Goed om te zien hoe Motion Warping in C++ aangestuurd wordt (fase 2–3). UE 5.2. |
| [kevinnewkevin/MotionCombatSystem](https://github.com/kevinnewkevin/MotionCombatSystem) | Data-gedreven melee met eigen "attack chooser" | Onduidelijk (geen LICENSE) | Idee-bron voor je contextuele aanvalskeuze; niet overnemen. UE 5.6. |
| [georgehuan1994/Unreal-Melee-Combat-System](https://github.com/georgehuan1994/Unreal-Melee-Combat-System) | Blueprint soulslike: combat/state-componenten, BT-nodes | MIT, gearchiveerd | Alleen als structuurvoorbeeld. |
| [marcpages2020/CombatSystem](https://awesome.ecosyste.ms/projects/github.com%2Fmarcpages2020%2FCombatSystem) | C++ combat met focus op game feel | GPL-3.0, sinds 2022 stil | Lezen mag; GPL-code niet in je game kopiëren. |
| [Freeflow Arena (itch)](https://jonnyrenaut.itch.io/freeflow-arena) | Speelbare Arkham-achtige game in UE5 | Gratis download, geen broncode | Om het gevoel te vergelijken. |

Er is geen sterke, actuele open-source freeflow-implementatie in C++ gevonden. Je eigen `URRCombatComponent` blijft de juiste weg; de repo's hierboven zijn referentie.

## 3. Kant-en-klare systemen (betaald, ter vergelijking)

| Product | Wat | Prijs | Aanbeveling |
| --- | --- | --- | --- |
| [Freeflow Combat – Game Formation](https://fab.com/listings/a51dbdb2-eb68-4d92-a5c7-f2509e6e162e) | Auto-snap targeting, counters, takedowns, 50+ animaties, v2.6 | Zie Fab; gratis demo | Speel de demo als referentie. Niet kopen: je bouwt het zelf in C++. |
| [StateTree Enemy AI Kit](https://www.fab.com/listings/c6e497b5-0736-4ac4-b37d-74b3a99a5404) | 4 vijandtypes, attack tokens, StateTree, UE 5.6–5.8 | Zie Fab | Interessant voor fase 4 als je StateTree kiest. |
| [Jack's Enemy Combat Systems](https://soljack.itch.io/jacks-enemy-combat-systems-for-ue) | Data-gedreven vijanden, wave manager, tokensysteem | Vanaf $20 | Goedkoop studiemateriaal voor fase 4 en 6. UE 5.1–5.6. |
| [Wave Spawning System](https://www.fab.com/listings/d73cbdf0-18ed-4411-a418-39841a9e3cd3) | Blueprint wave spawner, DataTables | Zie Fab | Niet nodig; een C++-wavemanager is klein. |

## 4. Animaties en assets

**Gratis eerst**

| Bron | Wat | Aanbeveling |
| --- | --- | --- |
| [Game Animation Sample](https://dev.epicgames.com/documentation/unreal-engine/game-animation-sample-project-in-unreal-engine) | 500+ locomotion-animaties, Motion Matching-setup | Basis voor locomotion (fase 7). |
| [Paragon-personages en -animaties](https://dev.epicgames.com/documentation/unreal-engine/free-epic-games-content-for-unreal-engine) | Volledige movesets (melee, magie, pistolen) | Bron voor ridder, ninja, magiër en gunslinger (fase 8–9). |
| Mixamo (Adobe) | Gratis vechtanimaties | Snel prototypen; retarget met de IK Retargeter. |
| [voxel vision – Free Animation Library](https://forums.unrealengine.com/t/voxel-vision-free-animation-library/2495655) | \~100 animaties, waaronder 7 counter/attack, roll, slide | Handig, maar gebruikers melden root-motionfouten. |

**Betaald, gericht op freeflow** (prijzen: zie Fab of itch)

| Pack | Inhoud | Fase |
| --- | --- | --- |
| [Counter Attack](https://fab.com/listings/e6cfcf72-1e0f-4865-b886-97fcd34036fd) | 36 kick/punch-counters met reacties, bedoeld voor freeflow | 4 |
| [Counter & Finisher Animations](https://www.fab.com/listings/0a5b4bd8-bef8-4dc9-8b4e-4b1aac8677a5) | 15 counters, 10 finishers, 5 throw-finishers met reacties | 4–5 |
| [Melee Combat Counters (Rapa Motion)](https://rapamotion.itch.io/meleecounters) | 57 mocap-counters, root motion, Manny/MetaHuman/Mixamo; vanaf $29,99 | 4 |
| [Hand to Hand Finishers Vol. 1](https://www.fab.com/listings/7c627390-107a-438c-8e48-49d0a62a9e5b) | 12 gepaarde finishers op Mannequin (2020) | 5 |
| [Brutal Finishers – Hand and Knife](https://fab.com/listings/851c49a7-a1d5-4df2-9ca7-204569f0f4ea) | 60 gepaarde animaties | 5 |
| [Sword Takedown Pack](https://www.fab.com/listings/dc5571ef-9236-4dba-bb2e-3023f67fdd15) | 20 gepaarde takedowns met zwaard | 8 (ridder/ninja) |
| [GunFu Pistol Attacks](https://fab.com/listings/298050d1-73ec-42e9-937c-cdfcfbd4f3f3) | Gun-fu en gepaarde pistoolaanvallen | 9 (gunslinger) |
| [XM3 Combat Animations Pack #01](https://forums.unrealengine.com/t/xm3-studios-combat-animations-pack-01/2675083) | 20 mocap-slagen en -trappen, Manny | 2 |

**Robotpersonage (fase 7)**

- [Modular Sci-Fi Robot Low-poly Stylized](https://www.fab.com/listings/de70708d-416a-4652-ba23-78b1b4d05128): modulaire robot op de UE5-Mannequin-skeleton, 53+ animaties. Goede kandidaat om wissel-onderdelen te testen.
- [Sci-Fi Cyber Robot Character 05](https://www.fab.com/listings/2fcd6e87-a031-46ce-b245-6b74b99f8b93): 36 modulaire onderdelen, UE4-skeleton (retargetbaar).
- Overweeg ook Unreal Canvas (5.9, experimenteel) of de Meshy-skill om placeholder-onderdelen te genereren.

## 5. Engine-plugins (ingebouwd)

| Plugin | Rol | Fase |
| --- | --- | --- |
| Motion Warping | Warpen naar het doelwit | 1–5 (al aan) |
| Contextual Animation | Gepaarde counters en takedowns | 4–5 |
| Pose Search (Motion Matching) + Chooser | Locomotion per robotniveau, contextuele keuze | 7 |
| Gameplay Abilities (GAS) | Abilities, cooldowns, upgrades | 7–8 |
| StateTree / Behavior Tree + EQS | Vijand-AI, cirkelen rond de speler | 4 |
| ModelContextProtocol + AllToolsets | Claude ↔ editor | Nu |

## 6. Officiële documentatie per fase

| Fase | Documentatie |
| --- | --- |
| 2 Combo | [Motion Warping](https://dev.epicgames.com/documentation/unreal-engine/motion-warping-in-unreal-engine), [Automation Test Framework](https://dev.epicgames.com/documentation/unreal-engine/automation-test-framework-in-unreal-engine), [C++-tests schrijven](https://dev.epicgames.com/documentation/unreal-engine/write-cplusplus-tests-in-unreal-engine), [Automation Spec](https://dev.epicgames.com/documentation/unreal-engine/automation-spec-in-unreal-engine) (BDD-stijl, handig voor combo-regels), [Low-Level Tests](https://dev.epicgames.com/documentation/unreal-engine/low-level-tests-in-unreal-engine) (snelle pure-logicatests, zoals de aanvalskeuze) |
| 3 Doelselectie | [Pose Warping](https://dev.epicgames.com/documentation/unreal-engine/pose-warping-in-unreal-engine), [AnimationWarping API](https://dev.epicgames.com/documentation/unreal-engine/API/PluginIndex/AnimationWarping) |
| 4 Vijanden | [StateTree quick start](https://dev.epicgames.com/documentation/unreal-engine/statetree-quick-start-guide), [StateTree overzicht](https://dev.epicgames.com/documentation/unreal-engine/overview-of-state-tree-in-unreal-engine), [Behavior Tree](https://dev.epicgames.com/documentation/unreal-engine/behavior-tree-in-unreal-engine---overview), [AI-overzicht](https://dev.epicgames.com/documentation/unreal-engine/artificial-intelligence-in-unreal-engine), [Contextual Animation API](https://dev.epicgames.com/documentation/unreal-engine/API/Plugins/ContextualAnimation/UContextualAnimUtilities), [community: StateTree beginners guide](https://forums.unrealengine.com/t/community-tutorial-a-statetree-beginners-guide/2726073) |
| 5 Freeflow compleet | Contextual Animation (zie hierboven), Arkham-analyses uit de top 6 |
| 6 Roguelite-loop | [Tom Looman Action Roguelike](https://tomlooman.com/unreal-engine-sample-game-action-roguelike/), [GPU Lightmass](https://dev.epicgames.com/documentation/unreal-engine/gpu-lightmass-global-illumination-in-unreal-engine), [CPU Lightmass](https://dev.epicgames.com/documentation/unreal-engine/cpu-lightmass-global-illumination-in-unreal-engine), [Static light mobility](https://dev.epicgames.com/documentation/unreal-engine/static-light-mobility-in-unreal-engine) |
| 7 Robotprogressie | [Motion Matching](https://dev.epicgames.com/documentation/unreal-engine/motion-matching-in-unreal-engine), [Pose Search API](https://dev.epicgames.com/documentation/en-US/unreal-engine/API/Plugins/PoseSearch), [GASP](https://dev.epicgames.com/documentation/unreal-engine/game-animation-sample-project-in-unreal-engine) |
| 8 Uitbreiding | [Lyra](https://dev.epicgames.com/documentation/unreal-engine/lyra-sample-game-in-unreal-engine), [Abilities in Lyra](https://dev.epicgames.com/documentation/unreal-engine/abilities-in-lyra-in-unreal-engine), [GASDocumentation](https://deepwiki.com/tranek/GASDocumentation) |
| 9–10 | Paragon-animaties, gepaarde takedowns; 5.9 Guided Animation (experimenteel) voor eigen baas-animaties |

## Kanttekeningen

- **UE 5.9 is vijf dagen oud.** Veel Fab-packs en community-tools vermelden 5.6–5.8. Animatiepacks werken meestal gewoon; code-plugins moet je testen.
- **Nieuwe EULA in 5.9:** omzetdrempel voor seats naar $10 miljoen; royalty blijft 5% boven $1 miljoen bruto per product. Voor jou verandert er nu niets. [GamingOnLinux](https://www.gamingonlinux.com/2026/12/epic-games-get-more-generous-with-the-new-unreal-engine-5-9-eula/).
- **Fab-prijzen** stonden niet in de opgehaalde pagina's; kijk ze na voor je koopt. Kijk ook naar Fab's maandelijkse gratis content.
- **GPL-repo's** (marcpages2020, WaveMP) enkel lezen, niet kopiëren.

## Volgende stap

Fase 2 komt eraan: installeer Epic's Claude Code-plugin, zet Unreal MCP aan in 5.9 en voeg de Stop-hook met `build-and-test.ps1` toe. Daarna levert de Automation Spec-documentatie de vorm voor de combo- en inputbuffertests.
