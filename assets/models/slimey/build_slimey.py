# Bouwt Slimey (Common, Pumpkin Town) als brick-built model in Blender.
# Draaien in Blender: exec(open(r"<pad>/build_slimey.py").read())
# Eenheden: 1 = 1 stud-pitch, plate = 0.4. Front = -Y.
import bpy, bmesh, random, math
from mathutils import Matrix, Vector

random.seed(11)
PLATE = 0.4
SIZES = [12, 12, 11, 11, 10, 10, 9, 9] + [8] * 12 + [7, 7, 6, 5, 4]
L = len(SIZES)
TOP = L * PLATE
BODY_HW = 4.0  # halve breedte van het lijf (8 studs)

COLS = {  # sRGB
    "Slime_0": (0.60, 1.00, 0.18),  # highlight
    "Slime_1": (0.24, 1.00, 0.00),  # basis neon lime
    "Slime_2": (0.04, 0.84, 0.00),  # mid
    "Slime_3": (0.01, 0.52, 0.00),  # schaduw
}


def clear():
    for o in list(bpy.data.objects):
        if o.name.startswith("Slimey"):
            bpy.data.objects.remove(o, do_unlink=True)
    for m in list(bpy.data.meshes):
        if m.users == 0:
            bpy.data.meshes.remove(m)


def principled(m):
    m.use_nodes = True
    return next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")


def set_input(b, names, val):
    for nm in names:
        if nm in b.inputs:
            b.inputs[nm].default_value = val
            return


def make_mat(name, col, rough=0.14, trans=0.08, sss=0.12, coat=0.3):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    b = principled(m)
    b.inputs["Base Color"].default_value = (*[c ** 2.2 for c in col], 1)
    b.inputs["Roughness"].default_value = rough
    set_input(b, ("Transmission Weight", "Transmission"), trans)
    set_input(b, ("Subsurface Weight", "Subsurface"), sss)
    set_input(b, ("Coat Weight", "Clearcoat"), coat)
    m.diffuse_color = (*[c ** 2.2 for c in col], 1)
    return m


def new_obj(name, mats):
    me = bpy.data.meshes.new(name)
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    for m in mats:
        me.materials.append(m)
    return ob


def box(bm, x0, x1, y0, y1, z0, z1, mi):
    vs = [bm.verts.new(v) for v in [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0),
                                    (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]]
    for f in [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]:
        bm.faces.new([vs[i] for i in f]).material_index = mi


def stud(bm, x, y, z, mi, r=0.3):
    res = bmesh.ops.create_cone(bm, cap_ends=True, segments=12, radius1=r, radius2=r, depth=0.17,
                                matrix=Matrix.Translation((x, y, z + 0.085)))
    for f in {f for v in res["verts"] for f in v.link_faces}:
        f.material_index = mi
        f.smooth = True


# ---------- lijf ----------
def cells_for(n):
    off = -n / 2 + 0.5
    h = n / 2 - 0.5
    cut = 0 if n < 6 else (1 if n < 10 else 2)
    s = set()
    for i in range(n):
        for j in range(n):
            x, y = off + i, off + j
            if (h - abs(x)) + (h - abs(y)) < cut:
                continue
            s.add((round(x * 2), round(y * 2)))
    return s


def build_body(mats):
    layers = [cells_for(n) for n in SIZES]

    def occ(l, k):
        return 0 <= l < L and k in layers[l]

    def exposed(l, k):
        if not occ(l + 1, k) or (l > 0 and not occ(l - 1, k)):
            return True
        return any(not occ(l, (k[0] + a, k[1] + b)) for a, b in ((2, 0), (-2, 0), (0, 2), (0, -2)))

    bricks = []
    for l, cs in enumerate(layers):
        left = set(cs)
        horiz = l % 2 == 0
        for k in sorted(cs, key=lambda k: (k[1], k[0]) if horiz else (k[0], k[1])):
            if k not in left:
                continue
            ln = random.choice([2, 3, 4, 4])
            wid = random.choice([1, 2, 2])
            cells, base = [], None
            for w in range(wid):
                row = []
                for t in range(ln):
                    kk = (k[0] + 2 * t, k[1] + 2 * w) if horiz else (k[0] + 2 * w, k[1] + 2 * t)
                    if kk in left:
                        row.append(kk)
                    else:
                        break
                if base is None:
                    base = len(row)
                if len(row) < base:
                    break
                cells += row[:base]
            cells = cells or [k]
            for c in cells:
                left.discard(c)
            if any(exposed(l, c) for c in cells):
                bricks.append((l, cells))

    body = new_obj("SlimeyBody", mats)
    studs = new_obj("SlimeyStuds", mats)
    bm, bs = bmesh.new(), bmesh.new()
    G = 0.015
    for l, cells in bricks:
        xs = [c[0] / 2 for c in cells]
        ys = [c[1] / 2 for c in cells]
        r = random.random()
        if l >= L - 4:
            si = 0 if r < 0.6 else 1
        elif l <= 1:
            si = 2 if r < 0.6 else 3
        else:
            si = 1 if r < 0.82 else (0 if r < 0.9 else 2)
        z1 = (l + 1) * PLATE
        box(bm, min(xs) - 0.5 + G, max(xs) + 0.5 - G, min(ys) - 0.5 + G, max(ys) + 0.5 - G, l * PLATE, z1, si)
        for c in cells:
            if not occ(l + 1, c):
                stud(bs, c[0] / 2, c[1] / 2, z1, si)
    bm.to_mesh(body.data)
    bs.to_mesh(studs.data)
    bm.free()
    bs.free()
    bev = body.modifiers.new("Bevel", "BEVEL")
    bev.width, bev.segments, bev.limit_method = 0.035, 2, "ANGLE"
    return len(bricks)


# ---------- drips ----------
def drip(bm, face, u, z_top, length, mi, out=0.6, w=0.94):
    """Drip op een zijvlak. face: (normaal_x, normaal_y). u = positie langs het vlak."""
    nx, ny = face
    tx, ty = -ny, nx  # richting langs het vlak
    z_bot = z_top - length
    # balk van het oppervlak naar buiten
    a, b = BODY_HW - 0.05, BODY_HW + out
    cx0, cx1 = u - w / 2, u + w / 2
    corners = []
    for d in (a, b):
        for s in (cx0, cx1):
            corners.append((nx * d + tx * s, ny * d + ty * s))
    xs = [c[0] for c in corners]
    ys = [c[1] for c in corners]
    box(bm, min(xs), max(xs), min(ys), max(ys), z_bot + w / 2, z_top, mi)
    # ronde onderkant: cilinder met as loodrecht op het vlak
    depth = b - a
    mid = (a + b) / 2
    rot = Matrix.Rotation(math.radians(90), 4, "X") if ny != 0 else Matrix.Rotation(math.radians(90), 4, "Y")
    loc = Vector((nx * mid + tx * u, ny * mid + ty * u, z_bot + w / 2))
    res = bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=w / 2, radius2=w / 2, depth=depth,
                                matrix=Matrix.Translation(loc) @ rot)
    for f in {f for v in res["verts"] for f in v.link_faces}:
        f.material_index = mi
        f.smooth = True


def build_drips(mats):
    ob = new_obj("SlimeyDrips", mats)
    bm = bmesh.new()
    lip_z = 5.6
    for face in ((0, -1), (0, 1), (1, 0), (-1, 0)):
        front = face == (0, -1)
        nx, ny = face
        tx, ty = -ny, nx
        # rand (lip) waar de drips aan hangen
        a, b = BODY_HW - 0.05, BODY_HW + 0.6
        z_top = lip_z if front else 3.2 + random.choice([1.2, 1.6])
        c = [(nx * d + tx * s, ny * d + ty * s) for d in (a, b) for s in (-3.5, 3.5)]
        xs = [p[0] for p in c]
        ys = [p[1] for p in c]
        if front:  # alleen vooraan een rand; zijkanten krijgen losse drips
            box(bm, min(xs), max(xs), min(ys), max(ys), z_top - 0.4, z_top, 0)
        for u in range(-3, 4):
            if front:
                length = random.choice([0.9, 1.3, 1.7, 2.2])
            else:
                if random.random() < 0.45:
                    continue
                length = random.choice([0.9, 1.3])
            drip(bm, face, u, z_top - 0.3, length, 0)
    bm.to_mesh(ob.data)
    bm.free()
    bev = ob.modifiers.new("Bevel", "BEVEL")
    bev.width, bev.segments, bev.limit_method = 0.03, 2, "ANGLE"


# ---------- koepel, ogen, plas ----------
def build_dome(mat):
    ob = new_obj("SlimeyDome", [mat])
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=32, v_segments=16, radius=2.3)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < -0.01], context="VERTS")
    for v in bm.verts:
        v.co.z *= 0.5
    for f in bm.faces:
        f.smooth = True
    bm.to_mesh(ob.data)
    bm.free()
    ob.location = (0, 0, TOP - 0.05)


def build_eyes(black, white, socket):
    ob = new_obj("SlimeyEyes", [black, white, socket])
    bm = bmesh.new()
    for sx in (-1, 1):
        x, z = 1.8 * sx, 7.1
        box(bm, x - 1.3, x + 1.3, -BODY_HW - 0.12, -BODY_HW + 0.02, z - 1.3, z + 1.3, 2)
        res = bmesh.ops.create_uvsphere(bm, u_segments=24, v_segments=16, radius=1.12,
                                        matrix=Matrix.Translation((x, -BODY_HW - 0.05, z)) @ Matrix.Scale(0.55, 4, (0, 1, 0)))
        for f in {f for v in res["verts"] for f in v.link_faces}:
            f.material_index = 0
            f.smooth = True
        for (dx, dz, r) in ((-0.38, 0.38, 0.26), (0.32, -0.36, 0.12)):
            res = bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=8, radius=r,
                                            matrix=Matrix.Translation((x + dx, -BODY_HW - 0.64, z + dz)) @ Matrix.Scale(0.5, 4, (0, 1, 0)))
            for f in {f for v in res["verts"] for f in v.link_faces}:
                f.material_index = 1
                f.smooth = True
    bm.to_mesh(ob.data)
    bm.free()


def build_puddle(mats):
    ob = new_obj("SlimeyPuddle", mats)
    bm = bmesh.new()
    n = 16
    for i in range(n):
        ang = i / n * math.tau + random.uniform(-0.12, 0.12)
        big = random.random() < 0.4
        r = 1.0 if big else 0.5
        dist = 6.3 + random.uniform(0.0, 0.9) + r * 0.3
        x, y = math.cos(ang) * dist, math.sin(ang) * dist
        mi = random.choice([0, 0, 1])
        res = bmesh.ops.create_cone(bm, cap_ends=True, segments=20, radius1=r, radius2=r, depth=0.4,
                                    matrix=Matrix.Translation((x, y, 0.2)))
        for f in {f for v in res["verts"] for f in v.link_faces}:
            f.material_index = mi
            f.smooth = True
        stud(bm, x, y, 0.4, mi, r=0.3 if not big else 0.45)
    bm.to_mesh(ob.data)
    bm.free()


def build():
    clear()
    mats = [make_mat(n, c) for n, c in COLS.items()]
    dome = make_mat("Slime_Dome", (0.55, 1.0, 0.35), rough=0.08, trans=0.55, sss=0.3)
    black = make_mat("Eye_Black", (0.01, 0.01, 0.01), rough=0.04, trans=0, sss=0, coat=1.0)
    white = make_mat("Eye_White", (1, 1, 1), rough=0.2, trans=0, sss=0)
    nb = build_body(mats)
    build_drips(mats)
    build_dome(dome)
    build_eyes(black, white, mats[3])
    build_puddle([make_mat("Slime_Puddle", (0.55, 1.0, 0.3), rough=0.1, trans=0.45), mats[1]])
    print("Slimey gebouwd:", nb, "bricks, hoogte", round(TOP + 1.1, 2))


if not globals().get("SLIMEY_NO_BUILD"):
    build()
