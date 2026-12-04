# Pumpkin Town: 7 monsters (vault/02 Monsters/Monsters.md) en 4 wezens, brick-built (brickkit).
# Stijl: become-a-monster skill. Schattig of spannend, nooit eng. 3-4 tinten per kleur plus een accent.
# Coordinaten: x = breedte (cellen), y = hoogte in plates (1 cel = 2.5 plates, helper Y()), z = diepte. Voorkant = -z.
# Draaien: MON = "<Id>" in env; MODE = "clay" of "final". Headless:
#   blender --background --factory-startup --python assets/brickkit/bake_headless.py -- assets/models/pumpkin_town_monsters/monsters.py
# Bij "final" ook een portret (PNG met transparante achtergrond) voor het Monster Book en de HUD.
import bpy, math, os, random

ROOT = r"C:\Users\user1\Desktop\Extras\Roblox\Become-a-Monster\assets"
exec(open(os.path.join(ROOT, "brickkit", "brickkit.py"), encoding="utf-8").read())
MODE = globals().get("MODE", "clay")
MON = globals().get("MON") or os.environ.get("MON", "PumpkinPal")
OUT = os.path.join(ROOT, "models", "pumpkin_town_monsters", "out")
CREATURES = {"Jelly", "PumpkinPup", "BatBuddy", "CandyGolem"}
PORTRAITS = os.path.join(ROOT, "ui", "icons", "creatures" if MON in CREATURES else "monsters")
rnd = random.Random(sum(map(ord, MON)))
P = 2.5
AO_STRENGTH = 0.22


def Y(c):
    return int(round(c * P))


K = 2  # resolutie: elke ontwerp-cel wordt K x K x K bricks (fijner, zoals de TikTok-brickdieren)


class SVox(Vox):
    """Vox in ontwerp-eenheden; alles wordt K keer fijner opgebouwd."""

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
        self._f(Vox.box, x0 * K, x1 * K, y0 * K, y1 * K, z0 * K, z1 * K, col)

    def cyl(self, cx, cz, r, y0, y1, col, inner=0.0):
        self._f(Vox.cyl, cx * K, cz * K, r * K, y0 * K, y1 * K, col, inner * K)

    def ellipsoid(self, cx, cy, cz, rx, ry, rz, col, fn=None):
        self._f(Vox.ellipsoid, cx * K, cy * K, cz * K, rx * K, ry * K, rz * K, col, fn)

    def capsule(self, a, b, r, col, r2=None, fn=None):
        self._f(Vox.capsule, tuple(c * K for c in a), tuple(c * K for c in b), r * K, col,
                None if r2 is None else r2 * K, fn)

    def tri(self, a, b, c, col, fn=None, thick=1):
        self._f(Vox.tri, tuple(q * K for q in a), tuple(q * K for q in b), tuple(q * K for q in c), col, fn, thick * K)


# ---------- gedeelde onderdelen ----------
INK = "#1b1530"
WHITE = "#ffffff"
BLUSH = "#ff7fae"


def disc(v, cx, cc, rx, ry, z0, z1, fn):
    """Plat ovaal in het x-y-vlak (cc en ry in cellen). fn(nx, ny) -> kleur of None. Fijne resolutie."""
    k = getattr(v, "K", 1)
    for x in range(int((cx - rx) * k) - 2, int((cx + rx) * k) + 3):
        for yp in range(int((cc - ry) * P * k) - 2, int((cc + ry) * P * k) + 3):
            nx, ny = ((x + 0.5) / k - cx) / rx, (yp / (P * k) - cc) / ry
            if nx * nx + ny * ny <= 1:
                c = fn(nx, ny)
                if c:
                    for z in range(z0 * k, z1 * k):
                        Vox.put(v, x, yp, z, c)


def eye(v, cx, cc, r, zf, iris=None, glow=False):
    """Groot schattig oog: donker ovaal (of gekleurde iris) met twee witte glimmers."""
    base = INK

    def f(nx, ny):
        d = nx * nx + ny * ny
        if (nx + 0.35) ** 2 + (ny - 0.35) ** 2 < 0.09:
            return WHITE
        if (nx - 0.3) ** 2 + (ny + 0.35) ** 2 < 0.03:
            return WHITE
        if iris and d < 0.55:
            return iris + ("!" if glow else "")
        return base

    disc(v, cx, cc, r, r * 1.2, zf - 1, zf + 2, f)


def blush(v, cx, cc, zf):
    disc(v, cx, cc, 1.4, 0.55, zf, zf + 2, lambda nx, ny: BLUSH)


def smile(v, cx, cc, w, zf, col=INK, teeth=False):
    """Glimlach als een boogje, in fijne resolutie."""
    k = getattr(v, "K", 1)
    for xi in range(-w * k, w * k + 1):
        x = xi / k
        t = x / max(w, 1)
        yp = int(round((cc + t * t * 1.1) * P * k))
        for z in range(zf * k, (zf + 2) * k):
            for dy in range(0, k + 1):
                Vox.put(v, int(cx * k) + xi, yp + dy, z, col)
            if teeth and abs(t) < 0.75 and xi % (2 * k) < k:
                Vox.put(v, int(cx * k) + xi, yp + k + 1, z, WHITE)
                Vox.put(v, int(cx * k) + xi, yp + k + 2, z, WHITE)


def shade(base, light, dark, ny):
    """licht boven, donker onder (zachte bolling)"""
    if ny > 0.45:
        return light
    if ny < -0.5:
        return dark
    return base


BUILD = {}


def mon(fn):
    BUILD[fn.__name__] = fn
    return fn


# ======================================================================
# MONSTERS
# ======================================================================
@mon
def PumpkinPal(v):
    OR, OR_L, OR_D, OR_DD = "#ff8a1c", "#ffab45", "#e0650c", "#b84d08"
    GR, GR_D, STEM = "#5fbf2a", "#3f8f1a", "#6b5a2a"

    def pumpkin(nx, ny, nz):
        ang = math.atan2(nz, nx)
        if math.cos(ang * 8) > 0.72:
            return OR_D if ny > -0.4 else OR_DD
        return shade(OR, OR_L, OR_D, ny)

    v.ellipsoid(0, Y(6), 0, 9, Y(5.5), 8, OR, fn=pumpkin)
    # voetjes en armpjes (ranken)
    for s in (-1, 1):
        v.ellipsoid(s * 4, 2, -1, 2.5, 3, 3, OR_DD)
        v.capsule((s * 8, Y(6.2), 0), (s * 10.5, Y(4.4), -3), 1.3, GR, r2=1.1)
        v.ellipsoid(s * 11, Y(4.2), -3, 1.6, 4, 1.6, GR_D)
    # gezicht
    zf = -8
    for s in (-1, 1):
        eye(v, s * 3.2, 7.2, 1.7, zf)
        blush(v, s * 5.6, 5.6, zf)
    smile(v, 0, 4.2, 4, zf, col="#5a2108", teeth=True)
    # steel en blaadje
    v.cyl(0, 0, 1.6, Y(11.3), Y(13.4), STEM)
    v.ellipsoid(3, Y(12.6), -1, 3.5, 2, 1.6, GR, fn=lambda x, y, z: GR_D if abs(z) < 0.3 else GR)
    v.capsule((-1, Y(13), 0), (-3, Y(14), -1), 0.7, GR)  # krulletje


@mon
def MiniMummy(v):
    B, B_L, B_D = "#efe2c2", "#fff5dc", "#cdb98e"
    GAP = "#2a2033"

    def band(x, y, z):
        k = int((y * 6 + x * 2.2 + z) // 1.3) % 4
        return [B, B_L, B, B_D][k]

    def bandc(t, nx, ny, nz):
        return [B, B_L, B_D][int(t * 9) % 3]

    for s in (-1, 1):
        v.capsule((s * 2, 1, 0), (s * 2, Y(2.6), 0), 1.8, B, fn=bandc)
    v.ellipsoid(0, Y(5), 0, 5, Y(3.4), 4.5, B, fn=band)
    v.ellipsoid(0, Y(11), 0, 6.5, Y(4.2), 6, B, fn=band)
    # kier met één groot oog dat naar buiten kijkt
    v.box(-5, 6, Y(10.7), Y(12.1), -7, -4, GAP)
    eye(v, 2, 11.4, 1.6, -7, iris="#62e25a")
    v.box(-4, -1, Y(11.2), Y(11.6), -7, -6, "#4a3c55")  # dicht oogje (verband)
    blush(v, -3.2, 10.0, -6)
    blush(v, 4.2, 10.0, -6)
    # losse verbandjes
    v.capsule((5, Y(12.5), 3), (7, Y(11), 5), 0.8, B_D, r2=0.6)
    # armpjes vooruit
    for s in (-1, 1):
        v.capsule((s * 5, Y(7.5), 0), (s * 6, Y(6.8), -5), 1.5, B, fn=bandc)


@mon
def Ghosty(v):
    S, S_L, S_D = "#f6f7ff", "#ffffff", "#d7dcf2"
    # laken: koepel + uitlopende golvende zoom
    for yp in range(0, Y(17)):
        c = yp / P
        if c > 10.5:
            t = (c - 10.5) / 6.5
            r = 8.2 * math.sqrt(max(0.0, 1 - t * t))
        else:
            r = 8.2 + (10.5 - c) * 0.16
        R = int(math.ceil(r)) + 1
        for x in range(-R, R + 1):
            for z in range(-R, R + 1):
                d = math.hypot(x + 0.5, z + 0.5)
                if d > r:
                    continue
                ang = math.atan2(z + 0.5, x + 0.5)
                hem = 1.3 + 1.3 * math.sin(ang * 6)
                if c < hem:
                    continue
                col = S_L if c > 13 else (S_D if c < hem + 1.2 else S)
                v.put(x, yp, z, col)
    zf = -9
    for s in (-1, 1):
        eye(v, s * 3, 11.2, 1.8, zf)
        blush(v, s * 5.4, 9.3, zf)
        v.ellipsoid(s * 8.8, Y(8), -1, 2.4, Y(2.2), 2, S)  # armpjes
    disc(v, 0, 8.8, 0.9, 0.9, zf, zf + 2, lambda nx, ny: "#3a2a4a")  # "oh"-mondje


@mon
def Bony(v):
    BN, BN_L, BN_D = "#f3ecd9", "#fffaf0", "#d6cbb0"
    DARK = "#2e2442"
    for s in (-1, 1):
        v.capsule((s * 2, Y(0.8), 0), (s * 2, Y(3.4), 0), 0.9, BN)
        v.ellipsoid(s * 2, 2, -1, 1.8, 2, 2.4, BN_D)  # voetjes
        v.capsule((s * 3.5, Y(7.6), 0), (s * 6.5, Y(5.2), -2), 0.9, BN)
        v.ellipsoid(s * 7, Y(5), -2, 1.4, 3, 1.4, BN_L)  # handje
    # lijfje: donker hemdje met witte ribben
    v.ellipsoid(0, Y(6), 0, 4, Y(2.8), 3, DARK)
    for i, c in enumerate((5.0, 6.0, 7.0)):
        w = 3 - (1 if i == 0 else 0)
        v.box(-w, w + 1, Y(c), Y(c) + 1, -4, -2, BN)
    v.box(0, 1, Y(4.2), Y(8), -4, -2, BN_D)  # ruggengraat voor
    # strikje
    v.box(-4, -1, Y(8.6), Y(9.6), -4, -1, "#ff2e6a")
    v.box(2, 5, Y(8.6), Y(9.6), -4, -1, "#ff2e6a")
    v.box(-1, 2, Y(8.8), Y(9.4), -4, -1, "#c81450")
    # grote ronde schedel
    v.ellipsoid(0, Y(13.2), 0, 7.5, Y(4.6), 6.5, BN, fn=lambda x, y, z: shade(BN, BN_L, BN_D, y))
    v.ellipsoid(0, Y(10.2), -1, 5, Y(1.6), 4.5, BN_D)  # kaak
    zf = -7
    for s in (-1, 1):
        eye(v, s * 3, 13.8, 1.9, zf)
        blush(v, s * 5.4, 12.0, zf)
    disc(v, 0, 12.1, 0.8, 0.5, zf, zf + 2, lambda nx, ny: DARK)  # neusje
    smile(v, 0, 10.6, 3, zf, col=DARK, teeth=True)


@mon
def BattyVamp(v):
    CAPE, CAPE_L, CAPE_D = "#7b2fd0", "#9a4cf0", "#55189c"
    LIN = "#e0244a"
    SKIN, SKIN_D = "#f1e4ff", "#d9c6f2"
    HAIR, HAIR_L = "#2a1d3d", "#40305c"
    SUIT = "#272033"
    GOLD = "#ffcc33"
    # beentjes en schoentjes
    for s in (-1, 1):
        v.capsule((s * 2, Y(0.8), 0), (s * 2, Y(4.2), 0), 1.3, SUIT)
        v.ellipsoid(s * 2, 2, -1, 2, 2, 2.8, "#14101c")
    # lijf: pak met wit hemd en gouden medaille
    v.ellipsoid(0, Y(7.4), 0, 4.6, Y(3.6), 3.6, SUIT)
    v.box(-1, 2, Y(5.5), Y(10.2), -4, -2, "#f7f2ff")
    v.box(-1, 2, Y(9.3), Y(10.2), -5, -3, LIN)  # strikje
    disc(v, 0.5, 7.6, 1.2, 1.0, -5, -3, lambda nx, ny: GOLD if nx * nx + ny * ny > 0.3 else "#ff4b6e!")
    for s in (-1, 1):
        v.capsule((s * 4.5, Y(9.6), 0), (s * 6, Y(6.4), -2), 1.2, SUIT)
        v.ellipsoid(s * 6.2, Y(6), -2, 1.3, 3, 1.3, SKIN)
    # te grote cape met hoge kraag, rode binnenkant
    for yp in range(Y(0.6), Y(10.6)):
        c = yp / P
        half = 5.5 + (10.6 - c) * 0.55
        for x in range(-int(half), int(half) + 1):
            edge = abs(x) > half - 1.4
            col = CAPE_D if edge else (CAPE_L if c > 9 else CAPE)
            v.put(x, yp, 3, col)
            v.put(x, yp, 4, CAPE_D)
            if abs(x) > half - 2:
                v.put(x, yp, 2, LIN)
    for s in (-1, 1):  # kraag-punten achter het hoofd
        for i in range(6):
            v.box(s * (5 + i // 2) - (1 if s < 0 else 0), s * (5 + i // 2) + (1 if s > 0 else 0), Y(10.6 + i * 0.6), Y(11.2 + i * 0.6), 1, 3, LIN if i < 4 else CAPE_D)
    # hoofd
    v.ellipsoid(0, Y(14.2), 0, 6, Y(4.2), 5.5, SKIN, fn=lambda x, y, z: shade(SKIN, SKIN, SKIN_D, y))
    v.ellipsoid(0, Y(17.4), 1, 6.3, Y(1.8), 5.4, HAIR, fn=lambda x, y, z: HAIR_L if y > 0.4 else HAIR)
    v.box(-1, 2, Y(16.0), Y(16.8), -6, -4, HAIR)  # puntje (widow's peak)
    # vleermuisoortjes
    for s in (-1, 1):
        for i in range(5):
            w = 3 - i // 2
            v.box(s * 4 - (w if s < 0 else 0), s * 4 + (w if s > 0 else 0), Y(18) + i * 2, Y(18) + i * 2 + 2, 0, 2, CAPE if i < 3 else CAPE_D)
    zf = -6
    for s in (-1, 1):
        eye(v, s * 2.6, 14.2, 1.6, zf, iris="#ff3b5c", glow=True)
        blush(v, s * 4.6, 12.6, zf)
    smile(v, 0, 12.0, 2, zf, col="#4a2238")
    v.box(1, 2, Y(11.5), Y(12.1), zf - 1, zf + 1, WHITE)  # één klein hoektandje


@mon
def Frankie(v):
    MINT, MINT_L, MINT_D = "#7fe8a6", "#a6f5c4", "#4fc884"
    HAIR = "#251f30"
    JACK, JACK_L, JACK_D = "#3c3552", "#514772", "#2a2440"
    BOLT, BOLT_D = "#cfd5df", "#9aa3b3"
    BOOT = "#1c1826"
    for s in (-1, 1):
        v.box(s * 3 - (4 if s < 0 else 0), s * 3 + (4 if s > 0 else 0), 0, Y(1.6), -4, 3, BOOT)
        v.box(s * 3 - (3 if s < 0 else 0), s * 3 + (3 if s > 0 else 0), Y(1.6), Y(6), -2, 2, "#4a3f6b")
    # blokkig jasje met knopen en brede schouders
    v.box(-7, 8, Y(6), Y(13.5), -3, 4, JACK)
    v.box(-8, 9, Y(12), Y(13.5), -3, 4, JACK_L)
    v.box(-1, 2, Y(6), Y(13.5), -4, -3, JACK_D)
    for c in (7.5, 9.5, 11.5):
        v.box(-2, -1, Y(c), Y(c) + 2, -4, -3, "#ffcc33")
    # dikke armen met grote handen
    for s in (-1, 1):
        v.capsule((s * 8.5, Y(12.6), 0), (s * 10, Y(7), -1), 2.2, JACK, r2=2.4)
        v.ellipsoid(s * 10.3, Y(5.6), -1, 3, Y(1.6), 3, MINT, fn=lambda x, y, z: MINT_D if y < -0.3 else MINT)
    # nek met schroefjes
    v.box(-3, 4, Y(13.5), Y(14.6), -2, 3, MINT_D)
    for s in (-1, 1):
        v.box(s * 4 - (2 if s < 0 else 0), s * 4 + (2 if s > 0 else 0), Y(14), Y(15), -1, 1, BOLT)
        v.box(s * 6 - (1 if s < 0 else 0), s * 6 + (1 if s > 0 else 0), Y(13.6), Y(15.4), -1, 1, BOLT_D)
    # groot vierkant hoofd, platte kuif
    for yp in range(Y(14.6), Y(22)):
        c = yp / P
        col = MINT_L if c > 20.5 else (MINT_D if c < 15.4 else MINT)
        v.box(-6, 7, yp, yp + 1, -5, 5, col)
    v.box(-7, 8, Y(21.4), Y(23.4), -6, 6, HAIR)
    for x in range(-6, 7, 2):
        v.box(x, x + 1, Y(20.6), Y(21.4), -6, -5, HAIR)  # pony-tandjes
    zf = -6
    for s in (-1, 1):
        eye(v, s * 2.8 + 0.5, 18.6, 1.6, zf)
        blush(v, s * 4.6 + 0.5, 16.8, zf)
    smile(v, 0, 16.0, 4, zf, col="#2d2240", teeth=True)
    # klein grappig nietje op het voorhoofd (geen wond)
    v.box(-4, 0, Y(20.2), Y(20.6), zf, zf + 1, "#2d6b4a")
    for x in (-4, -2, 0):
        v.box(x, x + 1, Y(19.9), Y(20.9), zf, zf + 1, "#2d6b4a")


@mon
def LittleWitch(v):
    DRESS, DRESS_L, DRESS_D = "#7a2fd6", "#9b55f2", "#55199e"
    HAT, HAT_L, HAT_D = "#3a2560", "#52367f", "#261642"
    SKIN, SKIN_D = "#ffd8b8", "#f0b994"
    HAIR, HAIR_D = "#ff7a1a", "#d85a08"
    STAR = "#ffd23a!"
    WOOD, WOOD_D = "#8a5a2b", "#6a4220"
    STRAW, STRAW_D = "#ffc94a", "#e8a020"
    # gestreepte kousjes en puntschoentjes
    for s in (-1, 1):
        for yp in range(Y(0.8), Y(4.4)):
            v.box(s * 2 - 1, s * 2 + 1, yp, yp + 1, -1, 1, "#7a2fd6" if (yp // 3) % 2 else "#201634")
        v.box(s * 2 - 1, s * 2 + 2, 0, Y(0.8), -4, 2, "#201634")
        v.box(s * 2, s * 2 + 1, Y(0.8), Y(1.4), -5, -3, "#201634")
    # klokjurk met sterretjes
    for yp in range(Y(4), Y(10.5)):
        c = yp / P
        r = 3.6 + (10.5 - c) * 0.75
        for x in range(-int(r) - 1, int(r) + 1):
            for z in range(-int(r) - 1, int(r) + 1):
                d = math.hypot(x + 0.5, z + 0.5)
                if d <= r:
                    col = DRESS_L if c > 9.6 else (DRESS_D if d > r - 1 and c < 5 else DRESS)
                    if rnd.random() < 0.025:
                        col = STAR
                    v.put(x, yp, z, col)
    v.cyl(0, 0, 4.2, Y(9.4), Y(10), "#ff9a2e")  # riempje
    for s in (-1, 1):
        v.capsule((s * 4, Y(10), 0), (s * 5.5, Y(7.8), -3), 1.1, DRESS)
        v.ellipsoid(s * 5.6, Y(7.6), -3.4, 1.2, 2.6, 1.2, SKIN)
    # sterrenbezem schuin voor het lijf
    v.capsule((-9, Y(4.5), -5), (9, Y(9), -5), 0.7, WOOD, fn=lambda t, a, b, c: WOOD_D if int(t * 14) % 3 == 0 else WOOD)
    v.capsule((-9, Y(4.5), -5), (-13, Y(3.2), -5), 2.2, STRAW, r2=3.2, fn=lambda t, a, b, c: STRAW_D if rnd.random() < 0.35 else STRAW)
    v.cyl(-9, -5, 1.6, Y(4.1), Y(5.1), "#ff9a2e")
    disc(v, 9.6, 9.4, 1.6, 1.6, -6, -4, lambda nx, ny: STAR if abs(nx) + abs(ny) < 1.15 else None)
    # hoofd met oranje vlechtjes
    # eerst het haar, dan het hoofd erin: alleen de rand en achterkant blijven haar
    v.ellipsoid(0, Y(14.6), 1, 5.8, Y(2.8), 5.2, HAIR)
    v.ellipsoid(0, Y(13.2), 0, 5.4, Y(3.8), 5, SKIN, fn=lambda x, y, z: shade(SKIN, SKIN, SKIN_D, y))
    for s in (-1, 1):
        v.capsule((s * 5, Y(13), 1), (s * 6.5, Y(9.6), 1), 1.2, HAIR, fn=lambda t, a, b, c: HAIR_D if int(t * 8) % 2 else HAIR)
        v.ellipsoid(s * 6.6, Y(9.4), 1, 1.2, 1.5, 1.2, "#ff3b8a")  # strikje
    zf = -5
    for s in (-1, 1):
        eye(v, s * 2.4, 13.4, 1.5, zf, iris="#3fd06a")
        blush(v, s * 4, 12, zf)
    smile(v, 0, 11.7, 2, zf, col="#7a2a2a")
    # te grote heksenhoed met geknikte punt en sterrengesp
    v.cyl(0, 0, 10, Y(16.2), Y(16.8), HAT_D)
    v.cyl(0, 0, 9.4, Y(16.8), Y(17.2), HAT)
    for yp in range(Y(17), Y(27)):
        c = yp / P
        t = (c - 17) / 10
        r = 5.6 * (1 - t) + 0.6
        bend = 3.5 * t * t
        R = int(r) + 1
        for x in range(-R, R + 1):
            for z in range(-R, R + 1):
                if math.hypot(x + 0.5 - bend, z + 0.5) <= r:
                    v.put(x, yp, z, HAT_L if (x + 0.5 - bend) < -r * 0.3 else HAT)
    v.cyl(0, 0, 5.8, Y(17.2), Y(18.4), "#ff9a2e", inner=4.6)
    disc(v, 0, 17.8, 1.6, 1.4, -7, -5, lambda nx, ny: STAR if abs(nx) + abs(ny) < 1.1 else None)


# ======================================================================
# WEZENS
# ======================================================================
@mon
def Jelly(v):
    G, G_L, G_D, G_DD = "#6cf02a", "#a8ff6a", "#3fc010", "#2a8f08"
    BITS = ["#ff5fa8", "#ffd23a", "#5ad1ff"]

    def jelly(x, y, z):
        if y > 0.55 and x < -0.1 and z < 0.1:
            return G_L
        if rnd.random() < 0.035:
            return rnd.choice(BITS)  # snoepjes in de jelly
        return shade(G, G_L, G_D, y)

    v.ellipsoid(0, Y(6.2), 0, 7.5, Y(6.2), 7.5, G, fn=jelly)
    v.cyl(0, 0, 9.2, 0, Y(0.8), G_D)  # plasje onderaan
    v.cyl(0, 0, 8.6, Y(0.8), Y(1.4), G)
    for a in range(6):  # druppels op de rand
        ang = a / 6 * math.tau + 0.3
        x, z = int(round(math.cos(ang) * 8.4)), int(round(math.sin(ang) * 8.4))
        v.ellipsoid(x, Y(1.6), z, 1.4, 3, 1.4, G_DD)
    v.ellipsoid(-1, Y(12.6), 0, 2, Y(0.9), 2, G_L)  # wiebeltopje
    zf = -8
    for s in (-1, 1):
        eye(v, s * 3, 7.2, 1.7, zf)
        blush(v, s * 5.2, 5.6, zf)
    smile(v, 0, 5.0, 2, zf, col="#1f5a0a")
    disc(v, -3.6, 10.2, 1.2, 0.8, zf + 1, zf + 3, lambda nx, ny: "#e8ffe0")  # glans


@mon
def PumpkinPup(v):
    OR, OR_L, OR_D, OR_DD = "#ff8a1c", "#ffab45", "#e0650c", "#b84d08"
    CREAM = "#ffe0b0"
    GR, GR_D = "#5fbf2a", "#3f8f1a"

    def ridges(x, y, z):
        if math.cos(math.atan2(y, x) * 6) > 0.75:
            return OR_D
        return shade(OR, OR_L, OR_D, y)

    # pootjes
    for sx in (-1, 1):
        for sz in (-1, 1):
            v.capsule((sx * 3, Y(0.6), sz * 3.5 + 1), (sx * 3, Y(3), sz * 3.5 + 1), 1.4, OR_D)
            v.ellipsoid(sx * 3, 1, sz * 3.5 + 0.5, 1.8, 1.4, 2, CREAM)
    # ronde pompoenromp (lengte langs z)
    v.ellipsoid(0, Y(4.6), 1.5, 5.2, Y(2.6), 6.5, OR, fn=ridges)
    # krullend rankstaartje
    v.capsule((0, Y(5.6), 7.5), (1, Y(7.4), 9.5), 0.8, GR)
    v.capsule((1, Y(7.4), 9.5), (-0.5, Y(8.6), 8.5), 0.7, GR_D)
    # kop met snuit, flaporen, tongetje
    v.ellipsoid(0, Y(8), -4.5, 5, Y(3.4), 4.6, OR, fn=lambda x, y, z: shade(OR, OR_L, OR_D, y))
    v.ellipsoid(0, Y(6.9), -8.2, 3, Y(1.6), 2.2, CREAM)
    disc(v, 0, 7.6, 1.0, 0.6, -11, -9, lambda nx, ny: INK)  # neus
    v.box(0, 2, Y(5.4), Y(6.3), -10, -8, "#ff5f8a")  # tongetje
    for s in (-1, 1):
        v.capsule((s * 4.4, Y(10), -4), (s * 6, Y(6.8), -4.5), 1.4, OR_DD, r2=1.8)
        eye(v, s * 2.4, 8.8, 1.3, -9)
        blush(v, s * 3.8, 7.4, -9)
    # steeltje met blaadje op de kop
    v.cyl(0, -4, 0.9, Y(11.2), Y(12.6), "#6b5a2a")
    v.ellipsoid(2, Y(12.2), -4, 2.2, 1.4, 1.2, GR)


@mon
def BatBuddy(v):
    PU, PU_L, PU_D = "#8f4fe8", "#b07aff", "#6a2fc0"
    WING, WING_D = "#5a2aa8", "#3d1880"
    BELLY = "#c9a6ff"
    v.ellipsoid(0, Y(5), 0, 5, Y(4.6), 4.6, PU, fn=lambda x, y, z: shade(PU, PU_L, PU_D, y))
    v.ellipsoid(0, Y(4.2), -2.6, 3, Y(2.6), 2.4, BELLY)
    for s in (-1, 1):
        # oren
        for i in range(6):
            w = 3 - i // 2
            v.box(s * 2 - (w if s < 0 else 0), s * 2 + (w if s > 0 else 0), Y(9) + i * 2, Y(9) + i * 2 + 2, -1, 1, PU if i < 4 else PU_D)
        # vleugels: vlies met vingerbotjes
        tip = (s * 15, Y(9.5), 1)
        v.tri((s * 4, Y(7.5), 0), tip, (s * 13, Y(3.5), 1), WING, fn=lambda u, w: WING_D if (u * 7) % 1 < 0.18 else WING)
        v.tri((s * 4, Y(7.5), 0), (s * 13, Y(3.5), 1), (s * 6, Y(2.6), 0), WING, fn=lambda u, w: WING_D if (w * 6) % 1 < 0.2 else WING)
        v.capsule((s * 4, Y(7.5), 0), tip, 0.6, WING_D)
        # pootjes
        v.ellipsoid(s * 1.8, 1, 0, 1, 1.4, 1, PU_D)
    zf = -5
    for s in (-1, 1):
        eye(v, s * 2, 6.2, 1.4, zf)
        blush(v, s * 3.6, 4.8, zf)
    smile(v, 0, 4.4, 1, zf, col="#2a1240")
    v.box(-1, 0, Y(4.0), Y(4.5), zf - 1, zf + 1, WHITE)
    v.box(1, 2, Y(4.0), Y(4.5), zf - 1, zf + 1, WHITE)


@mon
def CandyGolem(v):
    PK, PK_L, PK_D = "#ff5fa8", "#ff8fc4", "#d8327f"
    WH = "#fff4fa"
    GUM = ["#6cf02a", "#ffd23a", "#5ad1ff"]

    def cane(x, y, z):
        return WH if math.sin((y * 4 + x * 3) * 1.6) > 0.55 else shade(PK, PK_L, PK_D, y)

    for s in (-1, 1):
        v.box(s * 3 - (4 if s < 0 else 0), s * 3 + (4 if s > 0 else 0), 0, Y(4), -3, 4, PK_D)
        v.box(s * 3 - (4 if s < 0 else 0), s * 3 + (4 if s > 0 else 0), Y(1.2), Y(1.8), -3, 4, WH)
    v.ellipsoid(0, Y(9), 0.5, 9, Y(5.5), 6.5, PK, fn=cane)
    for i, s in enumerate((-1, 1)):
        v.ellipsoid(s * 9, Y(12.4), 0, 3.6, Y(2.6), 3.6, GUM[i], fn=lambda x, y, z: WH if y > 0.7 else None)
        v.capsule((s * 9.5, Y(11), 0), (s * 12, Y(5.2), -1.5), 2.6, PK, r2=2.8, fn=lambda t, a, b, c: WH if int(t * 10) % 3 == 0 else PK)
        v.ellipsoid(s * 12.3, Y(4), -1.5, 3.4, Y(1.6), 3.4, PK_D)
    # kop: gumdrop met pepermuntogen
    v.ellipsoid(0, Y(15.6), -1.5, 6.5, Y(3.2), 6, GUM[2], fn=lambda x, y, z: "#8fe3ff" if y > 0.5 else GUM[2])
    v.ellipsoid(0, Y(18.6), -1.5, 2.2, Y(1.1), 2.2, "#ffd23a")
    for s in (-1, 1):
        disc(v, s * 2.6, 16.0, 1.7, 1.5, -9, -6, lambda nx, ny: "#ff2e4a" if math.sin(math.atan2(ny, nx) * 4) > 0 else WH)
        disc(v, s * 2.6, 16.0, 0.6, 0.5, -10, -8, lambda nx, ny: INK)
    smile(v, 0, 14.1, 2, -8, col="#2a1240", teeth=True)


v = SVox()
BUILD[MON](v)
low = finish(MON, v, OUT, mode=MODE)


# ---------- portret (alleen final) ----------
def portrait(name, path, size=512):
    sc = bpy.context.scene
    highs = [o for o in bpy.data.objects if o.name in (name + "_high", name + "_studs")]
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


if MODE == "final":
    os.makedirs(PORTRAITS, exist_ok=True)
    portrait(MON, os.path.join(PORTRAITS, MON + ".png"))
