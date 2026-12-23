# Vault-update Research agent: UAF-onderzoek (2026-12-23)

Gemaakt in een cloud-sessie zonder toegang tot de vault. De eerstvolgende sessie op Jonas' laptop zet dit in `C:\Users\jonas\Obsidian Vault\Obsidian Vault\Research Agent\` (volgens "Obsidian-vault bijhouden" in `CLAUDE.md`) en verwijdert dit bestand daarna.

## Ingang voor `Logboek.md`

```markdown
## 2026-12-23: eerste echte onderzoek, Unreal Animation Framework voor free-flow combat

- `/research` gedraaid met engine v2.1.0 op het onderwerp `unreal-animation-framework-combat`: 5 researchers, 61 bronnen (60 gelezen), 16 claims nagekeken door 2 verifiers (15 bevestigd, 1 pagina onbereikbaar voor de verifier), evals 10/10.
- Rapport: `topics/unreal-animation-framework-combat/report.md`. Leesversie voor Jonas als Claude Doc: https://claude.ai/artifact/FE483Brqkms7kV28mvCqpT
- Uitkomst in één zin: UAF is in UE 5.9 nog Experimental en vervangt Animation Blueprints pas op termijn; de combat blijft op Animation Blueprint, montages en Motion Warping, met UAF als getest zijspoor.
- Dit is de eerste run op een onderwerp buiten de benchmark en de holdout van de engine.
- Cloud-sessie: de done-check liep via de Windows-CI, en `engine/runs.csv` is met een Python-versie van `Get-RunsCsv` geschreven. De CI vergelijkt dat bestand met wat het echte script zou maken.

> [!warning] Wat de engine miste
> De researchers kunnen pagina's van dev.epicgames.com niet lezen: die laden met JavaScript en WebFetch krijgt ze leeg terug. Ze gingen daardoor ver over hun budget (39 tot 57 tool-aanroepen elk, ~299k tokens). De hoofdsessie heeft de FAQ, de 5.9-release notes en de API-indexen via Firecrawl gelezen (ongeveer 14 scrapes, betaald). Het idee voor een oplossing staat in `engine/ideas.md`.
```

## Ingang voor `Beslissingen.md`

```markdown
## 2026-12-23: bronnen uit Jonas' eigen game-repo tellen mee, met een waarschuwing

- **Beslissing**: het UAF-rapport gebruikt de proef uit de game-repo (PR 10 en `docs/specs/uaf-proef.md`) als bron, en zegt in de eerste alinea dat die bronnen niet onafhankelijk zijn.
- **Waarom**: het is het enige bewijs met metingen op dit project en op UE 5.9. Zonder die waarschuwing zou het rapport de eigen conclusie als extern bewijs tonen.
- **Genomen door**: Claude tijdens de run; Jonas kan het terugdraaien.
```

## Hub `Research agent.md`

- Zet `bijgewerkt` op 2026-12-23 (ook in `Logboek.md` en `Beslissingen.md`).
- **Status**: In gebruik. Eerste echte onderzoek gedaan (UAF, 2026-12-23); de PR daarvan staat open tot Jonas hem merget.
- Voeg toe onder **Open punten**:
  - Researchers kunnen JavaScript-pagina's niet lezen (zie [[Logboek]] van 2026-12-23): oppakken in een `/upgrade-engine`-ronde.
  - De zeven open vragen onderaan het UAF-rapport; vier ervan zijn in de eigen editor te beantwoorden.

## `Architectuur.md`

Geen wijziging: er is niets aan de engine of de scripts veranderd.
