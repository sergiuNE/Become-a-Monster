# Jungle King (baas, Pumpkin Town). Referentie: vault/02 Monsters/references/extra/jungle-king.webp
# Reuzengorilla van bricks: donkerbruine vacht, beige borst/gezicht/handen, mos en ranken, gouden kroon,
# stenen banden om polsen en enkels, gloeiende ogen, grote vuisten op de grond.
import bpy, math, os, random

ROOT = r"C:\Users\user1\Desktop\Extras\Roblox\Become-a-Monster\assets"
exec(open(os.path.join(ROOT, "brickkit", "brickkit.py"), encoding="utf-8").read())
MODE = globals().get("MODE", "clay")
NAME = "JungleKing"
OUT = os.path.join(ROOT, "models", "bosses", "out")
rnd = random.Random(11)

FUR, FUR_L, FUR_D = "#4a2f2c", "#5c3b36", "#38221f"
SKIN, SKIN_D = "#d9b98f", "#bf9c72"
MOSS, MOSS_L, MOSS_D = "#4f9a2a", "#6cc23a", "#356b1c"
STONE, STONE_D = "#8c8478", "#6e675d"
GOLD, GOLD_D = "#f0c330", "#c99a1c"
EYE = "#ff3b2f!"
MOUTH = "#5a1f22"
FANG = "#f3e9d2"
ROPE = "#9c7a3c"

v = Vox()


def fur(t=0, nx=0, ny=0, nz=0):
    return rnd.choice([FUR, FUR, FUR_L, FUR_D])


def mossy(base):
    def f(t, nx, ny, nz):
        if ny > 0.35 and rnd.random() < 0.55:
            return rnd.choice([MOSS, MOSS_L, MOSS_D])
        return base() if callable(base) else base
    return f


# ---------- benen (kort en dik) ----------
for s in (-1, 1):
    v.capsule((s * 7, 10, 1), (s * 8, 38, 0), 4.5, FUR, r2=5.5, fn=lambda t, a, b, c: fur())
    v.box(s * 8 - 5, s * 8 + 5, 0, 8, -6, 4, FUR_D)  # voet
    for tx in range(-4, 5, 2):
        v.box(s * 8 + tx, s * 8 + tx + 2, 0, 6, -9, -6, SKIN)  # tenen
    v.capsule((s * 8, 16, 0), (s * 8, 22, 0), 6, STONE, fn=mossy(STONE))  # enkelband

# ---------- romp ----------
v.ellipsoid(0, 72, 1, 15, 38, 12, FUR, fn=lambda x, y, z: fur())
v.ellipsoid(0, 92, -3, 14, 24, 12, FUR, fn=lambda x, y, z: fur())  # gebogen bovenrug naar voren
v.ellipsoid(0, 100, 5, 12, 18, 9, FUR_D)  # rugbult
v.ellipsoid(0, 46, 1, 12, 16, 9, FUR_D)  # buik/heupen
# beige borst en buik (gespierd)
for sx in (-1, 1):
    v.ellipsoid(sx * 5, 86, -7, 6, 10, 4, SKIN, fn=lambda x, y, z: SKIN if y > -0.6 else SKIN_D)
for row, yy in enumerate((66, 57, 48)):
    for sx in (-1, 1):
        v.box(sx * 3 - (3 if sx < 0 else 0), sx * 3 + (3 if sx > 0 else 0), yy, yy + 7, -11, -7, SKIN if row % 2 == 0 else SKIN_D)
# riem van touw met bladeren
for a in range(64):
    ang = a / 64 * math.tau
    x, z = int(round(math.cos(ang) * 13)), int(round(math.sin(ang) * 10.5))
    v.box(x, x + 1, 40, 46, z, z + 1, ROPE if a % 5 else MOSS)
for i in range(8):
    x = -10 + i * 3
    v.box(x, x + 2, 30 + rnd.randint(0, 6), 41, -12, -10, rnd.choice([MOSS, MOSS_D]))

# ---------- schouders (bulten met mos) ----------
for s in (-1, 1):
    v.ellipsoid(s * 14, 98, -2, 10, 22, 10, FUR, fn=lambda x, y, z: rnd.choice([MOSS, MOSS_L, MOSS_D]) if y > 0.3 and rnd.random() < 0.7 else fur())

# ---------- armen tot op de grond, reuzenvuisten ----------
for s in (-1, 1):
    v.capsule((s * 16, 96, 0), (s * 20, 62, -2), 5, FUR, r2=5.5, fn=lambda t, a, b, c: fur())  # bovenarm
    v.capsule((s * 20, 62, -2), (s * 23, 30, -5), 6, FUR, r2=8, fn=mossy(fur))  # dikke onderarm
    v.capsule((s * 23, 30, -4), (s * 23, 38, -4), 7.5, STONE, fn=mossy(STONE))  # polsband
    # ronde reuzenvuist, knokkels naar voren op de grond
    v.ellipsoid(s * 23, 14, -5, 8, 16, 8, SKIN, fn=lambda x, y, z: SKIN_D if y > 0.5 or z < -0.7 else SKIN)
    for k in range(4):
        x0 = s * 23 - 6 + k * 3
        v.box(x0, x0 + 3, 2, 12, -14, -11, SKIN_D)  # knokkels

# ---------- kop ----------
HY = 106
v.ellipsoid(0, HY, -9, 9, 17, 8, FUR, fn=lambda x, y, z: fur())
v.ellipsoid(0, HY + 3, -15, 7, 11, 3, SKIN)  # gezicht
v.box(-8, 8, HY + 8, HY + 13, -18, -14, FUR_D)  # zware wenkbrauwboog
for ex in (-3, 2):
    v.box(ex, ex + 2, HY + 4, HY + 7, -18, -16, EYE)
# snuit met open, brullende mond
v.ellipsoid(0, HY - 6, -16, 6, 9, 4, SKIN_D)
v.box(-4, 4, HY - 13, HY - 3, -20, -17, MOUTH)
for fx in (-4, 3):
    v.box(fx, fx + 1, HY - 7, HY - 3, -20, -19, FANG)  # hoektanden boven
    v.box(fx, fx + 1, HY - 13, HY - 10, -20, -19, FANG)  # onder
v.box(-2, 2, HY - 1, HY + 1, -20, -19, FUR_D)  # neusgaten

# ---------- kroon ----------
CY = HY + 15
for a in range(40):
    ang = a / 40 * math.tau
    x, z = int(round(math.cos(ang) * 6.5)), int(round(math.sin(ang) * 6.5)) - 9
    v.box(x, x + 1, CY, CY + 5, z, z + 1, GOLD)
    if a % 5 == 0:
        v.box(x, x + 1, CY + 5, CY + 11, z, z + 1, GOLD_D)  # punten
v.box(-1, 1, CY + 2, CY + 5, -17, -15, "#3fd06a!")  # groene edelsteen voor

ROUGH = {FUR: [FUR_L, FUR_D], SKIN: [SKIN_D], MOSS: [MOSS_L, MOSS_D], STONE: [STONE_D], GOLD: [GOLD_D]}
finish(NAME, v, OUT, rough=ROUGH, mode=MODE)
