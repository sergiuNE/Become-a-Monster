# Ember Dragon (baas, Lava Land). Referentie: vault/02 Monsters/references/extra/ember-dragon.webp
# Brick-draak: houtskoolzwart pantser met gloeiende lavabarsten, gesmolten gele buik, grote rood-oranje
# vleugels, teruggebogen hoorns, gloeiende ogen, stekelrug en pijlpunt-staart. Voorkant = -z.
import bpy, math, os, random

ROOT = r"C:\Users\user1\Desktop\Extras\Roblox\Become-a-Monster\assets"
exec(open(os.path.join(ROOT, "brickkit", "brickkit.py"), encoding="utf-8").read())
MODE = globals().get("MODE", "clay")
NAME = "EmberDragon"
OUT = os.path.join(ROOT, "models", "bosses", "out")
rnd = random.Random(31)

CH, CH_L, CH_D = "#2a2526", "#3b3436", "#1c1819"
LAVA = "#ff7a1a!"
BELLY, BELLY_D = "#ffb22e!", "#f08a1c"
WING, WING_L, WING_D = "#c42a14", "#e8551c", "#8c1a10"
HORN, HORN_D = "#8a6a55", "#6a4e3e"
EYE = "#ffb000!"
CLAW = "#efe2c8"

v = Vox()


def armor(freq=12):
    def f(t, nx, ny, nz):
        if ny < -0.4:
            return BELLY if ny < -0.7 else BELLY_D
        if (int(t * freq) + int((nx + 1) * 4) + int((ny + 1) * 3)) % 6 == 0:
            return LAVA
        return rnd.choice([CH, CH, CH_L, CH_D])
    return f


# ---------- lijf, nek, staart ----------
v.capsule((0, 52, 14), (0, 60, -10), 11, CH, r2=10, fn=armor(10))
neck = [(0, 60, -10), (0, 72, -18), (0, 86, -22)]
for a, b in zip(neck, neck[1:]):
    v.capsule(a, b, 7, CH, r2=6, fn=armor(6))
tail = [(0, 54, 14)]
for i in range(1, 11):
    tail.append((int(round(math.sin(i * 0.5) * 4)), 54 - i * 3.2, 14 + i * 6.5))
for i in range(len(tail) - 1):
    r = 9 * (1 - i / len(tail)) + 0.7
    v.capsule(tail[i], tail[i + 1], r, CH, r2=r - 0.8, fn=armor(4))
# pijlpunt op de staart
tx, ty, tz = tail[-1]
for k in range(8):
    w = 5 - k * 0.6
    v.box(int(tx - w), int(tx + w) + 1, int(ty) - 2, int(ty) + 3, int(tz) + k, int(tz) + k + 1, LAVA if k % 3 == 0 else CH)

# ---------- kop ----------
HY, HZ = 88, -24
for i in range(18):
    z = HZ - i
    half = 8 - i * 0.2
    top = HY + 12 - max(0, i - 4) * 0.5
    for x in range(-int(half), int(half) + 1):
        for y in range(HY - 6, int(top)):
            v.put(x, y, z, LAVA if (i + x * 2) % 9 == 0 and y > top - 3 else rnd.choice([CH, CH_L, CH_D]))
    if i > 3 and i % 2 == 0:
        for sx in (-1, 1):
            v.box(int(sx * (half - 1)), int(sx * (half - 1)) + 1, HY - 9, HY - 6, z, z + 1, CLAW)  # tanden
v.box(-4, 5, HY - 9, HY - 5, HZ - 16, HZ - 2, LAVA)  # gloeiende muil
for s in (-1, 1):
    v.box(s * 5 - (1 if s < 0 else 0), s * 5 + (1 if s > 0 else 0), HY + 4, HY + 7, HZ - 6, HZ - 3, EYE)
    # grote teruggebogen hoorns
    v.capsule((s * 4, HY + 10, HZ + 1), (s * 8, HY + 22, HZ + 9), 2.2, HORN, r2=1.6, fn=lambda t, a, b, c: HORN if t < 0.6 else HORN_D)
    v.capsule((s * 8, HY + 22, HZ + 9), (s * 9, HY + 24, HZ + 18), 1.6, HORN_D, r2=0.5)

# ---------- poten ----------
for s in (-1, 1):
    for hip, knee, foot in (((s * 9, 46, -6), (s * 13, 24, -10), (s * 13, 4, -12)),
                            ((s * 9, 46, 20), (s * 13, 28, 25), (s * 13, 4, 20))):
        v.capsule(hip, knee, 5, CH, r2=4, fn=armor(3))
        v.capsule(knee, foot, 4, CH, r2=3.5, fn=armor(3))
        v.box(foot[0] - 3, foot[0] + 4, 0, 6, foot[2] - 5, foot[2] + 3, CH_D)
        for cx in (-2, 0, 2):
            v.box(foot[0] + cx, foot[0] + cx + 1, 0, 4, foot[2] - 8, foot[2] - 5, CLAW)

# ---------- vleugels ----------
for s in (-1, 1):
    sh = (s * 9, 72, -4)
    el = (s * 32, 146, 0)
    tip = (s * 66, 128, 12)
    trail = [(s * 60, 84, 20), (s * 44, 64, 22), (s * 26, 60, 18), (s * 10, 62, 14)]
    v.capsule(sh, el, 2.6, CH, r2=2.2, fn=armor(4))
    v.capsule(el, tip, 2.0, CH, r2=1.0, fn=armor(4))
    # vlies in waaiers vanaf de elleboog, met donkere ribben ertussen
    edge = [tip] + trail + [sh]
    for a, b in zip(edge, edge[1:]):
        v.tri(el, a, b, WING, fn=lambda u, w: rnd.choice([WING, WING, WING_L]) if u + w < 0.75 else WING_D, thick=2)
        v.capsule(el, a, 1.0, CH_D)  # rib
    v.capsule(el, (s * 34, 158, -2), 1.6, HORN, r2=0.5)  # klauwhaak op de vleugel

# ---------- rugstekels ----------
for p in neck + tail[:8]:
    h = 7
    v.box(int(p[0]) - 1, int(p[0]) + 1, int(p[1]) + 14, int(p[1]) + 14 + h, int(p[2]), int(p[2]) + 2, CH_L)

ROUGH = {CH: [CH_L, CH_D], WING: [WING_L, WING_D], BELLY_D: [BELLY_D]}
finish(NAME, v, OUT, rough=ROUGH, mode=MODE)
