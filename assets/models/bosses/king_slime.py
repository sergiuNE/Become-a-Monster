# King Slime (baas, Candy Castle). Referentie: vault/02 Monsters/references/extra/king-slime.webp
# Paarse brick-slijmbal met plas aan de voet, gloeiende roze ogen, grote gouden kroon met paarse edelsteen,
# zwevende paarse en gouden blokjes eromheen.
import bpy, math, os, random

ROOT = r"C:\Users\user1\Desktop\Extras\Roblox\Become-a-Monster\assets"
exec(open(os.path.join(ROOT, "brickkit", "brickkit.py"), encoding="utf-8").read())
MODE = globals().get("MODE", "clay")
NAME = "KingSlime"
OUT = os.path.join(ROOT, "models", "bosses", "out")
rnd = random.Random(41)

PU, PU_L, PU_D = "#8a2be2", "#a64dff", "#6a1fb0"
MAG = "#e23cc8"
EYE = "#ffc8f4!"
GOLD, GOLD_L, GOLD_D = "#f2c02c", "#ffd84a", "#c99418"
GEM = "#b45cff!"

v = Vox()


def slime(px, py, pz):
    if rnd.random() < 0.06:
        return MAG
    return rnd.choice([PU, PU, PU_L, PU_D]) if py > -0.2 else rnd.choice([PU_D, PU])


# lijf: brede druppelvorm, platte onderkant
v.ellipsoid(0, 34, 0, 20, 40, 18, PU, fn=slime)
for y in range(-6, 0):
    for (x, yy, z) in list(v.c.keys()):
        pass
v.c = {k: c for k, c in v.c.items() if k[1] >= 0}
# plas aan de voet
v.cyl(0, 0, 24, 0, 3, PU_D)
v.cyl(0, 0, 21, 3, 5, PU)
# ogen (schuin, boos-glanzend) op de voorkant
for s in (-1, 1):
    for i in range(6):
        v.box(s * 4 + (s * i // 2) - (2 if s < 0 else 0), s * 4 + (s * i // 2) + (2 if s > 0 else 0), 40 - i, 41 - i + 8, -19, -16, EYE)
# kroon
CY = 70
for a in range(56):
    ang = a / 56 * math.tau
    x, z = int(round(math.cos(ang) * 12)), int(round(math.sin(ang) * 11))
    v.box(x, x + 1, CY, CY + 8, z, z + 1, GOLD if a % 2 else GOLD_L)
    if a % 7 == 0:
        v.box(x - 1, x + 2, CY + 8, CY + 20, z, z + 1, GOLD_D)
        v.box(x, x + 1, CY + 20, CY + 23, z, z + 1, GOLD_L)
v.box(-3, 3, CY + 2, CY + 14, -13, -10, GEM)
v.box(-2, 2, CY + 14, CY + 17, -13, -10, GOLD)
# zwevende blokjes
for i in range(14):
    ang = i / 14 * math.tau + rnd.random() * 0.3
    r = 26 + rnd.randint(0, 6)
    x, z = int(math.cos(ang) * r), int(math.sin(ang) * r)
    y = rnd.randint(20, 90)
    sz = rnd.choice([2, 3, 3, 4])
    v.box(x, x + sz, y, y + int(sz * 2.5), z, z + sz, rnd.choice([PU_L, GOLD, PU, GOLD_L]))

ROUGH = {PU: [PU_L, PU_D], GOLD: [GOLD_L, GOLD_D]}
finish(NAME, v, OUT, rough=ROUGH, mode=MODE)
