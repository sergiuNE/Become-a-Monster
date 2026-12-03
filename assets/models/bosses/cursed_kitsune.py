# Cursed Kitsune (baas, Frosty Peaks). Referentie: vault/02 Monsters/references/extra/cursed-kitsune.webp
# Brick-vos: donkerpaarse vacht, wit masker met rood teken en rode gloeiogen, rode oorpunten,
# negen grote paars-rode staarten in een waaier, rode sjaal met gouden belletjes, gouden enkelbanden,
# paarse geestvlammen eromheen. Voorkant = -z.
import bpy, math, os, random

ROOT = r"C:\Users\user1\Desktop\Extras\Roblox\Become-a-Monster\assets"
exec(open(os.path.join(ROOT, "brickkit", "brickkit.py"), encoding="utf-8").read())
MODE = globals().get("MODE", "clay")
NAME = "CursedKitsune"
OUT = os.path.join(ROOT, "models", "bosses", "out")
rnd = random.Random(91)

PU, PU_L, PU_D = "#4b2466", "#62307f", "#321647"
RED, RED_D = "#d42a3c", "#9c1a2c"
WHITE, WHITE_D = "#f0eef2", "#cfcbd6"
EYE = "#ff3046!"
GOLD = "#f0b52a"
FLAME = "#c45cff!"

v = Vox()


def fur(t, nx, ny, nz):
    return rnd.choice([PU, PU, PU_L, PU_D])


# ---------- lijf en poten ----------
v.capsule((0, 46, 14), (0, 52, -6), 8.5, PU, r2=8, fn=fur)
for s in (-1, 1):
    for hip, foot in (((s * 6, 42, -6), (s * 7, 4, -10)), ((s * 6, 40, 16), (s * 7, 4, 18))):
        v.capsule(hip, ((hip[0] + foot[0]) / 2, 22, (hip[2] + foot[2]) / 2 + 2), 3.5, PU, r2=2.8, fn=fur)
        v.capsule(((hip[0] + foot[0]) / 2, 22, (hip[2] + foot[2]) / 2 + 2), foot, 2.8, PU, r2=2.5, fn=fur)
        v.capsule((foot[0], 12, foot[2]), (foot[0], 16, foot[2]), 3.3, GOLD)  # enkelband
        v.box(foot[0] - 3, foot[0] + 3, 0, 6, foot[2] - 4, foot[2] + 3, RED_D)  # rode poot

# ---------- sjaal met belletjes ----------
for a in range(40):
    ang = a / 40 * math.tau
    x, z = int(round(math.cos(ang) * 9)), int(round(math.sin(ang) * 8)) - 9
    v.box(x, x + 1, 56, 66, z, z + 1, RED if a % 3 else RED_D)
for bx in (-5, 0, 5):
    v.ellipsoid(bx, 52, -18, 2, 5, 2, GOLD)

# ---------- kop met masker ----------
HY, HZ = 76, -14
v.ellipsoid(0, HY, HZ, 7, 17, 7, PU, fn=lambda x, y, z: fur(0, 0, 0, 0))
# witte maskersnuit naar voren
for i in range(12):
    z = HZ - 5 - i
    half = 5 - i * 0.35
    for x in range(-int(half), int(half) + 1):
        for y in range(HY - 6, int(HY + 8 - i * 0.6)):
            v.put(x, y, z, WHITE if y > HY - 3 else WHITE_D)
v.box(-1, 1, HY + 2, HY + 7, HZ - 11, HZ - 9, RED)  # rood teken op het masker
v.box(-3, 3, HY + 1, HY + 2, HZ - 11, HZ - 9, RED)
for s in (-1, 1):
    v.box(s * 4 - (2 if s < 0 else 0), s * 4 + (2 if s > 0 else 0), HY + 3, HY + 6, HZ - 9, HZ - 7, EYE)
    # lange oren met rode punt
    v.capsule((s * 4, HY + 12, HZ), (s * 7, HY + 34, HZ + 2), 2.6, PU, r2=1.2,
              fn=lambda t, a, b, c: RED if t > 0.6 else (WHITE if a * 0 + t < 0.3 else PU))

# ---------- negen staarten in een waaier ----------
for k in range(9):
    ang = math.radians(-70 + k * 17.5)  # waaier van links naar rechts
    base = (0, 52, 20)
    mid = (math.sin(ang) * 14, 70 + math.cos(ang) * 22, 34)
    tip = (math.sin(ang) * 30, 70 + math.cos(ang) * 60, 40)
    v.capsule(base, mid, 3.5, PU, r2=5.5, fn=fur)
    v.capsule(mid, tip, 5.5, PU, r2=2,
              fn=lambda t, a, b, c: (RED if t > 0.75 else (RED_D if t > 0.6 else rnd.choice([PU, PU_L, PU_D]))))

# ---------- geestvlammen ----------
for i in range(8):
    ang = i / 8 * math.tau
    x, z = int(math.cos(ang) * 30), int(math.sin(ang) * 26)
    y = rnd.randint(30, 110)
    v.ellipsoid(x, y, z, 2, 6, 2, FLAME)
    v.box(x, x + 1, y + 5, y + 10, z, z + 1, FLAME)

ROUGH = {PU: [PU_L, PU_D], RED: [RED_D], WHITE: [WHITE_D]}
finish(NAME, v, OUT, rough=ROUGH, mode=MODE)
