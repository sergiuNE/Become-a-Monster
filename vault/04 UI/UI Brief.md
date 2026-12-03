---
tags: [ui]
stijl: folk-stud-ui
---
# UI Brief

Stijl: **Folk Stud UI** (skill `folk-stud-ui`). Wit studded sheet, geen titelbalk, titel op de bovenrand, dikke zwarte outlines, felste kleuren, draaiende lichtstralen achter beloningen, knoppen met lip en studs.

Ontwerpen voor **mobiel eerst** (liggend, 844 x 390) en dan pc (1920 x 1080).

## HUD (altijd zichtbaar)
| Element | Plek | Inhoud |
|---|---|---|
| Linkerrail | Links midden | Vierkante gradient-knoppen: Shop, Monsters, Quests, Daily, Settings |
| Snoepteller | Boven midden | Snoep-icoon + getal, telt op met een pop bij oppakken |
| Monsterbadge | Links onder | Portret van huidige monster, rarity-rand, naam |
| Krachtknop | Rechts onder | Grote ronde knop met het krachticoon, cooldown als taartdiagram |
| Zone-pijl | Boven | Kleine banner "Next zone: Glow Woods 500" als het doel dichtbij is |

## Schermen
1. **Potion Lab**: rij drankjes per zone als kaarten (flesje, prijs, kansen per rarity). Knoppen: Brew 1, Brew 3, Auto.
2. **Drankje openen**: flesje schudt, poef van rook in de rarity-kleur, lichtstralen draaien, monster springt eruit met naam en rarity. Knoppen: Become! en Later.
3. **Monster Book** (index): grid met alle monsters, niet gevonden = zwart silhouet met vraagteken. Klik = groot portret, kracht, bonus, waar te vinden.
4. **Mijn Monsters** (backpack): gevonden monsters, Equip-knop, huidige heeft een gouden rand.
5. **Shop**: gamepasses (2x Candy, Lucky Potions, Fast Walk) en snoeppakketten met featured kaart bovenaan.
6. **Quests**: dagelijks en wekelijks met voortgangsbalken.
7. **Daily Reward**: 7 dagen als rij kisten, vandaag springt op.
8. **Zone Unlock**: popup aan de poort, zoneafbeelding, prijs, Unlock-knop.
9. **Settings**: muziek, geluid, minder beweging, lage graphics.
10. **Laadscherm**: key art met de monsters op een rij voor de maan.

## Kleuren
- Knoppen: lime (bevestigen), oranje (kopen), paars (monsters), blauw (info), rood alleen voor X.
- Rarity-kleuren uit `Config.Rarities`.

## Icons
Uit het FOLK Icon Pack (`assets/ui/folk-icons/`): Eggs-map voor drankjes-achtige items, Currency voor snoep. Wat ontbreekt (snoep, drankjes, monsterportretten) maken we zelf in de stijl.

## Gemini-mockups v1 (3 dec 2026)
In `assets/ui/mockups/gemini/`: hud, potion-lab, potion-open-storyboard, monster-book, shop-daily. Goedgekeurd als richting.

Aanpassen bij de bouw:
- **Een snoep-icoon** overal (gedraaide snoep uit de HUD), niet de lolly-swirl.
- **Potion Lab**: prijs Pumpkin Town = 50 (uit Config), typfouten (Dony, Pumpkin Pol), Frosty en Candy ook "Unlock ...".
- **Monster Book**: alleen onze monsters (geen spin, koe of Brick Dragon), "Power" wordt kracht-naam + icoon, bonus als "x1.65".
- **Shop**: Robux-icoon in plaats van gouden munt, starter pack toont een van onze Mythics (Baby Dragon).
- **HUD**: "candy" spelfout, POWER-knop toont het krachticoon.
- **Storyboard**: bricks vliegen in de rarity-kleur, niet bruin.
- Extra (Index-ref): "Found in" paneel en "Claim All" beloning per zone overnemen in het Monster Book.

## Inspiratie
- Screenshots in `assets/ui/ideas/` (naamgeving in de README daar).

## Figma
- Bestand: nog aan te maken. Exports naar `assets/ui/mockups/`.
