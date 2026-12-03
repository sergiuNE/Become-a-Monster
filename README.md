# Become a Monster

Roblox-simulator voor alle leeftijden. Je verzamelt snoep met leuke activiteiten, brouwt een monsterdrankje en verandert in een schattig monster. Elk monster heeft een eigen kracht. Alle monsters die je vindt komen in je Monster Book, en je kan altijd wisselen.

Niet eng, wel grappig: denk aan een vampiertje met een te grote cape en een weerwolfpup die achter zijn staart aan rent.

## Kernlus

```
Activiteit doen  ->  Snoep verdienen  ->  Drankje brouwen  ->  Nieuw monster
      ^                                                          |
      +------------ sterkere kracht, nieuwe zone <---------------+
```

1. **Activiteit**: snoep zoeken, pompoenen rollen, spookrace, maansprong.
2. **Snoep**: de enige munt in fase 1.
3. **Drankje**: in het Potion Lab koop je een drankje, je krijgt een willekeurig monster (Common tot Mythic).
4. **Monster**: je verandert meteen. Elke kracht maakt een activiteit sneller of opent een nieuwe plek.

Fase 2 (later): de stad met politie en boeven, met een tik-en-knock-out mechaniek. Geen geweld of stelen van spelers.

## Wat staat waar

| Map | Inhoud |
|---|---|
| `src/` | Luau-code in Rojo-indeling (`.server.luau` = Script, `.client.luau` = LocalScript, `.luau` = ModuleScript) |
| `src/ReplicatedStorage/Shared/` | Gedeelde config: monsters, zones, prijzen |
| `src/ServerScriptService/Services/` | Server: data, snoep, drankjes, monsters, zones |
| `src/StarterPlayer/StarterPlayerScripts/` | Client: UI, krachten, effecten, geluid |
| `assets/ui/` | UI: mockups (Figma-exports), eigen icons, en lokaal het FOLK Icon Pack |
| `assets/models/` | Blender-bronbestanden en exports van monsters en props |
| `assets/keyart/` | Thumbnail en laadscherm |
| `docs/` | Technische documentatie (objectkaart, datamodel) |
| `vault/` | Obsidian-vault: design, monsters, map, UI, roadmap en dagelijkse handoffs |
| `.claude/skills/` | Projectskills voor Claude (stijlregels, UI-kit, handoff) |

## Starten

1. Open de vault: Obsidian, "Open folder as vault", kies `vault/`.
2. Code syncen naar Studio: `rojo serve` in deze map en de Rojo-plugin in Studio verbinden.
3. Het FOLK Icon Pack staat niet in git (geen licentie). Pak `FOLK Icon Pack.zip` uit in `assets/ui/folk-icons/`.

## Stijl in een zin

Felle snoepkleuren, dikke zwarte outlines, ronde vormen, Folk Stud UI. Niets donker, niets bloederig, niets met enge ogen.
