# Vault-update Research agent: projectstandaard (2026-12-14)

Gemaakt in een cloud-sessie zonder toegang tot de vault. De eerstvolgende sessie op Jonas' laptop zet dit in `C:\Users\jonas\Obsidian Vault\Obsidian Vault\Research Agent\` (volgens "Obsidian-vault bijhouden" in `CLAUDE.md`) en verwijdert dit bestand daarna.

## Maak aan als het nog niet bestaat

### `Research agent.md` (hub)

```markdown
---
type: project
project: Research agent
status: actief
repo: https://github.com/SoyPro12/research-agent
bijgewerkt: 2026-12-14
---
# Research agent

**Doel**: Herbruikbare onderzoeksagent: `/research <topic>` schrijft een rapport met bronnen naar `topics/<slug>/`.

**Stack**: Claude Code-skill (`research`) en subagent (`researcher`), `engine/` met versie en changelog, PowerShell-scripts voor de done-check en metrics.

**Status**: In gebruik. Basis-skills staan in een open PR (#21).

## Open punten
- Zie de to-do-lijst in [[Logboek]] van 2026-12-14.

## Notities
- [[Beslissingen]]
- [[Logboek]]
- [[Architectuur]]
```

### `Beslissingen.md`, `Logboek.md`, `Architectuur.md`

Zelfde properties (`type` respectievelijk `beslissingen`, `logboek`, `architectuur`). `Architectuur.md` vul je uit de code en `CLAUDE.md`, met het archify-diagram zodra dat er is.

## Ingang voor `Logboek.md`

```markdown
## 2026-12-14 · Projectstandaard
- `CLAUDE.md` kreeg de secties "Werkinstructies (Fable 5.2)" en "Obsidian-vault bijhouden", volgens de standaard in skills-library (superprompt.md).
- PR: zie de PR "Projectstandaard: Fable-instructies en Obsidian-vault" in SoyPro12/research-agent.

## 2026-12-22 · Vaultpad verbeterd
- `CLAUDE.md` wees naar een map `Projecten/` die niet bestaat. Het pad is nu `C:\Users\jonas\Obsidian Vault\Obsidian Vault\Research Agent\`.
```

## Ingang voor `Beslissingen.md`

```markdown
## 2026-12-14 · Vault bijhouden per project
- **Wat**: elk project houdt zijn eigen map bij, rechtstreeks in de ene vault, met hub, beslissingen, logboek en architectuur. Cloud-sessies schrijven naar `vault-updates/` in de repo.
- **Waarom**: één plek waar de stand van elk project staat, ook voor sessies zonder context.
- **Afgevallen**: een aparte vault per project; notities alleen in de repo.
```
