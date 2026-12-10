# Become a Monster

Eigen Roblox-game (geen schoolproject). Doelgroep: alle leeftijden, focus 6 tot 14. Doel: echt mooi en simpel.

## Eerst lezen
- `vault/00 Home.md`: overzicht en links naar alle design notes.
- Laatste bestand in `vault/Handoffs/`: waar we gebleven zijn.
- `.claude/skills/become-a-monster/SKILL.md`: stijl- en inhoudsregels.

## Harde regels
- **Spannend, niet gruwelijk** (sinds 3 dec 2026): niet alles hoeft schattig. Vampiers, zombies en bazen mogen gemeen kijken, gloeiende ogen en hoektanden hebben. Nooit: bloed, gore, wonden, lichaamsdelen, horror-jumpscares, pikdonkere zones. Kleine wezens en Commons blijven schattig.
- **Verslaan, niet vermoorden**: tikken met een zwaard, sterretjes, het wezen verdwijnt in een poef en laat snoep en een krachtbol achter. Tembare wezens worden je huisdier. Spelers onderling: knock-out en respawn, snoep valt als confetti.
- **Simpel**: één munt in fase 1 (Snoep). Een nieuwe mechaniek pas als de kernlus af is en getest.
- **Eén place**: hub en zones in dezelfde place (zie `vault/03 Map/Map Brief.md`).
- **UI**: altijd de `folk-stud-ui` skill en kit. Geen nieuwe stijl verzinnen.
- **Getallen** (prijzen, kansen, krachten) staan alleen in `src/ReplicatedStorage/Shared/Config.luau`, nooit hard in services.
- **Server beslist**: snoep, drankjes en monsters worden op de server toegekend. Client vraagt alleen.

## Code
- Rojo-indeling zoals `Prison-Overdrive-repo`: `Main.server.luau` start services, client-controllers in `StarterPlayerScripts`.
- Luau met `--!strict` waar het kan.
- Studio via de Roblox Studio MCP. Na een wijziging: kort in Play testen en zeggen wat wel en niet getest is.

## Assets
- FOLK Icon Pack staat lokaal in `assets/ui/folk-icons/` en NIET in git (geen licentie). Alleen gekozen icons kopieren naar `assets/ui/icons/`, en voor release de licentie checken.
- Blender-bronnen in `assets/models/<monster>/`. Figma-exports in `assets/ui/mockups/`.
- Monsterstijl (sinds 5 dec 2026): fijne voxel/brick-stijl, 1 op 1 zoals de referenties in `vault/02 Monsters/references/v3/` (bazen-sheets en zone-sets). Bouwen met `assets/brickkit`. Grootte = rarity (zie `become-a-monster` skill). Benen en armen bewegen bij het lopen.
- Kiln: werkmap `assets/models/kiln/` (eigen AGENTS.md en skills daar). MCP-server `kiln_workspace` staat in `.mcp.json`. Kiln kon het project zelf niet adopteren (Windows-bug "Project file changed"), daarom een aparte werkmap.

## Skills voor dit project
- Project: `become-a-monster`, `folk-stud-ui`, `dag-handoff`.
- Globaal: `roblox-code`, `roblox-ui`, `roblox-map`, `roblox-3d-model`, `roblox-animation`, `roblox-vfx`, `roblox-sfx`, `roblox-thumbnail-maker`, `obsidian:obsidian-markdown`, `obsidian:json-canvas`, Figma-skills.

## Einde van de dag
Vraag Sergiu altijd op het einde van een werksessie of je een handoff mag maken. Bij "ja": gebruik `dag-handoff` en schrijf naar `vault/Handoffs/JJJJ-MM-DD.md`. Begin de volgende sessie met die handoff in plaats van de hele geschiedenis.

## Git
- `git -C <map>`, branches nooit verwijderen.
- Commits in het Engels, kort, zonder AI-vermelding.

## LihFolk (kennis en assets)
- Vault: `vault/LihFolk/` (niet in git, licentie). Zoeken: `python "vault/LihFolk/_tools/vault.py" "<vraag>"` voor Roblox-limieten, API's, worldbuilding en performance.
- Plugin `lihfolk@lihfolk` staat geïnstalleerd (Claude Code).
- Assets (niet in git): `assets/external/LihFolk_FishPack` (34 vissen, rigged, met Roblox-animatiescripts) en `assets/external/roblox-map-builder` (map-skill, niet herverdelen).
