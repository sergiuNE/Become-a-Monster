# Ancient Guardian (baas, Crystal Caves). Referentie: vault/02 Monsters/references/extra/ancient-guardian.webp
# Stenen golem van bricks: grijze blokken, mos bovenop, gloeiende cyaan kern in de borst en lijnen in armen,
# reuzenvuisten, blokkige poten, kleine kop met cyaan ogen.
import bpy, math, os, random

ROOT = r"C:\Users\user1\Desktop\Extras\Roblox\Become-a-Monster\assets"
exec(open(os.path.join(ROOT, "brickkit", "brickkit.py"), encoding="utf-8").read())
MODE = globals().get("MODE", "clay")
NAME = "AncientGuardian"
OUT = os.path.join(ROOT, "models", "bosses", "out")
rnd = random.Random(51)

ST, ST_L, ST_D = "#6f7275", "#8d9194", "#4c4f53"
DARK = "#33373c"
MOSS, MOSS_L = "#6aa52a", "#8cc63a"
CYAN = "#3ff2ff!"
BLUE = "#1d4a5c"

v = Vox()


def stone_block(x0, x1, y0, y1, z0, z1, moss=True):
    """Blok met mos bovenop en lichte/donkere randtinten."""
    base = rnd.choice([ST, ST, ST_L, ST_D])
    v.box(x0, x1, y0, y1, z0, z1, base)
    if moss:
        for x in range(x0, x1):
            for z in range(z0, z1):
                if rnd.random() < 0.6:
                    for k in range(rnd.randint(1, 3)):
                        v.put(x, y1 + k, z, rnd.choice([MOSS, MOSS_L]))
                if rnd.random() < 0.12 and x in (x0, x1 - 1):
                    for k in range(rnd.randint(3, 9)):
                        v.put(x + (1 if x == x1 - 1 else -1), y1 - k, z, MOSS)  # hangende ranken


# ---------- poten ----------
for s in (-1, 1):
    stone_block(s * 9 - 5, s * 9 + 5, 0, 8, -7, 6, moss=False)
    stone_block(s * 9 - 4, s * 9 + 4, 8, 26, -5, 5)
    stone_block(s * 9 - 5, s * 9 + 5, 26, 36, -6, 6)  # knie
    stone_block(s * 9 - 4, s * 9 + 4, 36, 54, -5, 5)
# heup
stone_block(-14, 14, 52, 62, -7, 7)

# ---------- romp met kern ----------
stone_block(-17, 17, 62, 100, -9, 9)
stone_block(-20, 20, 100, 114, -10, 10)  # schouderbalk
v.box(-6, 6, 70, 94, -11, -9, BLUE)
v.box(-4, 4, 74, 90, -12, -10, CYAN)  # gloeiende kern
v.box(-1, 1, 54, 70, -10, -9, CYAN)  # lijn naar beneden
v.box(-1, 1, 94, 112, -11, -10, CYAN)

# ---------- kop ----------
stone_block(-6, 6, 114, 132, -8, 4)
v.box(-4, -1, 122, 126, -9, -8, CYAN)
v.box(1, 4, 122, 126, -9, -8, CYAN)
v.box(-7, 7, 130, 134, -9, 5, DARK)  # wenkbrauwplaat

# ---------- armen en reuzenvuisten ----------
for s in (-1, 1):
    stone_block(s * 25 - 7, s * 25 + 7, 96, 118, -8, 8)  # schouder
    stone_block(s * 27 - 5, s * 27 + 5, 72, 96, -6, 6)  # bovenarm
    v.box(s * 27 - (6 if s < 0 else -5), s * 27 + (-5 if s < 0 else 6), 76, 92, -2, 2, CYAN)  # gloeilijn
    stone_block(s * 28 - 8, s * 28 + 8, 34, 72, -9, 9)  # dikke onderarm
    stone_block(s * 29 - 10, s * 29 + 10, 6, 34, -11, 10, moss=False)  # vuist
    for k in range(4):
        z0 = -11 + k * 5
        v.box(s * 29 - 10, s * 29 + 10, 6, 14, z0, z0 + 4, ST_D)  # vingerkootjes
    v.box(s * 29 - 3, s * 29 + 3, 18, 26, -12, -11, CYAN)

# zwevende steenblokjes
for i in range(10):
    ang = i / 10 * math.tau
    x, z = int(math.cos(ang) * 40), int(math.sin(ang) * 18)
    y = rnd.randint(40, 140)
    v.box(x, x + 3, y, y + 7, z, z + 3, rnd.choice([ST, ST_D, ST_L]))

ROUGH = {ST: [ST_L, ST_D], MOSS: [MOSS_L]}
finish(NAME, v, OUT, rough=ROUGH, mode=MODE)
