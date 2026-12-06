# Zone-monsters (45) in de v3-voxelstijl, naar vault/02 Monsters/references/v3/*_set.webp.
# Wordt door rigged.py ingeladen (exec), gebruikt Y, mon, texture, moss, _quad_legs uit dat bestand.
# Sjablonen: viervoeter, golem, vogel, draak, slang, spin, zwever. Elk dier: eigen kleuren en details.
# Commons blijven schattig (grote ogen met glimmer), bazen-achtige dieren mogen gloeiende ogen hebben.

W1 = "#ffffff"
INKC = "#1b1530"


def eyes(v, cx, cy, zf, col=INKC, sp=1.4, w=1.0, h=1.0, glow=False, shine=True):
    """Twee ogen op de voorkant (zf = z van het gezicht, voorkant is -z)."""
    for s in (-1, 1):
        x0 = cx + s * sp - w / 2
        v.box(x0, x0 + w, Y(cy), Y(cy + h), zf - 0.6, zf + 0.4, col + ("!" if glow else ""))
        if shine and not glow:
            v.box(x0, x0 + w * 0.4, Y(cy + h * 0.6), Y(cy + h), zf - 0.8, zf - 0.4, W1)


def spikes(v, pts, col, r=0.7, r2=0.2):
    for a, b in pts:
        v.capsule(a, b, r, col, r2=r2)


# ---------------------------------------------------------------- sjablonen
def quad(m, s, body, belly, eye, leg=None, paw=None, claw="#efe6d0", head=None, neck=False, snout=1.0,
         ears="fox", ear_col=None, tail="thin", tail_col=None, tip=None, glow=False, long=1.0):
    """Viervoeter. body = (kleur, licht, donker). Geeft (head_center, zf) terug voor extra's."""
    b = m["Body"]
    C, L, D = body
    b.ellipsoid(0, Y(7 * s), 1 * s, 3.6 * s, Y(2.8 * s), 6 * s * long, C,
                fn=lambda nx, ny, nz: belly if ny < -0.45 else (L if ny > 0.55 else C))
    hy, hz = (14 * s, -8 * s * long) if neck else (10.6 * s, -6.2 * s * long)
    if neck:
        b.capsule((0, Y(8.5 * s), -4 * s * long), (0, Y(hy - 1 * s), hz + 1 * s), 1.8 * s, C)
    hc = head or C
    b.ellipsoid(0, Y(hy), hz, 2.8 * s, Y(2.5 * s), 2.8 * s, hc, fn=lambda nx, ny, nz: L if ny > 0.6 else hc)
    zf = hz - 2.6 * s
    b.box(-1.3 * s, 1.3 * s, Y(hy - 1.6 * s), Y(hy + 0.2 * s), zf - 1.8 * s * snout, zf + 0.8, belly)  # snuit
    b.box(-0.5 * s, 0.5 * s, Y(hy - 0.2 * s), Y(hy + 0.4 * s), zf - 1.9 * s * snout, zf - 1.5 * s * snout, INKC)  # neus
    eyes(b, 0, hy + 0.2 * s, zf + 0.3, eye, sp=1.2 * s, w=0.9 * s, h=0.9 * s, glow=glow)
    ec = ear_col or C
    if ears == "fox":
        for sx in (-1, 1):
            b.tri((sx * 0.6 * s, Y(hy + 1.6 * s), hz), (sx * 2.6 * s, Y(hy + 1.6 * s), hz), (sx * 2.0 * s, Y(hy + 5.5 * s), hz + 0.3), ec, thick=2)
    elif ears == "round":
        for sx in (-1, 1):
            b.ellipsoid(sx * 2.0 * s, Y(hy + 2.2 * s), hz + 0.6, 1.0 * s, Y(1.0 * s), 0.7 * s, ec)
    elif ears == "small":
        for sx in (-1, 1):
            b.box(sx * 2.0 * s - 0.5, sx * 2.0 * s + 0.5, Y(hy + 1.8 * s), Y(hy + 2.8 * s), hz - 0.4, hz + 0.6, ec)
    tcol = tail_col or C
    t = m["Tail"]
    if tail == "fluffy":
        t.capsule((0, Y(8 * s), 6.5 * s * long), (0, Y(12 * s), 11 * s * long), 1.4 * s, tcol, r2=2.4 * s,
                  fn=lambda tt, nx, ny, nz: (tip or tcol) if tt > 0.75 else tcol)
    elif tail == "thin":
        t.capsule((0, Y(8 * s), 6.5 * s * long), (0, Y(6 * s), 10 * s * long), 0.6 * s, tcol, r2=0.4 * s)
        if tip:
            t.ellipsoid(0, Y(6 * s), 10.2 * s * long, 0.9 * s, Y(0.9 * s), 0.9 * s, tip)
    elif tail == "stub":
        t.ellipsoid(0, Y(8 * s), 7 * s * long, 1.0 * s, Y(1.0 * s), 1.0 * s, tcol)
    _quad_legs(m, 2.3 * s, -3.4 * s * long, 5.2 * s * long, 6 * s, leg or D, claw, r=1.1 * s, paw=paw)
    return (0, hy, hz), zf


def golem(m, s, body, accent, eye, head_col=None, fists=None, glow_core=True, glow=True):
    """Blokkige golem: romp, klein hoofd, enorme vuisten, stevige benen."""
    C, L, D = body
    b = m["Body"]
    b.box(-4 * s, 4 * s, Y(7 * s), Y(10 * s), -2.5 * s, 2.5 * s, D)
    b.box(-5 * s, 5 * s, Y(10 * s), Y(16 * s), -3 * s, 3 * s, C)
    for sx in (-1, 1):
        b.box(sx * 4.5 * s - 2.2 * s, sx * 4.5 * s + 2.2 * s, Y(14 * s), Y(17.5 * s), -3 * s, 3 * s, L)
    if glow_core:
        b.box(-1.4 * s, 1.4 * s, Y(12 * s), Y(14.6 * s), -3.5 * s, -2.9 * s, accent + "!")
    hc = head_col or C
    b.box(-2.2 * s, 2.2 * s, Y(16.4 * s), Y(19.8 * s), -2.4 * s, 1.6 * s, hc)
    eyes(b, 0, 17.8 * s, -2.5 * s, eye, sp=1.0 * s, w=0.9 * s, h=0.7 * s, glow=glow)
    for sx, nm in ((-1, "ArmL"), (1, "ArmR")):
        a = m[nm]
        a.box(sx * 6.2 * s - 1.4 * s, sx * 6.2 * s + 1.4 * s, Y(10 * s), Y(15 * s), -2 * s, 2 * s, D)
        a.box(sx * 6.6 * s - 2.4 * s, sx * 6.6 * s + 2.4 * s, Y(4.4 * s), Y(10.4 * s), -2.8 * s, 2.6 * s, fists or C)
        a.box(sx * 6.6 * s - 2.0 * s, sx * 6.6 * s + 2.0 * s, Y(8.6 * s), Y(9.2 * s), -3.0 * s, 2.8 * s, accent)
    for sx, nm in ((-1, "LegL"), (1, "LegR")):
        g = m[nm]
        g.box(sx * 2.2 * s - 1.7 * s, sx * 2.2 * s + 1.7 * s, Y(1.2 * s), Y(7.4 * s), -2 * s, 2 * s, D)
        g.box(sx * 2.2 * s - 2.1 * s, sx * 2.2 * s + 2.1 * s, 0, Y(1.6 * s), -3 * s, 2.2 * s, C)
    return b


def bird(m, s, body, belly, wing, beak, eye, crest=None, glow=False, legs="#f2a81a", tail=None):
    b = m["Body"]
    C, L, D = body
    b.ellipsoid(0, Y(7 * s), 0, 3.4 * s, Y(3.4 * s), 3.2 * s, C, fn=lambda nx, ny, nz: belly if nz < -0.3 and ny < 0.3 else C)
    b.ellipsoid(0, Y(11.2 * s), -1 * s, 2.6 * s, Y(2.4 * s), 2.6 * s, C, fn=lambda nx, ny, nz: L if ny > 0.5 else C)
    b.box(-0.7 * s, 0.7 * s, Y(10.2 * s), Y(11.2 * s), -4.6 * s, -3.4 * s, beak)
    eyes(b, 0, 11.4 * s, -3.4 * s, eye, sp=1.1 * s, w=0.8 * s, h=0.8 * s, glow=glow)
    if crest:
        for i in range(3):
            b.capsule((0, Y(13 * s), -1 * s + i * 0.6 * s), ((i - 1) * 0.8 * s, Y(15.5 * s), 0.5 * s + i * 0.8 * s), 0.5 * s, crest, r2=0.2 * s)
    for sx, nm in ((-1, "WingL"), (1, "WingR")):
        w = m[nm]
        wc = wing
        w.tri((sx * 2.8 * s, Y(9 * s), -0.5 * s), (sx * 11 * s, Y(13 * s), 0.5 * s), (sx * 9 * s, Y(5 * s), 1 * s), wc[0],
              fn=lambda u, v, wc=wc: wc[1] if v > 0.55 else (wc[2] if (u * 6) % 1 < 0.2 else wc[0]), thick=2)
    for sx, nm in ((-1, "LegL"), (1, "LegR")):
        g = m[nm]
        g.capsule((sx * 1.2 * s, Y(4.2 * s), 0), (sx * 1.3 * s, Y(1 * s), -0.3 * s), 0.4 * s, legs)
        g.box(sx * 1.3 * s - 1 * s, sx * 1.3 * s + 1 * s, 0, Y(0.9 * s), -1.6 * s, 0.6 * s, legs)
    if tail:
        t = m["Tail"]
        t.tri((-1.5 * s, Y(6.5 * s), 2.5 * s), (1.5 * s, Y(6.5 * s), 2.5 * s), (0, Y(4 * s), 7 * s), tail, thick=2)
    return b


def dragon(m, s, body, belly, wing, horn, eye, glow=True, spikes_col=None, tail_tip=None):
    C, L, D = body
    hd, zf = quad(m, s, body, belly, eye, leg=D, claw=horn, neck=True, ears="none", tail="none", glow=glow, long=1.15)
    b = m["Body"]
    for sx in (-1, 1):
        b.capsule((sx * 1.4 * s, Y(hd[1] + 1.8 * s), hd[2] + 0.5), (sx * 2.6 * s, Y(hd[1] + 4.6 * s), hd[2] + 3 * s), 0.6 * s, horn, r2=0.2 * s)
    sc = spikes_col or horn
    for i in range(5):
        z = -3 * s + i * 2.2 * s
        b.box(-0.5 * s, 0.5 * s, Y(9.6 * s), Y(11 * s - i * 0.15 * s), z, z + 1.2 * s, sc)
    t = m["Tail"]
    t.capsule((0, Y(7.5 * s), 6.5 * s), (0, Y(4.5 * s), 17 * s), 2.0 * s, C, r2=0.5 * s)
    if tail_tip:
        t.tri((-1.4 * s, Y(4.6 * s), 16.5 * s), (1.4 * s, Y(4.6 * s), 16.5 * s), (0, Y(4.6 * s), 19.5 * s), tail_tip, thick=2)
    for sx, nm in ((-1, "WingL"), (1, "WingR")):
        w = m[nm]
        wc = wing
        w.tri((sx * 2.8 * s, Y(10 * s), -1 * s), (sx * 14 * s, Y(17 * s), 1.5 * s), (sx * 12 * s, Y(5 * s), 4 * s), wc[0],
              fn=lambda u, v, wc=wc: wc[1] if (u * 4) % 1 < 0.14 else wc[0], thick=2)
        w.capsule((sx * 2.8 * s, Y(10 * s), -1 * s), (sx * 14 * s, Y(17 * s), 1.5 * s), 0.6 * s, wc[1])
    return b


def serpent(m, s, body, belly, eye, glow=False, hood=None, crest=None, segs=3):
    """Slang/worm: kop op een opgerichte nek (Body), lijf in delen (Tail1..n) die zwiepen."""
    C, L, D = body
    b = m["Body"]
    b.capsule((0, Y(2 * s), 0), (0, Y(10 * s), -1 * s), 2.2 * s, C, fn=lambda t, nx, ny, nz: belly if nz < -0.5 else C)
    b.ellipsoid(0, Y(11.5 * s), -2 * s, 2.4 * s, Y(2.0 * s), 3.0 * s, C, fn=lambda nx, ny, nz: L if ny > 0.5 else C)
    eyes(b, 0, 12 * s, -4.6 * s, eye, sp=1.1 * s, w=0.8 * s, h=0.8 * s, glow=glow)
    if hood:
        b.tri((-4 * s, Y(10 * s), -0.5 * s), (4 * s, Y(10 * s), -0.5 * s), (0, Y(14 * s), 0.5 * s), hood, thick=2)
    if crest:
        for i in range(4):
            b.capsule((0, Y(12.8 * s), -1 * s + i * 0.9 * s), (0, Y(15 * s - i * 0.4 * s), i * 1.1 * s), 0.5 * s, crest, r2=0.2 * s)
    x, z = 0.0, 0.0
    for i in range(segs):
        nx_, nz_ = (4.5 * s if i % 2 == 0 else -4.5 * s), z + 5 * s
        t = m["Tail" + str(i + 1)]
        r1 = 2.2 * s * (1 - i * 0.18)
        t.capsule((x, Y(2 * s), z + 1 * s), (nx_, Y(1.6 * s), nz_), r1, C, r2=r1 * 0.82,
                  fn=lambda tt, a, bb, c: belly if bb < -0.6 else (D if int(tt * 6) % 2 else C))
        x, z = nx_, nz_
    return b


def spider(m, s, body, accent, eye, leg_col, top=None):
    C, L, D = body
    b = m["Body"]
    b.ellipsoid(0, Y(5.5 * s), -2.5 * s, 3 * s, Y(2.2 * s), 3 * s, C)
    eyes(b, 0, 6 * s, -5.4 * s, eye, sp=1.0 * s, w=0.8 * s, h=0.8 * s, glow=True)
    if top:
        top(b)
    else:
        b.ellipsoid(0, Y(7.5 * s), 4 * s, 4.8 * s, Y(4 * s), 5.2 * s, C, fn=lambda nx, ny, nz: accent if ny > 0.6 else C)
    for i, z in enumerate((-4.0, -1.8, 0.4, 2.6)):
        fb = "F" if i < 2 else "B"
        for sx, sd in ((-1, "L"), (1, "R")):
            g = m["Leg" + fb + sd + str(i % 2 + 1)]
            hip = (sx * 2.6 * s, Y(5.5 * s), z * s)
            knee = (sx * 7 * s, Y(9 * s), z * 1.3 * s)
            foot = (sx * 9.5 * s, Y(0.3), z * 1.6 * s)
            g.capsule(hip, knee, 0.7 * s, leg_col, r2=0.6 * s)
            g.capsule(knee, foot, 0.6 * s, leg_col, r2=0.35 * s)
            g.ellipsoid(knee[0], knee[1], knee[2], 0.9 * s, Y(0.9 * s), 0.9 * s, accent)
    return b


# ================================================================ CRYSTAL CAVES
@mon
def EyeOrb(m):
    b = m["Body"]
    ST, ST_D = "#8a8494", "#5c5866"
    for i in range(14):  # stenen ring
        a = i / 14 * math.tau
        b.ellipsoid(math.cos(a) * 5, Y(7 + math.sin(a) * 5), 0, 1.4, Y(1.4), 1.4, ST if i % 2 else ST_D)
    b.ellipsoid(0, Y(7), 0, 3.2, Y(3.2), 2.6, "#f0e8ff", fn=lambda nx, ny, nz: "#b04aff!" if nx * nx + ny * ny < 0.25 else ("#2a1240" if nx * nx + ny * ny < 0.36 else "#f0e8ff"))
    b.box(-0.4, 0.4, Y(6.4), Y(7.6), -2.8, -2.4, "#120820")
    for i in range(4):  # zwevende kristallen
        a = i / 4 * math.tau + 0.4
        b.capsule((math.cos(a) * 8, Y(7 + math.sin(a) * 7), 0.5), (math.cos(a) * 8.6, Y(8.6 + math.sin(a) * 7), 0.5), 0.9, "#b070ff", r2=0.2)


@mon
def ChainWisp(m):
    b = m["Body"]
    CY, CY_L, CL = "#4ae8e0", "#9cfff6", "#5a6470"
    for yp in range(Y(2), Y(13)):
        c = yp / P
        r = 1.6 + (c - 2) * 0.32 if c < 8 else 3.5 - (c - 8) * 0.25
        for x in range(-4, 5):
            for z in range(-4, 5):
                if math.hypot(x + 0.5, z + 0.5) <= r:
                    b.put(x, yp, z, CY_L if c > 10 else CY)
    b.ellipsoid(0, Y(11.5), 0, 3.6, Y(2.6), 3.6, "#3a4a5a")  # kap
    b.box(-2.2, 2.2, Y(9.8), Y(12.4), -3.8, -2.8, "#101820")
    eyes(b, 0, 11, -3.9, "#7ffff0", sp=1.0, w=0.8, h=0.6, glow=True)
    for sx, nm in ((-1, "ArmL"), (1, "ArmR")):
        a = m[nm]
        a.capsule((sx * 3, Y(9), 0), (sx * 6, Y(6.5), -1.5), 0.9, CY, r2=1.2)
        for k in range(4):
            a.box(sx * (6.5 + k * 1.3) - 0.5, sx * (6.5 + k * 1.3) + 0.5, Y(6 - k * 0.4), Y(6.6 - k * 0.4), -1.8, -1.0, CL)


@mon
def Mimic(m):
    b = m["Body"]
    WD, WD_D, GOLD, PU = "#9a6a3a", "#6e4a28", "#f2c23a", "#b048e8"
    b.box(-5, 5, 0, Y(5), -3.5, 3.5, WD)
    b.box(-5.2, 5.2, Y(1.2), Y(1.8), -3.7, 3.7, GOLD)
    b.box(-1, 1, Y(3.2), Y(4.6), -3.9, -3.5, GOLD)
    for x in range(-4, 5, 2):
        b.box(x, x + 0.8, Y(5), Y(6.2), -3.4, -2.6, "#fff6e0")  # tanden onder
    j = m["Jaw"]  # deksel als kaak
    j.box(-5, 5, Y(5.6), Y(8.6), -3.5, 3.5, WD_D)
    j.box(-5.2, 5.2, Y(7.4), Y(8.0), -3.7, 3.7, GOLD)
    for x in range(-4, 5, 2):
        j.box(x, x + 0.8, Y(4.8), Y(5.8), -3.4, -2.6, "#fff6e0")
    b.capsule((0, Y(5.2), -2), (0, Y(3.6), -6), 1.0, PU, r2=0.6)  # tong
    eyes(j, 0, 7, -3.6, "#ffd23a", sp=2.0, w=1.0, h=0.7, glow=True)


@mon
def GlassWing(m):
    b = m["Body"]
    G, G_D = "#5a7a2a", "#3a5a1a"
    b.capsule((0, Y(6), -3), (0, Y(6), 5), 1.6, G, r2=1.0, fn=lambda t, a, bb, c: G_D if int(t * 8) % 2 else G)
    b.ellipsoid(0, Y(6.4), -4.2, 1.8, Y(1.6), 1.8, G)
    eyes(b, 0, 6.8, -5.8, "#ffd23a", sp=1.0, w=0.8, h=0.8, glow=True)
    for sx, nm in ((-1, "WingL"), (1, "WingR")):
        w = m[nm]
        w.tri((sx * 1, Y(7.5), -2), (sx * 11, Y(11), -4), (sx * 9, Y(7), 1), "#a0c8ff", fn=lambda u, v: "#d0e4ff" if v > 0.5 else "#8aa8ff")
        w.tri((sx * 1, Y(7), 0), (sx * 9, Y(5), 3), (sx * 6, Y(3.5), 5), "#a0c8ff", fn=lambda u, v: "#c0a0ff" if v > 0.5 else "#8aa8ff")
    for i, z in enumerate((-2, 0.5)):
        for sx, sd in ((-1, "L"), (1, "R")):
            g = m["Leg" + ("F" if i == 0 else "B") + sd]
            g.capsule((sx * 1.2, Y(5), z), (sx * 3, Y(0.3), z - 0.5), 0.35, G_D)


@mon
def ShroomElder(m):
    b = m["Body"]
    ST, MOSS, CAP, CAP_L, DOT = "#a8a4a0", "#7aa83a", "#7a3ac8", "#9a5ae8", "#e0b0ff"
    b.ellipsoid(0, Y(5), 0, 3.6, Y(5), 3.4, ST, fn=lambda nx, ny, nz: MOSS if ny > 0.2 and nx > 0.2 else ST)
    b.ellipsoid(0, Y(11), 0, 7.5, Y(2.8), 7.5, CAP, fn=lambda nx, ny, nz: DOT if ((nx * 4) % 1 < 0.2 and (nz * 4) % 1 < 0.2) else (CAP_L if ny > 0.5 else CAP))
    b.ellipsoid(0, Y(9.6), 0, 6.8, Y(0.8), 6.8, "#f0e6f8")
    eyes(b, 0, 6.8, -3.4, "#20102a", sp=1.1, w=0.9, h=0.9)
    b.box(-1.6, 1.6, Y(5.4), Y(5.9), -3.6, -3.2, "#5a5a5a")
    for k in range(3):  # kleine paddenstoeltjes
        x = [-4, 3.5, 5][k]
        b.cyl(x, 3, 0.4, 0, Y(2.5), "#f0e6f8")
        b.ellipsoid(x, Y(2.8), 3, 1.2, Y(0.6), 1.2, "#e070ff!")
    for sx, nm in ((-1, "ArmL"), (1, "ArmR")):
        m[nm].capsule((sx * 3.2, Y(6.5), 0), (sx * 5, Y(3.5), -1), 0.9, ST)
    for sx, nm in ((-1, "LegL"), (1, "LegR")):
        m[nm].box(sx * 1.6 - 1.1, sx * 1.6 + 1.1, 0, Y(1.5), -1.6, 1.2, "#8a8682")


@mon
def GeodeCrawler(m):
    hd, zf = quad(m, 1.0, ("#6a6670", "#8a8690", "#4a4650"), "#7a7680", "#5ce8ff", claw="#3a3640", ears="none", tail="stub", glow=True)
    b = m["Body"]
    for i, (x, z) in enumerate(((-1.5, -1), (1.2, 0.5), (0, 2.5), (-1, 4), (1.6, -2.5))):
        b.capsule((x, Y(9), z), (x * 1.3, Y(12 + (i % 2)), z + 0.4), 0.9, "#5ce8ff", r2=0.3)
    moss(b, {"#6a6670", "#8a8690"}, ["#7aa83a", "#5a8a2a"], chance=0.3, block=3)


@mon
def Shardback(m):
    hd, zf = quad(m, 1.2, ("#c8d0e8", "#e8eeff", "#9aa4c0"), "#e0e8f8", "#5ce8ff", claw="#7a86a0", ears="fox", tail="thin", tip="#9cf0ff", glow=True)
    b = m["Body"]
    for i in range(6):
        z = -3 + i * 1.8
        b.capsule((0, Y(9.6), z), ((i % 2 - 0.5) * 1.6, Y(13 + (i % 3)), z + 0.6), 1.0, "#9cf0ff", r2=0.3)


@mon
def RuneGolem(m):
    golem(m, 1.0, ("#6e6a5e", "#8e8a7c", "#4e4a42"), "#ff9a2a", "#ffb02a", fists="#7a766a")
    moss(m["Body"], {"#6e6a5e", "#8e8a7c"}, ["#7aa83a", "#5a8a2a"], chance=0.35, block=3)


@mon
def CrystalOrbit(m):
    b = m["Body"]
    b.ellipsoid(0, Y(9), 0, 3, Y(3), 3, "#c070ff!", fn=lambda nx, ny, nz: "#f0d0ff!" if ny > 0.4 else "#c070ff!")
    for i in range(18):
        a = i / 18 * math.tau
        b.ellipsoid(math.cos(a) * 7, Y(9 + math.sin(a) * 1.2), math.sin(a) * 7, 1.1, Y(1.1), 1.1, "#7a6a8a" if i % 3 else "#b070ff")
    for i in range(6):
        a = i / 6 * math.tau
        b.capsule((math.cos(a) * 10, Y(7 + (i % 3) * 2), math.sin(a) * 10), (math.cos(a) * 10.4, Y(10 + (i % 3) * 2), math.sin(a) * 10.4), 1.2, "#b070ff", r2=0.3)
    eyes(b, 0, 9.2, -3, "#2a0a40", sp=1.0, w=0.8, h=0.8)


# ================================================================ SUNNY DUNES
@mon
def Cacti(m):
    b = m["Body"]
    G, G_D, G_L = "#5ab83a", "#3a8a2a", "#7ad84a"
    b.ellipsoid(0, Y(5.5), 0, 3.2, Y(5.5), 3.0, G, fn=lambda nx, ny, nz: G_D if math.cos(math.atan2(nz, nx) * 6) > 0.7 else G)
    for sx, nm in ((-1, "ArmL"), (1, "ArmR")):
        a = m[nm]
        a.capsule((sx * 2.8, Y(6), 0), (sx * 4.6, Y(6), 0), 1.0, G)
        a.capsule((sx * 4.6, Y(6), 0), (sx * 4.6, Y(9), 0), 1.0, G_L)
    eyes(b, 0, 6.6, -3.0, "#ffe24a", sp=1.1, w=1.0, h=1.0, glow=True)
    b.box(-0.8, 0.8, Y(4.8), Y(5.2), -3.1, -2.8, "#1a3a10")
    b.ellipsoid(0, Y(11.2), 0, 1.6, Y(0.8), 1.6, "#ff6aa8")  # bloem
    b.ellipsoid(0, Y(11.6), 0, 0.6, Y(0.5), 0.6, "#ffe24a")
    b.cyl(0, 0, 3.6, 0, Y(1), "#e8c890")  # zandvoetje


@mon
def FennecFox(m):
    hd, zf = quad(m, 1.0, ("#f0b04a", "#ffd07a", "#c88a2a"), "#fff0d8", INKC, claw="#c88a2a", ears="fox", ear_col="#ffd8a0", tail="fluffy", tail_col="#f0b04a", tip="#5ce8ff")
    b = m["Body"]
    for sx in (-1, 1):  # extra grote oren
        b.tri((sx * 1.2, Y(hd[1] + 2), hd[2]), (sx * 3.6, Y(hd[1] + 2), hd[2]), (sx * 3.2, Y(hd[1] + 7.5), hd[2] + 0.4), "#f0b04a", thick=2)
        b.tri((sx * 1.8, Y(hd[1] + 2.4), hd[2] - 0.4), (sx * 3.0, Y(hd[1] + 2.4), hd[2] - 0.4), (sx * 2.9, Y(hd[1] + 6), hd[2] - 0.2), "#ffd8e0")
    b.cyl(0, hd[2] + 1, 2.4, Y(hd[1] - 2.8), Y(hd[1] - 1.6), "#e8303a", inner=1.2)  # sjaaltje


@mon
def SandStinger(m):
    b = m["Body"]
    S, S_D, GOLD = "#7a4a2a", "#5a3420", "#f2b81a"
    b.ellipsoid(0, Y(3), 0, 3.4, Y(1.8), 4.4, S, fn=lambda nx, ny, nz: GOLD if ny > 0.5 and (nz * 3) % 1 < 0.3 else S)
    eyes(b, 0, 3.6, -4.4, "#5ce8ff", sp=1.0, w=0.8, h=0.7, glow=True)
    t = m["Tail"]
    t.capsule((0, Y(3.5), 4), (0, Y(8), 6), 1.0, GOLD)
    t.capsule((0, Y(8), 6), (0, Y(10.5), 3.5), 0.9, S)
    t.capsule((0, Y(10.5), 3.5), (0, Y(9), 1.5), 0.6, GOLD, r2=0.2)
    for sx, nm in ((-1, "ArmL"), (1, "ArmR")):
        a = m[nm]
        a.capsule((sx * 2.5, Y(3), -3), (sx * 4.5, Y(3.2), -6), 0.8, S)
        a.box(sx * 4.5 - 1.4, sx * 4.5 + 1.4, Y(2.4), Y(4.4), -8.4, -6, GOLD)
    for i, z in enumerate((-1.5, 1.5)):
        for sx, sd in ((-1, "L"), (1, "R")):
            m["Leg" + ("F" if i == 0 else "B") + sd].capsule((sx * 2.6, Y(2.4), z), (sx * 5, Y(0.2), z), 0.45, S_D)


@mon
def SandWorm(m):
    serpent(m, 1.0, ("#d8402a", "#f06040", "#a82a1a"), "#f2c060", "#ffe24a", glow=True, segs=3)
    b = m["Body"]
    for sx in (-1, 1):
        for k in range(3):
            b.box(sx * 1.2 - 0.3, sx * 1.2 + 0.3, Y(10.4 + k * 0.6), Y(11 + k * 0.6), -5.2, -4.6, "#fff6e0")


@mon
def CaravanCamel(m):
    hd, zf = quad(m, 1.1, ("#e0a850", "#f0c070", "#b88030"), "#f6e0b0", INKC, ears="small", tail="thin", neck=True, long=1.1)
    b = m["Body"]
    b.ellipsoid(0, Y(11.2), 1, 2.4, Y(2.0), 2.6, "#e0a850")  # bult
    b.box(-3.8, 3.8, Y(8.4), Y(10), -3, 4, "#c8302a")  # kleed
    b.box(-3.9, 3.9, Y(8.0), Y(8.4), -3.1, 4.1, "#f2c23a")
    for sx in (-1, 1):  # zadeltassen met cactusje
        b.box(sx * 4 - 1, sx * 4 + 1, Y(6.8), Y(9), -1, 2, "#7a4a2a")
    b.cyl(0, 1, 1.0, Y(12.6), Y(15), "#5ab83a")


@mon
def DuneSerpent(m):
    serpent(m, 1.1, ("#f0d8a8", "#fff0c8", "#d0b080"), "#fff6e0", "#5ce8ff", glow=True, crest="#f2b81a", segs=3)
    for i in range(3):
        moss(m["Tail" + str(i + 1)], {"#f0d8a8", "#d0b080"}, ["#5ce8ff", "#f2b81a"], chance=0.15, block=3)


@mon
def CactusGolem(m):
    b = golem(m, 1.1, ("#c89050", "#e0b070", "#a87040"), "#ffb02a", "#ffe24a", fists="#d0a060", glow_core=False)
    for k, (x, z) in enumerate(((-3, -1), (2.5, 0), (0, 1.5))):
        b.capsule((x, Y(18.5), z), (x, Y(21 + k), z), 0.9, "#5ab83a")
    moss(b, {"#c89050", "#e0b070"}, ["#5ab83a", "#3a8a2a"], chance=0.2, block=3)


@mon
def SunHawk(m):
    bird(m, 1.2, ("#f0a030", "#ffc860", "#c87818"), "#fff0d0", ("#f07020", "#ffd040", "#c84a10"), "#f2c23a", INKC, crest="#ffd040", tail="#e85a10")


@mon
def BoneDrake(m):
    dragon(m, 1.1, ("#f0e6d0", "#fff8ec", "#d0c4a8"), "#fff8ec", ("#f07a2a", "#d0c4a8"), "#d0c4a8", "#ff9a2a", spikes_col="#f07a2a", tail_tip="#f07a2a")
    b = m["Body"]
    for i in range(4):  # ribben
        b.box(-3.7, 3.7, Y(5.8 + i * 0.9), Y(6.2 + i * 0.9), -2 + i * 0.4, -1.5 + i * 0.4, "#c8bc9e")


# ================================================================ FROSTY PEAKS
@mon
def PenguinKing(m):
    bird(m, 1.0, ("#1e2a44", "#2e3a58", "#141c30"), "#f6f8ff", ("#1e2a44", "#2e3a58", "#141c30"), "#ffb01a", INKC)
    b = m["Body"]
    b.cyl(0, -1, 2.6, Y(13.2), Y(14.4), "#f2c23a", inner=1.6)  # kroontje
    for i in range(5):
        a = i / 5 * math.tau
        b.box(math.cos(a) * 2 - 0.4, math.cos(a) * 2 + 0.4, Y(14.4), Y(15.2), -1 + math.sin(a) * 2 - 0.4, -1 + math.sin(a) * 2 + 0.4, "#f2c23a")
    b.cyl(0, -0.5, 3.2, Y(8.6), Y(9.6), "#f2b81a", inner=2.2)  # sjaal
    for i in range(3):
        b.capsule((3 + i * 0.8, Y(9 + i), 1), (4 + i * 0.8, Y(11.5 + i), 1.5), 0.6, "#9cf0ff", r2=0.2)


@mon
def SnowOwl(m):
    bird(m, 1.0, ("#d8dcf8", "#f4f6ff", "#a8acd8"), "#ffffff", ("#8a7ae8", "#c8c0ff", "#5a4ac0"), "#f2b81a", "#5ce8ff", glow=True, crest="#9cf0ff")


@mon
def FrostSpider(m):
    spider(m, 1.0, ("#a8c8f0", "#d0e4ff", "#7a9ac8"), "#5ce8ff", "#5ce8ff", "#c8dcff")
    b = m["Body"]
    for i in range(4):
        b.capsule(((i - 1.5) * 1.6, Y(10), 4 + (i % 2)), ((i - 1.5) * 1.9, Y(13), 4.5 + (i % 2)), 0.8, "#9cf0ff", r2=0.2)


@mon
def FrostWolf(m):
    quad(m, 1.15, ("#eef2ff", "#ffffff", "#c8d0e8"), "#ffffff", "#5ce8ff", claw="#a8b0c8", ears="fox", tail="fluffy", tail_col="#d8e4ff", tip="#5ce8ff", glow=True)
    b = m["Body"]
    for i in range(3):
        b.capsule((0, Y(9.6), -2 + i * 2), ((i - 1) * 1.2, Y(12), -1.5 + i * 2), 0.8, "#9cf0ff", r2=0.2)


@mon
def IceStag(m):
    hd, zf = quad(m, 1.15, ("#8a9ae8", "#b0c0ff", "#5a6ac0"), "#e8ecff", "#5ce8ff", claw="#3a4a90", ears="small", tail="stub", neck=True, glow=True, long=1.05)
    b = m["Body"]
    for sx in (-1, 1):  # ijsgewei
        base = (sx * 1.2, Y(hd[1] + 1.6), hd[2] + 0.5)
        tip = (sx * 4.5, Y(hd[1] + 7), hd[2] + 1)
        b.capsule(base, tip, 0.5, "#9cf0ff", r2=0.3)
        for k in range(3):
            p = (base[0] + (tip[0] - base[0]) * (0.35 + k * 0.22), Y(hd[1] + 2.5 + k * 1.6), hd[2] + 0.7)
            b.capsule(p, (p[0] + sx * 0.6, p[1] + 5, p[2] - 1.2), 0.35, "#9cf0ff", r2=0.15)


@mon
def PolarBear(m):
    hd, zf = quad(m, 1.3, ("#f4f6ff", "#ffffff", "#d0d6ee"), "#ffffff", INKC, claw="#5a6070", ears="round", tail="stub", long=1.05)
    b = m["Body"]
    for i in range(4):
        b.capsule(((i - 1.5) * 1.5, Y(11.5), -1 + i), ((i - 1.5) * 1.8, Y(14), -0.5 + i), 0.9, "#9cf0ff", r2=0.3)


@mon
def IceGolem(m):
    b = golem(m, 1.1, ("#7aaae8", "#a8d0ff", "#4a7ac0"), "#9cf0ff", "#5ce8ff", fists="#9cc8ff")
    for k, x in enumerate((-4, -1.5, 1.5, 4)):
        b.capsule((x, Y(17.5), 0), (x * 1.2, Y(21 + k % 2), 0.5), 1.0, "#9cf0ff", r2=0.3)


@mon
def Yeti(m):
    b = golem(m, 1.2, ("#f0f2ff", "#ffffff", "#c8d0e8"), "#5ce8ff", "#5ce8ff", head_col="#f0f2ff", fists="#9cc8ff", glow_core=False)
    for sx in (-1, 1):
        b.capsule((sx * 2, Y(19.6 * 1.2 / 1.2 * 1.0 + 3.5), -0.5), (sx * 3.4, Y(26), 0), 0.7, "#9cf0ff", r2=0.2)  # ijshoorns
    b.box(-1.2, 1.2, Y(19.6), Y(20.2), -3.1, -2.8, "#2a3a5a")


@mon
def FrostDrake(m):
    dragon(m, 1.1, ("#7aa0f0", "#a8c8ff", "#4a6ac8"), "#e8f0ff", ("#9cd8ff", "#4a6ac8"), "#e8f0ff", "#5ce8ff", spikes_col="#9cf0ff", tail_tip="#9cf0ff")


# ================================================================ LAVA LAND
LAVA_FN = lambda base: (lambda nx, ny, nz: "#ff7a1a!" if abs(math.sin(nx * 8 + nz * 6 + ny * 3)) < 0.12 else base)


@mon
def LavaJelly(m):
    b = m["Body"]
    b.ellipsoid(0, Y(9), 0, 4.4, Y(3), 4.4, "#3a2a2a", fn=LAVA_FN("#3a2a2a"))
    eyes(b, 0, 9, -4.2, "#ffb02a", sp=1.4, w=1.0, h=0.8, glow=True)
    for i in range(6):
        a = i / 6 * math.tau
        t = m["Tail" + str(i + 1)]
        t.capsule((math.cos(a) * 2.6, Y(6.5), math.sin(a) * 2.6), (math.cos(a) * 3.4, Y(1.5), math.sin(a) * 3.4), 0.6, "#ff8a2a!", r2=0.3)


@mon
def EmberBat(m):
    b = m["Body"]
    b.ellipsoid(0, Y(5), 0, 2.8, Y(2.8), 2.6, "#3a2a2a", fn=LAVA_FN("#3a2a2a"))
    eyes(b, 0, 5.4, -2.6, "#ffb02a", sp=1.0, w=0.8, h=0.7, glow=True)
    for sx in (-1, 1):
        b.tri((sx * 0.8, Y(7.2), 0), (sx * 2.2, Y(7.2), 0), (sx * 1.8, Y(9.6), 0.3), "#2a1e1e", thick=2)
    for sx, nm in ((-1, "WingL"), (1, "WingR")):
        w = m[nm]
        w.tri((sx * 2.2, Y(6), 0), (sx * 10, Y(9), 0.5), (sx * 8.5, Y(2.5), 1), "#e0401a", fn=lambda u, v: "#2a1e1e" if (u * 4) % 1 < 0.14 else ("#ff9a2a" if v < 0.3 else "#e0401a"))


@mon
def EmberSpirit(m):
    b = m["Body"]
    b.ellipsoid(0, Y(7), 0, 3.4, Y(3.6), 3.2, "#3a2a2a", fn=LAVA_FN("#3a2a2a"))
    eyes(b, 0, 7.6, -3.1, "#ffd23a", sp=1.1, w=0.9, h=0.8, glow=True)
    for i in range(16):  # vuurring
        a = i / 16 * math.tau
        b.ellipsoid(math.cos(a) * 6, Y(6 + math.sin(a * 2) * 0.8), math.sin(a) * 6, 0.9, Y(0.9), 0.9, "#ff9a2a!" if i % 2 else "#ffd23a!")


@mon
def LavaTurtle(m):
    hd, zf = quad(m, 1.05, ("#4a3a30", "#6a5040", "#2e2420"), "#d08040", "#ffb02a", claw="#2e2420", ears="none", tail="stub", glow=True)
    b = m["Body"]
    b.ellipsoid(0, Y(9), 1, 5, Y(3.4), 6.6, "#3a2a2a", fn=LAVA_FN("#3a2a2a"))
    for i in range(5):
        z = -3 + i * 1.8
        b.capsule((0, Y(12), z), (0, Y(14.5 - (i % 2)), z + 0.4), 0.9, "#ff9a2a!", r2=0.3)


@mon
def FlameStag(m):
    hd, zf = quad(m, 1.15, ("#3a2a2a", "#5a4038", "#241a1a"), "#6a4a3a", "#ffb02a", claw="#241a1a", ears="small", tail="stub", neck=True, glow=True)
    b = m["Body"]
    for sx in (-1, 1):
        base = (sx * 1.2, Y(hd[1] + 1.6), hd[2] + 0.5)
        tip = (sx * 4.5, Y(hd[1] + 7), hd[2] + 1)
        b.capsule(base, tip, 0.5, "#ff9a2a!", r2=0.3)
        for k in range(3):
            p = (base[0] + (tip[0] - base[0]) * (0.35 + k * 0.22), Y(hd[1] + 2.5 + k * 1.6), hd[2] + 0.7)
            b.capsule(p, (p[0] + sx * 0.6, p[1] + 5, p[2] - 1.2), 0.35, "#ffd23a!", r2=0.15)
    texture(b, "#3a2a2a", ["#ff7a1a!"], chance=0.08, block=2)


@mon
def LavaRhino(m):
    hd, zf = quad(m, 1.3, ("#3a2e2e", "#544444", "#241c1c"), "#4a3a3a", "#ffb02a", claw="#241c1c", ears="small", tail="stub", glow=True, long=1.05)
    b = m["Body"]
    b.capsule((0, Y(hd[1] - 0.6), zf - 2.4), (0, Y(hd[1] + 3.2), zf - 3.0), 1.0, "#ff9a2a", r2=0.2)  # hoorn
    b.capsule((0, Y(hd[1] + 0.8), zf - 0.6), (0, Y(hd[1] + 2.6), zf - 0.8), 0.6, "#ffd23a", r2=0.2)
    texture(b, "#3a2e2e", ["#ff7a1a!"], chance=0.07, block=2)


@mon
def LavaSerpent(m):
    serpent(m, 1.2, ("#3a2a2a", "#5a4038", "#241a1a"), "#ff9a2a", "#ffd23a", glow=True, crest="#ff7a1a", segs=4)
    for i in range(4):
        texture(m["Tail" + str(i + 1)], "#3a2a2a", ["#ff7a1a!"], chance=0.12, block=2)


@mon
def MagmaGolem(m):
    b = golem(m, 1.2, ("#3a2e2e", "#544444", "#241c1c"), "#ff7a1a", "#ffd23a", fists="#4a3a3a")
    for v in m.p.values():
        texture(v, "#3a2e2e", ["#ff7a1a!"], chance=0.1, block=2)
    for k, x in enumerate((-4, 0, 4)):
        b.capsule((x, Y(20.5), 0), (x, Y(23.5 + k % 2), 0.3), 1.0, "#ff9a2a!", r2=0.3)


@mon
def Phoenix(m):
    bird(m, 1.3, ("#e8401a", "#ff7a2a", "#a82a10"), "#ffd040", ("#ff6a1a", "#ffd040", "#c8300a"), "#ffd040", "#ffd23a", glow=True, crest="#ffd23a!", tail="#ff9a2a")
    for nm in ("WingL", "WingR"):
        texture(m[nm], "#ff6a1a", ["#ffd23a!"], chance=0.15, block=2)


# ================================================================ CANDY CASTLE
@mon
def CandySnail(m):
    b = m["Body"]
    b.capsule((0, Y(1.5), -5), (0, Y(1.5), 4), 1.6, "#fff0f4")
    b.ellipsoid(0, Y(3.6), -5, 1.8, Y(2), 1.8, "#fff0f4")
    eyes(b, 0, 4, -6.6, INKC, sp=0.8, w=0.6, h=0.7)
    for sx in (-1, 1):
        b.capsule((sx * 0.8, Y(5), -5), (sx * 1.4, Y(8), -5.5), 0.3, "#fff0f4")
        b.ellipsoid(sx * 1.4, Y(8.2), -5.5, 0.6, Y(0.6), 0.6, "#ff6aa8")
    b.ellipsoid(0, Y(6), 1, 1.8, Y(4.2), 4.2, "#ff4a8a",
                fn=lambda nx, ny, nz: "#ffffff" if math.sin(math.atan2(ny, nz) * 4 + math.hypot(ny, nz) * 6) > 0.4 else "#ff4a8a")


@mon
def CupcakeOcto(m):
    b = m["Body"]
    b.ellipsoid(0, Y(6), 0, 4, Y(3.4), 4, "#ff5ab0")
    b.ellipsoid(0, Y(9), 0, 4.2, Y(1.6), 4.2, "#fff4f8")  # glazuur
    b.ellipsoid(0, Y(10.8), 0, 1.0, Y(1.0), 1.0, "#e8202a")  # kers
    eyes(b, 0, 6.4, -3.9, INKC, sp=1.3, w=1.0, h=1.0)
    for i in range(6):
        a = i / 6 * math.tau + 0.5
        t = m["Tail" + str(i + 1)]
        t.capsule((math.cos(a) * 3, Y(3.4), math.sin(a) * 3), (math.cos(a) * 6.5, Y(0.6), math.sin(a) * 6.5), 0.9, "#ff5ab0", r2=0.6)


@mon
def CupcakeSpider(m):
    def top(b):
        b.cyl(0, 4, 4.4, Y(4), Y(8), "#c88a5a")
        b.ellipsoid(0, Y(9), 4, 5, Y(2.4), 5, "#fff4f8", fn=lambda nx, ny, nz: "#ff8ac8" if (nx * 5) % 1 < 0.15 else "#fff4f8")
        b.ellipsoid(0, Y(11.6), 4, 1.1, Y(1.1), 1.1, "#e8202a")
    spider(m, 1.0, ("#4a2a3a", "#6a4a5a", "#2a1a2a"), "#c070ff", "#ff5ab0", "#ff8ad0", top=top)


@mon
def RainbowBird(m):
    bird(m, 1.0, ("#ff5ab0", "#ff8ad0", "#d03a8a"), "#fff4f8", ("#ff6a4a", "#5ad0ff", "#ffd23a"), "#ffd23a", INKC, crest="#ffd23a", tail="#5ad0ff")
    for nm in ("WingL", "WingR"):
        texture(m[nm], "#ff6a4a", ["#ffd23a", "#7ad84a", "#5ad0ff", "#a070ff"], chance=0.6, block=3)


@mon
def CandyReindeer(m):
    hd, zf = quad(m, 1.1, ("#fff4f0", "#ffffff", "#e8d8d0"), "#ffe4ec", INKC, leg="#e8d8d0", paw="#ff5ab0", claw="#ff5ab0", ears="small", tail="stub", neck=True)
    b = m["Body"]
    for sx in (-1, 1):
        base = (sx * 1.2, Y(hd[1] + 1.6), hd[2] + 0.5)
        tip = (sx * 4.2, Y(hd[1] + 6.5), hd[2] + 1)
        b.capsule(base, tip, 0.5, "#ff4a6a", r2=0.4, fn=lambda t, a, bb, c: "#ffffff" if int(t * 8) % 2 else "#ff4a6a")
    b.box(-0.7, 0.7, Y(hd[1] - 0.3), Y(hd[1] + 0.5), zf - 2.1, zf - 1.5, "#ff2a3a")  # rode neus
    b.cyl(0, hd[2] + 1, 2.6, Y(hd[1] - 2.8), Y(hd[1] - 1.8), "#ff5ab0", inner=1.4)
    texture(b, "#fff4f0", ["#ff8ac8", "#ffd23a", "#8ad0ff"], chance=0.06, block=2)


@mon
def CandyShark(m):
    b = m["Body"]
    PK, PK_D, WH = "#ff4a8a", "#d02a6a", "#ffffff"
    b.ellipsoid(0, Y(6), 0, 3.6, Y(3), 8, PK, fn=lambda nx, ny, nz: WH if ny < -0.4 else (WH if (nz * 4) % 1 < 0.18 else PK))
    eyes(b, 0, 6.6, -6.6, INKC, sp=2.0, w=0.9, h=0.9)
    for x in range(-2, 3):
        b.box(x - 0.3, x + 0.3, Y(4.4), Y(5.2), -7.6, -7.0, WH)
    b.tri((0, Y(8.6), -1), (0, Y(8.6), 3), (0, Y(12.5), 2.5), PK_D, thick=2)  # vin
    t = m["Tail"]
    t.tri((0, Y(6), 7.5), (0, Y(10.5), 11), (0, Y(2), 11), PK, fn=lambda u, v: WH if (u * 4) % 1 < 0.25 else PK, thick=2)
    for sx, nm in ((-1, "WingL"), (1, "WingR")):  # zijvinnen
        m[nm].tri((sx * 3, Y(5), -1), (sx * 6.5, Y(3), 1), (sx * 3, Y(5), 2), PK_D, thick=2)


@mon
def CandyUnicorn(m):
    hd, zf = quad(m, 1.15, ("#fff0fa", "#ffffff", "#e8d0ea"), "#fff8fc", INKC, leg="#e8d0ea", paw="#c070ff", claw="#c070ff", ears="small",
                  tail="fluffy", tail_col="#a070ff", tip="#5ad0ff", neck=True)
    b = m["Body"]
    b.capsule((0, Y(hd[1] + 1.8), hd[2] - 1), (0, Y(hd[1] + 6), hd[2] - 2), 0.7, "#ffd23a", r2=0.15)  # hoorn
    for i in range(5):  # manen
        b.ellipsoid(0, Y(hd[1] + 1 - i * 0.9), hd[2] + 2.2 + i * 1.1, 1.2, Y(1.2), 1.3, ["#ff5ab0", "#a070ff", "#5ad0ff"][i % 3])
    b.box(-0.6, 0.6, Y(hd[1] + 2.4), Y(hd[1] + 3.2), hd[2] + 0.5, hd[2] + 1.2, "#ffd23a")


@mon
def ChocoGolem(m):
    b = golem(m, 1.15, ("#6a3a24", "#8a5034", "#4a2818"), "#ff5ab0", "#ff5ab0", fists="#ff8ac8")
    b.ellipsoid(0, Y(13), -3.2, 2.6, Y(2.6), 0.6, "#ffffff", fn=lambda nx, ny, nz: "#ff2a5a" if math.sin(math.atan2(ny, nx) * 4) > 0 else "#ffffff")
    b.cyl(0, -0.4, 2.0, Y(19.8 * 1.15), Y(20.6 * 1.15), "#f2c23a", inner=1.2)  # kroontje
    for v in m.p.values():
        texture(v, "#6a3a24", ["#ff8ac8", "#fff4f8"], chance=0.08, block=2)


@mon
def CandyDragon(m):
    dragon(m, 1.1, ("#ff5ab0", "#ff8ad0", "#d03a8a"), "#fff4f8", ("#ffd0e8", "#ff5ab0"), "#ffd23a", INKC, glow=False, spikes_col="#ffd23a", tail_tip="#ffd23a")
    b = m["Body"]
    texture(b, "#ff5ab0", ["#ffffff", "#ffd23a", "#8ad0ff"], chance=0.06, block=2)
