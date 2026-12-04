---
tags: [ui, prompt]
---
# Prompt voor Gemini/ChatGPT/Claude: volledige UI (v2)

Stuur eerst blok A (stijl), dan per scherm één blok uit B. Eén scherm per beeld, liggend 16:9 (telefoon in landscape).

## A. Stijl (altijd meesturen)

```
You are designing the complete game UI for "Become a Monster", a Roblox game for kids 6 to 14.
Players collect candy, bonk cute and spooky creatures with toy swords, brew potions and transform into
monsters that are built from toy bricks (premium brick-built style, visible round studs, 3-4 shades per color).
Theme: a cozy Halloween candy island at golden hour. Exciting, never gory.

Design a UI that feels hand-crafted and premium, NOT a generic mobile-game template:
- Every button and icon looks like a glossy candy or a toy brick piece: rounded, chunky, with a soft inner
  highlight on top, a darker rim at the bottom, a thick dark outline and a small hard drop shadow.
- Icons are illustrated 3D objects (shopping bag, spell book, scroll, gift box, spin wheel, ticket, trophy, gear,
  candy, potion), floating slightly above their button with their own shadow. No flat clip-art, no plain squares.
- Menu buttons are NOT square tiles. Use rounded "candy capsule" or "brick round-plate" shapes, each with its own
  bright color, the icon breaking out of the top edge, and a short label on a small pill underneath.
- Colors: bright and saturated (candy pink, pumpkin orange, lime green, sky blue, grape purple, sunny gold).
  Never pastel, never grey. One accent color per screen so the eye knows where to look (Pixar color guidance:
  the most important button is the brightest, warmest thing on screen).
- Typography: a bold rounded display font, white with a thick dark outline. Big numbers for candy.
- Windows: a white panel with a very subtle stud texture, a thick dark outline, rounded corners, the title
  written on the top edge with the screen's icon breaking out of the top-left corner, a red round X top-right.
- Everything must be readable and tappable on a small phone: big targets, max 2-3 words per button.
- Show small motion hints in the image (sparkles, rays behind rewards, speed lines on the spin wheel) and
  annotate in small text which parts animate.
Show the game world (a blurred cozy brick Halloween town) behind each screen.
```

## B. Schermen (één per beeld)

1. **HUD (in game)**
```
Screen: the in-game HUD over gameplay. Left side: a vertical stack of 5 capsule buttons with floating 3D icons:
Shop (shopping bag), Monsters (spell book), Quests (scroll), Daily (gift box), Spin (spin wheel). Some show a red
"!" notification bubble. Right side under a round gear button: Invite (two friends), Codes (ticket), Top (trophy).
Top center: a candy counter (big wrapped candy icon, "48.2K", a green "+" button) and above it a thin progress bar
"NEXT ZONE: CRYSTAL CAVES 320/500". Bottom left: a card of the current monster (portrait, name, rarity, power).
Bottom right on phones: a big round "BONK" action button. Annotate: icons bob gently, the "!" wiggles,
"+N" candy floats up when collecting.
```
2. **Shop (zwaarden)**
```
Screen: Sword Shop. A row of tall collectible cards, each a different bright color: Wooden Sword, Candy Cane,
Lollipop Blade, Star Blade (candy prices), and a premium row: Frost Fang, Lava Edge, Galaxy Blade, Rainbow Dragon
Sword (Robux prices with the Robux symbol). Each card: big 3D sword art at an angle with light rays behind it,
name, damage stat, and a big buy button (green = buy, blue = EQUIP, gold outline = EQUIPPED). Category tabs on the
right side (Swords, Potions, Passes). Annotate: cards pop in one after another, the best deal glints.
```
3. **Monster Book**
```
Screen: Monster Book (collection index). Left: zone cards (Pumpkin Town, Crystal Caves, Sunny Dunes, Frosty Peaks,
Lava Land, Candy Castle) each with its own color and a scene thumbnail. Middle: a grid of monster tiles colored by
rarity (Common green, Uncommon lime, Rare blue, Epic purple, Legendary gold, Mythic red), undiscovered ones as
black silhouettes with "???". A progress bar "2/9" per zone with a reward chest. Right: a big preview card of the
selected monster (3D portrait, name, power, candy bonus) and an "EQUIP" button.
```
4. **Daily Gifts**
```
Screen: Daily Gifts, 7 days in a row. Claimed days show a green check, today glows gold with a big "CLAIM!"
button, day 7 is an extra big purple chest. Rewards under each day (+100 candy, +1 spin, 2x boost).
Annotate: today's box bounces, rays spin behind it.
```
5. **Spin Wheel**
```
Screen: a big glossy candy spin wheel with 8 colored segments (100, 2X 15M, 250, +1 SPIN, 600, 50, 2K, 2X 1H),
a red pointer on top, lights around the rim, and a big "FREE SPIN!" button (or "FREE IN 3H 59M").
Annotate: the rim lights chase, the wheel spins with motion blur, a winner burst with confetti.
```
6. **Quests**
```
Screen: Daily Quests list. Each row a colored card: icon, title ("Bonk 10 Creatures"), a progress bar "4/10",
reward (+200 candy) and a button: blue GO, green CLAIM (glowing), or a flat lime DONE.
```
7. **Codes, Top, Settings** (één beeld met drie kleine vensters)
```
Screen: three smaller windows side by side. Codes: a big text field "ENTER CODE" and a green REDEEM button.
Top: two leaderboards "MOST CANDY" and "MONSTERS FOUND" with gold, silver and bronze for places 1-3.
Settings: sliders for Music and Sound, toggles, a "Replay Tutorial" button.
```
8. **Potion reveal (transformatie)**
```
Screen: the moment a potion is brewed. The screen darkens, a bubbling potion bottle shakes in the center, then
bursts into a rarity-colored flash revealing the new brick monster with its name, rarity banner and "NEW!".
Show it as a 4-panel storyboard.
```
9. **Zone unlock en tutorial**
```
Screen: unlocking a new zone: a big gate opening with "CRYSTAL CAVES UNLOCKED!" and glowing arrows on the
ground pointing the way. Also show the tutorial style: bright yellow arrows painted on the ground and a bouncing
arrow above the target, no text boxes.
```

## Na het genereren
Stuur de beelden naar Claude. Ze komen in `assets/ui/mockups/v2/` en de UI wordt daarnaar herbouwd (opbouw kopiëren, art opnieuw maken).
