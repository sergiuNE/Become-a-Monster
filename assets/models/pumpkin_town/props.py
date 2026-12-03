# Props van Pumpkin Town als voxelmodellen voor de brickkit.
# Draaien in Blender: exec(open(r"<pad>/props.py").read()); daarna build(["Fountain", ...])
# 1 cel = 1 stud breed, 0.4 stud hoog (plate). Voorkant = kleine z (wordt Roblox -Z).
import math, os, random

ROOT = r"C:\Users\user1\Desktop\Extras\Roblox\Become-a-Monster"
exec(open(os.path.join(ROOT, "assets", "brickkit", "brickkit.py"), encoding="utf-8").read())
OUT = os.path.join(ROOT, "assets", "models", "pumpkin_town")

# palet (fel, nooit pastel)
ORANGE, ORANGE_D, ORANGE_L = "#FF7A00", "#E35A00", "#FF9A2E"
PUMPKIN_RIB = "#C94600"
GOLD, GOLD_D = "#FFC414", "#E8A200"
PURPLE, PURPLE_D, PURPLE_L = "#7B2FF7", "#5A1BC4", "#9B5CFF"
PLUM, PLUM_D = "#4B1E8C", "#3A1470"
LIME, LIME_D = "#5BE31A", "#3DB80E"
GLOW = "#FFE94A!"
GREEN_GLOW = "#7CFF3A!"
WATER, WATER_D = "#38D6FF", "#1FAEEA"
STONE, STONE_D, STONE_L = "#B9A58C", "#9C8970", "#D2C2AA"
WOOD, WOOD_D = "#8A4B22", "#6E3816"
BLACK, BLACK_L = "#2A2235", "#3B3150"
WHITE, CREAM, CREAM_D = "#F7F3EA", "#F2E2C4", "#E0CBA6"
RED, RED_D = "#FF3B30", "#D9261C"
TEAL = "#16C7B0"
LEAF_R, LEAF_O, LEAF_Y = "#FF4A1C", "#FF8A00", "#FFC21A"
PINK = "#FF5FA8"

MIX = {ORANGE: [ORANGE_D, ORANGE_L], PURPLE: [PURPLE_D, PURPLE_L], STONE: [STONE_D, STONE_L],
       GOLD: [GOLD_D], WATER: [WATER_D], WOOD: [WOOD_D], BLACK: [BLACK_L], LIME: [LIME_D],
       CREAM: [CREAM_D], PLUM: [PLUM_D], RED: [RED_D], LEAF_O: [LEAF_Y, LEAF_R]}


# ---------------- vormen ----------------
def pumpkin_fn(face=True, base=ORANGE, rib=PUMPKIN_RIB):
    def fn(px, py, pz):
        ang = math.atan2(pz, px)
        col = rib if math.cos(ang * 8) > 0.75 else base
        if face and pz < -0.55:
            ax = abs(px)
            if 0.2 < py < 0.52 and 0.2 < ax < 0.5 and (py - 0.2) < (0.5 - ax) * 1.6 and (py - 0.2) < (ax - 0.2) * 1.6:
                return GLOW  # ogen (driehoek)
            smile = -0.40 + 0.6 * ax * ax
            if smile < py < smile + 0.13 and ax < 0.58:
                return GLOW  # lach
            if smile + 0.13 <= py < smile + 0.22 and 0.12 < ax < 0.2:
                return GLOW  # tandjes
        return col
    return fn


def gable(v, x0, x1, z0, z1, y0, steps, col, step_h=3, axis="x"):
    """Getrapt zadeldak: nok langs axis."""
    for s in range(steps):
        if axis == "x":
            a, b = z0 + s, z1 - s
            if a >= b:
                break
            v.box(x0 - 1, x1 + 1, y0 + s * step_h, y0 + (s + 1) * step_h, a, b, col)
        else:
            a, b = x0 + s, x1 - s
            if a >= b:
                break
            v.box(a, b, y0 + s * step_h, y0 + (s + 1) * step_h, z0 - 1, z1 + 1, col)


def window(v, x, y, z, w=2, h=6, face="front", glow=GLOW, frame=WOOD):
    """Raam op een gevel; face front = -z."""
    if face == "front":
        v.box(x - 1, x + w + 1, y - 1, y + h + 1, z, z + 1, frame)
        v.box(x, x + w, y, y + h, z, z + 1, glow)
    elif face == "back":
        v.box(x - 1, x + w + 1, y - 1, y + h + 1, z, z + 1, frame)
        v.box(x, x + w, y, y + h, z, z + 1, glow)
    else:  # zijkant: x vast
        v.box(x, x + 1, y - 1, y + h + 1, z - 1, z + w + 1, frame)
        v.box(x, x + 1, y, y + h, z, z + w, glow)


# ---------------- props ----------------
def fountain():
    v = Vox()
    v.cyl(0, 0, 12.5, 0, 2, STONE)
    v.cyl(0, 0, 12.0, 2, 7, ORANGE, inner=10.2)
    v.cyl(0, 0, 12.6, 7, 8, GOLD, inner=9.6)
    v.cyl(0, 0, 10.2, 2, 5, WATER)
    v.cyl(0, 0, 3.2, 5, 12, PURPLE)
    v.cyl(0, 0, 4.2, 12, 13, GOLD)
    v.ellipsoid(0, 13 + 14, 0, 7.5, 14.5, 7.5, ORANGE, pumpkin_fn())
    v.cyl(0, 0, 1.3, 41, 47, LIME)
    v.box(1, 4, 45, 46, -1, 2, LIME)
    v.box(-4, -1, 43, 44, 0, 2, LIME)
    # snoepjes in het water
    random.seed(3)
    for i in range(14):
        a = i / 14 * math.tau
        r = random.uniform(5.5, 9)
        v.box(int(math.cos(a) * r), int(math.cos(a) * r) + 1, 5, 6, int(math.sin(a) * r), int(math.sin(a) * r) + 1,
              random.choice([PINK, LIME, GOLD, PURPLE_L]))
    return v


def house(roof=PURPLE, wall=CREAM, seed=1):
    random.seed(seed)
    v = Vox()
    W, D, H = 16, 13, 30
    v.box(0, W, 0, 2, 0, D, STONE)               # fundering
    v.box(0, W, 2, H, 0, D, wall)                # muren
    v.box(0, 1, 2, H, 0, 1, WOOD)
    v.box(W - 1, W, 2, H, 0, 1, WOOD)            # hoekbalken
    v.box(0, 1, 2, H, D - 1, D, WOOD)
    v.box(W - 1, W, 2, H, D - 1, D, WOOD)
    v.box(0, W, 15, 16, 0, D, WOOD)              # balk tussen verdiepingen
    v.box(6, 10, 2, 15, -1, 0, WOOD)             # deur
    v.box(7, 9, 2, 13, -1, 0, ORANGE)
    v.box(9, 10, 7, 8, -2, -1, GOLD)             # klink
    window(v, 2, 6, -1, 2, 6)
    window(v, 12, 6, -1, 2, 6)
    window(v, 3, 19, -1, 3, 7)
    window(v, 10, 19, -1, 3, 7)
    window(v, -1, 19, 5, 3, 7, face="side")
    window(v, W, 19, 5, 3, 7, face="side")
    gable(v, 0, W, -1, D + 1, H, 8, roof, step_h=3, axis="x")
    v.box(11, 14, H, H + 26, 8, 11, STONE)       # schoorsteen
    v.box(10, 15, H + 26, H + 28, 7, 12, BLACK)
    # bloembakjes met pompoenen
    v.box(1, 5, 4, 5, -2, -1, WOOD)
    v.box(11, 15, 4, 5, -2, -1, WOOD)
    v.ellipsoid(-3, 5, -4, 2.6, 5, 2.6, ORANGE, pumpkin_fn(face=False))
    v.box(-3, -2, 10, 12, -4, -3, LIME)
    return v


def potion_lab():
    v = Vox()
    W, D = 22, 18
    v.box(-1, W + 1, 0, 3, -1, D + 1, STONE)
    v.box(0, W, 3, 40, 0, D, PLUM)
    v.box(0, W, 3, 6, 0, D, STONE)
    for x in (0, W - 1):
        for z in (0, D - 1):
            v.box(x, x + 1, 3, 40, z, z + 1, BLACK)
    v.box(8, 14, 3, 20, -1, 0, WOOD)             # deur
    v.box(9, 13, 3, 18, -1, 0, PURPLE)
    window(v, 2, 9, -1, 3, 8, glow=GREEN_GLOW, frame=BLACK)
    window(v, 17, 9, -1, 3, 8, glow=GREEN_GLOW, frame=BLACK)
    window(v, 4, 26, -1, 4, 9, glow=GREEN_GLOW, frame=BLACK)
    window(v, 14, 26, -1, 4, 9, glow=GREEN_GLOW, frame=BLACK)
    window(v, -1, 24, 7, 4, 9, face="side", glow=GREEN_GLOW, frame=BLACK)
    window(v, W, 24, 7, 4, 9, face="side", glow=GREEN_GLOW, frame=BLACK)
    # heksenhoed-dak: rand + kegel die scheef omhoog loopt
    cx, cz = W // 2, D // 2
    v.cyl(cx, cz, 15, 40, 42, PURPLE)
    v.cyl(cx, cz, 15.5, 42, 43, GOLD)
    for i in range(30):
        r = 12.5 * (1 - i / 32) ** 1.15
        off = int((i / 30) ** 2 * 5)
        v.cyl(cx + off, cz, max(r, 1.0), 43 + i * 2, 45 + i * 2, PURPLE if i % 7 else GOLD)
    v.ellipsoid(cx + 5, 105, cz, 1.5, 3, 1.5, GOLD)  # ster/knop op de punt
    # bord boven de deur
    v.box(5, 17, 21, 25, -2, -1, WOOD)
    v.box(6, 16, 22, 24, -3, -2, GREEN_GLOW)
    return v


def cauldron(r=8.0, liquid=GREEN_GLOW):
    v = Vox()
    for (lx, lz) in ((-5, -5), (4, -5), (-5, 4), (4, 4)):
        v.box(lx, lx + 2, 0, 4, lz, lz + 2, BLACK)
    hr = int(r * 1.6)
    v.ellipsoid(0, 4 + hr, 0, r, hr, r, BLACK)
    for x, y, z in list(v.c):
        if y > 4 + hr + int(hr * 0.55):
            v.put(x, y, z, None)
    top = 4 + hr + int(hr * 0.55)
    for x, y, z in list(v.c):
        if y >= top - 3 and math.hypot(x + 0.5, z + 0.5) < r - 1.6:
            v.put(x, y, z, None)
    v.cyl(0, 0, r - 1.2, top - 3, top - 1, liquid)
    v.cyl(0, 0, r - 0.2, top, top + 1, BLACK_L, inner=r - 1.6)
    for (bx, bz, bh) in ((-2, 1, 2), (2, -2, 3), (0, 3, 1), (3, 2, 2)):
        v.ellipsoid(bx, top + bh, bz, 1.2, 2, 1.2, liquid)
    return v


def big_cauldron():
    return cauldron(r=12.5, liquid=GREEN_GLOW)


def tree(seed=1, palette=(LEAF_O, LEAF_R, LEAF_Y)):
    random.seed(seed)
    v = Vox()
    v.cyl(0, 0, 1.8, 0, 30, WOOD)
    v.cyl(0, 0, 2.6, 0, 3, WOOD)
    v.box(1, 6, 22, 24, 0, 1, WOOD)
    v.box(-5, 0, 26, 28, 0, 1, WOOD)
    for i in range(5):
        a = i / 5 * math.tau + random.uniform(-0.3, 0.3)
        cx, cz = int(math.cos(a) * 3.5), int(math.sin(a) * 3.5)
        cy = random.randint(34, 44)
        v.ellipsoid(cx, cy, cz, random.uniform(6.5, 8), random.uniform(13, 16), random.uniform(6.5, 8), palette[i % 3])
    v.ellipsoid(0, 52, 0, 7.5, 15, 7.5, palette[0])
    return v


def lantern():
    v = Vox()
    v.box(-1, 1, 0, 2, -1, 1, BLACK)
    v.box(0, 1, 2, 24, 0, 1, BLACK)
    v.box(0, 3, 22, 23, 0, 1, BLACK)
    v.box(1, 4, 13, 21, -1, 2, BLACK)            # lampkast
    v.box(1, 4, 14, 20, -1, 2, GLOW)
    v.box(1, 4, 21, 22, -1, 2, BLACK)
    v.box(2, 3, 22, 23, 0, 1, GOLD)
    return v


def small_pumpkin():
    v = Vox()
    v.ellipsoid(0, 5, 0, 2.6, 5, 2.6, ORANGE, pumpkin_fn())
    v.box(0, 1, 10, 12, 0, 1, LIME)
    return v


def gate_arch():
    v = Vox()
    for px in (-13, 10):
        for y in range(0, 60):
            for x in range(3):
                for z in range(3):
                    stripe = ((y // 3) + x + z) % 4 < 2
                    v.put(px + x, y, z, RED if stripe else WHITE)
        v.box(px - 1, px + 4, 0, 3, -1, 4, STONE)
        v.ellipsoid(px + 1, 63, 1, 2.5, 4, 2.5, GOLD)
    v.box(-15, 15, 50, 58, 0, 3, PURPLE)           # bord
    v.box(-14, 14, 51, 57, -1, 0, GOLD)
    v.box(-12, 12, 52, 56, -2, -1, PURPLE_L)
    return v


def gallery():
    v = Vox()
    W, D = 44, 28
    v.box(-2, W + 2, 0, 3, -4, D + 2, STONE_L)     # trap/plateau
    v.box(0, W, 3, 6, -2, D, STONE)
    v.box(0, W, 6, 45, 4, D, WHITE)                # hal
    for x in range(1, W, 6):                       # zuilen voor
        v.cyl(x + 1, 0, 1.6, 6, 45, CREAM)
    v.box(-1, W + 1, 45, 49, -2, D + 1, GOLD)      # lijst
    for s in range(6):                             # timpaan
        v.box(-1 + s * 3, W + 1 - s * 3, 49 + s * 3, 52 + s * 3, -2, D + 1, WHITE)
    v.box(18, 26, 52, 58, -3, -2, PURPLE)          # embleem
    for x in (8, 30):
        v.box(x, x + 5, 20, 42, 3, 4, PURPLE)      # banieren
        v.box(x + 1, x + 4, 30, 34, 2, 3, GOLD)
    v.box(19, 25, 6, 30, 3, 4, WOOD)               # deur
    return v


def shop_stall():
    v = Vox()
    v.box(0, 20, 0, 10, 0, 8, WOOD)                # toonbank
    v.box(0, 20, 10, 11, -1, 8, GOLD)
    for x in (0, 19):
        v.box(x, x + 1, 10, 34, 0, 1, WOOD)
        v.box(x, x + 1, 10, 30, 7, 8, WOOD)
    for x in range(-1, 21):                        # gestreepte luifel
        for s in range(5):
            v.box(x, x + 1, 30 + s * 2, 32 + s * 2, -2 + s * 2, 1 + s * 2, RED if (x // 2) % 2 else WHITE)
    v.box(4, 16, 40, 45, 6, 7, PURPLE)             # bord
    v.box(5, 15, 41, 44, 5, 6, GOLD)
    for i, c in enumerate((PINK, LIME, GOLD, PURPLE_L, ORANGE)):
        v.ellipsoid(2 + i * 4, 12, 3, 1.2, 2, 1.2, c)  # snoep op de toonbank
    return v


def chest():
    v = Vox()
    v.box(0, 10, 0, 12, 0, 7, WOOD)
    v.box(0, 10, 12, 16, 1, 6, WOOD)
    v.box(0, 10, 16, 18, 2, 5, WOOD)
    for x in (0, 9):
        v.box(x, x + 1, 0, 18, 0, 7, GOLD)
    v.box(0, 10, 11, 12, -1, 0, GOLD)
    v.box(4, 6, 6, 11, -1, 0, GOLD)
    return v


def leaderboard():
    v = Vox()
    v.box(0, 2, 0, 40, 0, 2, WOOD)
    v.box(18, 20, 0, 40, 0, 2, WOOD)
    v.box(-1, 21, 12, 44, 1, 3, PURPLE)
    v.box(1, 19, 15, 40, 0, 1, BLACK)              # scherm (SurfaceGui komt hierop)
    v.box(-1, 21, 44, 47, 1, 3, GOLD)
    v.ellipsoid(10, 50, 2, 2.5, 4, 1.5, GOLD)      # kroon-knop
    return v


def pedestal():
    v = Vox()
    v.box(-3, 3, 0, 3, -3, 3, STONE)
    v.box(-2, 2, 3, 10, -2, 2, WHITE)
    v.box(-3, 3, 10, 12, -3, 3, GOLD)
    return v


ASSETS = {
    "Fountain": (fountain, 1024),
    "PotionLab": (potion_lab, 1024),
    "HousePurple": (lambda: house(PURPLE, CREAM, 1), 1024),
    "HouseOrange": (lambda: house(ORANGE, CREAM, 2), 1024),
    "HouseTeal": (lambda: house(TEAL, STONE_L, 3), 1024),
    "LabCauldron": (cauldron, 512),
    "BigCauldron": (big_cauldron, 512),
    "TreeAutumn1": (lambda: tree(1), 512),
    "TreeAutumn2": (lambda: tree(7, (LEAF_R, LEAF_Y, LEAF_O)), 512),
    "Lantern": (lantern, 256),
    "Pumpkin": (small_pumpkin, 256),
    "GateArch": (gate_arch, 512),
    "Gallery": (gallery, 1024),
    "ShopStall": (shop_stall, 512),
    "Chest": (chest, 256),
    "Leaderboard": (leaderboard, 512),
    "Pedestal": (pedestal, 256),
}


def build(names=None):
    res = {}
    for n in names or ASSETS:
        fn, tex = ASSETS[n]
        low, tris, nb = make_asset(n, fn(), OUT, tex=tex, rough_mix=MIX)
        res[n] = (tris, nb)
        print(n, "tris", tris, "bricks", nb)
    return res


def preview(names, spacing=40):
    """Alleen zware modellen naast elkaar, om snel te kijken (geen bake)."""
    objs = []
    for i, n in enumerate(names):
        for o in list(bpy.data.objects):
            if o.name.startswith("PV_" + n):
                bpy.data.objects.remove(o, do_unlink=True)
        fn, _ = ASSETS[n]
        v = fn()
        hs, nb = build_high("PV_" + n, v, rough_mix=MIX)
        center_base(hs, v)
        for h in hs:
            h.location.x += i * spacing
        objs += [h.name for h in hs]
    return objs
