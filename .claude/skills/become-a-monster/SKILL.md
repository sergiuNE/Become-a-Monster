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

## 3D-stijl: premium brick-built (sinds 3 dec 2026)
- Referenties: `vault/05 Art/references/` (brick army, sphinx boss). Dat is de lat.
- Monsters zijn gebeeldhouwd uit mini-bricks, plates, slopes en tiles met zichtbare studs. Rondingen = getrapte slopes.
- 3 tot 4 tinten per kleur plus een accent (goud, edelsteen, neon). Nooit een vlakke kleur.
- Versiering: kroon, pantser, edelstenen, patronen.
- **Grootte = rarity**: Common kniehoogte, Uncommon taille, Rare schouder, Epic 1.5x, Legendary 3x, Mythic 5x de speler.
- In Roblox: grove brick-vormen als geometrie, studs en naden via texture en normal map (anders te zwaar).
- Modelleren in Blender (MCP) en Kiln (`assets/models/kiln/`, server `kiln_workspace`).
- Morph moet R15-compatibel blijven (rig en animaties delen).
- Stoer, gemeen en indrukwekkend mag; gruwelijk niet: geen bloed, geen gore.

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
