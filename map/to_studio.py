"""Zet de gebouwde map (map/build) om naar Luau-modules die Rojo naar Studio synct.

Waarom: Studio's ingebouwde MCP blokkeert HTTP naar localhost, dus de serve_map-route
van de roblox-map skill werkt hier niet. Rojo synct wel, dus de data gaat als module mee.

Schrijft:
  src/ServerStorage/MapData/PumpkinTownTerrain.luau   hoogtes + materialen (hex)
  src/ServerStorage/MapData/PumpkinTownParts.luau     parts (uit emit.py), als functie
  src/ServerStorage/MapData/PumpkinTownLighting.luau  golden hour (uit lighting.py), als functie

Bouwen in Studio: require(game.ServerStorage.MapBuilder).Build("PumpkinTown")
"""
import json, os, subprocess, sys
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SKILL = os.path.expanduser("~/.claude/skills/roblox-map/scripts")
NAME = "PumpkinTown"
SPEC = os.path.join(ROOT, "map", "pumpkin_town.json")
BUILD = os.path.join(ROOT, "map", "build", "terrain")
OUT = os.path.join(ROOT, "src", "ServerStorage", "MapData")
os.makedirs(OUT, exist_ok=True)

spec = json.load(open(SPEC))
meta = json.load(open(os.path.join(BUILD, "terrain.json")))
H = np.load(os.path.join(BUILD, "height.npy"))
M = np.load(os.path.join(BUILD, "material.npy"))
nz, nx = H.shape
g = meta["grid"]
lift = spec["volume"].get("lift", 8)

# u16 hoogte in 1/8 stud met offset 512, u8 materiaal
q = np.clip(np.round((H + 512) * 8), 0, 65535).astype("<u2")
raw = bytearray()
for i in range(nz):
    for j in range(nx):
        raw += int(q[i, j]).to_bytes(2, "little") + bytes([int(M[i, j])])
hexdata = raw.hex()
terrain_lua = f"""-- Gegenereerd door map/to_studio.py. Niet met de hand aanpassen.
return {{
	name = "{NAME}",
	lift = {lift},
	voxel = 4,
	x0 = {g['x0']}, z0 = {g['z0']}, nx = {nx}, nz = {nz},
	seaFloor = {float(H.min()):.2f},
	water = {meta['tide']['high']},
	materials = {{{', '.join('"%s"' % m for m in meta['materials'])}}},
	deep = "Rock",
	data = "{hexdata}",
}}
"""
open(os.path.join(OUT, f"{NAME}Terrain.luau"), "w").write(terrain_lua)

# parts via de skill-emitter, verpakt als functie
tmp = os.path.join(ROOT, "map", "build", "parts.lua")
subprocess.run([sys.executable, os.path.join(SKILL, "emit.py"), SPEC, "--lua", tmp], check=True)
body = open(tmp, encoding="utf-8").read()
open(os.path.join(OUT, f"{NAME}Parts.luau"), "w", encoding="utf-8").write(
    "-- Gegenereerd door map/to_studio.py uit emit.py. Niet met de hand aanpassen.\nreturn function()\n" + body + "\nend\n")

# licht: golden hour
tmpl = os.path.join(ROOT, "map", "build", "lighting.lua")
subprocess.run([sys.executable, os.path.join(SKILL, "lighting.py"), "golden_hour", "-o", tmpl], check=True)
lb = open(tmpl, encoding="utf-8").read()
open(os.path.join(OUT, f"{NAME}Lighting.luau"), "w", encoding="utf-8").write(
    "-- Gegenereerd door map/to_studio.py uit lighting.py. Niet met de hand aanpassen.\nreturn function()\n" + lb + "\nend\n")

print(f"terrain {nx}x{nz} ({len(hexdata)//1024} KB hex), parts en lighting geschreven naar {OUT}")
