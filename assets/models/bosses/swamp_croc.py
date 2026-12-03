# Swamp Crocodile (baas, Pumpkin Town). Referentie: vault/02 Monsters/references/extra/swamp-croc.webp
# Lange brick-krokodil: moerasgroen, lichte buik, donkere stekelrijen, slijmdruppels, open bek met tanden,
# gloeiende groene ogen. Voorkant = -z (kop).
import bpy, math, os, random

ROOT = r"C:\Users\user1\Desktop\Extras\Roblox\Become-a-Monster\assets"
exec(open(os.path.join(ROOT, "brickkit", "brickkit.py"), encoding="utf-8").read())
MODE = globals().get("MODE", "clay")
NAME = "SwampCroc"
OUT = os.path.join(ROOT, "models", "bosses", "out")
rnd = random.Random(5)

G, G_L, G_D = "#5e8f2e", "#7fb13c", "#43691f"
RIDGE = "#3a4224"
BELLY, BELLY_D = "#ecdca8", "#d6c28a"
SLIME = "#a6e83a"
EYE = "#7dff2e!"
MOUTH = "#b8505e"
TOOTH = "#f6efd8"

v = Vox()


def hide(t, nx, ny, nz):
    if ny < -0.25:
        return BELLY if ny < -0.6 else BELLY_D
    return rnd.choice([G, G, G_L, G_D])


# ---------- lijf ----------
BY = 30  # hoogte van de rug-as (plates)
v.capsule((0, BY, -12), (0, BY + 2, 22), 11.5, G, r2=11, fn=hide)
# staart: taps, licht slingerend
pts = [(0, BY + 2, 22)]
for i in range(1, 9):
    pts.append((int(round(math.sin(i * 0.55) * 3)), BY + 2 - i * 1.6, 22 + i * 6))
for i in range(len(pts) - 1):
    r = 10.5 * (1 - i / len(pts)) + 0.8
    v.capsule(pts[i], pts[i + 1], r, G, r2=r - 0.9, fn=hide)

# ---------- nek en kop ----------
v.capsule((0, BY + 2, -12), (0, BY + 6, -22), 9.5, G, r2=8, fn=hide)
HZ = -22  # begin van de snuit
for i in range(22):
    z = HZ - i
    half = 8.5 - i * 0.15
    top = BY + 18 - i * 0.25
    for x in range(-int(half), int(half) + 1):
        for y in range(int(BY + 6), int(top)):
            v.put(x, y, z, rnd.choice([G, G_L, G_D]) if y > BY + 9 else G_D)
        v.put(x, int(BY + 5), z, TOOTH if (x + i) % 3 == 0 and abs(x) >= half - 1 else MOUTH)  # tandenrij boven
# onderkaak open, schuin naar beneden
for i in range(20):
    z = HZ - i
    half = 6.5 - i * 0.12
    drop = int(i * 0.9)
    for x in range(-int(half), int(half) + 1):
        for y in range(BY - 4 - drop, BY - drop):
            v.put(x, y, z, BELLY if y < BY - 2 - drop else MOUTH)
        if abs(x) >= int(half) - 1 and i % 2 == 0:
            v.box(x, x + 1, BY - drop, BY + 3 - drop, z, z + 1, TOOTH)  # tanden onder
# mondholte
v.box(-5, 6, BY - 2, BY + 6, HZ - 14, HZ, MOUTH)
# neusgaten en ogen op bulten
v.box(-3, -1, BY + 17, BY + 19, HZ - 20, HZ - 18, RIDGE)
v.box(1, 3, BY + 17, BY + 19, HZ - 20, HZ - 18, RIDGE)
for ex in (-5, 4):
    v.box(ex - 1, ex + 2, BY + 18, BY + 24, HZ - 2, HZ + 2, G_D)
    v.box(ex, ex + 2, BY + 20, BY + 23, HZ - 3, HZ - 2, EYE)

# ---------- poten (kort, gespreid) met klauwen ----------
for sx in (-1, 1):
    for z in (-8, 16):
        hip = (sx * 8, BY - 4, z)
        knee = (sx * 14, BY - 8, z - 1)
        foot = (sx * 15, 3, z - 2)
        v.capsule(hip, knee, 4, G, r2=3.5, fn=hide)
        v.capsule(knee, foot, 3.5, G, r2=3, fn=hide)
        v.box(sx * 15 - 3, sx * 15 + 4, 0, 4, z - 6, z + 2, G_D)
        for cx in (-2, 0, 2):
            v.box(sx * 15 + cx, sx * 15 + cx + 1, 0, 3, z - 9, z - 6, TOOTH)  # klauwen

# ---------- stekelrijen op rug en staart ----------
for z in range(-18, 70, 4):
    t = (z + 18) / 88
    ry = BY + 2 + 9.5 * 2.5 - t * 28 if z < 22 else BY + 2 - (z - 22) / 6 * 1.6 + (8.5 * (1 - (z - 22) / 54) + 0.8) * 2.5
    ry = int(ry)
    h = max(3, int(9 * (1 - t)))
    rows = (-4, 0, 4) if z < 24 else (0,)
    for x in rows:
        xx = x + (int(round(math.sin(max(0, z - 22) / 6 * 0.55) * 3)) if z >= 22 else 0)
        v.box(xx - 1, xx + 1, ry - 2, ry + h, z, z + 2, RIDGE)

# ---------- slijmdruppels langs de flanken ----------
for i in range(26):
    z = rnd.randint(-16, 40)
    sx = rnd.choice((-1, 1))
    x = sx * (9 if z < 22 else 6)
    top = BY + 14 if z < 22 else BY + 6
    length = rnd.randint(6, 16)
    v.box(x, x + 1, top - length, top, z, z + 1, SLIME)

ROUGH = {G: [G_L, G_D], BELLY: [BELLY_D], RIDGE: [G_D]}
finish(NAME, v, OUT, rough=ROUGH, mode=MODE)
