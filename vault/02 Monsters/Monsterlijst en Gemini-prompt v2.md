---
tags: [monsters, prompt]
bron: src/ReplicatedStorage/Shared/Config.luau
---
# Alle monsters (54) en Gemini-prompt voor referenties

Bron van waarheid: `Config.Monsters` (6 zones x 9). Per zone: 3 Common, 2 Uncommon, 1 Rare, 1 Epic, 1 Legendary, 1 Mythic.
Grootte = rarity: Common kniehoogte, Uncommon taille, Rare schouder, Epic 1.5x, Legendary 3x, Mythic 5x de speler.

## Lijst

### Pumpkin Town (Halloween, oranje en paars)
| Monster | Rarity | Kracht | Uiterlijk |
|---|---|---|---|
| Slimey | Common | Bounce | Lime slijmbal met twee grote ogen, wiebelt |
| Pumpkin Pal | Common | Roll | Pompoenhoofd met blij lachje, blaadje bovenop, korte beentjes |
| Mini Mummy | Common | Magnet | Klein mummietje, losse verbandjes, één groot oog kijkt uit |
| Ghosty | Uncommon | Float | Wit lakenspookje met blosjes, geen voeten |
| Bony | Uncommon | Bounce | Rond skeletje met strikje en grote glanzende ogen |
| Batty Vamp | Rare | Glide | Vampierkind met te grote paarse cape, vleermuisoortjes, 1 hoektandje |
| Frankie | Epic | Smash | Mintgroen, vierkant hoofd, schroefjes in de nek, grote glimlach |
| Little Witch | Legendary | Broom Hop | Heksje met te grote hoed, oranje vlechtjes, sterrenbezem |
| Pumpkin King | Mythic | Roll | Vogelverschrikker-koning met gloeiende pompoenkop, heksenhoed, kraai |

### Crystal Caves (kristal, paars en turquoise)
| Monster | Rarity | Kracht | Uiterlijk |
|---|---|---|---|
| Eye Orb | Common | Float | Zwevend oogbolletje met kristalschilfers |
| Chain Wisp | Common | Float | Blauw dwaallichtje met kettinkje |
| Mimic | Common | Magnet | Schatkistje met tong en tandjes (grappig, niet eng) |
| Glass Wing | Uncommon | Glide | Mot met glazen kristalvleugels |
| Shroom Elder | Uncommon | Bounce | Oude paddenstoel met baard en wandelstok |
| Geode Crawler | Rare | Smash | Gordeldier met geode-schild vol kristallen |
| Shardback | Epic | Sprint | Hagedis met kristalpunten op de rug |
| Rune Golem | Legendary | Smash | Stenen golem met gloeiende runen |
| Crystal Orbit | Mythic | Fly | Kristalwezen met zwevende ringen eromheen |

### Sunny Dunes (woestijn, zandgeel en turquoise)
| Monster | Rarity | Kracht | Uiterlijk |
|---|---|---|---|
| Cacti | Common | Bounce | Cactusje met bloemetje op het hoofd |
| Fennec Fox | Common | Sprint | Woestijnvosje met reuzenoren |
| Sand Stinger | Common | Roll | Mollig schorpioentje (stompe staart) |
| Sand Worm | Uncommon | Swim | Zandworm met ronde snuit, duikt door zand |
| Caravan Camel | Uncommon | Sprint | Kameeltje met tapijtzadel en belletjes |
| Dune Serpent | Rare | Swim | Lange zandslang met gouden ringen |
| Cactus Golem | Epic | Smash | Grote cactusreus met bloemenkroon |
| Sun Hawk | Legendary | Fly | Gouden havik met zonnestralen-veren |
| Bone Drake | Mythic | Fly | Skeletdraak met gouden versiering (stoer, niet eng) |

### Frosty Peaks (ijs, ijsblauw en wit)
| Monster | Rarity | Kracht | Uiterlijk |
|---|---|---|---|
| Penguin King | Common | Ice Slide | Pinguïntje met kroontje |
| Snow Owl | Common | Glide | Witte uil met sjaaltje |
| Frost Spider | Common | Bounce | Rond ijsspinnetje met 8 ogen (schattig) |
| Frost Wolf | Uncommon | Sprint | Witte wolfpup met ijsblauwe strepen |
| Ice Stag | Uncommon | Ice Slide | Hertje met ijskristal-gewei |
| Polar Bear | Rare | Smash | IJsbeer met muts en wanten |
| Ice Golem | Epic | Smash | Golem van ijsblokken, gloeiend blauw hart |
| Yeti | Legendary | Ice Slide | Pluizige yeti met blauwe buik |
| Frost Drake | Mythic | Fly | IJsdraak met kristalvleugels |

### Lava Land (vulkaan, oranje-rood en zwart)
| Monster | Rarity | Kracht | Uiterlijk |
|---|---|---|---|
| Lava Jelly | Common | Float | Gloeiend lavaslijmpje |
| Ember Bat | Common | Glide | Vleermuisje met vlammende vleugelranden |
| Ember Spirit | Common | Float | Vuurgeestje met gezichtje |
| Lava Turtle | Uncommon | Roll | Schildpad met vulkaan op het schild |
| Flame Stag | Uncommon | Sprint | Hert met vlammengewei |
| Lava Rhino | Rare | Smash | Neushoorn met gloeiende scheuren |
| Lava Serpent | Epic | Swim | Lavaslang die door magma zwemt |
| Magma Golem | Legendary | Smash | Grote rotsgolem met lava-aders |
| Phoenix | Mythic | Fly | Vuurvogel met lange vlammenstaart |

### Candy Castle (snoep, roze en goud)
| Monster | Rarity | Kracht | Uiterlijk |
|---|---|---|---|
| Candy Snail | Common | Magnet | Slakje met lolly-huisje |
| Cupcake Octo | Common | Swim | Octopusje met cupcake-hoed |
| Cupcake Spider | Common | Bounce | Spinnetje met cupcake-lijf en kersje |
| Rainbow Bird | Uncommon | Glide | Vogeltje met regenboogveren |
| Candy Reindeer | Uncommon | Sprint | Rendier met zuurstokgewei |
| Candy Shark | Rare | Swim | Haai van gummy, met snoeptandjes |
| Candy Unicorn | Epic | Sprint | Eenhoorn met suikerspinmanen |
| Choco Golem | Legendary | Smash | Golem van chocoladerepen |
| Candy Dragon | Mythic | Fly | Draak met snoepschubben, vuur = confetti |

## Wezens in de wereld (geen monsters, maar je tikt en temt ze)
Jelly, Pumpkin Pup, Bat Buddy, Candy Golem, plus bazen Jungle King en Swamp Croc (Pumpkin Town).

---

## Gemini-prompt (kopieer blok A, dan per monster blok B)

Doel: per monster één duidelijke referentie waar ik een 3D-model van kan maken. Daarom: één wezen, hele lichaam, neutrale houding, vlakke achtergrond. Mooi, gedetailleerd en kleurrijk, niet van blokjes.

### A. Stijl (altijd meesturen)
```
You are a concept artist for "Become a Monster", a cozy-adventure Roblox game for kids 6 to 14.
Draw ONE creature per image as a polished 3D character render, in the style of a modern
animated movie (soft rounded shapes, appealing proportions, expressive face, glossy big eyes).
Requirements:
- Full body visible, centered, standing in a neutral relaxed pose facing 3/4 front (about 30 degrees),
  arms and legs slightly apart so the silhouette is clear (good for turning into a 3D model).
- Plain light grey background, soft studio lighting, soft contact shadow, no text, no props on the ground.
- Smooth sculpted surfaces with real material detail (fur strands, cloth folds, scales, slime shine,
  crystal facets). NOT made of bricks, blocks, voxels or LEGO.
- Rich, saturated, correct colors that fit the creature (a bat is dark purple/black with pink inner ears,
  a pumpkin is warm orange with a green stem). 3 to 4 tones per color plus one accent color.
- Cute or exciting, never gory: no blood, no wounds, no scary horror faces. Fangs and glowing eyes are fine.
- Size by rarity: Common = small and simple, Legendary/Mythic = big, detailed, with crown, armor or glow.
Also make a second image of the same creature: a turnaround sheet with front, side and back view,
same pose, same scale, on a plain background.
```

### B. Per monster (één bericht per monster)
```
Creature: <naam> (<rarity>, <zone>). Power: <kracht>.
Look: <uiterlijk uit de lijst hierboven>.
Zone colors: <zonekleuren>.
```
Voorbeeld:
```
Creature: Batty Vamp (Rare, Pumpkin Town). Power: Glide (glides with its cape).
Look: a small vampire kid with an oversized purple cape with red lining, little bat ears,
one tiny fang, slicked dark hair, big friendly red eyes, gold medallion.
Zone colors: pumpkin orange and Halloween purple.
```

Stuur de beelden naar Claude. Ze komen in `vault/02 Monsters/references/<zone>/<monster>.webp`.
