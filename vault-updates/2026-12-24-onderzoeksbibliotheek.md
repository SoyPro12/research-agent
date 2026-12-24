---
type: vault-update
project: Research agent
datum: 2026-12-24
---

# Vault-update Research agent: onderzoek beschikbaar voor andere projecten (2026-12-24)

Gemaakt in een cloud-sessie zonder toegang tot de vault. Verwerk dit op de laptop in `C:\Users\jonas\Obsidian Vault\Obsidian Vault\Research Agent\` (skill `/vault-bijwerken`) en verwijder daarna dit bestand.

## Ingang voor `Logboek.md`

```markdown
## 2026-12-24: onderzoek beschikbaar voor andere projecten

- Jonas vroeg dat alles wat de research agent schrijft bruikbaar is in zijn andere projecten, en dacht aan Obsidian. De vault staat op de laptop en is voor cloud-projecten niet bereikbaar, dus de repo op GitHub is de gedeelde plek geworden (zie [[Beslissingen]]).
- Nieuw in de repo (PR 27, op 2026-12-24 gemerged op vraag van Jonas): `INDEX.md` met één regel per rapport en document, de map `docs/` met Markdown-kopieën van de vier Claude Docs (doorlichting van de repo, hulpmiddelen voor de robot-roguelite, de UAF-samenvatting, de codecheck tegen de zes UAF-regels) en een `README.md` met de instructie voor andere projecten.
- `check.ps1` bewaakt de index: een rapport of een bestand in `docs/` zonder link in `INDEX.md` laat de done-check falen, net als een link naar een bestand dat niet bestaat. Vijftien nieuwe gevallen in `test-check.ps1`.
- De research-skill zelf is niet gewijzigd (dat is een engine-wijziging en loopt via `/upgrade-engine`). De check dwingt de indexregel af; het idee om stap 7 aan te vullen staat in `engine/ideas.md`.
- De repo is publiek. De codecheck beschrijft de game, maar die repo is zelf ook publiek, dus er komt niets nieuws naar buiten.
```

## Ingang voor `Beslissingen.md`

```markdown
## 2026-12-24: de repo op GitHub is de gedeelde plek voor onderzoek

- **Beslissing (Jonas):** andere projecten lezen het onderzoek uit `SoyPro12/research-agent` op GitHub, via `INDEX.md`. Obsidian blijft de plek waar Jonas zelf leest; de vault krijgt zijn notities zoals voorheen via `vault-updates/`.
- **Waarom:** de vault staat op de laptop. Een project in de cloud kan er alleen bij als de laptop aan staat en de map gedeeld is, en nieuwe notities komen pas in de vault als een laptop-sessie ze verwerkt. De repo is altijd bereikbaar en bevatte het UAF-rapport al.
- **Gevolg:** elk document voor Jonas krijgt een Markdown-kopie in `docs/` en een regel in `INDEX.md` (regel in `CLAUDE.md`, "Research library"). Andere projecten krijgen één instructie die naar de index wijst; die staat in `README.md`.
```

## `Architectuur.md`

Vul aan (structurele wijziging):

- **Onderzoeksbibliotheek.** `INDEX.md` in de root is de ingang voor andere projecten: één regel per `topics/<slug>/report.md` en per `docs/*.md`, met wat het document beantwoordt en wanneer je het leest.
- **`docs/`** bevat losse documenten buiten het engine-formaat (kopieën van Claude Docs), met de datum in de bestandsnaam en properties `title`, `date`, `language`, `about`, `kind`, `claude_doc`.
- **Bewaking.** Deel 5 van `scripts/check.ps1` controleert dat de index volledig is en dat zijn links bestaan, met exacte hoofdletters omdat paden op GitHub hoofdlettergevoelig zijn. Met `-Topic` (de Stop-hook tijdens een run) telt alleen de regel van dat onderwerp.

## Hub `Research agent.md`

- Zet `bijgewerkt` op 2026-12-24 (ook in `Logboek.md`, `Beslissingen.md` en `Architectuur.md`).
- Voeg een kopje **Onderzoeksbibliotheek** toe met een link naar de index: `https://github.com/SoyPro12/research-agent/blob/main/INDEX.md`. Staat de repo-kloon op de laptop, dan kun je de map `docs/` en `topics/` ook als gewone Markdown in Obsidian openen.
- Voeg toe onder **Open punten**:
  - De instructie uit `README.md` ("Research library") moet nog in de andere projecten komen. Het snelst via de superprompt in skills-library, dan rolt ze mee uit naar elk project.
  - Stap 7 van de research-skill noemt `INDEX.md` nog niet (idee in `engine/ideas.md`, voor een volgende engine-ronde).
- De eerdere open punten over de Claude Docs (UAF-samenvatting, codecheck) kunnen nu naar de bestanden in `docs/` verwijzen in plaats van naar de Claude Doc-links.
