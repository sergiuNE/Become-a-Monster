# Venom Widow (baas, Crystal Caves). Referentie: vault/02 Monsters/references/extra/venom-widow.webp
# Reuzenspin van bricks: zwart-paars, groot rond achterlijf met gifgroene zandloper, cluster gloeiende ogen,
# grijze giftanden met groene druppel, 8 lange poten met stekels en violette gewrichtsbanden.
import bpy, math, os, random

ROOT = r"C:\Users\user1\Desktop\Extras\Roblox\Become-a-Monster\assets"
exec(open(os.path.join(ROOT, "brickkit", "brickkit.py"), encoding="utf-8").read())
MODE = globals().get("MODE", "clay")
NAME = "VenomWidow"
OUT = os.path.join(ROOT, "models", "bosses", "out")
rnd = random.Random(9)

BLK, P1, P2, P3 = "#1c1722", "#2e2238", "#43305a", "#5b3f7d"
BAND = "#a052e0"
TOX = "#9cff2e!"
FANG, FANG_D = "#8f8a96", "#6b6672"

v = Vox()


def shell(px=0, py=0, pz=0):
    return rnd.choice([BLK, BLK, P1, P1, P2])


# ---------- achterlijf met zandloper ----------
AY, AZ = 46, 16


def abdomen(px, py, pz):
    # zandloper op de rug/achterkant (pz > 0 = achter, py > 0 = boven)
    u, w = px, pz * 0.6 + py * 0.8 - 0.55
    if py > -0.1 and pz > -0.3 and abs(w) < 0.55 and abs(u) < 0.1 + 0.55 * abs(w):
        return TOX
    return shell()


v.ellipsoid(0, AY, AZ, 15, 36, 16, BLK, fn=abdomen)
v.capsule((0, 30, 4), (0, 34, -2), 5, P1)  # taille

# ---------- kopborststuk met ogen en giftanden ----------
CY, CZ = 30, -8
v.ellipsoid(0, CY, CZ, 9, 20, 10, P1, fn=lambda x, y, z: shell())
eyes = [(-3, CY + 8, 2), (2, CY + 8, 2), (-5, CY + 4, 1), (4, CY + 4, 1), (-2, CY + 13, 1), (1, CY + 13, 1), (-6, CY + 10, 1), (5, CY + 10, 1)]
for ex, ey, sz in eyes:
    v.box(ex, ex + sz, ey, ey + sz * 3, CZ - 10, CZ - 8, TOX)
for s in (-1, 1):
    v.capsule((s * 3, CY - 6, CZ - 8), (s * 2, CY - 26, CZ - 13), 2, FANG, r2=0.8,
              fn=lambda t, a, b, c: FANG_D if t > 0.6 else FANG)
    v.box(s * 2, s * 2 + 1, CY - 36, CY - 26, CZ - 14, CZ - 13, TOX)  # gifdruppel

# ---------- 8 poten ----------
for s in (-1, 1):
    for i, z0 in enumerate((-14, -9, -4, 1)):
        spread = (i - 1.5) * 9  # voorste poten naar voren, achterste naar achter
        hip = (s * 7, CY + 2, CZ + z0 + 8)
        knee = (s * 26, 112 - abs(i - 1.5) * 8, CZ + z0 + 8 + spread * 0.9)
        foot = (s * 42, 0, CZ + z0 + 8 + spread * 1.6)
        v.capsule(hip, knee, 2.0, P2, r2=1.8, fn=lambda t, a, b, c: P2 if (int(t * 6) % 2) else P3)
        v.capsule(knee, foot, 1.8, P2, r2=0.8, fn=lambda t, a, b, c: BLK if t > 0.8 else (P2 if (int(t * 5) % 2) else P1))
        # violette gewrichtsbanden
        for pt in (knee, ((hip[0] + knee[0]) / 2, (hip[1] + knee[1]) / 2, (hip[2] + knee[2]) / 2)):
            v.capsule((pt[0] - s, pt[1], pt[2]), (pt[0] + s, pt[1], pt[2]), 2.6, BAND)
        # stekels op het bovenste segment
        for k in range(1, 4):
            t = k / 4
            px = hip[0] + (knee[0] - hip[0]) * t
            py = hip[1] + (knee[1] - hip[1]) * t
            pz = hip[2] + (knee[2] - hip[2]) * t
            v.box(int(px), int(px) + 1, int(py) + 4, int(py) + 11, int(pz), int(pz) + 1, BLK)

ROUGH = {BLK: [P1], P1: [P2], P2: [P3]}
finish(NAME, v, OUT, rough=ROUGH, mode=MODE)
