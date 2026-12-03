# Frost Mammoth (baas, Frosty Peaks). Referentie: vault/02 Monsters/references/extra/frost-mammoth.webp
# Bruine brick-mammoet met rafelige vacht, ijsblauwe vorstlaag op de rug met kristalpunten, crème slagtanden
# met ijspunten, slurf, gloeiende cyaan ogen, pilaarpoten met crème tenen. Voorkant = -z.
import bpy, math, os, random

ROOT = r"C:\Users\user1\Desktop\Extras\Roblox\Become-a-Monster\assets"
exec(open(os.path.join(ROOT, "brickkit", "brickkit.py"), encoding="utf-8").read())
MODE = globals().get("MODE", "clay")
NAME = "FrostMammoth"
OUT = os.path.join(ROOT, "models", "bosses", "out")
rnd = random.Random(61)

FUR, FUR_L, FUR_D = "#6b4430", "#86573e", "#4d3022"
FROST, FROST_L = "#a9c8ef", "#cfe2fa"
ICE = "#6fe3ff!"
TUSK, TUSK_D = "#f1e6cc", "#d8c9a6"
EYE = "#5ff4ff!"

v = Vox()


def fur(px, py, pz):
    if py > 0.45:
        return rnd.choice([FROST, FROST, FROST_L])
    return rnd.choice([FUR, FUR, FUR_L, FUR_D])


# ---------- lijf ----------
v.ellipsoid(0, 58, 6, 17, 44, 26, FUR, fn=fur)
# rafelige vachtrand onderaan
for x in range(-17, 18):
    for z in range(-20, 32):
        if (x / 17) ** 2 + ((z - 6) / 26) ** 2 <= 1 and rnd.random() < 0.7:
            depth = rnd.randint(4, 12)
            for y in range(36 - depth, 40):
                v.put(x, y, z, rnd.choice([FUR, FUR_D]))
# ijskristallen op de rug
for i in range(16):
    z = -12 + i * 2.6
    x = rnd.randint(-6, 6)
    top = 100 + rnd.randint(-4, 6) - abs(z - 6) * 0.6
    h = rnd.randint(8, 18)
    v.capsule((x, top - 4, int(z)), (x + rnd.randint(-2, 2), top + h, int(z) + rnd.randint(-1, 1)), 1.8, ICE, r2=0.4)

# ---------- kop, slurf, slagtanden ----------
HY, HZ = 74, -22
v.ellipsoid(0, HY, HZ, 11, 28, 10, FUR, fn=fur)
v.ellipsoid(0, HY + 18, HZ + 2, 9, 12, 8, FROST, fn=lambda x, y, z: rnd.choice([FROST, FROST_L]))  # ijskap op kop
for s in (-1, 1):
    v.box(s * 5 - (2 if s < 0 else 0), s * 5 + (2 if s > 0 else 0), HY + 4, HY + 8, HZ - 11, HZ - 9, EYE)
    v.ellipsoid(s * 13, HY + 2, HZ + 4, 4, 16, 6, FUR_D)  # oren
# slurf: krult naar beneden en iets naar voren
trunk = [(0, HY - 6, HZ - 9), (0, HY - 22, HZ - 12), (0, HY - 40, HZ - 12), (0, HY - 52, HZ - 16), (0, HY - 54, HZ - 20)]
for i, (a, b) in enumerate(zip(trunk, trunk[1:])):
    r = 5 - i * 0.9
    v.capsule(a, b, r, FUR, r2=r - 0.8, fn=lambda t, nx, ny, nz: FUR_D if int(t * 4) % 2 else FUR)
# slagtanden: naar voren, omhoog krullend, ijspunt
for s in (-1, 1):
    tusk = [(s * 6, HY - 10, HZ - 7), (s * 9, HY - 26, HZ - 16), (s * 11, HY - 24, HZ - 28), (s * 10, HY - 6, HZ - 34)]
    for i, (a, b) in enumerate(zip(tusk, tusk[1:])):
        col = ICE if i == 2 else TUSK
        v.capsule(a, b, 2.4 - i * 0.5, col, r2=2.0 - i * 0.5)

# ---------- poten ----------
for s in (-1, 1):
    for z in (-10, 22):
        v.cyl(s * 10, z, 6, 0, 40, FUR, inner=0)
        for k in range(0, 40, 2):
            for a in range(12):
                ang = a / 12 * math.tau
                if rnd.random() < 0.3:
                    v.put(s * 10 + int(round(math.cos(ang) * 6.5)), k, z + int(round(math.sin(ang) * 6.5)), FUR_D)
        v.cyl(s * 10, z, 6.5, 0, 5, FROST)
        for t in (-3, 0, 3):
            v.box(s * 10 + t - 1, s * 10 + t + 1, 0, 4, z - 7, z - 5, TUSK)  # tenen

ROUGH = {FUR: [FUR_L, FUR_D], FROST: [FROST_L], TUSK: [TUSK_D]}
finish(NAME, v, OUT, rough=ROUGH, mode=MODE)
