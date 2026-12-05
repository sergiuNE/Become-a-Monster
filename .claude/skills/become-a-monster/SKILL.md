---
name: become-a-monster
description: Stijl- en inhoudsregels voor de Roblox-game Become a Monster. Gebruik bij elk werk aan deze game, ontwerp, code, UI, map, monsters, 3D-modellen, VFX of teksten, zodat alles schattig, simpel en in een stijl blijft.
---

# Become a Monster: game bible

## Concept in een zin
Doe leuke activiteiten, verdien Snoep, brouw een drankje, word een monster met een eigen kracht.

## Toon: spannend, nooit gruwelijk (sinds 3 dec 2026)
Niet alles is schattig. Kleine wezens en Commons zijn schattig; vampiers, zombies, bazen en hogere rarities mogen stoer en gemeen kijken.

| Wel | Niet |
|---|---|
| Commons: grote glanzende ogen, ronde vormen | Bloed, wonden, gore, lichaamsdelen |
| Bazen en Epic+: gemene blik, gloeiende ogen, hoektanden, stekels | Horror-jumpscares, gillen van pijn |
| Vampier met cape en hoektanden, zombie met losse verbanden | Rottend vlees, open monden vol bloed |
| Verslaan = tik, sterretjes, poef, krachtbol | Doodgaan met lichaam, ragdoll |
| Schemer: paars-roze lucht met warme lantaarns | Pikdonker, mist waar je niks ziet |

Toets bij twijfel: zou een kind van 8 het spannend vinden of er nachtmerries van krijgen? Spannend = goed.

## Kleur
- Felle snoepkleuren, nooit pastel en nooit grijs (zelfde regel als Folk Stud UI).
- Dikke zwarte outlines op UI en op 2D-art.
- Elke zone een kleurtoon: Pumpkin Town oranje, Glow Woods paars en neongroen, Moon Meadow roze en zilver, Frosty Peaks ijsblauw, Candy Castle goud en roze.
- Rarity-kleuren staan in `Config.Rarities`.

## 3D-stijl: fijne voxels, 1 op 1 met de referenties (sinds 5 dec 2026, vervangt "glad")
- Referenties: `vault/02 Monsters/references/v3/` (bazen-sheets met draaiblad en kleurpalet, zone-sets met 9 dieren). Dat is de lat: zelfde vormen, kleuren en details.
- Fijne voxels (brickkit, K=2), gloeiende ogen en kristallen als accent, 3-4 tinten per kleur.
- Dieren die niet op een sheet staan: zelfde stijl en creativiteit als de sheets.
- Ledematen apart (armen, benen, staart, vleugels) zodat ze bewegen bij het lopen (12 animatieprincipes: aanloop, doorzwaaien, gewicht).
- **Grootte = rarity**: Common kniehoogte, Uncommon taille, Rare schouder, Epic 1.5x, Legendary 3x, Mythic 5x de speler.
- Spannend mag (gloeiende ogen, tanden), gruwelijk niet. Spoken en kleine monsters iets vriendelijker dan de referentie.
- Modelleren in Blender (MCP), mesh max ~10k driehoeken, kleur via texture.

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
