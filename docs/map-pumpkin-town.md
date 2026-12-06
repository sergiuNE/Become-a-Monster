# Pumpkin Town (hub)

Eiland van smooth terrain in water, gebouwd uit `map/pumpkin_town.json` (gegenereerd door `map/make_pumpkin_town.py`).
Coordinaten in studs, hub-midden = (0, 0). Hoogtes zonder lift; in Studio + 8 (lift) + ~2 (terreinoppervlak).

| Plek | x, z | Pad-hoogte | Prop |
|---|---|---|---|
| Plein + spawn | 0, 0 | 68 | Fountain (x1.5), Chest, 2x Leaderboard, 8 pompoenen |
| Potion Lab | 0, -135 | 88 | PotionLab, LabCauldron (x0.7) |
| Monster Gallery | 135, -10 | 64 | Gallery, 9 Pedestals |
| Big Cauldron | -140, -20 | 60 | BigCauldron, 7 pompoenen (eindpunt roltrack) |
| Shop | 0, 125 | 64 | ShopStall |
| Pumpkin Hill (roltrack start) | -125, 120 | 120 | RollStart-platform |
| Poort Glow Woods | -205, 0 | 48 | GateArch |
| Poort Moon Meadow | 0, -215 | 48 | GateArch |
| Poort Frosty Peaks | 210, 0 | 48 | GateArch |
| Poort Candy Castle | 150, 150 | 48 | GateArch |
| Brug naar de stad (fase 2) | -60, 195 | 48 | placeholder-part |

Verder: 14 huizen (3 kleuren), 30 herfstbomen, 24 lantaarns, onzichtbare grens op +-300.

## Bouwen
1. `python map/make_pumpkin_town.py` (twee keer bij terreinwijzigingen: de props lezen de hoogtes van de vorige run)
2. `python <roblox-map>/scripts/build_map.py map/pumpkin_town.json --out map/build` (bewijst de map)
3. `python map/to_studio.py` (schrijft `src/ServerStorage/MapData/`)
4. Rojo verbonden, dan in Studio via MCP:
   `require(game.ServerStorage.MapBuilder:Clone()).Build("PumpkinTown")`, wachten op terrein, dan `.Dress("PumpkinTown")`

## Props
Brick-props: `assets/models/pumpkin_town/props.py` + `assets/brickkit/brickkit.py`, export `pumpkin_town_props.glb`
(eenmalig importeren in Studio; de builder zet ze in `ServerStorage.PropMeshes`). Driehoeken per prop: `assets/models/pumpkin_town/meshes.json`.

## Performance (gemeten 3 dec 2026)
105 MeshParts, 17 unieke meshes, ongeveer 17k driehoeken aan unieke geometrie, 28 PointLights (zonder schaduw), 16 parts.

## Open
- Kale steile terreinwanden (T8): brick-rotsen erop.
- Echte potion-flesjes als prop (nu weggelaten).
- Roltrack zelf en de activiteiten (deel Kernlus).
- Brug naar de stad als echte brug.

## Jungle en moeras (6 dec 2026)
Nieuw land westelijk van de hub, gebouwd in Studio met Luau-scripts in `map/` (Rojo synct de Workspace niet):
- `map/jungle_swamp_terrain.luau`: terrein. Jungle rond (-455, -110), moeras rond (-400, 255), landbrug vanaf de westpoort (-205, 0) en een brug jungle-moeras. Water blijft op Y 48.
- `map/jungle_swamp_props.luau`: `workspace.JungleSwamp`. 70 dikke junglebomen met plankwortels en lianen, 160 struiken met bloemen, ruïnes met fakkels en een stenen poort op de open plek van de Jungle King (-470, -120); 34 mangroves, 140 waterlelies, riet, lichtgevende paddenstoelen, mist en het hol van de Swamp Croc (-420, 270).
- `map/spawn_plaza.luau`: `PumpkinTown.SpawnDecor`. Welkomstpoort met snoepstok-pilaren en bord PUMPKIN TOWN boven de spawn, wegwijzer, bloemenperkjes.
- Grenzen nu x -770..300, z -380..480.
- Bazen spawnen in hun gebied via `area` in `Config.Creatures`; snoep ook in jungle en moeras via `Config.Candy.extraAreas`.
