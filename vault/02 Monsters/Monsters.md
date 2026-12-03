---
tags: [monsters]
bron: src/ReplicatedStorage/Shared/Config.luau
---
# Monsters (45)

Getallen staan in `Config.luau`. Hier staat het uiterlijk.

## Hoe je ze krijgt
- Elke zone heeft een eigen drankje. Een drankje rolt eerst een rarity, dan een monster van die rarity **uit die zone**.
- Per zone: 3 Common, 2 Uncommon, 1 Rare, 1 Epic, 1 Legendary en 1 geheime Mythic (1 op 1000).
- Snoepbonus = rarity-bonus x zone-bonus. Een Common uit Candy Castle is dus beter dan een Legendary uit Pumpkin Town. Zo blijf je doorgaan naar de volgende zone.
- Later: event-monsters (Halloween, kerst) buiten de zones.

## Pumpkin Town (Halloween-klassiekers, oranje)
| Monster | Rarity | Kracht | Uiterlijk |
|---|---|---|---|
| Slimey | Common | Bounce | Lime slijmbal met twee grote ogen, wiebelt |
| Pumpkin Pal | Common | Roll | Pompoenhoofd met blij lachje, blaadje bovenop |
| Mini Mummy | Common | Magnet | Klein, losse verbandjes, een oog kijkt uit |
| Ghosty | Uncommon | Float | Wit lakentje met blosjes, geen voeten |
| Bony | Uncommon | Bounce | Rond skeletje met strikje en grote ogen (geen holle ogen) |
| Batty Vamp | Rare | Glide | Kind met te grote paarse cape, vleermuisoortjes, 1 klein hoektandje |
| Frankie | Epic | Smash | Mintgroen, vierkant hoofd, schroefjes als oorbellen, grote glimlach |
| Little Witch | Legendary | Broom Hop | Heksje met te grote hoed en sterretjesbezem |
| **Pumpkin King** | Mythic | Roll | Gouden pompoen met kroontje en cape |

## Glow Woods (bos, paars en neongroen)
| Monster | Rarity | Kracht | Uiterlijk |
|---|---|---|---|
| Shroomy | Common | Bounce | Paddenstoelkind met stippenhoed |
| Glowbug | Common | Float | Mollige glimworm met lichtgevend achterlijf |
| Twiggy | Common | Roll | Takjesmannetje met blaadjes als haar |
| Fairy Flick | Uncommon | Glide | Mini-fee met vlindervleugels |
| Wolfy Pup | Uncommon | Sprint | Pluizige weerwolfpup, grote oren, rent achter staart aan |
| Witch Kitty | Rare | Broom Hop | Zwart katje met heksenhoed met sterretjes |
| Tree Tot | Epic | Smash | Babyboompje met mos-baardje |
| Wispy King | Legendary | Fly | Zwevend blauw vlammetje met kroon (dwaallichtje) |
| **Bloom Spirit** | Mythic | Glide | Bloemengeest met bladvleugels, glitter |

## Moon Meadow (nacht en ruimte, roze en zilver)
| Monster | Rarity | Kracht | Uiterlijk |
|---|---|---|---|
| Star Bunny | Common | Bounce | Konijntje met sterretje op de buik |
| Moon Moth | Common | Glide | Pluizige mot met maanvlekjes |
| Blipblob | Common | Magnet | Groen alienblobje met een antenne |
| Sleepy Owl | Uncommon | Glide | Uiltje met slaapmuts |
| Comet Pup | Uncommon | Sprint | Hondje met komeetstaart |
| Astro Alien | Rare | Float | Alien in mini-ruimtepak met helm |
| Lunacorn | Epic | Sprint | Zilveren eenhoorn met maanhoorn |
| Moon Wolf | Legendary | Sprint | Zilverwitte wolf met maansikkel, glitterspoor |
| **Cosmic Blob** | Mythic | Fly | Blob met sterrenhemel als huid |

## Frosty Peaks (ijs, ijsblauw en wit)
| Monster | Rarity | Kracht | Uiterlijk |
|---|---|---|---|
| Snowpuff | Common | Roll | Sneeuwbal met oogjes en wortelneus |
| Pengoo | Common | Ice Slide | Pinguïntje met muts |
| Frost Flake | Common | Float | Sneeuwvlokspookje |
| Yeti Yo | Uncommon | Ice Slide | Witte pluisbal met blauwe buik en sjaal |
| Icicle Imp | Uncommon | Bounce | Kaboutertje met ijspegelhoed |
| Kraken Kid | Rare | Swim | Roze octopusje met wollen muts |
| Mammoth Mo | Epic | Smash | Mini-mammoet met oorwarmers |
| Frostwing | Legendary | Fly | IJsdraakje met kristalvleugels |
| **Rainbow Yeti** | Mythic | Ice Slide | Yeti met regenboogvacht |

## Candy Castle (snoep, goud en roze)
| Monster | Rarity | Kracht | Uiterlijk |
|---|---|---|---|
| Gummy Grr | Common | Bounce | Gummybeer-monstertje, doorschijnend |
| Cupcake Vamp | Common | Glide | Cupcake met cape en kersje |
| Lolly | Common | Smash | Lolly-golempje met swirl-hoofd |
| Mallow | Uncommon | Float | Marshmallow-spookje |
| Choco Wolf | Uncommon | Sprint | Chocoladewolfje met hagelslag |
| Fluff | Rare | Float | Suikerspinwolkje |
| Pinata Pal | Epic | Smash | Pinata-monstertje met franjes |
| Count Cuddle | Legendary | Fly | Mollige vampiergraaf met hartjescape en kroontje |
| **Baby Dragon** | Mythic | Fly | Rond draakje met mini-vleugels, vuur = confetti |

## Regels
- Hoofd groot, lichaam klein (chibi). Ogen rond en glanzend.
- Kracht moet je zien (cape wappert, spoor, confetti).
- Idle-animatie met karakter.
- Monsters met dezelfde kracht voelen anders door een eigen effect en geluid.

## Volgorde in Blender
1. Slimey (makkelijkste vorm, test van de pipeline)
2. Batty Vamp
3. Wolfy Pup
