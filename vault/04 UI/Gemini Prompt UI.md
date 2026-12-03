---
tags: [ui, prompt]
---
# Gemini-prompt: UI

Stuur mee: `vault/05 Art/references/ref-wow-brick-army.webp`, `ref-wow-sphinx-boss.webp` en de screenshots uit `.claude/skills/folk-stud-ui/references/images/` (hud.png, rebirth.png, index.webp).
Een prompt per keer: eerst de kit, dan elk scherm. Opslaan in `assets/ui/mockups/gemini/`.

## Prompt 1: UI-kit

```
You are the lead UI artist for "Become a Monster", a Roblox simulator for all ages where players collect brick-built monsters and transform into them. I attached the monster style references and UI style references. Design the complete UI KIT on one sheet.

STYLE
- Cartoon Roblox simulator UI, premium and juicy, in the style of the attached UI references: white panels with a subtle LEGO-like stud texture, THICK black outlines (6-8 px) on everything, chunky 3D buttons with a darker bottom lip, hard drop shadows.
- The UI matches the brick-built monsters: corners and frames look built from toy bricks, studs visible on buttons and panels.
- Burning vivid colours only, never pastel or grey: lime green (confirm), orange (buy), purple (monsters), sky blue (info), gold (rewards), red only for the close X.
- Rarity colours: Common grey, Uncommon green, Rare blue, Epic purple, Legendary gold, Mythic hot pink with rainbow shimmer.
- Font: very bold rounded cartoon font, white text with a thick black outline, titles slightly tilted.
- No title bar: the window title sits ON the top border line, with a big icon hanging over the top-left corner and a red X button breaking out of the top-right corner.

SHOW ON THE SHEET
1. Buttons in all colours, each in 4 states: normal, hover (bigger), pressed (pushed into lip), disabled/done (flat lime, no lip).
2. Panel frame with title, corner icon and X.
3. Monster card in all 6 rarities: brick frame in rarity colour, monster portrait, name, rarity tag, power icon, candy bonus "x1.5".
4. Locked monster card: black silhouette with a "?" and a padlock.
5. Currency pill: candy icon + number "12.4K" + green "+" button.
6. Progress bar (white track, black outline, lime fill with stripes) and a quest row.
7. Notification toast "NEW MONSTER!" and a red badge with a number.
8. Left rail square button: gradient square, icon inside, word under the icon still inside the square.
9. Big round POWER button with a cooldown pie overlay.
10. Icon set in the same sticker style (black outline + shadow): candy, potion bottles (orange, purple, pink, blue, gold), monster book, shop bag, quest scroll, gift, settings gear, lock, star, crown, lightning, wings, paw, magnet.
```

## Prompt 2: HUD (mobiel liggend)

```
Using the UI kit you made, design the in-game HUD for a phone in landscape (844 x 390), over a bright 3D brick-built world (Pumpkin Town, orange Halloween town at golden hour).

- Left middle: vertical rail of 5 square buttons: Shop (orange), Monsters (purple), Potions (lime), Quests (blue), Daily (gold, with a red "!" badge).
- Top centre: big candy counter pill "48.2K" with a "+" button, a small "+120" floating up from it.
- Top right: small settings gear.
- Bottom left: current monster badge: portrait of "Batty Vamp" in a blue Rare brick frame with name and power "GLIDE".
- Bottom right: huge round POWER button with wing icon and cooldown pie, plus a smaller jump button.
- Top: small banner "NEXT ZONE: GLOW WOODS  500 candy" with a progress bar.
- Keep the centre of the screen clear for gameplay. Thumb-friendly sizes.
Also make a PC version (1920 x 1080) next to it.
```

## Prompt 3: Potion Lab

```
Using the UI kit, design the POTION LAB window (phone landscape and PC).
- Title "POTION LAB" on the top border, a bubbling cauldron icon over the corner, red X.
- A row of 5 potion cards, one per zone: Orange (Pumpkin Town), Purple (Glow Woods), Pink (Moon Meadow), Blue (Frosty Peaks), Gold (Candy Castle). Locked zones show a padlock and "Unlock Glow Woods".
- Selected potion: big glowing bottle in the centre with spinning light rays behind it, price "600 candy".
- Under it: the 9 monsters of that zone as small cards with their chance: 20%, 20%, 20%, 12.5%, 12.5%, 10%, 4%, 0.9%, and the Mythic as "???" 0.1%.
- Buttons: "BREW 1" (lime), "BREW 3" (orange), "AUTO" toggle (purple), and a gamepass button "LUCKY x2".
```

## Prompt 4: Drankje openen (animatie-storyboard)

```
Using the UI kit, create an ANIMATION STORYBOARD (6 frames in a row, with arrows and short frame notes) for opening a potion. Full screen, phone landscape.
1. Screen dims, the potion bottle drops in from the top with a bounce.
2. Bottle shakes harder and harder, cracks of light in the rarity colour leak out.
3. Bottle pops in a big puff of coloured smoke and confetti, screen flashes white.
4. The brick-built monster (example: Wolfy Pup, Uncommon green) jumps out, bricks fly in and snap together to build it, light rays spin behind it.
5. Name "WOLFY PUP" stamps in with a bounce, rarity tag "UNCOMMON" slides under it, "NEW!" sticker wiggles, power "SPRINT" and "x1.65 candy".
6. Buttons pop in one after another: "BECOME!" (lime, big) and "LATER" (grey-blue).
For Legendary and Mythic show an extra frame: screen shakes, golden or rainbow rays, giant monster too big for the screen, camera zooms out.
```

## Prompt 5: Monster Book

```
Using the UI kit, design the MONSTER BOOK window (phone landscape and PC).
- Title "MONSTER BOOK", a book icon over the corner, red X.
- Left side tabs per zone with zone colour: Pumpkin Town, Glow Woods, Moon Meadow, Frosty Peaks, Candy Castle, and "Secret".
- Top: completion bar "23 / 45" with a gold crown reward at 100%.
- Grid of monster cards (3 rows of 3 per zone page): found ones in full colour with rarity frames, not found as black silhouettes with "?".
- Right side: selected monster detail: big 3D brick monster on a rotating pedestal, name, rarity, power with icon and description, candy bonus, buttons "EQUIP" (lime) and "FAVORITE" (gold star).
```

## Prompt 6: Shop en Daily

```
Using the UI kit, design two windows (phone landscape):
A) SHOP: featured hero card on top with spinning rays and a giant Mythic monster "STARTER PACK", then gamepass cards: "2x CANDY", "LUCKY POTIONS", "FAST WALK", "AUTO BREW", each with a sticker icon, Robux price button and a small floating animation note. Then candy bundles in 4 sizes.
B) DAILY REWARDS: 7 brick treasure chests in a row, day 1 to 7, past days with a green check, today's chest bouncing with a glow and "CLAIM!" button, day 7 a giant golden chest with a Mythic potion.
```

## Animatieregels (voor de bouw in Studio)
- Openen: pop van 0.8 naar 1.05 naar 1.0 in 0.25 s (Back easing).
- Knoppen: hover 1.06, indrukken 0.94 en de lip verdwijnt.
- Kaarten verschijnen een voor een, 0.04 s na elkaar.
- Lichtstralen draaien altijd achter beloningen en Legendary/Mythic.
- Snoepteller telt op en pulseert, "+120" zweeft omhoog en vervaagt.
- Reduced motion uit de instellingen zet idle-animaties uit.
