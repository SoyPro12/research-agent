---
type: vault-update
project: Research Agent
repo: SoyPro12/research-agent
bijgewerkt: 2026-12-31
---

# Onderzoek motivatiebrieven (29 december)

## Voor Logboek.md

- 2026-12-29: nieuw onderzoek `motivation-letters-job-applications` op vraag van Jonas ("deep research on how to write motivation letters for applying to jobs"). Engine v2.1.0, vijf researchers, 80 bronnen, twee verifiers. Het rapport staat in `topics/motivation-letters-job-applications/report.md` en heeft een regel in `INDEX.md`. De done-check liep via de Windows-CI, want een cloud-sessie heeft geen PowerShell.
- Negen pagina's die de researchers niet konden openen (werk.nl, Actiris, de VDAB-enquête bij 101 werkgevers, het artikel van Wingate en anderen, de ZAV-pagina) zijn door de lead via Firecrawl gelezen. Een researcher had een cijfer uit de VDAB-enquête verkeerd gelezen (83% leest eerst het cv, niet "83% gebruikt de brief"); dat is voor het rapport rechtgezet.

- 2026-12-31: PR 30 gemerged in `main` (merge-commit `f943775`), door Claude nadat Jonas "merge" schreef. De check op de PR was groen. Deze regel kwam er via een kleine vervolg-PR bij, omdat de notitie al gemerged was.

## Voor Beslissingen.md

- 2026-12-29: geen scopingvragen gesteld bij dit onderzoek. Keuze van Claude, omdat de vraag duidelijk genoeg was; de aannames staan in `brief.md` (motivatiebrief bij een cv, België en Nederland eerst, in het Engels omdat de vraag in het Engels kwam, geen sector). Jonas kan dat met een update-run bijsturen.

## Voor de hub (open punten)

- PR 30 is gemerged; het rapport staat op `main`. Geen open werk meer voor dit onderzoek.
- Mogelijk vervolg: een korte Nederlandstalige leesversie of een sjabloon voor één concrete vacature. Niet gevraagd, dus niet gemaakt.
- Engine-idee in `engine/ideas.md`: het uurlimiet van 100 paginaverzoeken wordt door alle researchers samen gedeeld en was op voor de laatste klaar was.
