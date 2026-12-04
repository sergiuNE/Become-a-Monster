---
tags: [geluid, audit]
datum: 2026-12-04
---
# Geluidsaudit (TikTok-tip: slechte, te luide of niet passende geluiden vervangen, balanceren)

## ElevenLabs
Free-abonnement: geluidseffecten mogen niet gedownload worden ("Upgrade your plan to download") en de commerciële licentie dekt alleen spraak en muziek. De game verdient Robux, dus nu Creator Store-geluiden (gratis te gebruiken via id). Met Starter ($6/maand) kunnen we later eigen ElevenLabs-geluiden maken; download dan via je eigen Chrome (de ingebouwde browser laat geen downloads toe).

## Vervangen
| Rol | Was | Nu | Waarom |
|---|---|---|---|
| candy_pickup | retro munt | collect sfx | snoep, geen munt |
| hit | cloud hit | cartoon bonk | speelser |
| brew | underwater movement | Underwater Bubbles 11 | borrelen |
| transform | Dark magic | Magic Transformation 6 | niet duister voor kinderen |
| purchase | kassa | UI synth success | kindvriendelijk |
| ui_error | error buzz | peep error | zacht |

## Nieuw (waren stil)
spin_tick (elk vak), spin_win, reward, goal_done, combo (toon stijgt per stap), zone_unlock.

## Balans
- UI 0.25-0.4, vaak gehoord (snoep, zwaard) 0.32-0.45, grote momenten 0.5-0.6, muziek 0.22, sfeer 0.12, regen 0.3.
- Muziekgroep: equalizer midden -4 dB (effecten komen erdoor).
- Effectengroep: compressor (-18 dB, 3:1), geen pieken.
- Toonhoogte: snoep, tik en zwaard krijgen kleine variatie zodat herhaling niet saai klinkt.

Bestanden: `assets/sfx/v2/` (spec, kandidaten, metingen), `src/ReplicatedStorage/Shared/SoundBank.luau`.
