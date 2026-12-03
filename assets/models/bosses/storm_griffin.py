# Storm Griffin (baas, Sunny Dunes). Referentie: vault/02 Monsters/references/extra/storm-griffin.webp
# Brick-griffioen: witte adelaarskop en borst, goudgele leeuwenlijf en poten met zwarte klauwen,
# grote grijze vleugels met blauwe bliksemlijnen, staart met blauwe bliksempluim, blauwe gloeiogen.
import bpy, math, os, random

ROOT = r"C:\Users\user1\Desktop\Extras\Roblox\Become-a-Monster\assets"
exec(open(os.path.join(ROOT, "brickkit", "brickkit.py"), encoding="utf-8").read())
MODE = globals().get("MODE", "clay")
NAME = "StormGriffin"
OUT = os.path.join(ROOT, "models", "bosses", "out")
rnd = random.Random(71)

WH, WH_D = "#f2f2f2", "#cfd3d8"
GR, GR_L, GR_D = "#7c828c", "#9aa0aa", "#4f545c"
GOLD, GOLD_L, GOLD_D = "#e3b23c", "#f5c94f", "#b5862a"
BEAK = "#f2b51f"
CLAW = "#2a2b30"
BOLT = "#4fc3ff!"
EYE = "#5cd6ff!"

v = Vox()


def lion(t, nx, ny, nz):
    return rnd.choice([GOLD, GOLD, GOLD_L, GOLD_D])


# ---------- leeuwenlijf ----------
v.capsule((0, 46, 18), (0, 54, -6), 10, GOLD, r2=10.5, fn=lion)
# borst met witte veren
v.ellipsoid(0, 60, -8, 10, 26, 9, WH, fn=lambda x, y, z: rnd.choice([WH, WH, WH_D]))
# poten: voor = adelaarsklauwen, achter = leeuw
for s in (-1, 1):
    for hip, knee, foot in (((s * 8, 44, -8), (s * 11, 24, -12), (s * 11, 4, -12)),
                            ((s * 8, 42, 22), (s * 11, 26, 28), (s * 11, 4, 22))):
        v.capsule(hip, knee, 4.5, GOLD, r2=3.5, fn=lion)
        v.capsule(knee, foot, 3.2, GOLD, r2=2.8, fn=lion)
        v.box(foot[0] - 3, foot[0] + 4, 0, 5, foot[2] - 4, foot[2] + 3, GOLD_D)
        for cx in (-2, 0, 2):
            v.box(foot[0] + cx, foot[0] + cx + 1, 0, 4, foot[2] - 7, foot[2] - 4, CLAW)
    v.capsule((s * 6, 50, 6), (s * 7, 46, 14), 2.5, BOLT)  # bliksem op de flank

# ---------- adelaarskop ----------
HY, HZ = 86, -16
v.capsule((0, 62, -10), (0, HY - 6, HZ), 7, WH, r2=6.5, fn=lambda t, a, b, c: rnd.choice([WH, WH_D]))
v.ellipsoid(0, HY, HZ, 8, 20, 8, WH, fn=lambda x, y, z: rnd.choice([WH, WH, WH_D]))
# veerpunten rond de kop
for a in range(14):
    ang = a / 14 * math.tau
    v.capsule((int(math.cos(ang) * 6), HY - 4 + int(math.sin(ang) * 8), HZ + 4), (int(math.cos(ang) * 11), HY - 4 + int(math.sin(ang) * 16), HZ + 8), 1.4, WH_D, r2=0.4)
# snavel: haak naar beneden
v.capsule((0, HY - 2, HZ - 7), (0, HY - 6, HZ - 15), 3, BEAK, r2=2.2)
v.capsule((0, HY - 6, HZ - 15), (0, HY - 14, HZ - 16), 2.2, BEAK, r2=0.8)
v.box(-2, 3, HY - 10, HY - 6, HZ - 13, HZ - 9, "#b83a3a")  # open bek
for s in (-1, 1):
    v.box(s * 4 - (1 if s < 0 else 0), s * 4 + (1 if s > 0 else 0), HY + 2, HY + 6, HZ - 8, HZ - 6, EYE)
    v.box(s * 4 - 2, s * 4 + 2, HY + 7, HY + 9, HZ - 8, HZ - 5, GR_D)  # boze wenkbrauw

# ---------- vleugels ----------
for s in (-1, 1):
    sh = (s * 8, 68, 0)
    el = (s * 26, 118, 8)
    tip = (s * 50, 132, 16)
    trail = [(s * 52, 100, 22), (s * 44, 78, 24), (s * 30, 62, 22), (s * 14, 58, 16)]
    v.capsule(sh, el, 3, GR, r2=2.6)
    v.capsule(el, tip, 2.4, GR, r2=1.2)
    edge = [tip] + trail + [sh]
    for i, (a, b) in enumerate(zip(edge, edge[1:])):
        v.tri(el, a, b, GR, fn=lambda u, w: WH if u + w < 0.25 else rnd.choice([GR, GR_L, GR_D]), thick=3)
    # bliksemlijn over de vleugel
    zig = [(s * 22, 100, 10), (s * 30, 94, 14), (s * 28, 86, 14), (s * 38, 80, 18)]
    for a, b in zip(zig, zig[1:]):
        v.capsule((a[0], a[1] + 4, a[2] - 1), (b[0], b[1] + 4, b[2] - 1), 1.2, BOLT)

# ---------- staart met bliksempluim ----------
tail = [(0, 48, 24), (0, 40, 36), (2, 30, 48), (6, 36, 58)]
for a, b in zip(tail, tail[1:]):
    v.capsule(a, b, 2.2, GOLD, r2=1.8, fn=lion)
v.ellipsoid(7, 40, 62, 5, 13, 5, BOLT, fn=lambda x, y, z: rnd.choice([BOLT, "#2a7fd6", BOLT]))

ROUGH = {GR: [GR_L, GR_D], GOLD: [GOLD_L, GOLD_D], WH: [WH_D]}
finish(NAME, v, OUT, rough=ROUGH, mode=MODE)
