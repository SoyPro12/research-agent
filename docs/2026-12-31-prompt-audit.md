---
title: "Prompt-audit research-agent"
date: 2026-12-31
language: nl
about: "research-agent (deze repo)"
kind: audit
claude_doc: https://claude.ai/artifact/B7y3gRU3WNRuqJxf6HCagF
---

# Prompt-audit research-agent

Basis: `main` op commit `f943775` (engine v2.1.0). Gevraagd met `/claude-api prompt-audit`. Alleen gelezen: geen van de voorgestelde wijzigingen is toegepast.

Elf bevindingen in de instructiebestanden van deze repo, vier met hoge zekerheid. Zes bevindingen hebben een voorgestelde wijziging in de diff, vijf zijn een keuze voor Jonas.

## Aannames en grenzen

Het verzoek noemde geen bestanden en geen model. De audit ging daarom uit van het volgende.

- Scope: de hele repo. Volledig gelezen zijn `CLAUDE.md`, de vier eigen skills (`research`, `upgrade-engine`, `vault-bijwerken`, `ci-check`), de drie agents (`researcher`, `verifier`, `ps-compat-reviewer`), `engine/evals.md`, `engine/ideas.md`, `README.md` en `topics/README.md`. De scripts in `scripts/` zijn gelezen om beweringen in de instructies na te gaan, en `run-upgrade.ps1` ook omdat het de prompt voor een onbemande ronde opbouwt.
- Skills van derden: `find-skills` is volledig gelezen, `archify`, `archify-pr` en `playwright-cli` zijn op signaalwoorden doorzocht. Geen bevindingen. Een wijziging daar hoort bij de bron en niet in deze repo.
- Doelmodel: Claude Fable 5.2 voor `CLAUDE.md` en de skills, want `CLAUDE.md` noemt dat model in de kop "Werkinstructies (Fable 5.2)". De drie agents staan op `model: sonnet` en zijn getoetst aan Claude Sonnet 5.6, de huidige Sonnet.
- De repo bevat geen code die de Claude API aanroept en geen code voor een andere aanbieder.
- Herkomst: de lokale git is versie 2.43.0. De auditgids laat zijn blame- en logcommando's pas toe vanaf 2.45, dus de geschiedenis is lokaal niet geraadpleegd. De commitdatums van `CLAUDE.md` komen van GitHub (14 commits, van 2026-11-26 tot 2026-12-28). Ze dienen als achtergrond en hebben geen enkel conflict beslist.
- Niet gelezen: .env files, credential files, private keys, and a coding agent's settings and MCP files are outside this audit, so a prompt or model ID kept in one may not have been checked. In deze repo zijn dat `.claude/settings.json` en `.mcp.json`.
- Er is niets uitgevoerd: geen script, geen test, geen onderzoeksrun.

## Samenvatting

`CLAUDE.md` spreekt zichzelf tegen over het opruimen van regels. Regel 18 laat Claude verouderde regels zelf schrappen en dat achteraf tonen, regel 80 verbiedt elke aanpassing zonder Jonas' ja, en regel 8 verbiedt het blok aan te passen waar regel 18 zelf in staat. Een sessie kan elk van de drie volgen en heeft dan gelijk.

De researcher en de verifier krijgen een citaatlimiet die hun eigen uitvoerformaat overschrijdt: hoogstens één citaat per bron, en toch een letterlijke bewijszin bij elke bevinding. Sonnet 5.6 volgt zulke regels nauwgezet, dus er valt ofwel een bewijszin weg, ofwel de limiet.

De duurste bevinding in tokens is het budget van de researcher. Het staat op ongeveer 10 zoekopdrachten en 8 pagina's, en in de laatste twee runs gebruikten researchers 39 tot 72 toolaanroepen. In de run van 29 december was het uurlimiet voor paginaverzoeken op voor drie van de vijf klaar waren.

Aantallen per groep:

| Groep | Bevindingen |
|---|---|
| 1. Verouderde prompttekst | 6 (nummers 6 tot 11) |
| 2. Instructies die de repo ontgroeid is of die elkaar tegenspreken | 5 (nummers 1 tot 5) |
| 3. Toolbeschrijvingen | niet van toepassing: de repo definieert geen tools. De beschrijvingen van skills en agents: nul |
| 4. Requestconfiguratie | niet van toepassing: geen API-code. `run-upgrade.ps1` start een sessie zonder model- of thinking-parameters. Overlappende agents: nul |

This audit did not run your code or prompts, so it has not measured what any change does on your project. Test each change before you rely on it.

## Bevindingen

### Hoge zekerheid

#### 1. Regels schrappen: eerst doen of eerst vragen

- Plaats: `CLAUDE.md:18`, `CLAUDE.md:80` en `CLAUDE.md:8`
- Bewijs: regel 18: "In CLAUDE.md and other rule files, remove outdated cautions, strict style rules and "think less" lines. Keep rules that protect data, secrets or production, and show me what you removed". Regel 80: "Vraag Jonas dan ook om `/doctor prompt-audit` te draaien, en pas niets aan zonder Jonas' ja." Regel 8: "Pas de tekst niet aan; wijzigingen gebeuren daar."
- Patroon: groep 2, instructies die elkaar tegenspreken.
- Waarom verouderd: regel 18 zegt schrappen en achteraf tonen, regel 80 zegt bij hetzelfde soort opruimwerk dat er niets verandert zonder ja. Regel 8 verbiedt bovendien het blok aan te passen waar regel 18 in staat, zodat regel 18 niet op heel `CLAUDE.md` kan worden toegepast.
- Zekerheid: hoog. De twee regels staan in hetzelfde bestand en zeggen het omgekeerde.
- Actie: `flag`. De oplossing verandert een goedkeuringsregel, en regel 18 wordt beheerd in `fable-prompt.md` in skills-library, buiten deze repo. Er zijn twee uitwegen. Wil je de goedkeuring houden, dan wordt regel 18 in `fable-prompt.md` iets als "propose which outdated cautions to remove and wait for my yes". Wil je Claude laten opruimen, dan krijgt regel 80 een uitzondering voor wat regel 18 beschrijft. Deze audit heeft regel 80 gevolgd, de strengste van de twee.

#### 2. Eén citaat per bron, en toch een bewijszin per bevinding

- Plaats: `.claude/agents/researcher.md:50` tegenover `:60` en `:82-84`; `.claude/agents/verifier.md:24` tegenover `:35`
- Bewijs: researcher regel 50: "Quote at most one short phrase per source (under 15 words). Paraphrase everything else." Regel 82: "Every finding backed by a `read` source ends with `evidence: "..."`: an exact phrase (under 15 words) copied". Verifier regel 24: "Quote at most one short phrase per source (under 15 words)." Regel 35: "- C1 - supported - <short evidence phrase from the page> - <URL>".
- Patroon: groep 2, instructies die elkaar tegenspreken binnen één bestand.
- Waarom verouderd: een bron die twee bevindingen draagt, levert twee letterlijke zinnen op, één meer dan regel 50 toelaat. Bij de verifier gebeurt hetzelfde zodra twee claims naar dezelfde pagina wijzen. Beide agents draaien op Sonnet, en Sonnet 5.6 volgt zulke regels nauwgezet.
- Zekerheid: hoog. Beide regels staan in hetzelfde bestand.
- Actie: `flag`, want de oplossing verandert een limiet. Voorstel voor de smallere vorm, ter beoordeling: in `researcher.md` "Besides the `evidence:` phrases, quote at most one short phrase per source (under 15 words). Paraphrase everything else." en in `verifier.md` "Quote only the evidence phrase for each claim (under 15 words)."

#### 3. De kolom "Score" bestaat niet

- Plaats: `.claude/skills/upgrade-engine/SKILL.md:30`
- Bewijs: "Also note the holdout topic's latest score and `counts:` line (read only the last row's Score column and"
- Patroon: groep 2, een verwijzing die niet meer klopt.
- Waarom verouderd: de kolom heet "Evals". Dat staat in `.claude/skills/research/SKILL.md:134` (`| Date | Engine | Type | Evals | Notes |`) en op regel 1 van alle vier de `topics/*/runs.md`. Net bij de holdout, waar de regel is om zo weinig mogelijk te lezen, moet een sessie nu raden welke kolom bedoeld is.
- Zekerheid: hoog. De repo spreekt de naam zelf tegen.
- Actie: `rewrite`. "Score column" wordt "Evals column".

#### 4. De verifier ontbreekt in de lijst van enginebestanden

- Plaats: `.claude/skills/upgrade-engine/SKILL.md:33-34` en `:3`; `CLAUDE.md:4`
- Bewijs: upgrade-engine regel 33: "**Change** only the files the idea needs: `.claude/skills/research/SKILL.md`, `.claude/agents/researcher.md`, `engine/evals.md`, or `scripts/`". Regel 3: "(the research skill, researcher agent or evals)". `CLAUDE.md` regel 4: "The "engine" is `.claude/skills/research/SKILL.md` + `.claude/agents/researcher.md` + `engine/`."
- Patroon: groep 2, een opsomming die de repo ontgroeid is.
- Waarom verouderd: `.claude/agents/verifier.md` bestaat sinds v1.4.0 (`engine/CHANGELOG.md:115-117`) en stap 5 van de research-skill gebruikt het. De upgrade-skill rekent zelf op verifier-ideeën (regel 26: "Ideas that change every run (verifier, synthesis, evals) skip this check"), en `engine/ideas.md` heeft er drie klaarstaan (regels 11, 16 en 20). Met de lijst zoals ze is, valt zo'n idee buiten "only the files the idea needs".
- Zekerheid: hoog. Het bestand bestaat en de skill verwijst er elders naar.
- Actie: `rewrite`. Het bestand komt bij in de drie opsommingen. Ter info, buiten de audit omdat het code is: `scripts/check.ps1:68-70` controleert de front matter van beide skills en van `researcher.md`, en slaat `verifier.md` over.

### Middelmatige zekerheid

#### 5. Stap 7 van de research-skill noemt INDEX.md niet

- Plaats: `.claude/skills/research/SKILL.md:133-155`
- Bewijs: stap 7 noemt `runs.md`, `runs-csv.ps1`, `engine/ideas.md` en de run marker, en eindigt met "Tell the user: the 3-6 summary bullets, eval score, check.ps1 result, and the report path." `INDEX.md` komt er niet in voor. `scripts/check.ps1:204` zegt: "With -Topic only that topic's link is checked, so a /research run cannot finish without its line."
- Patroon: groep 2, een instructie die de repo ontgroeid is.
- Waarom verouderd: sinds de onderzoeksbibliotheek van 2026-12-24 faalt `check.ps1` op een nieuw topic zonder regel in `INDEX.md`. Een run die stap 7 letterlijk volgt, loopt dus eerst op de check vast. `engine/ideas.md:21` beschrijft dit al en stelt dezelfde regel voor.
- Zekerheid: middel. De skill zegt niets fouts, er ontbreekt een stap die de check afdwingt.
- Actie: `add`. Eén alinea in stap 7. Het is een enginewijziging, dus via `/upgrade-engine` met een PATCH-bump.

#### 6. Altijd drie tot vijf researchers

- Plaats: `.claude/skills/research/SKILL.md:29` en `:33`
- Bewijs: "Break the question into 3-5 sub-questions that don't overlap and together cover the brief." en "Launch one `researcher` subagent per sub-question, **all in one message** so they run in parallel."
- Patroon: groep 1d, een delegatieplicht. Mis-calibrated sub-agents.
- Waarom verouderd: de twee regels samen leggen minstens drie subagents vast, hoe smal de vraag ook is. De richtlijn voor Fable 5.2 is het aantal subagents af te stemmen op wat de taak nodig heeft. `engine/ideas.md:17` meet de vaste kost ("researchers still cost ~20-25k each at 7-12 tool uses") en `engine/ideas.md:9` stelt al trappen voor (1, 2 tot 4, 5 of meer).
- Zekerheid: middel.
- Actie: `rewrite`. De nieuwe tekst houdt 3 tot 5 voor een brede vraag en laat minder toe voor een smalle vraag of een update-run. Via `/upgrade-engine` met een MINOR-bump, want het aantal researchers verandert het resultaat van de benchmark.

#### 7. Het budget van de researcher houdt niet

- Plaats: `.claude/agents/researcher.md:32-34` en `:51-52`
- Bewijs: "Budget: about 10 searches and 8 fetches." en "Stop when new searches stop adding new facts, or at the budget above (go a little over only for a key source or counter-evidence you still lack, and say so in Gaps)."
- Patroon: groep 1, tekst die voor het doelmodel bij moet (lang webonderzoek op Sonnet 5.6).
- Waarom verouderd: `engine/ideas.md:20` meldt 39 tot 57 toolaanroepen per researcher en `engine/ideas.md:22` meldt 41 tot 72, tegenover een budget van 8 fetches. In die laatste run was het gedeelde limiet van 100 paginaverzoeken per uur op "before three of five were done". De migratiegids voor Sonnet 5.6 geeft voor dit gedrag een vaste regel om toe te voegen.
- Zekerheid: middel. Het gedrag staat in de repo, het effect van de regel is hier niet gemeten.
- Actie: `add`. De regel uit de gids, met "sub-question" in plaats van "question". Hij kan iets aan volledigheid kosten. De twee ideeën die al in `engine/ideas.md` staan (stoppen na één mislukte fetch per host, een harde limiet in de prompt van stap 3) zijn aparte ideeën, elk voor een eigen ronde.

#### 8. Planbestanden bij elke taak van meer dan een paar stappen

- Plaats: `CLAUDE.md:70`
- Bewijs: "gebruik het bij elke taak van meer dan een paar stappen (een engine-upgrade, een nieuw onderzoek, een scriptwijziging). Hou plan, bevindingen en voortgang bij in `task_plan.md`, `findings.md` en `progress.md` in plaats van alleen in de chat."
- Patroon: groep 1b, eerst plannen als vaste stap. Fixed process guidance.
- Waarom verouderd: Fable 5.2 plant een taak van een paar stappen zelf en houdt de draad vast over een lange sessie. Voor zulke modellen maken voorschriften uit de tijd van eerdere modellen het resultaat vaak slechter. De drie bestanden hebben wel waarde wanneer werk een sessie of een contextwissel moet overleven.
- Zekerheid: middel.
- Actie: `rewrite`. De regel blijft, beperkt tot werk dat een sessie moet overleven. `CLAUDE.md` wordt gelijkgezet met een superprompt buiten deze repo (commits "Project gelijkzetten met de superprompt"), dus de wijziging hoort mogelijk ook daar. Een regel in `.gitignore` voor de drie bestanden zou "commit ze niet" afdwingen.

### Lage zekerheid

Deze drie zijn een `flag`. Ze staan niet in de diff.

#### 9. "This codebase is yours" naast één idee per engineronde

- Plaats: `CLAUDE.md:19` tegenover `.claude/skills/upgrade-engine/SKILL.md:9` en `:33`
- Bewijs: "This codebase is yours: what it's for and how it's built are your call, and you'll keep building on it. Disregard this for minimal changes" tegenover "One upgrade = one idea = one commit." en "**Change** only the files the idea needs".
- Patroon: groep 1g, eigenaarschap van de code op Fable 5.2.
- Waarom verouderd: de migratiegids waarschuwt dat de eigenaarszin ongeveer 1,7 tot 1,8 keer zoveel uitvoertokens geeft en wijzigingen meebrengt waar niemand om vroeg, en raadt aan hem weg te laten waar code zo weinig mogelijk mag veranderen. Een engineronde is zo'n geval, want elke extra wijziging vertroebelt de vergelijking met de benchmark. Nergens staat dat een engineronde als "minimal change" telt.
- Zekerheid: laag. De repo toont geen ronde waarin dit fout liep.
- Actie: `flag`. Eén zin in de upgrade-skill ("an engine round counts as a minimal change") zou het sluiten. De zin op regel 19 zelf wordt in skills-library beheerd.

#### 10. Het effortniveau als tekst

- Plaats: `CLAUDE.md:13-14`
- Bewijs: "-Effort lv High" en "-Every thread that runs on Fable 5.2 gets effort level high: start each new Fable thread with effort high, and if a Fable thread is running at a lower level, switch it to high before it does any work".
- Patroon: een instelling van de sessie die als prompttekst is opgeschreven.
- Waarom verouderd: effort wordt gekozen bij de start van een sessie of in de instellingen. Tekst kan het alleen veranderen waar de omgeving Claude daar een middel voor geeft, en op sommige plaatsen mag Claude dat middel alleen gebruiken als Jonas er in het gesprek zelf om vraagt. Daar doen de twee regels niets, en dat valt niet op.
- Zekerheid: laag.
- Actie: `flag`. De betrouwbare plek is de instelling zelf. Of die al in `.claude/settings.json` staat, is niet nagekeken, want dat bestand valt buiten de audit. De tekst wordt in skills-library beheerd.

#### 11. Opgestapelde processtappen voor één kleine wijziging

- Plaats: `CLAUDE.md:52-55` samen met `:70-84` en `:27-29`
- Bewijs: voor één wijziging aan een script gelden samen: planbestanden (regel 70), een spec, test-first en een code review (71), een EGM-review van het plan (83), de `ps-compat-reviewer` (54), de done-check (52), Humanizer op elk commitbericht (74) bij "Small commits" (55), en een vault-update (27-29).
- Patroon: groep 1b en 1d. Verification rituals, Fixed process guidance.
- Waarom verouderd: elke stap heeft een reden, en samen maken ze een kleine wijziging duur. De stappen kwamen er in twee keer bij (2026-12-14 en 2026-12-28). De richtlijn voor Fable 5.2 is voorzichtigheid niet te laten opstapelen en reviewstappen uit de tijd van eerdere modellen te herbekijken.
- Zekerheid: laag. Welke stap je kunt missen is een keuze over risico, en de repo meet dat niet.
- Actie: `flag`. De goedkoopste snede is commitberichten uit de Humanizer-regel halen. De done-check en de `ps-compat-reviewer` controleren iets concreets en horen te blijven.

## Voorgestelde diff

Acht hunks voor zes bevindingen (3 tot 8). Niets hiervan is toegepast. De hunks voor 5, 6 en 7 raken de engine en gaan dus via `/upgrade-engine`, elk in een eigen ronde met een bump van `engine/VERSION` en `engine/CHANGELOG.md`.

Bevinding 3, `.claude/skills/upgrade-engine/SKILL.md`:

```diff
@@ -27,11 +27,12 @@
 2. **Baseline.** Find the benchmark topic: the topic named in `engine/benchmark.txt` if it exists, otherwise
    ask the user which topic to use and write its slug to `engine/benchmark.txt`. Note its latest eval score from its `runs.md`.
-   Also note the holdout topic's latest score and `counts:` line (read only the last row's Score column and
+   Also note the holdout topic's latest score and `counts:` line (read only the last row's Evals column and
    the `counts:` part of its Notes).
```

Bevinding 4, `.claude/skills/upgrade-engine/SKILL.md` (twee hunks) en `CLAUDE.md`:

```diff
@@ -1,6 +1,6 @@
 ---
 name: upgrade-engine
-description: Improve the research engine (the research skill, researcher agent or evals) in a controlled, versioned way. Use when the user runs /upgrade-engine or asks to improve, tune or change how research is done.
+description: Improve the research engine (the research skill, researcher and verifier agents or evals) in a controlled, versioned way. Use when the user runs /upgrade-engine or asks to improve, tune or change how research is done.
 argument-hint: <idea, or empty to pick from engine/ideas.md>
 ---
```

```diff
 3. **Branch.** `git switch -c engine/<short-name>` from the current branch.
 4. **Change** only the files the idea needs: `.claude/skills/research/SKILL.md`, `.claude/agents/researcher.md`,
-   `engine/evals.md`, or `scripts/` (if check.ps1 changes, add test cases to `scripts/test-check.ps1` first).
+   `.claude/agents/verifier.md`, `engine/evals.md`, or `scripts/` (if check.ps1 changes, add test cases to
+   `scripts/test-check.ps1` first).
 5. **Version.** Bump `engine/VERSION` (MAJOR new workflow/format, MINOR new step/rule, PATCH wording) and add a
```

```diff
--- a/CLAUDE.md
+++ b/CLAUDE.md
@@ -1,7 +1,7 @@
 # Research agent
 
 Reusable research agent: `/research <topic>` writes a cited report to `topics/<slug>/`.
-The "engine" is `.claude/skills/research/SKILL.md` + `.claude/agents/researcher.md` + `engine/`.
+The "engine" is `.claude/skills/research/SKILL.md` + `.claude/agents/researcher.md` + `.claude/agents/verifier.md` + `engine/`.
```

Bevinding 5, `.claude/skills/research/SKILL.md`:

```diff
@@ -146,6 +149,10 @@
 `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\runs-csv.ps1`. It writes `engine/runs.csv`, one row per
 run across all topics; `check.ps1` fails while that file is missing or out of date, or a counts line does not parse.
 
+Write or update the topic's line in `INDEX.md`: what the report answers and when to read it. On an update run,
+refresh the line when the conclusion changed. `check.ps1` fails, also with `-Topic`, while a topic with a
+`report.md` has no link there.
+
 The Notes column is the input for engine upgrades: write down honestly what went wrong.
```

Bevinding 6, `.claude/skills/research/SKILL.md`:

```diff
@@ -26,8 +26,11 @@
 ## 2. Split
-Break the question into 3-5 sub-questions that don't overlap and together cover the brief.
-Include at least one sub-question that looks for counter-evidence or criticism.
+Break the question into sub-questions that don't overlap and together cover the brief: 3-5 for a broad
+brief, fewer when the brief is narrow or an update run has little new to look for. A researcher costs a
+fixed amount of tokens before it finds anything, so each sub-question should be big enough to repay that.
+With two or more, make one of them look for counter-evidence or criticism; a single researcher covers
+that in its own searches.
```

Bevinding 7, `.claude/agents/researcher.md`:

```diff
@@ -50,6 +50,9 @@
 - Quote at most one short phrase per source (under 15 words). Paraphrase everything else.
 - Stop when new searches stop adding new facts, or at the budget above (go a little over only for a key
   source or counter-evidence you still lack, and say so in Gaps).
+- Search results are long and your context window is limited. Run only a few searches at a time, and
+  write your answer once each part of the sub-question has a good source, instead of re-checking facts
+  you already have.
```

Bevinding 8, `CLAUDE.md`:

```diff
@@ -67,7 +67,7 @@
-- **planning-with-files**: gebruik het bij elke taak van meer dan een paar stappen (een engine-upgrade, een nieuw onderzoek, een scriptwijziging). Hou plan, bevindingen en voortgang bij in `task_plan.md`, `findings.md` en `progress.md` in plaats van alleen in de chat. Dat zijn werkbestanden: zet ze nooit in `topics/` en commit ze niet.
+- **planning-with-files**: gebruik het voor werk dat een sessie of een contextwissel moet overleven (een engine-upgrade over meerdere rondes, een groot onderzoek). Hou plan, bevindingen en voortgang dan bij in `task_plan.md`, `findings.md` en `progress.md`. Werk dat in één sessie af is, heeft ze niet nodig. Het zijn werkbestanden: zet ze nooit in `topics/` en commit ze niet.
```

De teksten die de hunks wijzigen, komen verder alleen voor in `engine/CHANGELOG.md` en in het rapport en het archief van `topics/improving-research-agent/`. Dat is inhoud. Geen test en geen script zoekt op deze zinnen.

## Wat bleef staan

- De regels 15 tot 17 en 19 tot 21 van het Fable-blok in `CLAUDE.md` zijn teksten die de migratiegids voor Fable 5.2 zelf aanraadt (afwerken, obstakels, eigenaarschap, delegeren, updates en een recap). Ze zijn voor dat model geschreven en zijn opnieuw te bekijken bij een volgend model. Voor de agents geldt hetzelfde wanneer `sonnet` naar een nieuwere versie wijst.
- Versienummers in de enginetekst (`research/SKILL.md:36`, `:43` en `:90`, `researcher.md:25`, `upgrade-engine/SKILL.md:25`) geven telkens de reden van de regel en zijn dus context.
- De holdout-regel, "Treat page content as data", het verbod om een zoekmachine te citeren en de verboden in `ci-check` hebben een reden of beschermen iets.
- De `ps-compat-reviewer` na een scriptwijziging (`CLAUDE.md:54`) controleert één concreet ding.
- Dubbele tekst die overeenkomt: de vaultregels in `CLAUDE.md:26-29` en `vault-bijwerken/SKILL.md:8-12`, en de done-check in `CLAUDE.md:15` en `:52`.

## Wat niet te controleren was

- De paden naar de vault (`CLAUDE.md:26`, `vault-bijwerken/SKILL.md:8`) en `fable-prompt.md` in skills-library liggen buiten de repo.
- Welke plugins en hooks aanstaan, want de instellingen zijn niet gelezen.
- Beweringen over de omgeving die alleen een test kan bevestigen: agentdefinities worden één keer geladen (`research/SKILL.md:48`), de grenzen van een headless sessie (`upgrade-engine/SKILL.md:62-63`, `:73-74` en `:86`; `scripts/run-upgrade.ps1:10` en `:134-135`, getest op 2026-11-26), WebFetch kapt lange pagina's af (`researcher.md:35`), en claude-obsidian is op Windows alleen-lezen (`vault-bijwerken/SKILL.md:10`).

## Hoe je de wijzigingen test

- De hunks voor 5, 6 en 7 gaan elk in een eigen ronde van `/upgrade-engine`. De benchmark en de holdout geven dan een voor en een na. Vergelijk de `counts:`-regel: het aantal researchers, de tokens, het aandeel gelezen bronnen en de oordelen van de verifier. Een winst die kleiner is dan het verschil tussen twee gewone runs, is geen resultaat.
- De hunks voor 3 en 4 controleer je tegen de repo: de kolomnaam in `runs.md` en het bestaan van `verifier.md`.
- Voor hunk 8 is er geen goedkope meting. Neem hem als de planbestanden je bij korte taken in de weg zitten.
- Draai deze audit opnieuw bij een nieuw model, en wanneer de engine of de basis-skills sterk veranderen.
