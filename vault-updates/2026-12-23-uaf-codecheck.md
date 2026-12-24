# Vault-update Research agent: combatcode van de game naast de zes UAF-regels (2026-12-23)

Gemaakt in een cloud-sessie zonder toegang tot de vault. De eerstvolgende sessie op Jonas' laptop zet dit in `C:\Users\jonas\Obsidian Vault\Obsidian Vault\Research Agent\` (volgens "Obsidian-vault bijhouden" in `CLAUDE.md`) en verwijdert dit bestand daarna.

## Ingang voor `Logboek.md`

```markdown
## 2026-12-23: combatcode van de game nagekeken tegen de zes UAF-regels

- Vervolg op het UAF-onderzoek van dezelfde dag. Jonas koos op een beslissingskaart voor "Check the code": de combat- en animatiecode van de game (`SoyPro12/curly-octo-sniffle`, commit 83619ec, na fase 4) naast de zes regels uit het UAF-rapport leggen, zonder iets aan de game te wijzigen.
- Uitkomst als Claude Doc: https://claude.ai/artifact/UMu74jJ9YjreV1EVT3ucZa
- Vijf van de zes regels kloppen al. Regel 1 klopt maar half: `URRLocomotionAnimInstance` haalt zijn invoer zelf uit het personage, terwijl UAF vraagt dat spelcode ze aanreikt.
- Drie voorgestelde wijzigingen, geen ervan dringend: spelcode laat de bewegingsinvoer aanreiken (voor de proef van fase 7), de 14 montage-aanroepen achter één naad (voor fase 5), en `RealTurnAttackPerSector` ook op het UAF-personage laten draaien.
- Niet nagekeken: de binaire assets (Blueprints, montages, animaties). Ze staan in Git LFS en deze sessie mocht ze niet downloaden. Wat het document over assets zegt, komt uit de scripts en specs die ze maken. Er is niets gebouwd of getest.
- Aan de research-agent zelf is niets veranderd: geen engine-wijziging, geen nieuw onderwerp in `topics/`.
```

## `Beslissingen.md`

Geen nieuwe ingang: er is niets beslist. De drie wijzigingen zijn voorstellen voor de game en horen in de vault van de game als Jonas ze overneemt.

## Hub `Research agent.md`

- Zet `bijgewerkt` op 2026-12-23 (ook in `Logboek.md`).
- Voeg toe onder **Open punten**:
  - De codecheck van de game tegen de zes UAF-regels staat in een Claude Doc (zie [[Logboek]] van 2026-12-23). De vier controles op binaire assets staan nog open; ze kunnen in de editor op Jonas' laptop of desktop.

## `Architectuur.md`

Geen wijziging.
