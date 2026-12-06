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


@mon
def Slimey(m):
    """Kleine paarse slijmbol (Common): blokjesslijm, gloeiende witte ogen, klein kroontje, zwevende kubusjes."""
    PU, PU_L, PU_D, PU_DD = "#8a3cf0", "#a866ff", "#6a22c8", "#4e1496"
    MAG, GOLD = "#e040c8", "#ffc21a"
    b = m["Body"]

    def slime(nx, ny, nz):
        if ny > 0.55 and nx < 0:
            return PU_L
        if ny < -0.6:
            return PU_D
        return PU

    b.ellipsoid(0, Y(4.6), 0, 6.5, Y(4.6), 6, PU, fn=slime)
    b.cyl(0, 0, 7.6, 0, Y(0.8), PU_DD)  # plasje
    # gloeiende ogen (boos-schattig, schuine bovenkant)
    for s in (-1, 1):
        b.box(s * 2.4 - 1.2, s * 2.4 + 1.2, Y(4.6), Y(6.4), -6.6, -5.6, "#f6e8ff!")
        b.box(s * 2.4 - 1.2 if s < 0 else s * 2.4, s * 2.4 if s < 0 else s * 2.4 + 1.2, Y(6.0), Y(6.4), -6.7, -5.5, PU)
    # klein gouden kroontje met paarse steen
    b.cyl(0, 0, 2.4, Y(9.0), Y(9.8), GOLD, inner=1.2)
    for i in range(5):
        a = i / 5 * math.tau
        b.box(math.cos(a) * 2 - 0.4, math.cos(a) * 2 + 0.4, Y(9.8), Y(10.6), math.sin(a) * 2 - 0.4, math.sin(a) * 2 + 0.4, GOLD)
    b.box(-0.5, 0.5, Y(9.2), Y(9.9), -2.6, -2.2, MAG)
    texture(b, PU, [PU_L, PU_D], chance=0.35, block=3)


@mon
def PumpkinKing(m):
    """Pompoen-vogelverschrikkerkoning (Mythic), naar de Scarecrow King-sheet: gloeiend pompoenhoofd, heksenhoed,
    stro-kraag, gelapte groene tuniek, houten armen en benen, zeis, kraai op de schouder."""
    WOOD, WOOD_D, WOOD_L = "#7a4a26", "#5a3418", "#94603a"
    CL, CL_D, CL_L = "#5f7a34", "#465c24", "#7a9a48"
    BR, BR_D = "#7a4a2a", "#5a3420"
    STRAW, STRAW_D = "#f2c23a", "#d89a1c"
    OR, OR_D = "#f07a1c", "#c85a10"
    GLOW = "#ffd23a!"
    HAT, HAT_D = "#5a3a2a", "#422818"
    METAL, RUST = "#8a8d94", "#d0702a"
    body = m["Body"]
    # tuniek: smal boven, breder en rafelig onderaan, met lapjes en touw
    for yp in range(Y(8), Y(17.5)):
        c = yp / P
        r = 3.2 + (17.5 - c) * 0.22
        for x in range(-int(r) - 1, int(r) + 1):
            for z in range(-3, 3):
                if abs(x + 0.5) <= r:
                    if c < 9.5 and _h(x, 0, z, 9) < (9.5 - c) / 1.5:
                        continue  # rafelige zoom
                    body.put(x, yp, z, CL_L if c > 16 else CL)
    body.box(-2.5, -0.5, Y(12.5), Y(14.5), -3.3, -2.9, BR)  # lapje
    body.box(1.5, 3.2, Y(9.6), Y(11.2), -3.3, -2.9, BR_D)
    body.box(-4, 4, Y(11.6), Y(12.2), -3.2, 3.2, STRAW_D)  # touw
    # stro-kraag
    for i in range(14):
        a = i / 14 * math.tau
        x, z = math.cos(a) * 3.8, math.sin(a) * 3.2
        body.capsule((x * 0.6, Y(17.6), z * 0.6), (x * 1.5, Y(16.6), z * 1.5), 0.6, STRAW if i % 2 else STRAW_D)
    # pompoenhoofd met gloeiend gezicht
    def pumpkin(nx, ny, nz):
        return OR_D if math.cos(math.atan2(nz, nx) * 8) > 0.7 else OR

    body.ellipsoid(0, Y(20.8), 0, 4.4, Y(3.4), 4.2, OR, fn=pumpkin)
    for s in (-1, 1):
        body.tri((s * 1.0, Y(21.6), -4.4), (s * 2.8, Y(21.6), -4.4), (s * 2.6, Y(23.0), -4.4), GLOW)
    for i in range(6):
        x = -2.6 + i
        body.box(x, x + 0.9, Y(18.6 if i % 2 else 19.0), Y(19.8), -4.6, -3.6, GLOW)  # zigzagmond
    # heksenhoed met geknikte punt en gouden gesp
    body.cyl(0, 0, 6.4, Y(23.4), Y(24.0), HAT_D)
    for yp in range(Y(24.0), Y(31)):
        c = yp / P
        t = (c - 24) / 7
        r = 3.4 * (1 - t) + 0.5
        bend = 2.6 * t * t
        R = int(r) + 2
        for x in range(-R, R + 1):
            for z in range(-R, R + 1):
                if math.hypot(x + 0.5 - bend, z + 0.5) <= r:
                    body.put(x, yp, z, HAT if t < 0.85 else HAT_D)
    body.cyl(0, 0, 3.6, Y(24.0), Y(24.8), BR_D, inner=2.6)
    body.box(-0.8, 0.8, Y(24.0), Y(25.0), -3.9, -3.4, "#ffc21a")
    # kraai op de linkerschouder
    body.ellipsoid(-4.4, Y(18.6), 0.5, 1.4, Y(1.1), 1.8, "#1c1a22")
    body.ellipsoid(-4.4, Y(19.8), -0.8, 1.0, Y(0.8), 1.0, "#1c1a22")
    body.box(-4.7, -4.1, Y(19.6), Y(19.9), -2.3, -1.6, "#ffb01a")  # snavel
    body.box(-5.2, -4.9, Y(20.0), Y(20.3), -1.6, -1.3, "#ffd23a!")  # oogje
    # armen: dunne houten stokken met stro bij de pols en klauwhandjes; rechts de zeis
    for s, nm in ((-1, "ArmL"), (1, "ArmR")):
        a = m[nm]
        a.capsule((s * 4.0, Y(16.4), 0), (s * 7.6, Y(10.6), -1), 0.95, WOOD)
        for k in range(5):
            a.capsule((s * 7.6, Y(11.0), -1), (s * (7.6 + (k - 2) * 0.6), Y(9.4), -1 + (k % 2) * 0.6), 0.45, STRAW if k % 2 else STRAW_D)
        for k in range(3):
            a.capsule((s * 7.8, Y(10.4), -1), (s * (8.4 + k * 0.3), Y(8.6), -1.8 + k * 0.6), 0.4, WOOD_D)
    arm = m["ArmR"]
    arm.capsule((8.2, Y(4.0), -1.5), (8.2, Y(23.5), -1.5), 0.55, WOOD_L)
    for yy in (8, 15, 21):
        arm.cyl(8.2, -1.5, 0.9, Y(yy), Y(yy + 0.6), "#ffc21a")
    arm.tri((8.2, Y(23.4), -1.5), (14.5, Y(21.2), -1.5), (8.2, Y(22.0), -1.5), METAL, fn=lambda u, w: RUST if u > 0.7 else METAL, thick=2)
    # benen: houten palen met stro en voetjes
    for s, nm in ((-1, "LegL"), (1, "LegR")):
        g = m[nm]
        g.capsule((s * 2.0, Y(9.0), 0), (s * 2.4, Y(1.4), 0), 1.05, WOOD)
        for k in range(4):
            g.capsule((s * 2.4, Y(2.6), 0), (s * (2.4 + (k - 1.5) * 0.7), Y(1.4), -0.6 + (k % 2)), 0.45, STRAW_D)
        g.box(s * 2.4 - 1.4, s * 2.4 + 1.4, 0, Y(1.2), -2.4, 1.2, WOOD_D)
    for v in m.p.values():
        texture(v, WOOD, [WOOD_D, WOOD_L], chance=0.35, block=2)
        texture(v, CL, [CL_D, CL_L], chance=0.4, block=3)


@mon
def VenomWidow(m):
    """Spin-baas: zwart en diep paars pantser, gifgroene zandloper en ogen, stekelpoten met violette gewrichten."""
    BL, BL_L = "#1c1724", "#2c2338"
    PU, PU_D, VIO = "#4a2470", "#33184f", "#a040ff"
    TOX = "#9cff1a!"
    FANG = "#8d8a96"
    b = m["Body"]
    b.ellipsoid(0, Y(7.2), -3, 4.2, Y(2.8), 4.4, BL, fn=lambda nx, ny, nz: PU_D if ny > 0.5 else BL)
    b.ellipsoid(0, Y(7.0), -7, 3.2, Y(2.4), 2.6, BL)

    def abdomen(nx, ny, nz):
        if ny > 0.35 and abs(nx) < 0.12 + 0.5 * abs(nz):
            return TOX
        return PU if ny > 0.6 else (BL_L if ny > 0 else BL)

    b.ellipsoid(0, Y(10.5), 6.5, 7.2, Y(6.2), 7.8, BL, fn=abdomen)
    for s in (-1, 1):  # grote ogen + kleine ogen
        b.box(s * 1.3 - 0.7, s * 1.3 + 0.7, Y(7.6), Y(8.5), -9.7, -9.2, TOX)
        b.box(s * 2.4 - 0.4, s * 2.4 + 0.4, Y(8.4), Y(8.9), -9.2, -8.7, TOX)
        b.box(s * 0.6 - 0.3, s * 0.6 + 0.3, Y(8.8), Y(9.2), -9.4, -8.9, TOX)
        b.capsule((s * 1.2, Y(6.0), -9.0), (s * 1.0, Y(3.6), -10.2), 0.6, FANG, r2=0.3)  # hoektanden
        b.box(s * 1.0 - 0.25, s * 1.0 + 0.25, Y(2.6), Y(3.6), -10.5, -10.0, TOX)  # druppel
    for i, z in enumerate((-5.0, -2.5, 0.5, 3.0)):
        fb = "F" if i < 2 else "B"
        for s, sd in ((-1, "L"), (1, "R")):
            g = m["Leg" + fb + sd + str(i % 2 + 1)]
            hip = (s * 3.6, Y(7.0), z)
            knee = (s * 9.5, Y(12.5), z * 1.35)
            foot = (s * 13.5, Y(0.4), z * 1.7)
            g.capsule(hip, knee, 1.0, BL, r2=0.9)
            g.capsule(knee, foot, 0.9, BL, r2=0.5)
            g.ellipsoid(knee[0], knee[1], knee[2], 1.3, Y(1.2), 1.3, VIO)
            g.capsule(((hip[0] + knee[0]) / 2, (hip[1] + knee[1]) / 2 + 2, (hip[2] + knee[2]) / 2),
                      ((hip[0] + knee[0]) / 2, (hip[1] + knee[1]) / 2 + 6, (hip[2] + knee[2]) / 2), 0.35, PU)  # stekel
            g.capsule((foot[0], Y(1.6), foot[2]), (foot[0] + s * 0.4, 0, foot[2]), 0.45, FANG)
    texture(b, BL, [BL_L, PU_D], chance=0.3, block=3)


@mon
def KingSlime(m):
    """Koninklijke slijm-baas: grote paarse blokjesbol, gloeiende ogen, grote gouden kroon met paarse edelsteen, zwevende kubussen."""
    PU, PU_L, PU_D, PU_DD = "#8a3cf0", "#b070ff", "#6a22c8", "#4e1496"
    GOLD, GOLD_D, GEM = "#ffc21a", "#d8961a", "#b048ff!"
    b = m["Body"]

    def slime(nx, ny, nz):
        if ny > 0.5 and nx < 0:
            return PU_L
        return PU_D if ny < -0.55 else PU

    b.ellipsoid(0, Y(8), 0, 11, Y(8), 10, PU, fn=slime)
    b.cyl(0, 0, 13, 0, Y(0.8), PU_DD)
    for a in range(8):
        ang = a / 8 * math.tau
        b.ellipsoid(math.cos(ang) * 12, Y(1.2), math.sin(ang) * 11, 1.8, 3, 1.8, PU_DD)
    for s in (-1, 1):  # boze gloeiende ogen (schuine bovenkant)
        b.box(s * 4 - 2, s * 4 + 2, Y(7.6), Y(10.6), -10.6, -9.4, "#fbe8ff!")
        b.tri((s * 2, Y(10.6), -10.7), (s * 6, Y(10.6), -10.7), (s * 6 if s < 0 else s * 2, Y(9.4), -10.7), PU, thick=2)
    # grote kroon
    b.cyl(0, 0, 6.5, Y(15.2), Y(17.0), GOLD, inner=5.2)
    for i in range(8):
        a = i / 8 * math.tau
        x, z = math.cos(a) * 5.8, math.sin(a) * 5.8
        b.box(x - 0.9, x + 0.9, Y(17.0), Y(19.2 if i % 2 == 0 else 18.2), z - 0.9, z + 0.9, GOLD if i % 2 == 0 else GOLD_D)
    b.box(-1.4, 1.4, Y(15.6), Y(18.0), -6.9, -6.2, GEM)
    # zwevende kubussen rond de baas
    for i in range(10):
        a = i / 10 * math.tau + 0.4
        x, z, yy = math.cos(a) * 15, math.sin(a) * 13, 5 + (i % 4) * 3.5
        c = GOLD if i % 3 == 0 else PU_L
        b.box(x - 1, x + 1, Y(yy), Y(yy + 2), z - 1, z + 1, c)
    texture(b, PU, [PU_L, PU_D], chance=0.4, block=4)


@mon
def TyrantRex(m):
    """Gepantserde T-rex: rood met zwarte strepen, beige buik, hoorns en rugpunten, gele gloeiende ogen."""
    R, R_L, R_D = "#c41e24", "#e0383a", "#951418"
    BLK, BEIGE, BEIGE_D = "#241a1c", "#efe0c0", "#d4c09a"
    EYE, MOUTH = "#ffd21a!", "#7a1a1e"
    body, jaw, tail = m["Body"], m["Jaw"], m["Tail"]

    def hide(nx, ny, nz):
        if ny < -0.35 and nz < 0.4:
            return BEIGE
        if ny > -0.2 and math.sin(nz * 11) > 0.72:
            return BLK
        return R

    body.ellipsoid(0, Y(13), 1, 5.8, Y(5.2), 8.5, R, fn=hide)
    body.capsule((0, Y(15), -5), (0, Y(17.6), -10), 3.6, R)
    body.ellipsoid(0, Y(18.6), -12, 4.4, Y(3.0), 4.6, R)
    body.box(-3.6, 3.6, Y(16.6), Y(19.4), -19.5, -11, R)  # bovenkaak/snuit
    body.box(-3.0, 3.0, Y(16.4), Y(16.8), -19, -11, MOUTH)
    for s in (-1, 1):
        for z in range(-19, -11, 2):
            body.box(s * 3.3 - 0.35, s * 3.3 + 0.35, Y(15.6), Y(16.6), z, z + 0.7, BEIGE)
        body.box(s * 3.7 - 0.5, s * 3.7 + 0.5, Y(19.0), Y(19.8), -15, -13.6, EYE)
        body.box(s * 3.4 - 0.9, s * 3.4 + 0.9, Y(19.8), Y(20.5), -15.5, -13, BLK)  # boze wenkbrauw
        body.capsule((s * 2.6, Y(20.6), -10.5), (s * 3.8, Y(23.6), -8.4), 0.9, BEIGE, r2=0.4)  # hoorns
    for z in range(-8, 12, 3):  # rugpunten
        body.box(-0.8, 0.8, Y(17.4 - max(0, z) * 0.12), Y(19.4 - max(0, z) * 0.14), z, z + 1.6, BEIGE)
    # onderkaak
    jaw.box(-3.2, 3.2, Y(14.2), Y(16.2), -18.8, -10.5, R)
    jaw.box(-2.6, 2.6, Y(15.9), Y(16.3), -18, -11, MOUTH)
    jaw.box(-2.8, 2.8, Y(14.0), Y(14.6), -18, -11, BEIGE)
    for s in (-1, 1):
        for z in range(-18, -11, 2):
            jaw.box(s * 2.9 - 0.35, s * 2.9 + 0.35, Y(16.2), Y(17.0), z, z + 0.7, BEIGE)
    # staart
    tail.capsule((0, Y(13), 8), (0, Y(8.6), 32), 4.6, R, r2=0.8,
                 fn=lambda t, nx, ny, nz: BLK if ny > -0.3 and int(t * 16) % 3 == 0 else (BEIGE if ny < -0.6 else R))
    for z in range(10, 30, 3):
        tail.box(-0.6, 0.6, Y(16.8 - (z - 8) * 0.24), Y(18.0 - (z - 8) * 0.26), z, z + 1.4, BEIGE)
    # dikke poten
    for s, nm in ((-1, "LegL"), (1, "LegR")):
        g = m[nm]
        g.ellipsoid(s * 5.2, Y(10.2), 2, 3.2, Y(4.0), 4.2, R, fn=lambda nx, ny, nz: BLK if math.sin(ny * 9) > 0.8 else R)
        g.capsule((s * 5.6, Y(8), 3), (s * 5.6, Y(1.6), 1), 2.0, R_D)
        g.box(s * 5.6 - 2.4, s * 5.6 + 2.4, 0, Y(1.4), -3.6, 2.6, R_D)
        for t in range(3):
            x = s * 5.6 - 1.9 + t * 1.6
            g.box(x, x + 0.9, 0, Y(1.0), -4.6, -3.4, BEIGE)
    # kleine armpjes
    for s, nm in ((-1, "ArmL"), (1, "ArmR")):
        a = m[nm]
        a.capsule((s * 4.2, Y(13.2), -6), (s * 5.0, Y(10.6), -9), 0.95, R)
        a.capsule((s * 5.0, Y(10.6), -9), (s * 5.2, Y(9.8), -10), 0.4, BEIGE)
    for v in (body, tail):
        texture(v, R, [R_L, R_D], chance=0.35, block=3)


def _quad_legs(m, xs, zf, zb, top, col, claw, r=1.6, paw=None):
    """Vier poten: voor (zf) en achter (zb), met klauwen."""
    for fb, z in (("F", zf), ("B", zb)):
        for s, sd in ((-1, "L"), (1, "R")):
            g = m["Leg" + fb + sd]
            g.capsule((s * xs, Y(top), z), (s * (xs + 0.4), Y(1.2), z - 0.5), r, col, r2=r * 0.85)
            g.box(s * (xs + 0.4) - r, s * (xs + 0.4) + r, 0, Y(1.2), z - r - 1.2, z + r * 0.8, paw or col)
            for t in range(3):
                x = s * (xs + 0.4) - r * 0.8 + t * r * 0.7
                g.box(x, x + 0.5, 0, Y(0.8), z - r - 1.8, z - r - 1.1, claw)


@mon
def StormGriffin(m):
    """Storm-griffioen: witte adelaarskop, grijze vleugels met blauwe bliksem, gouden leeuwenlijf, staart met bliksempluim."""
    WH, WH_D, GR, GR_D, GR_L = "#f2f2f4", "#c8cad2", "#7c7f8a", "#55575f", "#a2a5ae"
    GOLD, GOLD_D, GOLD_L = "#e8b23a", "#c08a1c", "#f6cc5a"
    BOLT, BEAK, CLAW = "#4ad8ff!", "#f2b81a", "#26252b"
    b = m["Body"]
    b.ellipsoid(0, Y(9), 2.5, 4.6, Y(3.6), 7.2, GOLD, fn=lambda nx, ny, nz: GOLD_L if ny > 0.5 else GOLD)
    b.ellipsoid(0, Y(11.5), -3.8, 4.6, Y(4.2), 3.6, WH, fn=lambda nx, ny, nz: WH_D if (ny * 5) % 1 < 0.25 else WH)
    b.ellipsoid(0, Y(15.6), -6, 3.4, Y(3.0), 3.4, WH, fn=lambda nx, ny, nz: GR_L if ny > 0.6 else WH)
    b.box(-1.2, 1.2, Y(14.0), Y(15.8), -10.4, -8.6, BEAK)
    b.box(-0.8, 0.8, Y(13.4), Y(14.2), -10.6, -9.6, "#c08a0c")
    for s in (-1, 1):
        b.box(s * 1.9 - 0.6, s * 1.9 + 0.6, Y(16.0), Y(16.8), -9.4, -8.9, BOLT)
        b.box(s * 1.9 - 0.9, s * 1.9 + 0.9, Y(16.8), Y(17.3), -9.5, -8.6, GR_D)  # wenkbrauw
    for s, nm in ((-1, "WingL"), (1, "WingR")):
        w = m[nm]

        def wing(u, v):
            if abs((u * 5) % 1 - 0.5) < 0.07 and v < 0.45:
                return BOLT
            return GR_L if v > 0.55 else (GR if (u * 9) % 1 > 0.2 else GR_D)

        w.tri((s * 3.6, Y(13), -2), (s * 18, Y(25), 3), (s * 15, Y(7), 5), GR, fn=wing, thick=2)
        w.tri((s * 3.6, Y(13), -2), (s * 15, Y(7), 5), (s * 4, Y(8), 2), GR, fn=wing, thick=2)
        w.capsule((s * 3.6, Y(13), -2), (s * 18, Y(25), 3), 0.9, WH)
    _quad_legs(m, 2.8, -3.5, 7.0, 8, GOLD, CLAW, r=1.4)
    for s in (-1, 1):  # voorpoten met donkere klauwen (adelaar)
        m["LegF" + ("L" if s < 0 else "R")].box(s * 3.2 - 1.4, s * 3.2 + 1.4, 0, Y(1.4), -6, -3, CLAW)
    t = m["Tail"]
    t.capsule((0, Y(10), 9.5), (0, Y(6.5), 18), 0.8, GOLD_D)
    t.ellipsoid(0, Y(6.5), 19, 2.4, Y(2.4), 2.4, GR, fn=lambda nx, ny, nz: BOLT if abs(nx) < 0.15 else GR_L)
    texture(b, GOLD, [GOLD_D, GOLD_L], chance=0.3, block=2)


@mon
def FrostMammoth(m):
    """IJsmammoet: bruine vacht, ijsblauwe platen en cyaan kristallen op de rug, ivoren slagtanden met ijspunt, gloeiende ogen."""
    F, F_D, F_L = "#6a4430", "#4e2f20", "#8a5a40"
    ICE, ICE_L, CRY = "#a8c8f0", "#d4e6ff", "#5ce8ff"
    TUSK, GLOW = "#efe3c8", "#5cf4ff!"
    b = m["Body"]

    def fur(nx, ny, nz):
        if ny > 0.45:
            return ICE_L if ny > 0.8 else ICE
        return F

    b.ellipsoid(0, Y(13), 2, 8.2, Y(7), 11, F, fn=fur)
    b.ellipsoid(0, Y(15), -9.5, 5.6, Y(5.0), 4.6, F, fn=lambda nx, ny, nz: ICE if ny > 0.55 else F)
    for s in (-1, 1):
        b.box(s * 2.4 - 0.8, s * 2.4 + 0.8, Y(15.6), Y(16.5), -14.2, -13.6, GLOW)
        b.box(s * 2.6 - 1.3, s * 2.6 + 1.3, Y(16.5), Y(17.2), -14.0, -12.8, F_D)
        b.capsule((s * 3.0, Y(11.5), -12.5), (s * 5.2, Y(7.2), -17.5), 1.1, TUSK, r2=0.9)
        b.capsule((s * 5.2, Y(7.2), -17.5), (s * 4.0, Y(9.8), -21), 0.9, CRY, r2=0.4)
    for i, z in enumerate(range(-6, 12, 3)):  # kristallen op de rug
        h = 3.5 if i % 2 else 2.5
        b.capsule((0, Y(19.5), z), (0.6 * (i % 3 - 1), Y(19.5 + h), z + 0.5), 1.0, CRY, r2=0.3)
    trunk = m["Tail2"]
    trunk.capsule((0, Y(12.5), -13.6), (0, Y(5), -17), 1.9, F, r2=1.3,
                  fn=lambda t, nx, ny, nz: F_D if int(t * 10) % 2 else F)
    trunk.capsule((0, Y(5), -17), (0, Y(2.8), -15.3), 1.2, F_D)
    _quad_legs(m, 5.0, -5.5, 8.5, 9, F, TUSK, r=2.6, paw=F_D)
    m["Tail"].capsule((0, Y(13), 12.5), (0, Y(8), 15), 0.8, F_D)
    for v in m.p.values():
        texture(v, F, [F_D, F_L], chance=0.45, block=2)


@mon
def CursedKitsune(m):
    """Vervloekte kitsune: donkerpaarse vos, wit masker met rode tekens, rode sjaal met gouden belletjes,
    zeven staarten met rode puntjes. Spannend, niet eng."""
    PU, PU_D, PU_L = "#4a2470", "#2e1648", "#6a3a98"
    RED, RED_D, GOLD = "#e0203a", "#a0142a", "#ffc21a"
    MASK, GLOW = "#f2eef4", "#ff3a5a!"
    b = m["Body"]
    b.ellipsoid(0, Y(9), 1, 4.0, Y(3.4), 7.2, PU)
    b.capsule((0, Y(10.5), -3.5), (0, Y(13), -5.5), 2.6, PU)
    b.ellipsoid(0, Y(14), -6.5, 3.4, Y(3.0), 3.6, PU, fn=lambda nx, ny, nz: MASK if nz < -0.25 else PU)
    b.box(-1.6, 1.6, Y(12.6), Y(14.4), -12, -8.8, MASK)  # snuit
    b.box(-0.6, 0.6, Y(13.6), Y(14.4), -12.2, -11.6, "#2a2030")
    for s in (-1, 1):
        b.box(s * 1.7 - 0.8, s * 1.7 + 0.8, Y(14.4), Y(15.2), -10.0, -9.5, GLOW)
        b.box(s * 1.7 - 0.2, s * 1.7 + 0.2, Y(15.2), Y(16.6), -10.1, -9.6, RED)  # tekentje
        b.tri((s * 1.2, Y(16), -6), (s * 3.6, Y(16), -6), (s * 2.8, Y(21.5), -5.5), PU_D, thick=2)
        b.tri((s * 1.8, Y(16.4), -6.4), (s * 3.0, Y(16.4), -6.4), (s * 2.7, Y(20), -6.2), RED)
    b.box(-0.8, 0.8, Y(15.6), Y(16.2), -10.2, -9.7, RED)
    b.cyl(0, -4.6, 3.4, Y(11.2), Y(12.8), RED, inner=1.8)  # sjaal
    for x in (-1.8, 0, 1.8):
        b.box(x - 0.55, x + 0.55, Y(10.0), Y(11.2), -8.3, -7.4, GOLD)  # belletjes
    _quad_legs(m, 2.6, -4.2, 6.5, 7, PU_D, RED, r=1.15, paw=RED_D)
    for s in (-1, 1):
        for fb in ("F", "B"):
            g = m["Leg" + fb + ("L" if s < 0 else "R")]
            g.cyl(s * 2.9, -4.2 if fb == "F" else 6.5, 1.5, Y(2.2), Y(2.8), GOLD)
    for i in range(7):
        a = math.radians(-66 + i * 22)
        t = m["Tail" + str(i + 1)]
        end = (math.sin(a) * 13, Y(11 + math.cos(a) * 11), 15)
        t.capsule((0, Y(10.5), 7.5), end, 1.6, PU, r2=2.6,
                  fn=lambda tt, nx, ny, nz: (RED if tt < 0.9 else GLOW) if tt > 0.72 else (PU_L if ny > 0.3 else PU))
    texture(b, PU, [PU_D, PU_L], chance=0.35, block=2)


@mon
def EmberDragon(m):
    """Gloeiende draak: houtskoolzwart pantser met lavascheuren, rode vleugels, bruine hoorns, oranje buik en ogen."""
    CH, CH_D, ST = "#2a2628", "#1c1a1c", "#4a4648"
    LAVA, BELLY, WING, WING_D = "#ff7a1a!", "#ffb020", "#c0261a", "#8a1810"
    HORN, TOOTH = "#7a5a44", "#efe0c8"

    def armor(nx, ny, nz):
        if ny < -0.4 and nz < 0.5:
            return BELLY
        if abs(math.sin(nx * 9 + nz * 7 + ny * 4)) < 0.13:
            return LAVA
        return CH

    b = m["Body"]
    b.ellipsoid(0, Y(11), 2, 6.2, Y(5), 10, CH, fn=armor)
    b.capsule((0, Y(13), -7), (0, Y(17), -12), 3.2, CH, fn=lambda t, nx, ny, nz: BELLY if ny < -0.5 else CH)
    b.ellipsoid(0, Y(18), -14.5, 3.8, Y(2.8), 4.4, CH)
    b.box(-2.6, 2.6, Y(16.2), Y(18.6), -20.5, -15, CH)
    b.box(-2.2, 2.2, Y(15.6), Y(16.4), -20, -15.5, "#ff9a2a!")  # gloeiende bek
    for s in (-1, 1):
        b.box(s * 2.4 - 0.6, s * 2.4 + 0.6, Y(18.6), Y(19.3), -17.4, -16.6, LAVA)
        b.capsule((s * 2.4, Y(20), -13), (s * 4.6, Y(23.5), -8.5), 1.1, HORN, r2=0.5)
        for z in range(-20, -15, 2):
            b.box(s * 2.4 - 0.3, s * 2.4 + 0.3, Y(15.2), Y(16.2), z, z + 0.6, TOOTH)
    for z in range(-10, 12, 3):
        b.box(-0.7, 0.7, Y(16.4 - max(0, z) * 0.1), Y(18.2 - max(0, z) * 0.12), z, z + 1.6, ST)
    for s, nm in ((-1, "WingL"), (1, "WingR")):
        w = m[nm]
        fn = lambda u, v: CH if (u * 5) % 1 < 0.13 else (WING_D if v > 0.6 else WING)
        w.tri((s * 4.2, Y(16), -2), (s * 22, Y(27), 4), (s * 20, Y(8), 9), WING, fn=fn, thick=2)
        w.tri((s * 4.2, Y(16), -2), (s * 20, Y(8), 9), (s * 5, Y(10), 7), WING, fn=fn, thick=2)
        w.capsule((s * 4.2, Y(16), -2), (s * 22, Y(27), 4), 1.0, CH)
    t = m["Tail"]
    t.capsule((0, Y(11), 11), (0, Y(6), 32), 4.0, CH, r2=0.8,
              fn=lambda tt, nx, ny, nz: LAVA if int(tt * 18) % 4 == 0 and ny > -0.2 else CH)
    t.tri((-2.6, Y(6.4), 32), (2.6, Y(6.4), 32), (0, Y(6.4), 37), ST, thick=2)
    _quad_legs(m, 5.0, -4.5, 8.0, 9, CH, TOOTH, r=2.2, paw=CH_D)
    texture(b, CH, [CH_D, ST], chance=0.25, block=3)


@mon
def BoneHydra(m):
    """Botten-hydra: donkerpaars lijf, botwitte platen en schedels, drie nekken, gifgroene gloed in de ribbenkast."""
    PU, PU_D, BLACK = "#4a2a5a", "#331c40", "#24182c"
    BONE, BONE_D, BONE_B = "#efe6d0", "#cfc4a8", "#a8987a"
    TOX = "#8cff2a!"
    b = m["Body"]
    b.ellipsoid(0, Y(10), 2, 7, Y(5.5), 9, PU,
                fn=lambda nx, ny, nz: TOX if abs(math.sin(nx * 8 + nz * 6)) < 0.08 and ny > -0.3 else (PU_D if ny < -0.4 else PU))
    b.ellipsoid(0, Y(10.5), -5.5, 3.2, Y(3.0), 2.4, TOX)  # kern
    for i in range(4):  # ribben
        yy = 8.2 + i * 1.6
        for s in (-1, 1):
            b.capsule((s * 0.4, Y(yy), -8.2), (s * 4.6, Y(yy - 0.6), -6.2), 0.55, BONE)
    b.box(-0.6, 0.6, Y(7.6), Y(14.8), -8.6, -7.6, BONE_D)  # borstbeen
    for z in range(-2, 12, 3):
        b.box(-0.8, 0.8, Y(15.2 - max(0, z) * 0.15), Y(17.2 - max(0, z) * 0.18), z, z + 1.6, BONE)
    for i, x in enumerate((-5.5, 0, 5.5)):
        n = m["Tail" + str(i + 1)]
        top = 24 if x == 0 else 21
        n.capsule((x * 0.5, Y(13), -4), (x, Y(top), -9), 2.0, PU,
                  fn=lambda t, nx, ny, nz: BONE if ny > 0.2 and int(t * 9) % 2 == 0 else PU)
        n.box(x - 2.3, x + 2.3, Y(top - 1.2), Y(top + 2.2), -13.5, -8, BONE)
        n.box(x - 2.0, x + 2.0, Y(top - 2.2), Y(top - 1.2), -13.2, -8.5, BONE_D)  # kaak
        for s in (-1, 1):
            n.box(x + s * 1.2 - 0.5, x + s * 1.2 + 0.5, Y(top + 0.4), Y(top + 1.2), -13.8, -13.3, TOX)
            n.capsule((x + s * 1.6, Y(top + 2.0), -9.5), (x + s * 2.6, Y(top + 3.8), -7.5), 0.5, BONE_B)
        for k in range(4):
            xx = x - 1.8 + k * 1.1
            n.box(xx, xx + 0.5, Y(top - 1.6), Y(top - 0.9), -13.8, -13.3, BONE)
    t = m["Tail4"]
    t.capsule((0, Y(10), 10), (0, Y(5), 28), 3.4, PU, r2=0.6)
    for z in range(12, 27, 3):
        t.box(-0.5, 0.5, Y(12.6 - (z - 10) * 0.28), Y(14.2 - (z - 10) * 0.3), z, z + 1.2, BONE)
    _quad_legs(m, 5.4, -4.0, 8.0, 9, PU_D, BONE, r=2.3, paw=BLACK)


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


# ---------- bestaande Pumpkin Town-ontwerpen (monsters.py) opknippen in losse delen ----------
def _side(x, base):
    return base + ("L" if x < 0 else "R")


SPLITS = {
    "PumpkinPal": lambda x, y, z: (_side(x, "Leg") if y < 1.8 and 1.5 < abs(x) < 6.6 else
                                   _side(x, "Arm") if abs(x) > 8.8 and 2.5 < y < 7.5 else None),
    "MiniMummy": lambda x, y, z: (_side(x, "Leg") if y < 2.7 else
                                  _side(x, "Arm") if abs(x) > 4.6 and z < -1.5 and 5.4 < y < 8.8 else None),
    "Ghosty": lambda x, y, z: _side(x, "Arm") if abs(x) > 9.0 and 5.5 < y < 10.5 else None,
    "Bony": lambda x, y, z: (_side(x, "Leg") if y < 3.5 else
                             _side(x, "Arm") if abs(x) > 4.1 and 3.5 < y < 8.3 else None),
    "BattyVamp": lambda x, y, z: (_side(x, "Leg") if y < 4.3 and z < 1.8 else
                                  _side(x, "Arm") if abs(x) > 4.9 and 5.0 < y < 10 and z < 1.8 else None),
    "Frankie": lambda x, y, z: (_side(x - 0.5, "Leg") if y < 6.0 else
                                _side(x - 0.5, "Arm") if abs(x - 0.5) > 8.0 and y < 12.4 else None),
    "LittleWitch": lambda x, y, z: (_side(x, "Leg") if y < 4.0 and abs(x) < 4 and z > -4.2 else
                                    _side(x, "Arm") if abs(x) > 4.6 and 7.0 < y < 10.3 and -4.3 < z < 0.5 else None),
    "PumpkinPup": lambda x, y, z: (("LegF" if z < 1 else "LegB") + ("L" if x < 0 else "R") if y < 3.2 else
                                   "Tail" if z > 7.2 and y > 5 else None),
    "BatBuddy": lambda x, y, z: _side(x, "Wing") if abs(x) > 4.6 and 2 < y < 11 else None,
    "CandyGolem": lambda x, y, z: (_side(x, "Leg") if y < 4.0 else
                                   _side(x, "Arm") if abs(x) > 9.6 and 3.5 < y < 12.2 else None),
}


def build_split(name):
    src = open(os.path.join(ROOT, "models", "pumpkin_town_monsters", "monsters.py"), encoding="utf-8").read()
    src = src[:src.index("v = SVox()")]
    g = {"__name__": "pt", "MODE": "clay", "MON": name}
    exec(src, g)
    v = g["SVox"]()
    g["BUILD"][name](v)
    m = Parts()
    rule = SPLITS[name]
    kk, pp = g["K"], g["P"]
    for (fx, fy, fz), col in v.c.items():
        part = rule((fx + 0.5) / kk, (fy + 0.5) / (kk * pp), (fz + 0.5) / kk) or "Body"
        m[part].c[(fx, fy, fz)] = col
    return m


exec(open(os.path.join(ROOT, "models", "v3", "zones.py"), encoding="utf-8").read())  # 45 zone-monsters

if MON in BUILD:
    m = Parts()
    BUILD[MON](m)
else:
    m = build_split(MON)
    print(MON, "parts", {k: len(v.c) for k, v in m.p.items()})
    if MON in ("PumpkinPup", "BatBuddy", "CandyGolem"):
        PORTRAITS = os.path.join(ROOT, "ui", "icons", "creatures")
finish_parts(MON, m, OUT, MODE)
if MODE == "final":
    os.makedirs(PORTRAITS, exist_ok=True)
    portrait(MON, os.path.join(PORTRAITS, MON + ".png"))
