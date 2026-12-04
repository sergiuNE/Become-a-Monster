---
tags: [ui, prompt, assets]
---
# Gemini-prompt v3: de game uitgelegd + welke UI-beelden en iconen ik nodig heb

Stuur blok 1 (de game) en blok 2 (stijl) altijd mee, en daarna één bericht per item uit blok 3.
Eén asset per beeld. Iconen en knoppen: **transparante of effen witte achtergrond**, gecentreerd, geen tekst in het beeld (tekst zet de game er zelf op).

## Blok 1: de game
```
Game: "Become a Monster", a Roblox game for kids 6 to 14 (all ages welcome). Cozy, colorful, exciting but never scary.

Core loop:
1. Explore a bright Halloween candy island (Pumpkin Town) and grab candy that lies everywhere.
   When it rains, "Candy Rain" drops extra candy from the sky. In magic fog, golden creatures appear.
2. Bonk wild creatures (jelly blobs, pumpkin puppies, little bats, candy golems) with toy swords.
   Defeated creatures go "poof" in stars and confetti and drop candy and a glowing power orb.
   Grab the orb to steal their power for 20 seconds (bounce, roll, glide, smash...).
3. Some creatures can be tamed: bonk them until dizzy, then tame them. They become your pet,
   follow you everywhere and give extra candy.
4. Brew a potion at the bubbling cauldron with candy. The potion turns you into a random MONSTER
   (Common to Mythic). Each monster has its own power and candy bonus. Collect all 9 per zone in the Monster Book.
5. Unlock new zones: Crystal Caves, Sunny Dunes, Frosty Peaks, Lava Land, Candy Castle.
   Every zone has new creatures, a new potion and better monsters.
6. Swords from the shop bonk harder (Wooden Sword to Rainbow Dragon Sword).
Rewards that keep you coming back: daily gifts (7 days), a free spin wheel every few hours, a Super Spin (Robux),
daily quests, a "next goal" tracker, codes, invite rewards, leaderboards, world bosses.
```

## Blok 2: stijl
```
Make game UI art for this game. Style: glossy, chunky, toy-like 3D icons with a soft inner highlight on top,
a darker rim at the bottom, a thick dark outline (like a sticker) and a small soft drop shadow.
Bright saturated candy colors (pumpkin orange, grape purple, lime green, sky blue, candy pink, sunny gold).
Never pastel or grey. Rounded, friendly shapes. Each icon is one clear object readable at 64 pixels.
Background: fully transparent (PNG) or plain white if transparency is impossible. No text, no letters, no numbers.
Square image, object fills about 80% of the frame, centered.
```

## Blok 3: wat ik nodig heb (één beeld per regel)

### HUD-knoppen (iconen)
1. Shop: a striped shopping bag with a candy sticking out
2. Monsters / Monster Book: a thick magic spell book with a monster paw print and a bookmark
3. Quests: a rolled parchment scroll with a red wax seal
4. Daily gifts: a gift box with a big bow, lid slightly popping open with sparkles
5. Spin: a small colorful prize wheel with a red pointer
6. Super Spin: a golden prize wheel with purple gems and glowing rays
7. Invite: two cute monster faces side by side, waving
8. Codes: a golden ticket with a star
9. Leaderboard / Top: a golden trophy cup with a star
10. Settings: a chunky orange gear
11. Pets: a paw print inside a heart
12. Next goal: a target / flag on a little hill

### Valuta en beloningen
13. Candy (main currency): a wrapped pink-and-white swirl candy
14. Pile of candy (reward): a small heap of mixed candies
15. Big candy chest (big reward): a treasure chest overflowing with candy
16. Potion: a round glass potion bottle with bubbling purple liquid and a cork
17. Spin token: a shiny coin with a wheel symbol
18. 2x Candy boost: a candy with a glowing lightning bolt
19. 2x Speed boost: a winged sneaker
20. 2x Power boost: a fist with sparkles / a sword with a lightning glow
21. Auto-collect / candy magnet: a horseshoe magnet pulling candies
22. Lucky potion (better monster chance): a four-leaf-clover potion bottle

### Zones (kaarten in het Monster Book en het unlock-scherm), breed formaat 16:9
23. Pumpkin Town: cozy Halloween village, pumpkin houses, warm lanterns, purple sky
24. Crystal Caves: glowing purple and teal crystal cave
25. Sunny Dunes: sunny desert with cacti and a pyramid-like candy temple
26. Frosty Peaks: snowy mountains with ice crystals
27. Lava Land: volcano with glowing lava rivers (bright, not dark)
28. Candy Castle: pink and gold candy castle with lollipop trees

### Rarity-badges (klein, rond of schildvormig)
29. Common (green), 30. Uncommon (lime), 31. Rare (blue), 32. Epic (purple), 33. Legendary (gold), 34. Mythic (red with rainbow sparkle)

### Spin wheel
35. The wheel itself seen from the front: 8 equal glossy segments in alternating bright colors, gold rim with
    small light bulbs, empty segments (no text), a gold center cap. Perfectly round, flat front view.
36. Super wheel: same layout but purple and gold, gems on the rim, glowing.
37. Pointer: a red glossy arrow/pin pointing down.

### Windows en effecten
38. Window background texture: soft white panel with very subtle round studs, tileable
39. Light rays / sunburst (white, transparent background) for behind rewards
40. Confetti pieces sheet (8 pieces: stars, hearts, candies, swirls)
41. "NEW!" burst badge shape (no text, just the starburst)
42. Treasure/reward card frame for the reward screen (gold frame, empty center)

### Wereld (optioneel, voor de map)
43. Signpost arrows pointing to zones (wooden, cute)
44. Tutorial ground arrow (big glossy yellow arrow seen from above)

Stuur alles naar Claude. Het komt in `assets/ui/gemini-v3/` en de game wordt ermee aangekleed.
