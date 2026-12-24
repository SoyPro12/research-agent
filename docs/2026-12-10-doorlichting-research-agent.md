---
title: "Doorlichting research-agent repo"
date: 2026-12-10
language: nl
about: "research-agent (deze repo)"
kind: audit
claude_doc: https://claude.ai/artifact/GQxwLDp1Qf2gvxXBgr5Ror
---

# Doorlichting research-agent repo

Basis: `main` op commit `42b98a9` (engine v1.19.0, PR #18). Alleen gelezen, niets gewijzigd. CI (GitHub Actions) is groen op alle recente runs.

## 1. Wat het project doet

`/research <onderwerp>` schrijft een rapport met bronvermelding naar `topics/<slug>/` (`brief.md`, `report.md`, `sources.md`, `runs.md`). De "engine" bestaat uit drie delen:

- **Skill** `.claude/skills/research/SKILL.md`: 7 stappen. Brief, splitsen in 3-5 deelvragen, parallelle `researcher`-subagents, synthese, een onafhankelijke `verifier` die 8-20 claims naloopt, zelfcontrole tegen `engine/evals.md`, en een logregel in `runs.md`.
- **Agents** `researcher.md` en `verifier.md` (Sonnet, alleen WebSearch/WebFetch/Read). Strenge regels: elke bron `read` of `snippet-only`, letterlijke `evidence:`-citaten, nooit een zoekmachine-samenvatting als bron, sinds v1.19 een fetch-budget.
- **Scripts** (PowerShell 5.1): `check.ps1` (done-check), `test-check.ps1` (67 testgevallen), `source-keys.ps1` + `match-sources.ps1` (dubbele bronnen herkennen), `stop-hook.ps1` (blokkeert stoppen zolang de check faalt) en `run-upgrade.ps1` (onbewaakte upgrade-ronde in een headless sessie die zelf een PR opent).

De engine verbetert zichzelf via `/upgrade-engine`: één idee per ronde, versie-bump plus changelog, test op een benchmark-onderwerp (`improving-research-agent`) en een holdout-onderwerp (`rust-vs-go-cli-tools`) tegen overfitting. Er zijn 2 onderwerpen en 19 engine-versies, allemaal gemaakt op 26-27 november.

**Oordeel in één zin:** het proces is opvallend volwassen (versiebeheer, tests, CI, onafhankelijke verificatie, holdout, eerlijke logs), maar de laatste rondes leveren weinig op en het eigen benchmark-rapport is te groot geworden om nog bruikbaar te zijn.

## 2. Belangrijkste verbeterpunten

**Hoog**

1. **Het benchmark-rapport groeit zonder grens.** `improving-research-agent/report.md` is 158 KB (590 regels) met 371 bronnen in een `sources.md` van 100 KB. Elke update-run voegt toe en haalt bijna niets weg. Gevolgen: de lezer (volgens de brief jij zelf) haalt er niet snel een antwoord uit, elke run leest het hele bestand opnieuw in (kosten), en eval-punt 9 "Readable" slaagt toch, omdat het alleen naar de Summary kijkt.
2. **De evals zijn verzadigd.** 11/11 op elke run sinds v1.1.0. De echte meting zit in de `counts:`-regel, maar die wordt met de hand opgeteld (tokens "\~129k") en met de hand vergeleken. Er is geen script dat trends laat zien.
3. **Dalende meeropbrengst.** v1.13 t/m v1.18 gingen bijna allemaal over het herkennen van dubbele URL's (`.md`, fragmenten, taalsegmenten, host-aliassen). De changelog zegt zelf meermaals dat de nieuwe regel "live niet geraakt" werd. v1.19 hield de tokens gelijk en leverde minder nieuwe bronnen (+10 tegen +18).
4. **Risico in de onbewaakte modus staat nog open.** Volgens issue #94392 (in `ideas.md`) kan een headless `claude -p` met succes eindigen terwijl achtergrond-subagents na \~600 s zijn gestopt. Dan kan een researcher stilletjes ontbreken. `run-upgrade.ps1` controleert dat nog niet.

**Middel**

5. **Alleen Windows.** De scripts vereisen Windows PowerShell 5.1 en gebruiken backslash-paden (`topics\$Topic`). In een cloudsessie of op Linux (zoals deze doorlichting) draait de done-check niet, en dus ook de Stop-hook niet. Dat blokkeert geplande of cloud-runs.
6. **Het onderzoek is grotendeels naar binnen gericht.** Van de 2 onderwerpen gaat er één over de agent zelf, en het tweede is de holdout. Er is nog geen echt onderzoek dat jij voor iets anders gebruikt, terwijl dat de beste test van de engine zou zijn.
7. **`runs.md` is onleesbaar als data.** Notes-cellen van 2.000+ tekens in een Markdown-tabel (28 KB). Goed als logboek, slecht om te vergelijken.
8. **Gereedschapsgrenzen van WebFetch.** Lange pagina's worden rond 100k tekens afgekapt, pdf's lukken vaak niet, en op docs-domeinen wordt de prompt genegeerd (issue #73514). Veel bronnen blijven daardoor `snippet-only` (bijvoorbeeld 11/19 gelezen in de v1.16-run).

**Laag**

9. Vaste overhead per researcher (\~20-25k tokens), vooral door de lange known/top-bronlijsten in de prompt.
10. De Stop-hook kent geen sessie-id, dus een achtergebleven `.research-running` van een gecrashte sessie kan een nieuwe sessie hinderen.
11. Niets controleert of bron-URL's nog bestaan (linkrot), en er is geen archief van wat er gelezen is.
12. De `.claude/`-map is headless niet schrijfbaar, dus onbewaakte rondes kunnen de skill en agents niet aanpassen. Bewust zo gedocumenteerd, maar het beperkt automatisering.

## 3. Voorgesteld plan

In volgorde. Elke stap is een kleine branch en PR, volgens de regels in `CLAUDE.md`.

1. **Rapportvorm splitsen (engine MAJOR, v2.0.0).** `report.md` wordt een kort, actueel rapport (bijvoorbeeld maximaal \~15 KB). Oudere bevindingen verhuizen naar `archive.md`. Een eval-punt en een `check.ps1`-regel bewaken de maximale grootte. Daarna één update-run op het benchmark-onderwerp om het in te korten.
2. **Run-metriek als data.** Laat stap 7 ook een regel in `runs.csv` schrijven (datum, versie, onderwerp, researchers, bronnen, read, verify S/P/N/U, merged, dropped, tokens). Een klein script toont de trend. Dan wordt "is deze upgrade beter?" een getal in plaats van leeswerk.
3. **Onbewaakte modus dichten.** Zet `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1` in `run-upgrade.ps1`, of laat de skill vóór de synthese controleren dat elke gestarte researcher een rapport leverde.
4. **Scripts cross-platform.** Maak ze werkend onder PowerShell 7 (`pwsh`) op Linux, met `Join-Path` in plaats van backslashes, en voeg een `ubuntu-latest`-job toe aan CI naast Windows. Daarmee kunnen cloud- en geplande runs ook de done-check draaien.
5. **Een echt onderwerp onderzoeken.** Kies iets wat je zelf nodig hebt. Dat test de engine beter dan nog een ronde op het eigen onderwerp, en levert nieuwe ideeën voor `ideas.md`.
6. **Pauze op dedup-regels.** Neem pas weer een dedup-idee als de oefencheck in beide onderwerpen een telling boven 0 geeft. Richt de volgende rondes op dekking en kosten (punt 9, effort-niveaus per vraag).

## 4. Wat de gekoppelde connectors kunnen toevoegen

Let op: deze connectors werken in claude.ai en cloudsessies. Om ze lokaal in Claude Code op Windows te gebruiken, moet je ze als MCP-server aan het project toevoegen (`.mcp.json` plus een API-sleutel), en de researcher- en verifier-agents moeten die tools in hun `tools:`-lijst krijgen.

- **Firecrawl (grootste winst).** Pakt punt 8 direct aan. `firecrawl_scrape` geeft schone Markdown van lange pagina's en kan pdf's parsen. De research-tools (`firecrawl_research_search_papers`, `read_paper`, `related_papers`) zoeken in de volledige tekst van arXiv- en biomedische papers en volgen de citatiegraaf, precies waar het benchmark-onderwerp nu op abstracts blijft hangen. Voorstel: één engine-ronde waarin de researcher Firecrawl gebruikt voor pdf's en papers, en vergelijk de read-ratio en de tokens met v1.19. Let op de kosten per aanroep.
- **Supabase (optioneel, later).** Een kleine Postgres-tabel voor runs, bronnen en claims maakt vergelijken over onderwerpen en versies heen mogelijk, en met pgvector kun je zoeken in eerdere bevindingen of dubbele bronnen op betekenis vinden. Voor nu is `runs.csv` in de repo (stap 2) waarschijnlijk genoeg. Pas Supabase toe als je meer dan een handvol onderwerpen hebt.
- **Cloudflare.** Twee nuttige toepassingen. R2 als archief van gelezen pagina's (een snapshot per bron), zodat de verifier en latere runs bewijs terugvinden ook als een pagina verdwijnt (punt 11). En Workers of Pages om afgeronde rapporten als nette HTML-pagina te delen (al een idee in `ideas.md`). De Cloudflare-connector meldt zelf dat hij verouderd is ten gunste van de nieuwe Cloudflare API MCP-server.
- **Hugging Face (beperkt).** De engine kent HF-paperlinks al als arXiv-spiegels. Extra waarde zit vooral in een embedding-model voor dedup op titel of betekenis (het Crossref-DOI-idee in `ideas.md`), of in het publiceren van de bronnenset als dataset. Geen prioriteit.

## 5. Wat ik niet heb kunnen controleren

- `check.ps1` en `test-check.ps1` heb ik niet zelf gedraaid: deze omgeving heeft geen PowerShell. Wel is de laatste CI-run op `main` (27 november) geslaagd.
- Rapporten van het holdout-onderwerp heb ik bewust niet inhoudelijk beoordeeld, om de holdout-regel niet te ondermijnen.
