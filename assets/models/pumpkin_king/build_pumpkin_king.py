# Pumpkin King (Mythic, Pumpkin Town). Naar referentie: vault/02 Monsters/references/extra/pumpkin-scarecrow-king.webp
# Brick-built vogelverschrikker: heksenhoed met gesp, gloeiende pompoenkop, strokraag, gescheurde groene tuniek,
# stokbenen en -armen met strotufjes, kraai op de schouder, zeis. Gemeen kijken mag, geen bloed.
# Draaien in Blender: PK_MODE = "clay" (alleen vorm, voor silhouetcheck) of "final" (bake + GLB).
import bpy, math, os, random, sys

ROOT = r"C:\Users\user1\Desktop\Extras\Roblox\Become-a-Monster\assets"
OUT = os.path.join(ROOT, "models", "pumpkin_king")
exec(open(os.path.join(ROOT, "brickkit", "brickkit.py"), encoding="utf-8").read())

MODE = globals().get("PK_MODE", "clay")
NAME = "PumpkinKing"
rnd = random.Random(7)

# kleuren ("!" = gloeit)
OR, OR_L, OR_D = "#f2801f", "#ffa13d", "#c45a10"
GR, GR_L, GR_D = "#5f7d2c", "#77983a", "#46601f"
BR, BR_L = "#6b4226", "#87582f"
WD, WD_D = "#7a4a28", "#553219"
ST, ST_D = "#f2c94c", "#d9a933"
HAT, HAT_D = "#5a3a2a", "#43291d"
GOLD = "#e8b628"
GLOW = "#ffd23a!"
STEM = "#4f7a24"
METAL, RUST = "#9a9a9a", "#b0582a"
CROW, CROW_EYE, BEAK = "#26222e", "#ff8a1f!", "#f2b632"

v = Vox()
P = 2.5  # plates per cel (y-schaal)


def ry(cells):
    return int(round(cells * P))


# ---------- benen en voeten ----------
for side in (-1, 1):
    # stokbeen met knik naar buiten bij de knie
    for y in range(6, 58):
        t = y / 58
        x = side * (4 + int(round(3 * math.sin(t * math.pi * 0.9))))
        v.box(x - 1, x + 1, y, y + 1, -1, 1, WD if (y // 5) % 2 else WD_D)
    # voet met klauwtenen naar voren
    fx = side * 5
    v.box(fx - 2, fx + 2, 0, 5, -3, 2, WD_D)
    for tx in (-2, 0, 1):
        v.box(fx + tx, fx + tx + 1, 0, 3, -6, -3, WD)
    # stroplukjes bij de enkel
    for a in range(8):
        ang = a / 8 * math.tau
        v.put(fx + int(round(math.cos(ang) * 2)), 6 + (a % 2), int(round(math.sin(ang) * 2)), ST)

# ---------- tuniek (gescheurd, groen met lappen) ----------
for y in range(36, 110):
    t = (110 - y) / 74  # 0 boven, 1 onder
    half = 9 + 5 * t * t
    depth = 5 + 2 * t
    for x in range(-int(half) - 1, int(half) + 1):
        for z in range(-int(depth), int(depth) + 1):
            if (abs(x + 0.5) / half) ** 2 + (abs(z) / (depth + 0.5)) ** 2 > 1.05:
                continue
            # gescheurde punten aan de onderrand
            tip = 36 + (abs(((x + 30) % 6) - 3)) * 5 + rnd.randint(0, 3)
            if y < tip:
                continue
            v.put(x, y, z, rnd.choice([GR, GR, GR_L, GR_D]))
# riem van touw
v.box(-10, 10, 70, 75, -7, 8, ST_D)
for x in (-1, 0):
    v.box(x, x + 1, 56, 75, -7, -6, ST_D)  # knoop met hangend touw
# lappen
v.box(2, 6, 80, 92, -7, -5, BR)
v.box(-7, -3, 52, 62, -8, -6, BR_L)
v.box(-7, -3, 88, 98, 6, 7, BR)
# schouders
v.box(-11, 11, 102, 110, -5, 5, GR_D)

# ---------- armen met klauwhanden ----------
for side in (-1, 1):
    for y in range(52, 106):
        t = (106 - y) / 54
        x = side * (11 + int(round(4 * t)))
        v.box(x - 1, x + 2, y, y + 1, -2, 1, WD if (y // 6) % 2 else WD_D)
    hx = side * 15
    # strotufje bij de pols
    for a in range(10):
        ang = a / 10 * math.tau
        for r in (2, 3):
            v.put(hx + int(round(math.cos(ang) * r)), 54 + (a % 3), int(round(math.sin(ang) * r)), ST if r == 2 else ST_D)
    # grote klauwvingers, gespreid en gekromd
    for fx, fz in ((-2, -2), (0, -3), (2, -2), (1, 2)):
        for i in range(22):
            y = 52 - i
            curl = int(round((i / 21) ** 2 * 3))
            v.box(hx + fx, hx + fx + 1, y, y + 1, fz - curl, fz - curl + 1, WD_D if i < 14 else WD)
    v.box(hx - 2, hx + 3, 50, 55, -3, 2, WD_D)  # handpalm

# ---------- strokraag ----------
for a in range(48):
    ang = a / 48 * math.tau
    spike = 18 if a % 2 == 0 else 13
    for r in range(5, spike):
        x, z = int(round(math.cos(ang) * r)), int(round(math.sin(ang) * r * 0.85))
        drop = (r - 5) * 0.9  # punten zakken licht naar buiten
        y0 = int(114 - drop)
        thick = max(2, 9 - (r - 5) // 2)
        for y in range(y0, y0 + thick):
            v.put(x, y, z, ST if (a + r) % 3 else ST_D)

# ---------- pompoenkop met gloeiend gezicht ----------
HY = 138  # midden van het hoofd (plates)


def pumpkin(px, py, pz):
    ang = math.atan2(pz, px)
    rib = math.cos(ang * 8)
    col = OR_L if rib > 0.55 else (OR_D if rib < -0.6 else OR)
    if pz < -0.55:  # gezicht op de voorkant
        u, w = px, py
        # boze, schuine driehoekogen
        for ex in (-0.42, 0.42):
            du, dw = (u - ex), (w - 0.2)
            slant = -du * 0.6 if ex < 0 else du * 0.6
            if abs(du) < 0.22 and -0.18 < dw - slant < 0.16 - abs(du) * 0.4:
                return GLOW
        # driehoekneus
        if abs(u) < 0.1 - (w + 0.05) * 0.2 and -0.12 < w < 0.05:
            return GLOW
        # brede, gekartelde grijns
        if abs(u) < 0.62:
            base = -0.42 + 0.35 * u * u
            tooth = 0.07 if (int((u + 1) * 9) % 2 == 0) else -0.02
            if base - 0.14 < w < base + 0.06 + tooth:
                return GLOW
    return col


v.ellipsoid(0, HY, 0, 11, 23, 10, OR, fn=pumpkin)
v.box(-1, 1, HY + 22, HY + 27, -1, 1, STEM)

# ---------- heksenhoed met gesp ----------
BRIM = HY + 17
for x in range(-20, 20):
    for z in range(-18, 19):
        d = math.hypot(x + 0.5, (z + 0.5) * 1.1)
        if d <= 19:
            droop = int(max(0, d - 11) * 0.9) + (2 if (int(math.degrees(math.atan2(z, x))) // 25) % 2 else 0)
            v.box(x, x + 1, BRIM - droop, BRIM + 3 - droop, z, z + 1, HAT if d < 15 else HAT_D)
H_TOP = 70
for i in range(H_TOP):
    y = BRIM + 3 + i
    t = i / H_TOP
    r = 10.5 * (1 - t) ** 0.85 + 0.8
    bend = int(round(16 * t ** 2.2))  # kromme punt naar rechts en achter
    y = BRIM + 3 + i - int(round(10 * max(0, t - 0.75) ** 1.5 * 8))
    v.cyl(bend, bend // 3, r, y, y + 1, HAT_D if (i // 4) % 3 == 0 else HAT)
# band met gouden gesp
v.cyl(0, 0, 11, BRIM + 3, BRIM + 10, HAT_D)
v.box(-4, 4, BRIM + 3, BRIM + 12, -12, -10, GOLD)
v.box(-2, 2, BRIM + 5, BRIM + 10, -12, -10, HAT_D)
# lapje op de hoed
v.box(3, 7, BRIM + 14, BRIM + 22, -9, -7, BR_L)

# ---------- kraai op de linkerschouder ----------
cx, cy = 11, 114
v.ellipsoid(cx, cy, 1, 2.5, 6, 3, CROW)
v.ellipsoid(cx, cy + 7, -1, 2, 4.5, 2, CROW)
v.put(cx - 1, cy + 8, -3, CROW_EYE)
v.put(cx + 1, cy + 8, -3, CROW_EYE)
v.box(cx - 1, cx + 1, cy + 6, cy + 7, -5, -3, BEAK)
v.box(cx - 1, cx + 2, cy - 4, cy + 1, 3, 6, CROW)  # staart

# ---------- zeis in de rechterhand ----------
SX, SZ = -16, -3
for y in range(8, 182):
    col = GOLD if y % 30 < 3 else (WD if (y // 7) % 2 else WD_D)
    v.put(SX, y, SZ, col)
    v.put(SX - 1, y, SZ, col)
# groot halvemaanblad: verschil van twee cirkels, dik bovenaan, spits naar de punten, hangt naar buiten
BCX, BCY = SX - 11, 178  # midden (cellen x, plates y)
for x in range(SX - 26, SX + 2):
    for y in range(BCY - 40, BCY + 40):
        dx, dy = x + 0.5 - BCX, (y - BCY) / P
        in_a = dx * dx + dy * dy <= 13.5 ** 2
        in_b = dx * dx + (dy + 4.5) ** 2 <= 12.5 ** 2
        if in_a and not in_b and dy > -9:
            edge = dx * dx + (dy + 4.5) ** 2 <= 13.6 ** 2
            col = METAL if edge else (RUST if (x * 7 + y) % 11 == 0 else "#b8b8b8")
            v.box(x, x + 1, y, y + 1, SZ - 1, SZ + 1, col)
v.box(SX - 2, SX + 3, 172, 182, SZ - 2, SZ + 2, WD_D)  # kop van de zeis

ROUGH = {OR: [OR_L, OR_D], GR: [GR_L, GR_D], ST: [ST_D], WD: [WD_D], HAT: [HAT_D], BR: [BR_L]}

if MODE == "clay":
    for o in list(bpy.data.objects):
        if o.name.startswith(NAME):
            bpy.data.objects.remove(o, do_unlink=True)
    low = build_low(NAME + "_clay", v)
    center_base([low], v)
    m = bpy.data.materials.get("CLAY") or bpy.data.materials.new("CLAY")
    m.diffuse_color = (0.6, 0.6, 0.6, 1)
    low.data.materials.append(m)
    x0, x1, y0, y1, z0, z1 = v.bounds()
    print("clay cells", len(v.c), "bounds w", x1 - x0 + 1, "h", (y1 - y0 + 1) * PLATE, "d", z1 - z0 + 1)
else:
    low, tris, nb = make_asset(NAME, v, OUT, tex=1024, rough_mix=ROUGH, seed=3)
    path = os.path.join(OUT, NAME + ".glb")
    bpy.ops.object.select_all(action="DESELECT")
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format="GLB")
    print("final tris", tris, "bricks", nb, "->", path)
