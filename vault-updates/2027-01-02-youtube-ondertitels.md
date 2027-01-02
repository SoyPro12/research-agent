---
type: vault-update
project: Research Agent
repo: SoyPro12/research-agent
bijgewerkt: 2027-01-02
---

# Ondertitels van YouTube in de engine (2 januari)

## Voor Logboek.md

- 2027-01-02: PR 36 (Firecrawl, engine v2.2.0) is gemerged. Jonas controleerde in de desktop-app dat de `researcher` daar beide Firecrawl-tools krijgt, onder zijn connector-ID. De `verifier` heeft dezelfde namen in zijn bestand, maar is daar niet apart getest.
- 2027-01-02: ronde 2 gestart: engine v2.3.0 op branch `claude/project-thread-gswfdd`. Het nieuwe script `scripts/get-subtitles.ps1` haalt met yt-dlp de ondertitels van één YouTube-video op en bewaart ze als tekst met tijden. Een video zonder ondertitels geeft een duidelijke melding en stopt de run niet.
- 2027-01-02: yt-dlp 2026.12.12 staat op de laptop (`uv tool install "yt-dlp[default]"`, na Jonas' akkoord). De test daar vond drie fouten die in de cloud niet te zien waren: bij een video met nagesynchroniseerde audio kwam de Arabische versie terug, een niet-bestaande video gold als mislukt, en een onbeheerde run mocht het commando alleen via de Bash-tool uitvoeren. Alle drie zijn aangepast.
- 2027-01-02: PR 37 staat klaar. Benchmark (`improving-research-agent`): 11/11, 32 nieuwe bronnen, allemaal gelezen, ~454k tokens, 3 credits. Holdout (`rust-vs-go-cli-tools`): 11/11, 40 nieuwe bronnen, allemaal gelezen, ~477k tokens, 8 credits. De scores zijn gelijk aan die van v2.2.0. Ronde 2 gebruikte 16 van de 60 goedgekeurde credits.

## Voor Beslissingen.md

- Uit het verzoek van 2027-01-01: alleen ondertitels, nooit video of audio, en nooit cookies of een login. De `researcher` krijgt geen shell, omdat hij onbetrouwbare webpagina's leest: de hoofdsessie haalt de ondertitels op en geeft het bestand door.
- Ondertitels komen niet in de repo, want die is publiek. Het script weigert een map binnen de repo.

- 2027-01-02, Jonas: yt-dlp mag op de laptop, met hoogstens 60 Firecrawl-credits voor de runs van ronde 2 en de push naar de branch van PR 37.

## Voor Architectuur.md

- Hoofdsessie -> `scripts/get-subtitles.ps1` -> yt-dlp -> tekstbestand in een tijdelijke map -> `researcher` en `verifier` lezen het met Read. Hoogstens 3 video's per run.
- Ontbreekt yt-dlp of mislukt het, dan haalt een researcher het transcript via Firecrawl op: 5 credits, binnen de grens van 30 per run.
- `scripts/source-keys.ps1` ziet alle URL-vormen van één video als dezelfde bron.

## Voor de hub (open punten)

- Nog niet gezien: een volledige onderzoeksrun die zelf een video gebruikt. In de benchmark en de holdout kwam er geen voor.
- In de cloud werkt dit niet: YouTube is daar geblokkeerd.
