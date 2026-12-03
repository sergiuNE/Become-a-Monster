"""Genereert map/pumpkin_town.json: de hub Pumpkin Town (fase 1).

Ontwerp: vault/03 Map/Map Brief.md + concept-gemini-01.webp.
Een eiland van smooth terrain in water. Plein met pompoenfontein in het midden,
Potion Lab noord op een verhoging, Monster Gallery oost, Big Cauldron west,
Pumpkin Hill zuidwest met de roltrack, shop zuid, poorten naar de zones aan de rand.
Assen: x oost, z zuid (Roblox -Z = noord). Hoogtes zonder lift.

Draaien: python map/make_pumpkin_town.py && python <roblox-map>/scripts/build_map.py map/pumpkin_town.json --out map/build
"""
import json, math, os

HERE = os.path.dirname(os.path.abspath(__file__))

# POI's: naam -> (x, z, padhoogte, padradius)
POI = {
    "Plaza":      (0, 0, 68, 48),
    "PotionLab":  (0, -135, 88, 34),
    "Gallery":    (135, -10, 64, 36),
    "Cauldron":   (-140, -20, 60, 30),
    "Shop":       (0, 125, 64, 22),
    "HillTop":    (-125, 120, 120, 16),
    "GateGlow":   (-205, 0, 48, 16),
    "GateMoon":   (0, -215, 48, 16),
    "GateFrost":  (210, 0, 48, 16),
    "GateCandy":  (150, 150, 48, 16),
    "CityBridge": (-60, 195, 48, 14),
}


def pad(name, material="Cobblestone", reason=""):
    x, z, h, r = POI[name]
    return {"name": name, "center": [x, z], "radius": r, "height": h,
            "material": material, "reason": reason or f"vlakke grond voor {name}"}


def path(name, pts, width=14):
    return {"name": name, "points": pts, "width": width, "maxGrade": 24}


def on(name, size, dx=0, dz=0, **kw):
    """Part die op de pad van een POI staat."""
    x, z, h, _ = POI[name]
    p = {"size": size, "pos": [x + dx, h + 2 + size[1] / 2, z + dz]}
    p.update(kw)
    return p


terrain = {
    "size": [768, 768],
    "seed": 31,
    "seaFloor": -30,
    "tide": {"low": 40, "high": 40, "periodSeconds": 600},
    "landforms": [
        {"name": "island", "center": [0, 0], "radius": [235, 225], "lobes": 5, "lobeAmp": 0.12, "rough": 5,
         "profile": [[-90, -12], [-35, 30], [0, 41], [26, 45], [46, 48], [70, 58], [130, 66], [240, 72]]},
        {"name": "labrise", "center": [0, -135], "radius": 60, "rough": 2, "blend": 8,
         "profile": [[0, 62], [22, 84], [60, 88]]},
        {"name": "pumpkinhill", "center": [-125, 120], "radius": 70, "rough": 3, "blend": 8,
         "profile": [[0, 60], [45, 112], [90, 122]]},
        {"name": "nwridge", "center": [-135, -115], "radius": 85, "rough": 4, "blend": 10,
         "profile": [[0, 62], [40, 108], [120, 114]]},
        {"name": "eastknoll", "center": [150, 80], "radius": 62, "rough": 2, "blend": 6,
         "profile": [[0, 58], [18, 80], [70, 82]]},
    ],
    "pads": [pad(n) for n in POI],
    "paths": [
        path("ToLab", [[0, -46], [0, -80], [0, -102]], 16),
        path("ToGallery", [[46, -4], [80, -8], [100, -10]]),
        path("ToCauldron", [[-46, -6], [-80, -14], [-112, -20]]),
        path("ToShop", [[0, 46], [0, 80], [0, 104]]),
        path("ToGlow", [[-170, -16], [-190, -6], [-195, 0]], 12),
        path("ToMoon", [[0, -168], [0, -190], [0, -200]], 12),
        path("ToFrost", [[170, -8], [190, -2], [196, 0]], 12),
        path("ToCandy", [[34, 34], [80, 80], [120, 122], [138, 138]], 12),
        path("ToHill", [[-34, 34], [-70, 60], [-100, 92], [-112, 108]], 12),
        path("ToCity", [[-20, 44], [-35, 110], [-50, 160], [-56, 182]], 12),
    ],
    "zones": [{"name": n, "center": [POI[n][0], POI[n][1]], "radius": 12} for n in POI],
}

parts = []
# plein en fontein
parts.append(on("Plaza", [26, 6, 26], id="FountainBase", shape="cylinder", roles=["landmark"], decor=True,
                color=[255, 140, 30], material="SmoothPlastic"))
parts.append(on("Plaza", [12, 12, 12], id="FountainPumpkin", shape="ball", roles=["landmark"], decor=True,
                color=[255, 120, 0], material="SmoothPlastic"))
parts[-1]["pos"][1] += 6
parts.append(on("Plaza", [8, 6, 6], -26, 22, id="DailyChest", roles=["prop"], decor=True, color=[255, 200, 40]))
parts.append(on("Plaza", [20, 19, 4], -30, -30, id="Leaderboard1", roles=["prop"], decor=True, yaw=45, color=[120, 60, 200]))
parts.append(on("Plaza", [20, 19, 4], 30, -30, id="Leaderboard2", roles=["prop"], decor=True, yaw=-45, color=[120, 60, 200]))
# Potion Lab (noord)
parts.append(on("PotionLab", [40, 34, 34], 0, -6, id="PotionLabHouse", roles=["landmark"], decor=True, color=[110, 50, 170]))
parts.append(on("PotionLab", [16, 10, 16], 22, 18, id="BigGreenCauldron", shape="cylinder", roles=["landmark"], decor=True, color=[40, 40, 60]))
# Monster Gallery (oost)
parts.append(on("Gallery", [48, 22, 34], 8, 0, id="GalleryHall", roles=["landmark"], decor=True, color=[240, 230, 210]))
# Big Cauldron (west), einde van de roltrack
parts.append(on("Cauldron", [28, 16, 28], -6, 0, id="BigCauldron", shape="cylinder", roles=["landmark"], decor=True, color=[50, 40, 70]))
# Shop (zuid)
parts.append(on("Shop", [22, 14, 14], 0, 6, id="ShopStall", roles=["prop"], decor=True, color=[255, 90, 60]))
# Pumpkin Hill: startplatform van de roltrack
parts.append(on("HillTop", [12, 1, 12], id="RollStart", roles=["activity"], color=[255, 170, 0]))
# poorten
for g, yaw in (("GateGlow", 90), ("GateMoon", 0), ("GateFrost", 90), ("GateCandy", 45)):
    parts.append(on(g, [26, 24, 4], id=g + "Arch", roles=["gate"], decor=True, yaw=yaw, color=[255, 60, 60], solid=False))
parts.append(on("CityBridge", [14, 3, 30], id="CityBridgeGate", roles=["gate"], decor=True, yaw=-40, color=[140, 90, 50]))

# ringen van props rond landmarks (pompoenen rond de fontein, beelden bij de gallery, flesjes bij ketels)
def ring(name, n, radius, size, color, dx=0, dz=0, kind="Pumpkin", start=0.0):
    x0, z0, h, _ = POI[name]
    for i in range(n):
        a = start + i / n * math.tau
        parts.append({"id": f"{kind}{name}{i+1}", "size": size,
                      "pos": [round(x0 + dx + math.cos(a) * radius, 1), h + 2 + size[1] / 2, round(z0 + dz + math.sin(a) * radius, 1)],
                      "roles": ["prop"], "decor": True, "color": color})


ring("Plaza", 8, 19, [4, 4, 4], [255, 120, 0], start=0.2)
ring("PotionLab", 7, 14, [2, 3, 2], [80, 255, 80], dx=22, dz=18, kind="Bottle")
ring("Cauldron", 7, 20, [3, 3, 3], [255, 140, 0], dx=-6, kind="Pumpkin")
ring("Gallery", 9, 30, [4, 8, 4], [220, 220, 220], dx=8, kind="Statue", start=1.9)

# ---- dressing-placeholders (worden meshes): huizen langs de paden, herfstbomen verspreid ----
import random
random.seed(5)
HPATH = os.path.join(HERE, "build", "terrain", "height.npy")
try:
    import numpy as np
    H = np.load(HPATH)
except Exception:
    H = None


def ground(x, z):
    if H is None:
        return 64.0
    n = H.shape[0]
    i = int(round((z + 384) / 768 * (n - 1)))
    j = int(round((x + 384) / 768 * (n - 1)))
    return float(H[max(0, min(n - 1, i)), max(0, min(n - 1, j))])


def clear_of(x, z, r):
    for (px, pz, _, pr) in POI.values():
        if math.hypot(x - px, z - pz) < pr + r + 6:
            return False
    for pa in terrain["paths"]:
        pts = pa["points"]
        for (ax, az), (bx, bz) in zip(pts, pts[1:]):
            dx, dz = bx - ax, bz - az
            t = max(0, min(1, ((x - ax) * dx + (z - az) * dz) / max(1e-6, dx * dx + dz * dz)))
            if math.hypot(x - (ax + t * dx), z - (az + t * dz)) < pa["width"] / 2 + r + 4:
                return False
    for q in parts:
        if "House" in q.get("id", "") or "Tree" in q.get("id", ""):
            if math.hypot(x - q["pos"][0], z - q["pos"][2]) < r + max(q["size"][0], q["size"][2]) / 2 + 4:
                return False
    return True


def scatter(kind, n, size, rmin, rmax, color, tries=4000):
    placed = 0
    for _ in range(tries):
        if placed >= n:
            break
        a = random.uniform(0, math.tau)
        d = random.uniform(rmin, rmax)
        x, z = math.cos(a) * d, math.sin(a) * d
        r = max(size[0], size[2]) / 2
        g = ground(x, z)
        if g < 47 or not clear_of(x, z, r):
            continue
        placed += 1
        parts.append({"id": f"{kind}{placed}", "size": size, "pos": [round(x, 1), round(g + 2 + size[1] / 2, 1), round(z, 1)],
                      "yaw": round(math.degrees(math.atan2(-x, -z))), "roles": ["prop"], "decor": True, "color": color})


scatter("House", 14, [20, 22, 18], 60, 175, [255, 150, 60])
scatter("Tree", 30, [12, 20, 12], 50, 205, [230, 110, 30])
scatter("Lantern", 24, [2, 10, 2], 40, 190, [255, 220, 120])

# onzichtbare grens in het water
B = 300
for nm, size, pos in (("BarrierN", [2 * B + 4, 1000, 4], [0, 500, -B]), ("BarrierS", [2 * B + 4, 1000, 4], [0, 500, B]),
                      ("BarrierW", [4, 1000, 2 * B - 4], [-B, 500, 0]), ("BarrierE", [4, 1000, 2 * B - 4], [B, 500, 0])):
    parts.append({"id": nm, "size": size, "pos": pos, "roles": ["boundary"], "barrier": True, "visible": False})

spec = {
    "name": "PumpkinTown",
    "profile": "default",
    "note": "Hub van Become a Monster, fase 1. Gegenereerd door map/make_pumpkin_town.py, niet met de hand aanpassen.",
    "volume": {"bounds": [[-B, -40, -B], [B, 220, B]], "killPlane": -60, "lift": 8},
    "terrain": terrain,
    "parts": parts,
    "spawns": [[0, 73, 32]],
    "intent": {"reachable": ["RollStart"]},
    "sightlines": {"minClearFraction": 0.0, "maxClearFraction": 1.0},
}
out = os.path.join(HERE, "pumpkin_town.json")
json.dump(spec, open(out, "w"), indent=1)
print("geschreven:", out, len(parts), "parts")
