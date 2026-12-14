# Research agent

Reusable research agent: `/research <topic>` writes a cited report to `topics/<slug>/`.
The "engine" is `.claude/skills/research/SKILL.md` + `.claude/agents/researcher.md` + `engine/`.

# Commands
- Done-check: `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\check.ps1` (must print PASS)
- Test the checker: `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\test-check.ps1`
- Run metrics per engine version: `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\runs-csv.ps1 -Show` (writes `engine/runs.csv`)
- Research: `/research <topic>` · Improve the engine: `/upgrade-engine`
- One unattended upgrade round (fresh headless session, opens a PR): `powershell -NoProfile -ExecutionPolicy Bypass -File scripts\run-upgrade.ps1` (`-CheckOnly` to test the pre-checks). Merge its PR before the next round.

# Always
- Before saying a task is done, run the done-check (and test-check if `scripts/` changed); show command + output.
  No PowerShell (cloud session)? Use the `ci-check` skill: it gets the same result from the Windows CI.
- After changing a `.ps1` file, have the `ps-compat-reviewer` agent check it.
- Work on a branch; never commit to `main`. Small commits.
- Engine changes go through `/upgrade-engine`: bump `engine/VERSION` + `engine/CHANGELOG.md` in the same commit.
- Never mix an engine change and topic research in one commit.

# Gotchas
- Keep `scripts/*.ps1` pure ASCII. Windows PowerShell 5.1 reads BOM-less UTF-8 scripts as ANSI, so
  non-ASCII characters (even an invisible BOM in a regex) silently break them.
- `topics/<slug>/` with only `brief.md` is valid (topic scoped but not run yet).
- Edit hooks (`scripts/edit-guard.ps1`, in `.claude/settings.json`) block hand edits of `engine/runs.csv`,
  allow only appends to `topics/<slug>/archive.md`, and flag non-ASCII in `scripts/*.ps1` after an edit.
- Don't write report text, long prose or scripts through a Git Bash heredoc: apostrophes break the
  quoting and backslashes can get mangled. Write the file with the Write tool (scripts go in the scratchpad), then run it.

# Basis-skills
Op projectniveau geïnstalleerd (`.claude/settings.json`, `.mcp.json`, `.claude/skills/`). Zo zet je ze in dit project in:
- **planning-with-files**: gebruik het bij elke taak van meer dan een paar stappen (een engine-upgrade, een nieuw onderzoek, een scriptwijziging). Hou plan, bevindingen en voortgang bij in `task_plan.md`, `findings.md` en `progress.md` in plaats van alleen in de chat. Dat zijn werkbestanden: zet ze nooit in `topics/` en commit ze niet.
- **agent-skills**: volg ze bij het bouwen aan de engine en `scripts/`: eerst een korte spec, dan test-driven (een nieuwe check in `scripts/check.ps1` krijgt eerst een falend geval in `scripts/test-check.ps1`), en een code review voor je iets als klaar meldt. Engine-wijzigingen lopen nog steeds via `/upgrade-engine`.
- **claude-mem / mem-search**: zoek bij de start van een taak in het geheugen naar eerdere beslissingen en werk over dit onderwerp (eerdere runs, engine-versies, onderzochte topics). Herhaal geen werk dat al gedaan is; kijk ook in `topics/<slug>/` en `engine/CHANGELOG.md`.
- **Playwright**: test elke wijziging aan een web-app of pagina in een echte browser en bekijk het resultaat voor je zegt dat het werkt. In dit project ook voor bronnen die zonder browser niet laden (JavaScript-pagina's) en om een geciteerde pagina na te kijken.
- **Humanizer**: haal elke tekst voor mensen (README, documentatie, PR- en commitberichten, rapportproza) door Humanizer voor je hem oplevert. Citaten, bronverwijzingen, cijfers en datums blijven ongewijzigd.
- **obsidian-skills**: notities voor Jonas' Obsidian-vault schrijf je in Obsidian-flavored Markdown (wikilinks, callouts, properties); gebruik Bases en Canvas waar dat past. `topics/<slug>/report.md` zelf blijft gewone Markdown, zodat `check.ps1` hem kan lezen.
- **claude-obsidian**: gebruik het wanneer onderzoek, rapporten of beslissingen van dit project in de Obsidian-vault moeten landen: gelinkte notities met bronnen, en af en toe de health check (dode links, wezen). Schrijf nooit in mappen die gesynchroniseerd of overschreven worden, en ook niet in gegenereerde bestanden van deze repo (`engine/runs.csv`) of in `archive.md` buiten append.
- **archify**: maak een diagram bij de start van het project of van een grote wijziging (plan of architectuur van de engine: skill, researcher, verifier, scripts). Gebruik `archify-pr` bij het voorbereiden van een PR met een grote diff.
- **find-skills**: als een taak om een vaardigheid vraagt die het project nog niet heeft, zoek dan eerst met find-skills (skills.sh en `npx skills find`) naar een bestaande skill. Toon Jonas de beste opties met installaties en GitHub-sterren, en installeer niets zonder zijn ja.
- **skill-creator**: als een werkwijze in dit project voor de tweede keer terugkomt, stel voor er een skill van te maken.
- **claude-code-setup**: draai de automation-recommender één keer bij de opzet (gedaan op 2026-12-14) en opnieuw als het project sterk verandert. Voer aanbevelingen niet uit zonder Jonas' ja.
