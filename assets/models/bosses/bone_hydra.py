# Bone Hydra (baas, Lava Land). Referentie: vault/02 Monsters/references/extra/bone-hydra.webp
# Paarse brick-hydra met beenwit pantser: drie lange nekken met schedelkoppen en groene gloeiogen,
# ribbenkast op de borst met gifgroene kern, groene barsten, stekelige botstaart. Voorkant = -z.
import bpy, math, os, random

ROOT = r"C:\Users\user1\Desktop\Extras\Roblox\Become-a-Monster\assets"
exec(open(os.path.join(ROOT, "brickkit", "brickkit.py"), encoding="utf-8").read())
MODE = globals().get("MODE", "clay")
NAME = "BoneHydra"
OUT = os.path.join(ROOT, "models", "bosses", "out")
rnd = random.Random(81)

HIDE, HIDE_L, HIDE_D = "#4a2a5c", "#5d3874", "#33193f"
BONE, BONE_D = "#efe6cf", "#d4c8a8"
TOX = "#8dff2a!"
STONE = "#6c6a70"

v = Vox()


def hide(t, nx, ny, nz):
    if (int(t * 9) + int((nx + 1) * 3)) % 7 == 0 and ny > -0.2:
        return TOX
    return rnd.choice([HIDE, HIDE, HIDE_L, HIDE_D])


def bone(t, nx, ny, nz):
    return BONE if ny > -0.3 else BONE_D


# ---------- lijf ----------
v.capsule((0, 50, 16), (0, 56, -8), 13, HIDE, r2=12, fn=hide)
# ribbenkast + kern op de borst
v.ellipsoid(0, 50, -18, 7, 16, 4, TOX)
for k in range(5):
    y = 38 + k * 6
    for s in (-1, 1):
        v.capsule((0, y, -21), (s * 12, y + 3, -12), 1.4, BONE)
v.capsule((0, 34, -21), (0, 66, -21), 1.6, BONE)  # borstbeen
# rugplaten
for z in range(-8, 18, 5):
    v.box(-5, 6, 84, 88, z, z + 4, BONE)
    v.box(-1, 2, 88, 96, z + 1, z + 3, BONE_D)

# ---------- poten ----------
for s in (-1, 1):
    for hip, knee, foot in (((s * 11, 46, -4), (s * 15, 26, -8), (s * 15, 4, -9)),
                            ((s * 11, 44, 18), (s * 15, 26, 22), (s * 15, 4, 18))):
        v.capsule(hip, knee, 5.5, HIDE, r2=4.5, fn=hide)
        v.capsule(knee, foot, 4.5, HIDE, r2=4, fn=hide)
        v.capsule((knee[0], knee[1] + 2, knee[2] - 3), (knee[0], knee[1] - 2, knee[2] - 3), 4.8, BONE)  # kniebeschermer
        v.box(foot[0] - 4, foot[0] + 5, 0, 6, foot[2] - 5, foot[2] + 3, HIDE_D)
        for cx in (-3, 0, 3):
            v.box(foot[0] + cx, foot[0] + cx + 1, 0, 5, foot[2] - 9, foot[2] - 5, BONE)

# ---------- drie nekken met schedels ----------
for nx_, top_y, top_z in ((-14, 118, -24), (0, 136, -22), (14, 118, -24)):
    pts = [(nx_ * 0.3, 60, -10), (nx_ * 0.7, 86, -16), (nx_, top_y - 12, top_z + 4), (nx_, top_y, top_z)]
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        v.capsule(a, b, 5 - i * 0.5, HIDE, r2=4.5 - i * 0.5, fn=hide)
        # botwervels op de voorkant
        for k in range(3):
            t = k / 3
            x = a[0] + (b[0] - a[0]) * t
            y = a[1] + (b[1] - a[1]) * t
            z = a[2] + (b[2] - a[2]) * t
            v.box(int(x) - 2, int(x) + 3, int(y), int(y) + 4, int(z) - 5, int(z) - 2, BONE)
    # schedel
    hx, hy, hz = nx_, top_y, top_z
    for i in range(14):
        z = hz - 2 - i
        half = 5.5 - i * 0.2
        for x in range(int(hx - half), int(hx + half) + 1):
            for y in range(int(hy - 4), int(hy + 12 - i * 0.4)):
                v.put(x, y, z, BONE if y > hy - 1 else BONE_D)
        if i % 2 == 0 and i > 2:
            for sx in (-1, 1):
                v.box(int(hx + sx * (half - 1)), int(hx + sx * (half - 1)) + 1, int(hy - 9), int(hy - 4), z, z + 1, BONE)
    v.box(int(hx - 4), int(hx + 5), int(hy - 10), int(hy - 6), hz - 14, hz - 3, BONE_D)  # onderkaak open
    for s in (-1, 1):
        v.box(int(hx + s * 3) - (1 if s < 0 else 0), int(hx + s * 3) + (1 if s > 0 else 0), int(hy + 4), int(hy + 7), hz - 7, hz - 5, TOX)
        v.capsule((hx + s * 3, hy + 10, hz - 2), (hx + s * 5, hy + 20, hz + 4), 1.6, BONE, r2=0.5)  # hoorntjes

# ---------- staart met botpunten ----------
tail = [(0, 52, 16)]
for i in range(1, 9):
    tail.append((int(round(math.sin(i * 0.5) * 5)), 52 - i * 4, 16 + i * 6))
for i in range(len(tail) - 1):
    r = 9 * (1 - i / len(tail)) + 0.8
    v.capsule(tail[i], tail[i + 1], r, HIDE, r2=r - 0.9, fn=hide)
    p = tail[i + 1]
    v.box(p[0] - 1, p[0] + 1, int(p[1] + r * 2.5) - 2, int(p[1] + r * 2.5) + 8, p[2], p[2] + 2, BONE)

ROUGH = {HIDE: [HIDE_L, HIDE_D], BONE: [BONE_D]}
finish(NAME, v, OUT, rough=ROUGH, mode=MODE)
