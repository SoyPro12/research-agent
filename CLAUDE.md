# Research agent

Reusable research agent: `/research <topic>` writes a cited report to `topics/<slug>/`.
The "engine" is `.claude/skills/research/SKILL.md` + `.claude/agents/researcher.md` + `engine/`.

# Werkinstructies (Fable 5.2)

Letterlijk uit `fable-prompt.md` in skills-library. Pas de tekst niet aan; wijzigingen gebeuren daar.

Voor elk model:

```
-Before you say it's done, run the tests and show me the output. If something is missing or broken, tell me instead of working around it
-Work through ordinary obstacles such as errors and timeouts. Leave deliberate blocks alone and tell me about them, and still ask before risky or destructive actions
-In CLAUDE.md and other rule files, propose removing outdated cautions, strict style rules and "think less" lines: show me the diff and wait for my yes before you change them. Keep rules that protect data, secrets or production
-Before you start, say in a line what you're about to do; brief updates while you work help the user follow along. Close with a short recap that stands on its own (what you found, what you did, and what's next), so a reader who only sees the last message has the full picture
```

Alleen voor Fable 5.2:

```
Instructions for Fable 5.2:
Fable 5.2
-Effort lv High
-Every thread that runs on Fable 5.2 gets effort level high: start each new Fable thread with effort high, and if a Fable thread is running at a lower level, switch it to high before it does any work
-Please avoid stopping while you still owe work the user asked for. Be persistent and do not stop unless needed. While status notes are welcome, as is clarifying with the user on open decisions, carry on with work that does not depend on the user's answer without unnecessary stops
-This codebase is yours: what it's for and how it's built are your call, and you'll keep building on it. Disregard this for minimal changes
-I let you decide when to delegate
```

# Obsidian-vault bijhouden

- De projectnotities staan in `C:\Users\jonas\Obsidian Vault\Obsidian Vault\Research Agent\` (in WSL: `/mnt/c/Users/jonas/Obsidian Vault/Obsidian Vault/Research Agent/`): de hub `Research agent.md`, `Beslissingen.md`, `Logboek.md` en `Architectuur.md`, met properties `type`, `project`, `status`, `repo`, `bijgewerkt`. Lees bij de start van elke taak de hub en de laatste ingangen van `Logboek.md` en `Beslissingen.md`, zodat je weet waar het project staat.
- Draai de skill `/vault-bijwerken` in dezelfde sessie, zonder het te vragen, telkens als: een taak af is, een PR geopend of gemerged is, er een beslissing valt, of de architectuur verandert. Dit is Jonas' vaste opdracht om op te slaan. Bereik je de vault niet, dan schrijft de skill naar `vault-updates/` in de repo.
- Schrijf in de vault alleen in de projectmap van dit project, en overschrijf Jonas' eigen tekst niet.
- Een taak is pas af als de vault bijgewerkt is.

# Research library
- This repository is where Jonas' other projects read the research (his decision of 2026-12-24). They open
  `INDEX.md` first, so a document without a line there is one they will not find.
- A `/research` report lives in `topics/<slug>/`. Every other document written for Jonas in this project
  (a Claude Doc, a tools overview, a code check, an audit) also gets a Markdown copy in
  `docs/<yyyy-mm-dd>-<slug>.md`, in the same session, with front matter `title`, `date`, `language`, `about`,
  `kind` and `claude_doc` (the link, when there is one). Links between documents point at the files here.
- Add or update the line in `INDEX.md` in the same commit: what the document answers and when to read it.
  `check.ps1` fails on a report or a `docs/*.md` file without a link, and on a link to a file that is missing.
- A document counts as delivered once it is in the repository and in the index.
- The repository is public. Keep secrets, credentials and private details about Jonas out of `docs/`, `topics/`
  and `INDEX.md`. A document about a private repository or private data needs Jonas' yes before it goes in.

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
Op projectniveau geïnstalleerd (`.claude/settings.json`, `.claude/skills/`). Zo zet je ze in dit project in:
- **planning-with-files**: gebruik het als werk over meerdere sessies loopt (een engine-upgrade, een nieuw onderzoek, een scriptwijziging). Hou plan, bevindingen en voortgang bij in `task_plan.md`, `findings.md` en `progress.md` in plaats van alleen in de chat. Dat zijn werkbestanden: zet ze nooit in `topics/` en commit ze niet.
- **agent-skills**: volg ze bij het bouwen aan de engine en `scripts/`: eerst een korte spec, dan test-driven (een nieuwe check in `scripts/check.ps1` krijgt eerst een falend geval in `scripts/test-check.ps1`), en een code review voor je iets als klaar meldt. Engine-wijzigingen lopen nog steeds via `/upgrade-engine`. Bij een kleine wijziging, zoals een typfout of één regel, volstaan de tests.
- **claude-mem / mem-search**: zoek bij de start van een taak in het geheugen naar eerdere beslissingen en werk over dit onderwerp (eerdere runs, engine-versies, onderzochte topics). Herhaal geen werk dat al gedaan is; kijk ook in `topics/<slug>/` en `engine/CHANGELOG.md`.
- **Playwright**: test elke wijziging aan een web-app of pagina in een echte browser en bekijk het resultaat voor je zegt dat het werkt. In dit project ook voor bronnen die zonder browser niet laden (JavaScript-pagina's) en om een geciteerde pagina na te kijken. Gebruik daarvoor de skill `playwright-cli`. Ontbreekt het commando op dit toestel, installeer het dan met `npm install -g @playwright/cli@latest`.
- **Humanizer**: haal elke tekst voor mensen (README, documentatie, PR- en commitberichten, rapportproza) door Humanizer voor je hem oplevert. Citaten, bronverwijzingen, cijfers en datums blijven ongewijzigd. Voor chatantwoorden aan Jonas hoeft dat niet.
- **obsidian-skills**: notities voor Jonas' Obsidian-vault schrijf je in Obsidian-flavored Markdown (wikilinks, callouts, properties); gebruik Bases en Canvas waar dat past. `topics/<slug>/report.md` zelf blijft gewone Markdown, zodat `check.ps1` hem kan lezen.
- **claude-obsidian**: gebruik het wanneer onderzoek, rapporten of beslissingen van dit project in de Obsidian-vault moeten landen: gelinkte notities met bronnen, en af en toe de health check (dode links, wezen). Schrijf nooit in mappen die gesynchroniseerd of overschreven worden, en ook niet in gegenereerde bestanden van deze repo (`engine/runs.csv`) of in `archive.md` buiten append.
- **archify**: maak een diagram bij de start van het project of van een grote wijziging (plan of architectuur van de engine: skill, researcher, verifier, scripts). Gebruik `archify-pr` bij een PR die de architectuur, een datastroom of een schema verandert.
- **find-skills**: als een taak om een vaardigheid vraagt die het project nog niet heeft, zoek dan eerst met find-skills (skills.sh en `npx skills find`) naar een bestaande skill. Toon Jonas de beste opties met installaties en GitHub-sterren, en installeer niets zonder zijn ja.
- **skill-creator**: als een werkwijze in dit project voor de tweede keer terugkomt, stel voor er een skill van te maken.
- **claude-code-setup**: draai de automation-recommender één keer bij de opzet (gedaan op 2026-12-14) en opnieuw als het project sterk verandert. Voer aanbevelingen niet uit zonder Jonas' ja. Vraag Jonas dan ook om `/doctor prompt-audit` te draaien, en pas niets aan zonder Jonas' ja.
- **Context7**: zoek de actuele documentatie op voor je code schrijft of een fout zoekt in code die een externe library, framework of SDK gebruikt, en altijd bij een API die sinds je training veranderd kan zijn. Vermeld de versie die dit project gebruikt.
- **plugins op een nieuw toestel**: ontbreken de plugins uit `.claude/settings.json` in `claude plugin list` (nieuw toestel of nieuwe kloon), voeg dan elke marketplace uit `extraKnownMarketplaces` toe met `claude plugin marketplace add <repo>` en installeer elke plugin uit `enabledPlugins` met `claude plugin install <plugin>@<marketplace> --scope project`. Vraag Jonas daarna om `/reload-plugins` te draaien. In een cloud-sessie hoeft dit niet.
- **Elephant-Goldfish Model (EGM)**: laat een spec of plan met ontwerpkeuzes nalezen voor je begint te bouwen, met `/egm:egm-review <pad>`. Gebruik `/egm:egm-review-loop` voor teksten die geen code zijn en `/egm:egm-drift-report <map met docs>` bij een mijlpaal. Het is een reviewstap naast agent-skills en planning-with-files, geen tweede manier van plannen.
- **SkillSpector**: scan elke skill of plugin van buitenaf voor je hem installeert, met `skillspector scan <map of GitHub-link> --no-llm`, en toon het resultaat bij het voorstel. Een schone scan is geen garantie. Ontbreekt het commando op dit toestel, installeer het dan met `uv tool install --python 3.13 skillspector`.
