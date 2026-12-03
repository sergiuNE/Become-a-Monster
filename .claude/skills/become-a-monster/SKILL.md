---
name: become-a-monster
description: Stijl- en inhoudsregels voor de Roblox-game Become a Monster. Gebruik bij elk werk aan deze game, ontwerp, code, UI, map, monsters, 3D-modellen, VFX of teksten, zodat alles schattig, simpel en in een stijl blijft.
---

# Become a Monster: game bible

## Concept in een zin
Doe leuke activiteiten, verdien Snoep, brouw een drankje, word een schattig monster met een eigen kracht.

## Toon: schattig, nooit eng
| Wel | Niet |
|---|---|
| Grote glanzende ogen, ronde vormen, korte pootjes | Rode of lege ogen, scherpe tanden in beeld |
| Vampier = vleermuiskind met te grote cape en hoektandje | Bloed, beten, doodskisten |
| Weerwolf = pluizige pup die achter zijn staart rent | Grommen, klauwen naar de camera |
| Mummie = losse verbandjes, struikelt | Rottend, zombie-achtig |
| Knock-out = sterretjes en een "bonk" | Doodgaan, ragdoll met geluid van pijn |
| Schemer: paars-roze lucht met warme lantaarns | Pikdonker, mist waar je niks ziet |

Toets bij twijfel: zou een kind van 6 het een knuffel willen? Zo nee, aanpassen.

## Kleur
- Felle snoepkleuren, nooit pastel en nooit grijs (zelfde regel als Folk Stud UI).
- Dikke zwarte outlines op UI en op 2D-art.
- Elke zone een kleurtoon: Pumpkin Town oranje, Glow Woods paars en neongroen, Moon Meadow roze en zilver, Frosty Peaks ijsblauw, Candy Castle goud en roze.
- Rarity-kleuren staan in `Config.Rarities`.

## 3D-stijl
- Low-poly "speelgoed": afgeronde vormen, smooth shading, effen kleuren of eenvoudige gradient, geen realistische textures.
- Monsters zijn een volledige character-morph (R15-compatibel) of een R15 met accessoires. Hoofd groter dan normaal (chibi, verhouding hoofd:lichaam ongeveer 1:1.5).
- Elk monster heeft een herkenbaar silhouet en een signatuurkleur.

## Inhoud
- Monsterlijst en krachten: `src/ReplicatedStorage/Shared/Config.luau` en `vault/02 Monsters/Monsters.md`.
- Map: `vault/03 Map/Map Brief.md`. UI: `vault/04 UI/UI Brief.md`.
- Conflict alleen in fase 2 (stad): tikken en knock-out. Nooit "kill", "murder", "steal" in UI-tekst. Gebruik "bonk", "catch", "grab back".

## Teksten in de game
- Engels, kort, uitroepteken mag. Max 3 woorden op knoppen.
- Geen emoji in code-strings; iconen komen uit het icon pack.

## Werkwijze
- UI altijd via de `folk-stud-ui` skill.
- Elke nieuwe mechaniek eerst in `vault/01 Design/` beschrijven, dan bouwen.
