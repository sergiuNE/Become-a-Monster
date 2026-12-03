# De 8 zwaarden, naar vault/05 Art/references/swords/swords-gemini.webp (brick-built).
# Elk zwaard: pommel (cel 0-3), greep (3-12, midden = 7.5), pareerstang (~12-15), lemmet erboven.
# Coordinaten: x = breedte, y = hoogte (in cellen via B(), 1 cel = 2.5 plates), z = dikte. Voorkant = -z.
# Draaien: SWORD = "<Id>"; MODE = "clay" of "final"  (of headless via bake_headless.py met SWORD in env)
import bpy, math, os, random

ROOT = r"C:\Users\user1\Desktop\Extras\Roblox\Become-a-Monster\assets"
exec(open(os.path.join(ROOT, "brickkit", "brickkit.py"), encoding="utf-8").read())
MODE = globals().get("MODE", "clay")
AO_STRENGTH = 0.12  # zwaarden: fel, weinig schaduw in de kleur
SWORD = globals().get("SWORD") or os.environ.get("SWORD", "WoodenSword")
OUT = os.path.join(ROOT, "models", "swords", "out")
rnd = random.Random(hash(SWORD) % 1000)
P = 2.5
GRIP_CENTER = 7.5  # cellen vanaf de onderkant; SwordService gebruikt dit (Config.Swords gripFrac)


def B(x0, x1, c0, c1, z0, z1, col, v):
    """box met y in cellen"""
    v.box(x0, x1, int(round(c0 * P)), int(round(c1 * P)), z0, z1, col)


def disc_xy(v, cx, cc, r, z0, z1, fn):
    """platte schijf in het x-y-vlak (zoals een lolly), fn(dx, dy, d) -> kleur"""
    for x in range(int(cx - r) - 1, int(cx + r) + 2):
        for yp in range(int((cc - r) * P) - 2, int((cc + r) * P) + 3):
            dx, dy = x + 0.5 - cx, yp / P - cc
            d = math.hypot(dx, dy)
            if d <= r:
                for z in range(z0, z1):
                    v.put(x, yp, z, fn(dx, dy, d))


def blade(v, c0, c1, half, z0, z1, fn, tip=4.0):
    """lemmet met snijkanten (dun aan de rand, dik in het midden) en een lange spitse punt; fn(x, c, edge) -> kleur"""
    tip = tip * 1.7
    zc = (z0 + z1) / 2
    for yp in range(int(c0 * P), int(c1 * P)):
        c = yp / P
        h = half if c < c1 - tip else half * max(0.0, (c1 - c) / tip) ** 0.85
        for x in range(-int(math.ceil(h)), int(math.ceil(h))):
            d = abs(x + 0.5)
            if d > h + 0.01:
                continue
            edge = d >= h - 1.0
            # snijkant: buitenste rij is maar 1 cel dik, daarbinnen 2, kern vol
            thick = (z1 - z0) / 2 if d < h - 2 else (1 if d >= h - 1 else max(1, (z1 - z0) / 2 - 1))
            for z in range(z0, z1):
                if abs(z + 0.5 - zc) <= thick:
                    v.put(x, yp, z, fn(x, c, edge))


def grip(v, col, alt=None, r=1):
    for yp in range(int(3 * P), int(12 * P)):
        c = yp / P
        cc = alt if alt and int(c * 1.5) % 2 == 0 else col
        v.box(-r, r, yp, yp + 1, -r, r, cc)


# ------------------------------------------------------------------ de zwaarden
def wooden(v):
    W, W2, W3, DARK = "#c4702a", "#9c561c", "#e08d3c", "#5a3216"
    B(-2, 2, 0, 3, -2, 2, "#e0a72e", v)  # gouden pommel
    grip(v, "#5a3a22", "#3e2716")
    B(-6, 6, 12, 14.5, -2, 2, DARK, v)
    for s in (-1, 1):
        B(s * 6 - (1 if s < 0 else 0), s * 6 + (1 if s > 0 else 0), 12, 14.5, -2, 2, "#e0a72e", v)
    # houten lemmet, afgebrokkelde top, nerven
    for yp in range(int(14.5 * P), int(50 * P)):
        c = yp / P
        top = 50 - (abs(math.sin(yp * 0.7)) * 3 if c > 46 else 0)
        for x in range(-4, 4):
            if c > top - (2.5 if x in (-4, 3) else 0):
                continue
            for z in range(-2, 2):
                col = DARK if (x in (-2, 1) and (yp // 3) % 4 == 0) else rnd.choice([W, W, W2, W3])
                v.put(x, yp, z, col)


def candy_cane(v):
    RED, WHITE, MINT, MINT_D = "#ff1030", "#fbf7f2", "#3dffc0", "#18d99a"
    v.ellipsoid(0, int(1.5 * P), 0, 1.8, 4, 1.8, "#ff3fa8!")  # roze edelsteen
    grip(v, MINT, MINT_D)
    # strik-pareerstang: twee kegels + midden, met witte strepen
    for s in (-1, 1):
        for i in range(7):
            r = 1 + i * 0.45
            x = s * (2 + i)
            for yp in range(int((13.5 - r * 0.8) * P), int((13.5 + r * 0.8) * P)):
                for z in range(-int(r), int(r) + 1):
                    v.put(x, yp, z, WHITE if (yp // 2 + i) % 3 == 0 else MINT)
    B(-2, 2, 12, 15, -2, 2, MINT_D, v)
    # gedraaide rood-witte staf
    for yp in range(int(15 * P), int(50 * P)):
        c = yp / P
        r = 3.2 if c < 48.5 else 3.2 * max(0.3, (50 - c) / 1.5)
        for x in range(-4, 4):
            for z in range(-4, 4):
                dx, dz = x + 0.5, z + 0.5
                if dx * dx + dz * dz <= r * r:
                    ang = math.atan2(dz, dx)
                    stripe = math.sin(ang * 2 + c * 0.55) > 0
                    v.put(x, yp, z, RED if stripe else WHITE)


def lollipop(v):
    GOLD, GOLD_D, PU, PU_L, PU_D, PINK = "#ffc814", "#c9921a", "#b23dff", "#e7b8ff", "#8418e0", "#ff5ad1"
    B(-2, 2, 0, 3, -2, 2, "#ff2bd6!", v)  # magenta kubus
    grip(v, GOLD, GOLD_D, r=1)
    # pareerstang: gouden midden met swirl + vlindervleugels
    disc_xy(v, 0, 13.5, 2.4, -2, 2, lambda dx, dy, d: PU_L if d < 1.2 else GOLD)
    for s in (-1, 1):
        disc_xy(v, s * 6, 14, 3.4, -1, 1, lambda dx, dy, d: GOLD if d > 2.6 else (PU_L if (d * 3) % 2 < 1 else PU))
    # doorzichtige steel met roze streep
    for yp in range(int(16 * P), int(30 * P)):
        for x in range(-1, 1):
            for z in range(-1, 1):
                v.put(x, yp, z, PINK if (yp // 3) % 3 == 0 else "#efe6ff")
    # grote lolly met spiraal
    def swirl(dx, dy, d):
        ang = math.atan2(dy, dx)
        return PU_L if math.sin(ang * 1 + d * 1.1) > 0.1 else (PU if d < 9 else PU_D)
    disc_xy(v, 0, 39, 10, -2, 2, swirl)


def star_blade(v):
    GOLD, GOLD_L, NAVY, NAVY_D = "#ffc814", "#ffe16a", "#1430b8", "#0c1f8a"
    # gouden ster als pommel en als pareerstang
    def star(cc, R, z0, z1):
        def fn(dx, dy, d):
            ang = math.atan2(dy, dx) - math.pi / 2
            k = math.cos(ang * 5) * 0.28 + 0.72
            return GOLD if d < R * k * 0.75 else GOLD_L
        for x in range(-int(R) - 1, int(R) + 2):
            for yp in range(int((cc - R) * P), int((cc + R) * P) + 1):
                dx, dy = x + 0.5, yp / P - cc
                d = math.hypot(dx, dy)
                ang = math.atan2(dy, dx) - math.pi / 2
                k = math.cos(ang * 5) * 0.28 + 0.72
                if d <= R * k:
                    for z in range(z0, z1):
                        v.put(x, yp, z, fn(dx, dy, d))
    star(1.8, 3.2, -1, 1)
    grip(v, NAVY, NAVY_D)
    star(13.5, 7.5, -2, 2)
    # lemmet: gouden rand, nachtblauw midden met sterretjes
    blade(v, 15, 52, 4, -2, 2, lambda x, c, edge: GOLD if edge else ("#fff6b0!" if rnd.random() < 0.06 else rnd.choice([NAVY, NAVY, NAVY_D])), tip=5)


def frost_fang(v):
    ICE, ICE_L, WHITE, SNOW = "#5fd0ff", "#bff0ff", "#f2fbff", "#e6eef5"
    v.ellipsoid(0, int(1.5 * P), 0, 1.8, 4, 1.8, "#3ff2ff!")
    grip(v, ICE, ICE_L)
    # besneeuwde pareerstang (breed, plat, met rijp)
    for x in range(-7, 7):
        for z in range(-3, 3):
            top = 15 + (1 if (x + z) % 3 == 0 else 0)
            B(x, x + 1, 12, top, z, z + 1, SNOW if abs(x) < 6 else WHITE, v)
    # ijslemmet
    blade(v, 15, 50, 3.5, -2, 2, lambda x, c, edge: ICE_L if edge else rnd.choice([ICE, ICE, ICE_L, WHITE]), tip=6)
    # ijsscherven langs beide kanten
    for i in range(9):
        s = -1 if i % 2 else 1
        c = 16 + i * 3.2
        L = 4 + (i % 3) * 1.5 if c < 30 else 2.5
        v.capsule((s * 3, c * P, 0), (s * (3 + L), (c + L * 0.9) * P, 0), 0.9, ICE_L, r2=0.3)


def lava_edge(v):
    CH, CH_L, CH_D, LAVA = "#2e2a2b", "#45403f", "#1c191a", "#ff7a1a!"
    v.ellipsoid(0, int(1.5 * P), 0, 1.8, 4, 1.8, CH_D)
    B(-1, 1, 0.5, 2.5, -2, -1, LAVA, v)
    grip(v, CH, CH_D)
    # stenen pareerstang met twee horens en oranje kern
    B(-5, 5, 12, 15, -2, 2, CH_L, v)
    for s in (-1, 1):
        v.capsule((s * 5, 13.5 * P, 0), (s * 9, 15 * P, 0), 1.6, CH, r2=1.2)
        v.capsule((s * 9, 15 * P, 0), (s * 8, 22 * P, 0), 1.3, CH, r2=0.4)
    v.ellipsoid(0, int(13.5 * P), -2, 1.8, 4.5, 1.2, "#ff9a1a!")
    # houtskoollemmet met lavabarsten (raster dat slingert)
    def lava(x, c, edge):
        if not edge and (int(c * 1.3 + math.sin(x) * 2) % 5 == 0 or (x + int(c / 4)) % 5 == 0) and rnd.random() < 0.8:
            return LAVA
        return rnd.choice([CH, CH, CH_L, CH_D])
    blade(v, 15, 50, 4, -2, 2, lava, tip=5)


def galaxy_blade(v):
    GOLD, GOLD_D = "#ffc814", "#c9921a"
    COLS = ["#3b2a8c", "#5a32b8", "#2a3c9c", "#8a3fd1", "#c25ad8"]
    # planeet met ring als pommel
    v.ellipsoid(0, int(1.5 * P), 0, 2, 5, 2, "#5a32b8")
    v.cyl(0, 0, 3.2, int(1.2 * P), int(1.2 * P) + 1, GOLD, inner=2.4)
    grip(v, "#3b2a8c", "#8a3fd1")
    # gouden halvemaan als pareerstang
    disc_xy(v, 0, 14, 6.5, -1, 2, lambda dx, dy, d: GOLD if d > 4.6 and dy < 2.2 else None)
    v.c = {k: c for k, c in v.c.items() if c is not None}
    # peddelvormig lemmet, breder naar boven, met sterrenstelsel en sterren
    for yp in range(int(14 * P), int(51 * P)):
        c = yp / P
        t = (c - 14) / 37
        h = 2.5 + 2.2 * math.sin(min(1, t * 1.15) * math.pi * 0.62)
        if c > 48:
            h *= max(0.2, (51 - c) / 3)
        for x in range(-int(math.ceil(h)), int(math.ceil(h))):
            if abs(x + 0.5) > h:
                continue
            for z in range(-1, 1):
                sw = math.sin(x * 0.9 + c * 0.35) + math.cos(c * 0.21 - x * 0.5)
                col = COLS[int((sw + 2) / 4 * (len(COLS) - 1) + 0.5) % len(COLS)]
                if rnd.random() < 0.05:
                    col = "#ffffff!"
                v.put(x, yp, z, col)


def rainbow_dragon(v):
    GOLD, GOLD_L, GOLD_D = "#ffc814", "#ffd84a", "#c9921a"
    RAIN = ["#7a3dd6", "#3b6cff", "#2fc4ff", "#3ccf4e", "#ffe03a", "#ff9a1f", "#ff2e2e"]
    B(-2, 2, 0, 3, -2, 2, GOLD_D, v)
    grip(v, GOLD, GOLD_D)
    # gouden drakenkop met vleugels als pareerstang
    v.ellipsoid(0, int(13.5 * P), -1, 3, 7, 3, GOLD, fn=lambda x, y, z: GOLD_L if y > 0.3 else GOLD)
    v.capsule((0, 13 * P, -2), (0, 12 * P, -6), 1.6, GOLD, r2=1.1)  # snuit
    v.box(-2, -1, int(14.5 * P), int(15 * P) + 2, -4, -3, "#ff2e2e!")
    v.box(1, 2, int(14.5 * P), int(15 * P) + 2, -4, -3, "#ff2e2e!")
    for s in (-1, 1):
        v.capsule((s * 3, 14 * P, 0), (s * 10, 18 * P, 1), 1.0, GOLD_D, r2=0.6)
        v.tri((s * 3, 14 * P, 0), (s * 10, 18 * P, 1), (s * 8, 11 * P, 1), GOLD, thick=2)
    # lemmet van gestapelde regenboogbricks (onder paars, boven rood), punt bovenaan
    blade(v, 16, 52, 3.5, -2, 2, lambda x, c, edge: RAIN[min(len(RAIN) - 1, int((c - 16) / 36 * len(RAIN)))], tip=4)


BUILD = {
    "WoodenSword": wooden, "CandyCane": candy_cane, "Lollipop": lollipop, "StarBlade": star_blade,
    "FrostFang": frost_fang, "LavaEdge": lava_edge, "GalaxyBlade": galaxy_blade, "RainbowDragon": rainbow_dragon,
}

v = Vox()
BUILD[SWORD](v)
v.c = {k: c for k, c in v.c.items() if c}
finish(SWORD, v, OUT, mode=MODE)
