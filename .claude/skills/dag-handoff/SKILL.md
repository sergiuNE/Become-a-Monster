---
name: dag-handoff
description: Maak op het einde van een werksessie een korte handoff in de Obsidian-vault, zodat de volgende sessie met weinig tokens verder kan. Gebruik als Sergiu "handoff", "einde van de dag", "we stoppen" zegt, of als je zelf voorstelt om af te sluiten.
---

# Dag-handoff

Schrijf naar `vault/Handoffs/JJJJ-MM-DD.md` (bestaat hij al: `-2`, `-3` erachter). Maximaal ongeveer 60 regels. Geen geschiedenis vertellen, alleen wat de volgende sessie nodig heeft.

## Sjabloon

```markdown
---
datum: JJJJ-MM-DD
fase: <fase uit vault/01 Design/Roadmap.md>
tags: [handoff]
---
# Handoff JJJJ-MM-DD

## Gedaan
- <item> (`pad/naar/bestand`)

## Staat nu
- Branch: <naam>, laatste commit: <hash en bericht>
- Getest: <wat wel>. Niet getest: <wat niet>

## Open beslissingen
- [ ] <vraag aan Sergiu>

## Volgende stap
1. <eerste concrete taak>

## Skills voor de volgende sessie
- <skillnaam>: <waarom>
```

## Regels
- Verwijs naar bestanden en commits, kopieer hun inhoud niet.
- Geen wachtwoorden, keys of persoonlijke gegevens.
- Werk `vault/00 Home.md` bij: link naar de nieuwste handoff onder "Laatste handoff".
- Zeg daarna in een regel: "Handoff staat in vault/Handoffs/<bestand>. Start de volgende sessie met: lees die handoff."
