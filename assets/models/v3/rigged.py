# v3-monsters: fijne voxels, 1 op 1 met vault/02 Monsters/references/v3/.
# Elk monster bestaat uit LOSSE delen (Body, ArmL, ArmR, LegL, LegR, Tail, WingL, ...), zodat Roblox
# ze kan laten bewegen. Alle delen delen hetzelfde nulpunt (midden onderkant van het hele model).
# Coordinaten: x = breedte (cellen), y = hoogte via Y(cellen), z = diepte. Voorkant = -z.
# Headless:  MON=JungleKing blender --background --factory-startup --python assets/brickkit/bake_headless.py -- assets/models/v3/rigged.py
import bpy, math, os, random

ROOT = r"C:\Users\user1\Desktop\Extras\Roblox\Become-a-Monster\assets"
exec(open(os.path.join(ROOT, "brickkit", "brickkit.py"), encoding="utf-8").read())
MODE = globals().get("MODE", "clay")
MON = globals().get("MON") or os.environ.get("MON", "JungleKing")
OUT = os.path.join(ROOT, "models", "v3", "out")
PORTRAITS = os.path.join(ROOT, "ui", "icons", "monsters")
P = 2.5
K = 2
AO_STRENGTH = 0.22


def Y(c):
    return int(round(c * P))


class SVox(Vox):
    """Vox in ontwerp-cellen; alles wordt K keer fijner opgebouwd."""

    def __init__(self):
        super().__init__()
        self.K = K
        self._fine = False

    def put(self, x, y, z, col):
        if self._fine:
            return Vox.put(self, x, y, z, col)
        for i in range(K):
            for j in range(K):
                for k in range(K):
                    Vox.put(self, x * K + i, y * K + j, z * K + k, col)

    def _f(self, fn, *args):
        self._fine = True
        try:
            fn(self, *args)
        finally:
            self._fine = False

    def box(self, x0, x1, y0, y1, z0, z1, col):
        self._f(Vox.box, int(x0 * K), int(x1 * K), int(y0 * K), int(y1 * K), int(z0 * K), int(z1 * K), col)

    def cyl(self, cx, cz, r, y0, y1, col, inner=0.0):
        self._f(Vox.cyl, int(cx * K), int(cz * K), r * K, int(y0 * K), int(y1 * K), col, inner * K)

    def ellipsoid(self, cx, cy, cz, rx, ry, rz, col, fn=None):
        self._f(Vox.ellipsoid, int(cx * K), int(cy * K), int(cz * K), rx * K, ry * K, rz * K, col, fn)

    def capsule(self, a, b, r, col, r2=None, fn=None):
        self._f(Vox.capsule, tuple(c * K for c in a), tuple(c * K for c in b), r * K, col,
                None if r2 is None else r2 * K, fn)

    def tri(self, a, b, c, col, fn=None, thick=1):
        self._f(Vox.tri, tuple(q * K for q in a), tuple(q * K for q in b), tuple(q * K for q in c), col, fn, thick * K)


class Parts:
    """Losse delen van een monster: parts["ArmL"] geeft een SVox."""

    def __init__(self):
        self.p = {}

    def __getitem__(self, n):
        return self.p.setdefault(n, SVox())

    def bounds(self):
        bs = [v.bounds() for v in self.p.values() if v.c]
        return (min(b[0] for b in bs), max(b[1] for b in bs), min(b[2] for b in bs),
                max(b[3] for b in bs), min(b[4] for b in bs), max(b[5] for b in bs))


def _h(x, y, z, s=0):
    """Vaste pseudo-random 0..1 per cel."""
    n = (x * 73856093) ^ (y * 19349663) ^ (z * 83492791) ^ (s * 2654435761)
    return ((n * 1103515245 + 12345) & 0x7FFFFFFF) / 0x7FFFFFFF


def texture(v, base, tones, chance=0.35, block=2):
    """Blokjes-variatie zoals op de sheets: cellen in groepjes van block x block krijgen een andere tint."""
    for (x, y, z), c in list(v.c.items()):
        if c == base:
            r = _h(x // block, y // (block * 2), z // block, 7)
            if r < chance:
                v.c[(x, y, z)] = tones[int(r / chance * len(tones)) % len(tones)]


def moss(v, on, shades, chance=0.5, block=2):
    """Mos op naar boven gerichte cellen (cel erboven leeg), in plukjes."""
    for (x, y, z), c in list(v.c.items()):
        if c in on and (x, y + 1, z) not in v.c and (x, y + 2, z) not in v.c:
            r = _h(x // block, 0, z // block, 3)
            if r < chance:
                sh = shades[int(_h(x, y, z, 5) * len(shades)) % len(shades)]
                for d in range(0, 3):
                    if (x, y - d, z) in v.c and v.c[(x, y - d, z)] in on:
                        v.c[(x, y - d, z)] = sh


BUILD = {}


def mon(fn):
    BUILD[fn.__name__] = fn
    return fn


# ======================================================================
@mon
def JungleKing(m):
    """Gorilla-baas: donkerbruine vacht, beige borst/gezicht/vuisten, mos, stenen banden, gouden kroon, rode ogen."""
    FUR, FUR_D, FUR_L = "#3a2a26", "#2a1d1a", "#4a3630"
    SKIN, SKIN_D, SKIN_L = "#d8b98f", "#b8966c", "#ead2ab"
    MOSS = ["#5aa832", "#7cc23d", "#3f7d26", "#9bd14a"]
    STONE, STONE_D = "#8f8a80", "#6c675f"
    GOLD, GOLD_D = "#f2c230", "#c9951c"
    VINE = "#6b7a2a"
    body, head = m["Body"], m["Body"]

    # ---- torso: breed, voorovergebogen, beige borstplaten ----
    def torso(nx, ny, nz):
        if nz < -0.45 and abs(nx) < 0.62 and -0.55 < ny < 0.55:
            if abs(nx) < 0.06 or (-0.1 < ny < -0.02):
                return SKIN_D  # lijntjes tussen de spieren
            return SKIN_L if ny > 0.2 else SKIN
        return FUR

    body.ellipsoid(0, Y(13), 0.5, 8.5, Y(6.5), 6, FUR, fn=torso)
    body.ellipsoid(0, Y(9), 0.5, 6.5, Y(3), 5, FUR)  # buik/heupen
    # riem van ranken met stenen gesp
    body.cyl(0, 0.5, 6.8, Y(7.6), Y(8.8), VINE)
    body.box(-1.5, 1.5, Y(7.3), Y(9.2), -6.5, -5.4, STONE)
    # schouders (bergen spieren)
    for s in (-1, 1):
        body.ellipsoid(s * 7.5, Y(17.2), 0.5, 4.5, Y(3.6), 4.6, FUR)
    # ---- hoofd: laag en naar voren, beige snuit, open bek met tanden ----
    def face(nx, ny, nz):
        if nz < -0.5 and ny < 0.25 and abs(nx) < 0.75:
            return SKIN
        if nz < -0.6 and 0.25 <= ny < 0.5:
            return FUR_D  # zware wenkbrauw
        return FUR

    head.ellipsoid(0, Y(20.5), -3.2, 4.8, Y(4.2), 4.4, FUR, fn=face)
    # bek: donkerrode holte + witte slagtanden
    head.box(-3, 3, Y(17.0), Y(19.8), -7.9, -6.6, "#5c1414")
    head.box(-2.5, 2.5, Y(17.3), Y(18.6), -8.0, -7.4, "#b02a2a")  # tong
    for x, h in ((-3, 1.4), (-1.5, 0.7), (0.5, 0.7), (2, 1.4)):
        head.box(x, x + 1, Y(19.8 - h), Y(19.8), -8.2, -7.0, "#fff6e0")  # boventanden
    for x, h in ((-3, 1.1), (2, 1.1)):
        head.box(x, x + 1, Y(17.0), Y(17.0 + h), -8.2, -7.0, "#fff6e0")  # ondertanden
    # rode gloeiende ogen onder de wenkbrauw
    for s in (-1, 1):
        head.box(s * 1.6 - (1.2 if s < 0 else 0), s * 1.6 + (1.2 if s > 0 else 0), Y(21.2), Y(21.9), -7.4, -6.6, "#ff2a2a!")
    # neusgaten
    for s in (-1, 1):
        head.box(s * 0.7 - 0.25, s * 0.7 + 0.25, Y(20.2), Y(20.6), -7.6, -7.0, SKIN_D)
    # gouden kroon met punten en mos
    head.cyl(0, -3.2, 3.6, Y(22.8), Y(24.0), GOLD, inner=1.0)
    for i in range(6):
        a = i / 6 * math.tau
        x, z = math.cos(a) * 3.0, -3.2 + math.sin(a) * 3.0
        head.box(x - 0.6, x + 0.6, Y(24.0), Y(25.4 if i % 2 else 24.9), z - 0.6, z + 0.6, GOLD if i % 2 else GOLD_D)

    # ---- armen: lang, met stenen armband en enorme beige vuisten ----
    for s, nm in ((-1, "ArmL"), (1, "ArmR")):
        a = m[nm]
        a.capsule((s * 9.5, Y(17.5), 0.5), (s * 11.2, Y(9.5), -1), 3.0, FUR, r2=2.8)
        a.cyl(s * 11.2, -1, 3.3, Y(8.2), Y(10.2), STONE)  # stenen armband
        a.cyl(s * 11.2, -1, 3.4, Y(9.4), Y(10.4), STONE_D, inner=2.6)
        def fist(nx, ny, nz):
            if nz < -0.2 and (abs(ny - 0.2) < 0.07 or abs(ny + 0.25) < 0.07):
                return SKIN_D  # knokkels
            return SKIN_L if ny > 0.4 else SKIN
        a.ellipsoid(s * 11.6, Y(5.6), -1.6, 3.8, Y(3.0), 3.8, SKIN, fn=fist)
        moss(a, {FUR, STONE}, MOSS, chance=0.45, block=4)

    # ---- benen: kort en dik, stenen enkelbanden, beige tenen ----
    for s, nm in ((-1, "LegL"), (1, "LegR")):
        g = m[nm]
        g.capsule((s * 4.2, Y(8.5), 0.5), (s * 4.6, Y(2.5), 0), 3.0, FUR, r2=2.8)
        g.cyl(s * 4.6, 0, 3.1, Y(1.6), Y(3.2), STONE)
        g.box(s * 4.6 - 3, s * 4.6 + 3, 0, Y(1.6), -4, 2.5, FUR_D)
        for t in range(3):
            x = s * 4.6 - 2.4 + t * 1.7
            g.box(x, x + 1.3, 0, Y(1.2), -4.8, -3.6, SKIN)
        moss(g, {STONE}, MOSS, chance=0.5)

    # vacht-variatie en mos op schouders/kop/rug
    for v in m.p.values():
        texture(v, FUR, [FUR_D, FUR_L], chance=0.4)
    moss(body, {FUR, FUR_D, FUR_L}, MOSS, chance=0.4, block=4)


@mon
def SwampCroc(m):
    """Moeraskrokodil: groene platen, donkere rugkam, crème buik, giftig groene ogen, slijm. Kaak, staart en 4 poten los."""
    G, G_L, G_D = "#5f8f2e", "#8fbf4a", "#47701f"
    RIDGE, BELLY, BELLY_D = "#3b4a22", "#efe0b0", "#d4c38e"
    SLIME = ["#a8e04a", "#8fd13a", "#c2ef6a"]
    EYE, TOOTH, MOUTH = "#7dff2a!", "#fff6e0", "#8a2a2a"
    body, jaw, tail = m["Body"], m["Jaw"], m["Tail"]

    def hide(nx, ny, nz):
        return BELLY if ny < -0.45 else G

    body.ellipsoid(0, Y(4.6), 0, 6, Y(3.0), 11.5, G, fn=hide)
    # kop: platte snuit naar voren
    body.box(-3.6, 3.6, Y(3.9), Y(6.4), -22, -10, G)
    body.box(-3.6, 3.6, Y(3.6), Y(3.9), -22, -10, MOUTH)
    body.box(-3.0, 3.0, Y(6.4), Y(6.9), -21, -12, G_L)
    body.box(-1.4, 1.4, Y(6.4), Y(7.0), -22, -20.5, G_D)  # neus
    for s in (-1, 1):
        body.box(s * 2.4 - 1.3, s * 2.4 + 1.3, Y(6.4), Y(8.2), -15, -12, G)  # oogbult
        body.box(s * 2.4 - 1.0, s * 2.4 + 1.0, Y(6.9), Y(7.8), -15.3, -14.6, EYE)
        body.box(s * 2.4 - 1.4, s * 2.4 + 1.4, Y(7.9), Y(8.5), -15.4, -12.5, RIDGE)  # boze wenkbrauw
        for z in range(-21, -11, 2):
            body.box(s * 3.4 - 0.4, s * 3.4 + 0.4, Y(2.9), Y(3.9), z, z + 0.8, TOOTH)
    # rugkam
    for z in range(-8, 11, 3):
        for s in (-1, 1):
            body.box(s * 2.2 - 0.9, s * 2.2 + 0.9, Y(7.0), Y(8.6 if z % 2 else 8.0), z, z + 1.8, RIDGE)
    # onderkaak
    jaw.box(-3.3, 3.3, Y(1.8), Y(3.5), -21.5, -10.5, G)
    jaw.box(-3.0, 3.0, Y(1.6), Y(2.2), -21, -11, BELLY)
    jaw.box(-2.6, 2.6, Y(3.2), Y(3.5), -20.5, -11, MOUTH)
    for s in (-1, 1):
        for z in range(-20, -11, 2):
            jaw.box(s * 3.1 - 0.4, s * 3.1 + 0.4, Y(3.5), Y(4.3), z, z + 0.8, TOOTH)
    # staart: lang en taps, met kam
    tail.capsule((0, Y(4.4), 9), (0, Y(2.6), 30), 4.3, G, r2=1.0)
    for z in range(11, 29, 3):
        tail.box(-0.7, 0.7, Y(5.6 - (z - 11) * 0.14), Y(7.2 - (z - 11) * 0.16), z, z + 1.6, RIDGE)
    # 4 korte poten met klauwen
    for nm, sx, sz in (("LegFL", -1, -6.5), ("LegFR", 1, -6.5), ("LegBL", -1, 6.5), ("LegBR", 1, 6.5)):
        g = m[nm]
        g.capsule((sx * 5.0, Y(4.0), sz), (sx * 7.0, Y(1.2), sz - 0.5), 1.9, G, r2=1.7)
        g.box(sx * 7.0 - 2.0, sx * 7.0 + 2.0, 0, Y(1.0), sz - 2.6, sz + 1.6, G_D)
        for t in range(3):
            x = sx * 7.0 - 1.7 + t * 1.3
            g.box(x, x + 0.8, 0, Y(0.8), sz - 3.4, sz - 2.6, TOOTH)
    for v in (body, tail, jaw):
        texture(v, G, [G_L, G_D], chance=0.45, block=3)
    moss(body, {G, G_L, G_D}, SLIME, chance=0.3, block=3)
    moss(tail, {G, G_L, G_D}, SLIME, chance=0.25, block=3)


@mon
def AncientGuardian(m):
    """Oude golem: grijze steenblokken, mos, donkerblauwe platen, cyaan gloeiende kern, ogen en lijnen."""
    ST, ST_D, ST_L = "#6b6e73", "#45474c", "#9a9ca0"
    MOSS = ["#6fae2e", "#8cc63f", "#4d8a22"]
    BLUE, CYAN = "#24404f", "#3ff5ff!"
    body = m["Body"]
    # heup en romp (breed bovenaan)
    body.box(-5, 5, Y(8), Y(10.6), -3.5, 3.5, ST_D)
    body.box(-6, 6, Y(10.4), Y(15), -4, 4, ST)
    body.box(-7, 7, Y(15), Y(19.4), -4.5, 4.5, ST)
    # kern in de borst
    body.box(-2.6, 2.6, Y(13.2), Y(17.6), -5.1, -4.3, BLUE)
    body.box(-1.6, 1.6, Y(14.0), Y(16.8), -5.4, -4.9, CYAN)
    body.box(-0.4, 0.4, Y(10.6), Y(13.2), -4.4, -3.9, CYAN)  # lijn naar beneden
    # schouderblokken
    for s in (-1, 1):
        body.box(s * 6.5 - (4 if s < 0 else 0), s * 6.5 + (4 if s > 0 else 0), Y(16.5), Y(21), -4, 4, ST_L)
    # hoofd: blok met blauw gezicht en cyaan ogen
    body.box(-2.8, 2.8, Y(19.4), Y(23.6), -3.6, 1.6, ST)
    body.box(-2.2, 2.2, Y(20), Y(22.8), -3.9, -3.5, BLUE)
    for s in (-1, 1):
        body.box(s * 1.1 - 0.6, s * 1.1 + 0.6, Y(21.4), Y(22.0), -4.1, -3.8, CYAN)
    body.box(-0.4, 0.4, Y(23.6), Y(25.0), -1.4, -0.6, CYAN)  # sprietje
    # armen: bovenarm + enorme blokvuist met gloeilijn
    for s, nm in ((-1, "ArmL"), (1, "ArmR")):
        a = m[nm]
        a.box(s * 7.6 - (3.4 if s < 0 else 0), s * 7.6 + (3.4 if s > 0 else 0), Y(11.5), Y(17), -3, 3, ST_D)
        x0, x1 = (s * 6.8 - 6, s * 6.8) if s < 0 else (s * 6.8, s * 6.8 + 6)
        a.box(x0, x1, Y(4.4), Y(11.8), -3.8, 3.4, ST)
        a.box(x0 + 0.5, x1 - 0.5, Y(4.0), Y(5.0), -3.4, 3.0, ST_D)
        ox = x0 - 0.3 if s < 0 else x1
        a.box(ox, ox + 0.3, Y(6), Y(10.5), -1.0, 0.0, CYAN)
        a.box(x0 + 1, x1 - 1, Y(9.6), Y(10.2), -4.1, -3.7, CYAN)
    # benen: stevige blokken met knie en brede voet
    for s, nm in ((-1, "LegL"), (1, "LegR")):
        g = m[nm]
        x0, x1 = (s * 1.4 - 4.2, s * 1.4) if s < 0 else (s * 1.4, s * 1.4 + 4.2)
        g.box(x0, x1, Y(1.6), Y(8.6), -2.8, 2.8, ST_D)
        g.box(x0 - 0.3, x1 + 0.3, Y(4.4), Y(5.8), -3.2, 3.0, ST_L)  # knie
        g.box(x0 - 0.6, x1 + 0.6, 0, Y(1.8), -4, 3, ST)
        g.box(x0 + 1.2, x1 - 1.2, Y(5.8), Y(7.6), -3.0, -2.7, CYAN)
    for v in m.p.values():
        texture(v, ST, [ST_L, ST_D], chance=0.4, block=3)
        texture(v, ST_D, [ST, "#3a3c40"], chance=0.35, block=3)
        moss(v, {ST, ST_D, ST_L, "#3a3c40"}, MOSS, chance=0.4, block=4)


# ======================================================================
def finish_parts(name, m, outdir, mode="clay"):
    os.makedirs(outdir, exist_ok=True)
    for o in list(bpy.data.objects):
        if o.name == name or o.name.startswith(name + "_"):
            bpy.data.objects.remove(o, do_unlink=True)
    base = m.bounds()
    lows = []
    for pn, v in m.p.items():
        if not v.c:
            continue
        nm = name + "_" + pn
        if mode == "clay":
            low = build_low(nm + "_clay", v)
            center_base([low], v, base)
            lows.append(low)
            continue
        tex = 1024 if pn == "Body" else 512
        low, tris, nb = make_asset(nm, v, outdir, tex=tex, seed=3, base=base)
        print(nm, "tris", tris, "bricks", nb)
        lows.append(low)
    if mode == "clay":
        print(name, "clay parts", [o.name for o in lows])
        return lows
    path = os.path.join(outdir, name + ".glb")
    bpy.ops.object.select_all(action="DESELECT")
    for o in lows:
        o.hide_set(False)
        o.select_set(True)
    bpy.context.view_layer.objects.active = lows[0]
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format="GLB")
    print(name, "final parts", len(lows), "->", path)
    return lows


def portrait(name, path, size=512):
    sc = bpy.context.scene
    highs = [o for o in bpy.data.objects if o.name.startswith(name + "_") and (o.name.endswith("_high") or o.name.endswith("_studs"))]
    for o in bpy.data.objects:
        o.hide_render = o not in highs
    for o in highs:
        o.hide_set(False)
    pts = [o.matrix_world @ Vector(c) for o in highs for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    ctr = (lo + hi) / 2
    ext = max(hi.x - lo.x, hi.z - lo.z, hi.y - lo.y)
    cam_d = bpy.data.cameras.new("PortraitCam")
    cam_d.type = "ORTHO"
    cam_d.ortho_scale = ext * 1.12
    cam = bpy.data.objects.new("PortraitCam", cam_d)
    sc.collection.objects.link(cam)
    d = Vector((-0.55, -1.0, 0.32)).normalized()
    cam.location = ctr + d * ext * 3
    cam.rotation_euler = (ctr - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.camera = cam
    for nm, en, rot in (("Key", 2.4, (math.radians(50), 0, math.radians(-35))), ("Fill", 0.7, (math.radians(65), 0, math.radians(140)))):
        ld = bpy.data.lights.new(nm, "SUN")
        ld.energy = en
        lo_ = bpy.data.objects.new(nm, ld)
        lo_.rotation_euler = rot
        sc.collection.objects.link(lo_)
    w = sc.world or bpy.data.worlds.new("W")
    sc.world = w
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.9, 0.88, 1.0, 1)
    bg.inputs["Strength"].default_value = 0.45
    for eng in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
        try:
            sc.render.engine = eng
            break
        except TypeError:
            pass
    sc.render.film_transparent = True
    sc.render.resolution_x = sc.render.resolution_y = size
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_mode = "RGBA"
    try:
        sc.view_settings.view_transform = "Standard"
    except TypeError:
        pass
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    print("portrait ->", path)


m = Parts()
BUILD[MON](m)
finish_parts(MON, m, OUT, MODE)
if MODE == "final":
    os.makedirs(PORTRAITS, exist_ok=True)
    portrait(MON, os.path.join(PORTRAITS, MON + ".png"))
