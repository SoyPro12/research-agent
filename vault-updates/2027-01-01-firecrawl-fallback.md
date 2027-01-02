---
type: vault-update
project: Research Agent
repo: SoyPro12/research-agent
bijgewerkt: 2027-01-01
---

# Firecrawl als vangnet in de engine (1 januari)

## Voor Logboek.md

- 2027-01-01: ronde 1 van twee op vraag van Jonas (via het Skills-project): engine v2.2.0 op branch `claude/project-thread-gswfdd`, in een draft-PR. `researcher` en `verifier` krijgen twee Firecrawl-tools (`firecrawl_scrape` en `alexandria_library_read`). WebFetch blijft eerst; Firecrawl komt pas na een mislukte of lege WebFetch van een pagina die ertoe doet. Reddit gaat rechtstreeks naar de databibliotheek en telt als zwakke bron.
- Getest in de cloud: zonder Firecrawl werken een researcher en een verifier hun taak af en melden ze de ongelezen pagina's. Een Firecrawl-scrape van de UAF-FAQ van Epic (een JavaScript-pagina) gaf de volledige tekst voor 1 credit.
- Getest op de laptop (2027-01-02, 6 credits): een researcher haalde twee Reddit-threads met reacties op, de verifier controleerde een bewering tegen dezelfde thread, en de UAF-FAQ van Epic werd gelezen na een lege WebFetch. Een onbeheerde sessie (`claude -p`) ziet Firecrawl onder de naam `mcp__claude_ai_Firecrawl__...`; een sessie in de desktop-app gebruikt een andere naam.
- Nog te doen op de laptop: de benchmark- en holdout-run. Een cloud-sessie laadt de gewijzigde agents niet opnieuw, dus die runs kunnen daar niet.

## Voor Beslissingen.md

- 2027-01-01: het verzoek (opgesteld in het Skills-project) vraagt Firecrawl in de engine als vangnet, met hoogstens 30 credits per onderzoeksrun. Jonas gaf die dag zijn saldo door: 1000 credits, vernieuwd op 9 januari. Zijn eigen akkoord voor het verbruik bij de benchmark- en holdout-run is op 2027-01-02 in de thread gevraagd en staat nog open. De tools komen via zijn claude.ai-koppeling, niet via `.mcp.json`.
- 2027-01-01, uit het verzoek: Agent-Reach komt er niet in. Zonder login werkten zoeken en lezen op Reddit niet, en met login gebruikt het standaard een gesloten browser. Het pakket `agent-reach` op PyPI nooit installeren.

## Voor Architectuur.md

- `researcher`: WebSearch, WebFetch, Read, plus `firecrawl_scrape` en `alexandria_library_read`. `verifier`: WebFetch, Read, plus dezelfde twee. Elke tool staat onder twee namen in het agentbestand: `mcp__Firecrawl__...` (cloud) en `mcp__claude_ai_Firecrawl__...` (laptop). Een naam die in een sessie niet bestaat, wordt overgeslagen.
- Budget per run: 30 credits. Researchers samen 20, verifiers samen 6, de hoofdsessie 4 plus wat de researchers overlaten. Het totaal staat in de Notes van de run, direct na de `counts:`-regel.

## Voor de hub (open punten)

- De PR van ronde 1 wacht op de laptoptests en de twee runs, daarna op Jonas' merge.
- Ronde 2 (ondertitels van YouTube met yt-dlp) begint na de merge van ronde 1 en krijgt een eigen PR.
- Onbeheerde rondes (`run-upgrade.ps1`) hebben Firecrawl niet in hun lijst van toegestane tools. De engine werkt dan zonder. Of ze het mogen gebruiken, is een keuze voor Jonas.
