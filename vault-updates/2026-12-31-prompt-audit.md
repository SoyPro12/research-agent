---
type: vault-update
project: Research Agent
repo: SoyPro12/research-agent
bijgewerkt: 2026-12-31
---

# Prompt-audit van de instructiebestanden (31 december)

## Voor Logboek.md

- 2026-12-31: prompt-audit op vraag van Jonas (`/claude-api prompt-audit`), op `main` commit `f943775`, engine v2.1.0. Nagekeken: `CLAUDE.md`, de vier eigen skills en de drie agents, tegen Claude Fable 5.2 en Claude Sonnet 5.6. Elf bevindingen, vier met hoge zekerheid. Het rapport staat in `docs/2026-12-31-prompt-audit.md`, heeft een regel in `INDEX.md` en zit in PR 33. Geen van de voorgestelde wijzigingen is toegepast.
- De vier zekerste bevindingen: `CLAUDE.md` spreekt zichzelf tegen over regels schrappen (regel 18 tegenover regel 80 en regel 8); de researcher en de verifier mogen één citaat per bron geven en moeten toch een bewijszin per bevinding leveren; de upgrade-skill verwijst naar een kolom "Score" die "Evals" heet; `verifier.md` ontbreekt in de lijst van enginebestanden.

> [!note] Grenzen van de audit
> De lokale git in de cloud-sessie was te oud voor de blame-stap, dus de geschiedenis is niet geraadpleegd. `.claude/settings.json` en `.mcp.json` zijn niet gelezen. Er is niets uitgevoerd, dus geen enkele wijziging is gemeten.

## Voor Beslissingen.md

- Nog geen beslissing. Vijf bevindingen wachten op een keuze van Jonas:
  - Mag Claude verouderde regels zelf schrappen en achteraf tonen, of eerst voorstellen en wachten op een ja? De tekst staat in `fable-prompt.md` in skills-library.
  - Wordt de citaatlimiet van de researcher en de verifier versmald tot citaten buiten de bewijszinnen?
  - Telt een engineronde als "minimal change" voor de zin "This codebase is yours"?
  - Hoort het effortniveau in de instellingen in plaats van in de tekst?
  - Welke processtappen mogen weg bij een kleine wijziging? De goedkoopste is commitberichten uit de Humanizer-regel halen.

## Voor de hub (open punten)

- Het rapport en de voorgestelde diff wachten op Jonas' oordeel.
- De hunks voor de engine (INDEX.md in stap 7, het aantal researchers, het budget van de researcher) gaan elk in een eigen ronde van `/upgrade-engine`.
- De hunks voor de upgrade-skill en regel 4 van `CLAUDE.md` (kolomnaam, `verifier.md` in de lijst) zijn tekstcorrecties zonder meting.
- Regel 70 van `CLAUDE.md` (planning-with-files) komt uit de superprompt, dus een wijziging hoort mogelijk ook daar.
