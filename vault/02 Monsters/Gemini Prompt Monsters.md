---
tags: [monsters, prompt]
versie: 2 (brick-built, wow)
---
# Gemini-prompt: monster-concepts v2

Doel: referentiebeelden waarmee Claude de monsters in Blender en Kiln bouwt.
Stijl = de referenties in `vault/05 Art/references/` (brick army, sphinx boss). Niet zoals `concepts/gemini-v1-vampire-army.webp`: daar zijn de kleine monsters platte blokken met een kleur.

**Altijd de 2 referentiebeelden meesturen** met de prompt.
Opslaan in `vault/02 Monsters/concepts/<zone>/`.

## Wat v1 miste (en v2 eist)
| v1 (niet wow) | v2 (wow) |
|---|---|
| Kleine monsters = kale kubus | Gebeeldhouwd uit honderden mini-bricks, plates, slopes en tiles |
| Een vlakke kleur | 3 tot 4 tinten per kleur + goud of een accentkleur |
| Geen versiering | Kroon, pantser, edelstenen, patronen, sierranden |
| Iedereen even groot | Hoe zeldzamer, hoe groter (Mythic = reus) |
| Vlak licht | Filmisch licht, rim light, lage camera |

## Stap 1: lineup per zone

Kopieer alles, plak het zone-blok onderaan, stuur de 2 referentiebeelden mee.

```
You are the lead character designer for "Become a Monster", a Roblox game for all ages. Players collect and turn into monsters. I attached 2 reference images. Match their quality EXACTLY: that is the bar, nothing less.

STYLE: PREMIUM BRICK-BUILT SCULPTURE
- Every monster is sculpted from hundreds of small toy bricks, plates, slopes, tiles and round studs, like a high-end brick art model. Visible stud texture and brick seams on every surface. Curved shapes are built from stepped slopes, never smooth plastic.
- Rich colour: 3 to 4 shades of each main colour (highlight, base, shadow) plus ONE accent (gold trim, gems, turquoise or neon). Never a single flat colour.
- Strong costume and ornament: crowns, armour plates, belts, jewels, patterned bands, spikes made of slope bricks, glowing gem eyes or chest cores.
- Clear, unique, readable SILHOUETTE per monster. Recognisable creature anatomy, powerful and heroic.
- Expressions: confident, cool, playful or mischievous. Fierce is OK for big ones, but NOT creepy: no blood, no gore, no realistic horror, no empty eye sockets, teeth only as chunky cartoon brick teeth.
- SIZE SHOWS RARITY: Common = knee height of a Roblox character, Uncommon = waist, Rare = shoulder, Epic = 1.5x player, Legendary = 3x player, Mythic = giant boss 5x player.

SCENE
- One wide cinematic image, all 9 monsters charging or posing together toward the camera on a bright green field, dust clouds behind them, blue sky, warm sun with rim light, low dramatic camera angle.
- Add one classic blocky Roblox avatar in the scene for scale.
- Small clean name label under each monster. No other text.
- Order roughly by size: the giant Mythic biggest in front or at the side, the small Commons in the foreground.

ZONE
<plak hier het zone-blok>
```

### Zone-blokken

**Pumpkin Town**
```
Zone: Pumpkin Town, Halloween classics. Palette: orange, deep purple, lime, accents gold.
1 Slimey (Common): lime jelly slime made of translucent bricks, big gem eyes, drips built from round plates.
2 Pumpkin Pal (Common): little pumpkin-head creature, ribbed orange brick pumpkin with a grinning carved face glowing warm yellow, vine curl on top.
3 Mini Mummy (Common): small mummy wrapped in layered cream tile bandages, one glowing turquoise eye.
4 Ghosty (Uncommon): floating ghost of stacked white and pale blue slopes, swirl tail, cheeky grin.
5 Bony (Uncommon): stylised brick skeleton kid with a purple bow tie and glowing friendly eyes.
6 Batty Vamp (Rare): vampire bat-kid, huge layered purple cape like wings, bat ears, gold collar with a red gem.
7 Frankie (Epic): big mint-green Frankenstein brute, square head, glowing bolts, stitched armour, big grin.
8 Little Witch (Legendary): witch on a flying broom, giant star-covered hat, purple cloak, glowing potion orbs orbiting her.
9 Pumpkin King (Mythic, secret, GIANT): towering pumpkin knight, golden crown with gems, royal purple and gold armour, glowing carved face, cape of autumn leaves.
```

**Glow Woods**
```
Zone: Glow Woods, enchanted forest. Palette: purple, neon green, teal, accents glowing yellow.
1 Shroomy (Common): mushroom creature with a spotted glowing cap.
2 Glowbug (Common): chunky glow worm with a glowing neon tail segment.
3 Twiggy (Common): little twig creature with leaf hair and a sprout on its head.
4 Fairy Flick (Uncommon): tiny forest fairy with layered translucent wings.
5 Wolfy Pup (Uncommon): werewolf pup in dark navy bricks with glowing blue crystal ears and tail.
6 Witch Kitty (Rare): black cat with a star-covered witch hat and glowing green eyes.
7 Tree Tot (Epic): walking tree guardian with moss armour and glowing mushroom shoulders.
8 Wispy King (Legendary): floating blue flame spirit wearing a crystal crown, flames of translucent slopes.
9 Bloom Spirit (Mythic, secret, GIANT): giant flower stag spirit with blooming antlers and leaf wings, glowing pollen.
```

**Moon Meadow**
```
Zone: Moon Meadow, night sky and space. Palette: pink, silver, lavender, accents starlight white and gold.
1 Star Bunny (Common): bunny with a glowing star on its belly.
2 Moon Moth (Common): fluffy moth with crescent moon wing patterns.
3 Blipblob (Common): green alien blob with one antenna and three eyes.
4 Sleepy Owl (Uncommon): owl with a nightcap and star feathers.
5 Comet Pup (Uncommon): pup with a blazing comet tail.
6 Astro Alien (Rare): alien in a detailed space suit with a bubble helmet and jetpack.
7 Lunacorn (Epic): silver unicorn with a crescent moon horn and starry mane.
8 Moon Wolf (Legendary): huge silver wolf with a glowing crescent on its forehead and moon armour.
9 Cosmic Blob (Mythic, secret, GIANT): enormous blob whose body is a galaxy of purple and blue bricks with planets orbiting it.
```

**Frosty Peaks**
```
Zone: Frosty Peaks, ice creatures. Palette: ice blue, white, deep navy, accents crystal cyan and pink.
1 Snowpuff (Common): living snowball with coal eyes and a carrot nose.
2 Pengoo (Common): penguin chick with a knitted beanie.
3 Frost Flake (Common): floating snowflake spirit made of crystal tiles.
4 Yeti Yo (Uncommon): fluffy yeti with a blue belly and scarf.
5 Icicle Imp (Uncommon): little imp with an icicle crown.
6 Kraken Kid (Rare): pink octopus with a wool hat, tentacles of curved slopes.
7 Mammoth Mo (Epic): woolly mammoth with ice-crystal tusks and earmuffs.
8 Frostwing (Legendary): ice dragon with crystal wings, frosty breath of white plates.
9 Rainbow Yeti (Mythic, secret, GIANT): colossal yeti with rainbow fur bands and an ice crown.
```

**Candy Castle**
```
Zone: Candy Castle, candy monsters. Palette: pink, gold, mint, accents chocolate brown and cherry red.
1 Gummy Grr (Common): translucent gummy bear monster.
2 Cupcake Vamp (Common): cupcake creature with a cape and a cherry on top.
3 Lolly (Common): lollipop golem with a swirl head.
4 Mallow (Uncommon): marshmallow ghost, soft stacked cubes.
5 Choco Wolf (Uncommon): chocolate wolf with sprinkle spots.
6 Fluff (Rare): cotton candy cloud creature.
7 Pinata Pal (Epic): pinata beast with layered paper fringe in rainbow colours.
8 Count Cuddle (Legendary): giant vampire count with a heart-pattern cape, gold crown and ruby chest gem.
9 Baby Dragon (Mythic, secret, GIANT): huge rainbow candy dragon, wings of candy-stripe slopes, breathes confetti.
```

## Stap 2: model sheet per monster (voor Blender en Kiln)

Stuur de lineup van die zone mee als referentie.

```
Create a MODEL SHEET (turnaround) of "<NAAM>" from the attached lineup. Same design, same colours, same premium brick-built sculpture style as the attached reference images: hundreds of small bricks, plates, slopes and tiles, visible studs and seams, 3 to 4 shades per colour plus the accent colour, all the costume and ornament details.

- 4 orthographic views, no perspective: FRONT, SIDE (left), BACK, 3/4 FRONT.
- All views the same size, on the same ground line, evenly spaced, nothing overlapping.
- Neutral A-pose: arms 45 degrees down, legs slightly apart, feet flat, wings or cape spread so the body stays visible.
- Plain white background, even studio lighting, soft shadows only, no scenery, no text.
- Symmetrical design (left and right the same).
- Under the views: a colour swatch row with every colour used and its hex code.
- Next to the front view: a simple height bar showing the monster next to a blocky Roblox avatar for scale.
- Also add a close-up panel of the head and one of the most detailed part (crown, cape, armour).
```

Eerst model sheets voor: **Slimey, Batty Vamp, Wolfy Pup** (Wolfy Pup = lineup Glow Woods).
