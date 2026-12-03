# Armored Tyrant Rex (baas, Sunny Dunes). Referentie: vault/02 Monsters/references/extra/tyrant-rex.webp
# Brick-T-Rex: rood met zwarte strepen, lichte buik, crèmekleurige rugstekels en hoorns, gele gloeiogen,
# open bek met tanden, kleine armpjes, lange staart. Voorkant = -z.
import bpy, math, os, random

ROOT = r"C:\Users\user1\Desktop\Extras\Roblox\Become-a-Monster\assets"
exec(open(os.path.join(ROOT, "brickkit", "brickkit.py"), encoding="utf-8").read())
MODE = globals().get("MODE", "clay")
NAME = "TyrantRex"
OUT = os.path.join(ROOT, "models", "bosses", "out")
rnd = random.Random(21)

R, R_L, R_D = "#c4221f", "#e0342c", "#8f1716"
STRIPE = "#1e1416"
BELLY, BELLY_D = "#efe1bf", "#d8c69c"
BONE = "#f4ead2"
EYE = "#ffd21f!"
MOUTH = "#7a1d24"

v = Vox()


def skin(stripes=10):
    def f(t, nx, ny, nz):
        if ny < -0.35:
            return BELLY if ny < -0.65 else BELLY_D
        if ny > 0.1 and int(t * stripes) % 3 == 0:
            return STRIPE
        return rnd.choice([R, R, R_L, R_D])
    return f


# ---------- poten ----------
for s in (-1, 1):
    hip, knee, ankle = (s * 8, 94, 8), (s * 10, 52, -5), (s * 9, 14, 6)
    v.capsule(hip, knee, 7, R, r2=5, fn=skin(4))  # dij
    v.capsule(knee, ankle, 4.5, R, r2=3.5, fn=skin(4))
    v.box(s * 9 - 4, s * 9 + 4, 0, 8, -8, 7, R_D)  # voet
    for cx in (-3, 0, 3):
        v.box(s * 9 + cx - 1, s * 9 + cx + 1, 0, 5, -12, -8, BONE)  # klauwen

# ---------- lijf, nek, staart (los gebouwd, daarna 30 plates omhoog) ----------
legs = v
v = Vox()
v.capsule((0, 64, 10), (0, 82, -12), 12, R, r2=10.5, fn=skin(8))
v.capsule((0, 82, -12), (0, 100, -22), 8.5, R, r2=7.5, fn=skin(5))
tail = [(0, 64, 10)]
for i in range(1, 10):
    tail.append((int(round(math.sin(i * 0.4) * 2)), 64 - i * 4.5, 10 + i * 6.5))
for i in range(len(tail) - 1):
    r = 10.5 * (1 - i / len(tail)) + 0.6
    v.capsule(tail[i], tail[i + 1], r, R, r2=r - 1.1, fn=skin(3))

# ---------- kop met open bek ----------
HY, HZ = 104, -24
for i in range(24):  # bovenkaak/schedel
    z = HZ - i
    half = 7.5 - i * 0.1
    top = HY + 18 - max(0, i - 6) * 0.45
    bottom = HY - 2
    for x in range(-int(half), int(half) + 1):
        for y in range(int(bottom), int(top)):
            c = rnd.choice([R, R_L, R_D])
            if y > top - 4 and (i % 6) < 2:
                c = STRIPE
            v.put(x, y, z, c)
        if abs(x) >= int(half) - 1 and i % 2 == 0 and i > 3:
            v.box(x, x + 1, int(bottom) - 4, int(bottom), z, z + 1, BONE)  # tanden boven
for i in range(20):  # onderkaak, open
    z = HZ - i
    half = 6.5 - i * 0.12
    drop = int(i * 1.1)
    for x in range(-int(half), int(half) + 1):
        for y in range(HY - 14 - drop, HY - 9 - drop):
            v.put(x, y, z, BELLY if y < HY - 12 - drop else MOUTH)
        if abs(x) >= int(half) - 1 and i % 2 == 1:
            v.box(x, x + 1, HY - 9 - drop, HY - 5 - drop, z, z + 1, BONE)  # tanden onder
v.box(-5, 6, HY - 10, HY - 2, HZ - 16, HZ - 2, MOUTH)  # keel
# ogen, wenkbrauwplaten, hoorns
for s in (-1, 1):
    v.box(s * 7 - (1 if s < 0 else 0), s * 7 + (1 if s > 0 else 0), HY + 9, HY + 13, HZ - 6, HZ - 3, EYE)
    v.box(s * 6 - 2, s * 6 + 2, HY + 14, HY + 18, HZ - 8, HZ - 2, BONE)
    v.capsule((s * 5, HY + 18, HZ - 1), (s * 8, HY + 30, HZ + 4), 2.2, BONE, r2=0.6)

# ---------- armpjes ----------
for s in (-1, 1):
    v.capsule((s * 9, 76, -16), (s * 10, 64, -22), 2.4, R, r2=1.8, fn=skin(2))
    v.box(s * 10 - 1, s * 10 + 1, 56, 64, -24, -22, BONE)

# ---------- rugstekels ----------
spine = [(0, 82 + 10 * 2.5, -12 + 0), (0, 64 + 12 * 2.5, 10)] + [(p[0], p[1] + (10.5 * (1 - i / len(tail)) + 0.6) * 2.5, p[2]) for i, p in enumerate(tail[1:], 1)]
for a, b in zip(spine, spine[1:]):
    for k in range(3):
        t = k / 3
        x = a[0] + (b[0] - a[0]) * t
        y = a[1] + (b[1] - a[1]) * t
        z = a[2] + (b[2] - a[2]) * t
        h = max(4, int(12 - z / 8))
        v.box(int(x) - 1, int(x) + 1, int(y) - 2, int(y) + h, int(z), int(z) + 2, BONE)

for (x, y, z), c in v.c.items():
    legs.put(x, y + 30, z, c)
v = legs

ROUGH = {R: [R_L, R_D], BELLY: [BELLY_D]}
finish(NAME, v, OUT, rough=ROUGH, mode=MODE)
