---
tags: [map]
status: concept v1 ontvangen, schaal 2400
---
# Map Brief

![[concept-gemini-01.webp]]
Concept v1 van Gemini (3 dec 2026). Goed: kleuren per zone, vriendelijke maan, poorten, pompoenfontein. Aanpassen: pompoen linksonder moet blij lachen; oranje gebied linksonder is de stad (fase 2) achter de Coming Soon-brug, zonder eigen poort.

## Beslissing: een place, een hub met zones eromheen
Alles staat in **een** Roblox-place. Geen aparte places met teleport.

Waarom:
- Vrienden blijven samen (teleport splitst servers).
- Geen dataverlies of laadschermen tussen zones.
- Eenvoudiger te bouwen en te testen.
- Simulators met zones achter poorten werken zo (bekende structuur voor kinderen).

De stad van fase 2 komt ook in dezelfde place, achter een gesloten brug ("Coming Soon"). Pas als de place te zwaar wordt, splitsen we de stad af.

## Schaal (Roblox)
- Speler is ongeveer 5 studs hoog, loopt 16 studs per seconde.
- Hele map ongeveer **2400 x 2400 studs**.
- Hub ongeveer **450 studs** doorsnee (28 seconden oversteken).
- Elke zone ongeveer **600 x 600 studs** (ruimte voor activiteiten, drankjeskraam en de 9 monsterbeelden van die zone).
- Gebouwen 20 tot 60 studs hoog, landmarks tot 200 studs zodat je ze van ver ziet.

## Indeling (bovenaanzicht)
```
                 [ 3 Moon Meadow ]
                  zwevende eilanden
                        |
[ 2 Glow Woods ] -- [ HUB Pumpkin Town ] -- [ 4 Frosty Peaks ]
                        |                          |
               (brug, gesloten)            [ 5 Candy Castle ]
               [ Fase 2: Monster City ]     op een heuvel
```
- Zones liggen met de klok mee rond de hub: 2 west, 3 noord, 4 oost, 5 zuidoost.
- Elke zone heeft een **poort** (grote snoepstok-boog met prijsbord) naar de volgende.
- Elke zone heeft een **teleportpad terug** naar de hub.
- Vanuit de hub zie je alle landmarks: grote paddenstoelen (2), maan boven eilanden (3), besneeuwde top (4), kasteeltorens (5).

## Hub: Pumpkin Town (oranje, warm)
| Plek | Waar | Wat |
|---|---|---|
| Spawn | Midden | Rond plein rond een grote pompoenfontein (snoep spuit eruit) |
| Potion Lab | Noord van het plein | Scheef heksenhuisje met een enorme borrelende groene ketel buiten. Hier koop je drankjes |
| Monster Gallery | Oost | Open hal met een standbeeld van elk monster. Gevonden monsters lichten op, de rest is een silhouet |
| Big Cauldron | West | Eindpunt van de pompoenroltrack |
| Pumpkin Roll track | Van zuid naar west | Kronkelpad heuvel af met pompoenen |
| Snoep zoeken | Straatjes rond het plein | Snoep ligt verspreid, respawnt |
| Daily Chest | Naast spawn | Grote schatkist |
| Shop-kraam | Zuid | Kraampje met luifel (gamepasses) |
| Leaderboards | Achter de fontein | Twee grote borden |
| Brug naar de stad | Zuid-west rand | Brug met hek en "Coming Soon" bord |

Sfeer: straatjes met kasseien, lampionnen, scheve huisjes in snoepkleuren, pompoenen overal.

## Zone 2: Glow Woods (paars en neongroen)
- Reuzenpaddenstoelen die zacht oplichten, glimwormen, blauw-paarse bomen.
- Activiteit: **Spookrace**, ringen tussen de paddenstoelen.
- Purple Potion-kraam.
- Landmark: de grootste paddenstoel (180 studs) met een uitkijkpunt.

## Zone 3: Moon Meadow (roze en zilver)
- Roze grasland, zwevende eilandjes die omhoog leiden naar een grote vriendelijke maan.
- Activiteit: **Maansprong**, platformen omhoog. Bounce, Float en Glide helpen.
- Landmark: de maan met een gezichtje (slaapt, knipoogt).

## Zone 4: Frosty Peaks (ijsblauw en wit)
- Sneeuwheuvels, ijsglijbaan, iglo's, sneeuwpoppen met sjaal.
- Activiteit: **IJsglijbaan**, snoep pakken onderweg.
- Blue Potion-kraam.
- Landmark: besneeuwde berg met glijbaan van de top.

## Zone 5: Candy Castle (goud en roze)
- Heuvel met kasteel van snoep: wafeltorens, chocoladepoort, lollybomen.
- Activiteit: **Pinata Golem**, een groot vriendelijk snoepmonster dat iedereen samen slaat voor snoepregen (co-op, elke 10 minuten).
- Golden Potion-kraam.
- Landmark: de kasteeltorens, van overal te zien.

## Fase 2: Monster City (alleen ruimte reserveren)
- Zuid-west van de hub, over de brug.
- Straten, Candy Bank, politiebureau met Time-Out Cell, daken om op te springen.

## Vaste regels voor elke zone
- Elke zone heeft een kleine **Monster Corner**: 9 sokkels met de monsters van die zone (silhouet tot je hem hebt).
- Elke zone heeft een **drankjeskraam** met het drankje van die zone (8 monsters + 1 geheim).
- Altijd licht genoeg: schemer of gouden uur, nooit nacht.
- Elke zone een eigen kleurtoon (zie tabel hierboven).
- Paden duidelijk en breed (minimaal 12 studs).
- Geen doodlopende kuilen; val je, dan beland je in water of op zacht gras.
- Mobiel eerst: weinig losse kleine onderdelen.

---

## Prompt voor Gemini (kopieer vanaf hier)

```
I am designing a Roblox simulator called "Become a Monster" for all ages (focus 6-14). Players do activities, earn Candy, buy potions and turn into CUTE monsters (chibi vampire kid, fluffy werewolf pup, slime, ghost). Nothing scary: always twilight or golden hour, never night, bright candy colours, round toy-like low-poly shapes, thick outlines feel.

Design the full map layout as ONE Roblox place (no teleports between places).

Constraints:
- Total size about 2400 x 2400 studs. Player is 5 studs tall, walks 16 studs/second.
- Central hub "Pumpkin Town" (orange, warm, about 450 studs across): spawn around a pumpkin fountain in the middle, Potion Lab north (crooked witch house with a giant bubbling green cauldron), Monster Gallery east (statues of every monster), Big Cauldron west at the end of a pumpkin-rolling track, shop stall south, daily chest next to spawn, leaderboards, a closed bridge south-west labelled "Coming Soon" for a future city.
- Four zones clockwise around the hub, each about 600 x 600 studs, each behind a candy-cane gate with a price sign, each with a teleport pad back to the hub:
  2. Glow Woods (west, purple and neon green): giant glowing mushrooms, ghost race with rings, Purple Potion stall.
  3. Moon Meadow (north, pink and silver): floating islands leading up to a big friendly moon with a face, moon-jump platforms.
  4. Frosty Peaks (east, ice blue and white): snowy mountain with an ice slide from the top, igloos, Blue Potion stall.
  5. Candy Castle (south-east, gold and pink): castle of candy on a hill, friendly Pinata Golem co-op event, Golden Potion stall.
- From the hub you must see every zone's landmark (mushroom 180 studs, moon, mountain, castle towers 200 studs).
- Paths at least 12 studs wide, no dead-end pits, mobile friendly.

Deliver:
1. A top-down map image with every zone, gate, path and landmark labelled.
2. A colourful 3/4 overview concept image of the whole map in this cute style.
3. A table per zone: landmarks, approximate position (x, z in studs, hub centre = 0,0), size and height.
4. The player route from spawn to Candy Castle, and where each activity starts and ends.
```
