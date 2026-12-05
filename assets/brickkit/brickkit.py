# Brickkit: van een voxelmodel naar een brick-built Roblox-asset.
#   voxels (kleur per cel) -> zwaar model (bricks + studs) -> licht model (schil) -> gebakken kleur/AO/normal -> GLB
# Draait in Blender (live via MCP of --background). Cel = 1 x 0.4 x 1 (stud-pitch x plate x stud-pitch).
# Gebruik: zie assets/models/pumpkin_town/props.py
import bpy, bmesh, math, os, random
import numpy as np
from mathutils import Matrix, Vector

PLATE = 0.4
TRI_BUDGET = 16000  # per MeshPart
NB4 = ((1, 0), (-1, 0), (0, 1), (0, -1))


# ---------------- voxel-helpers (y in plates, x/z in cellen) ----------------
class Vox:
    def __init__(self):
        self.c = {}

    def put(self, x, y, z, col):
        if col is None:
            self.c.pop((x, y, z), None)
        else:
            self.c[(x, y, z)] = col

    def box(self, x0, x1, y0, y1, z0, z1, col):
        for x in range(x0, x1):
            for y in range(y0, y1):
                for z in range(z0, z1):
                    self.put(x, y, z, col)

    def cyl(self, cx, cz, r, y0, y1, col, inner=0.0):
        R = int(math.ceil(r))
        for x in range(-R - 1, R + 1):
            for z in range(-R - 1, R + 1):
                d = math.hypot(x + 0.5, z + 0.5)
                if d <= r and d >= inner:
                    for y in range(y0, y1):
                        self.put(cx + x, y, cz + z, col)

    def ellipsoid(self, cx, cy, cz, rx, ry, rz, col, fn=None):
        """cy, ry in plates. fn(x,y,z,nx,ny,nz) -> kleur (voor gezichten/strepen)."""
        for x in range(int(-rx) - 1, int(rx) + 1):
            for y in range(int(-ry) - 1, int(ry) + 1):
                for z in range(int(-rz) - 1, int(rz) + 1):
                    px, py, pz = (x + 0.5) / rx, (y + 0.5) / ry, (z + 0.5) / rz
                    if px * px + py * py + pz * pz <= 1:
                        c = fn(px, py, pz) if fn else col
                        self.put(cx + x, cy + y, cz + z, c or col)

    def capsule(self, a, b, r, col, r2=None, fn=None):
        """Dikke staaf van a naar b (x, y in plates, z). r = straal in cellen (r2 = straal bij b).
        fn(t, nx, ny, nz) -> kleur; t = 0..1 langs de staaf, n = richting vanaf de as."""
        r2 = r if r2 is None else r2
        P = 2.5
        ax, ay, az = a[0], a[1] / P, a[2]
        bx, by, bz = b[0], b[1] / P, b[2]
        R = max(r, r2) + 1
        dx, dy, dz = bx - ax, by - ay, bz - az
        L2 = dx * dx + dy * dy + dz * dz or 1e-9
        for x in range(int(min(ax, bx) - R), int(max(ax, bx) + R) + 1):
            for yp in range(int((min(ay, by) - R) * P), int((max(ay, by) + R) * P) + 1):
                y = (yp + 0.5) / P
                for z in range(int(min(az, bz) - R), int(max(az, bz) + R) + 1):
                    px, py, pz = x + 0.5 - ax, y - ay, z + 0.5 - az
                    t = max(0.0, min(1.0, (px * dx + py * dy + pz * dz) / L2))
                    qx, qy, qz = px - t * dx, py - t * dy, pz - t * dz
                    rr = r + (r2 - r) * t
                    d = math.sqrt(qx * qx + qy * qy + qz * qz)
                    if d <= rr:
                        c = fn(t, qx / (d or 1), qy / (d or 1), qz / (d or 1)) if fn else col
                        self.put(x, yp, z, c or col)

    def tri(self, a, b, c, col, fn=None, thick=1):
        """Vult een driehoek (vleugelvlies). Punten (x, y in plates, z). fn(u, w) -> kleur (barycentrisch)."""
        P = 2.5
        A = (a[0], a[1] / P, a[2]); B = (b[0], b[1] / P, b[2]); C = (c[0], c[1] / P, c[2])
        n = int(max(math.dist(A, B), math.dist(A, C), math.dist(B, C)) * 2.5) + 2
        for i in range(n + 1):
            for j in range(n + 1 - i):
                u, w = i / n, j / n
                x = A[0] + (B[0] - A[0]) * u + (C[0] - A[0]) * w
                y = A[1] + (B[1] - A[1]) * u + (C[1] - A[1]) * w
                z = A[2] + (B[2] - A[2]) * u + (C[2] - A[2]) * w
                col2 = fn(u, w) if fn else col
                for k in range(thick):
                    self.put(int(math.floor(x)), int(math.floor(y * P)) + k, int(math.floor(z)), col2 or col)

    def bounds(self):
        xs = [k[0] for k in self.c]
        ys = [k[1] for k in self.c]
        zs = [k[2] for k in self.c]
        return min(xs), max(xs), min(ys), max(ys), min(zs), max(zs)


# ---------------- materialen ----------------
def srgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))


def mat_for(hexcol, glow=False):
    name = "BK_" + hexcol.lstrip("#") + ("_glow" if glow else "")
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    c = srgb(hexcol)
    lin = tuple(v ** 2.2 for v in c)
    b.inputs["Base Color"].default_value = (*lin, 1)
    b.inputs["Roughness"].default_value = 0.22
    for nm in ("Coat Weight", "Clearcoat"):
        if nm in b.inputs:
            b.inputs[nm].default_value = 0.25
    if glow:
        for nm in ("Emission Color", "Emission"):
            if nm in b.inputs:
                b.inputs[nm].default_value = (*lin, 1)
                break
        if "Emission Strength" in b.inputs:
            b.inputs["Emission Strength"].default_value = 1.5
    m.diffuse_color = (*lin, 1)
    return m


# ---------------- zwaar model ----------------
def _box(bm, x0, x1, y0, y1, z0, z1, mi):
    vs = [bm.verts.new(v) for v in [(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0),
                                    (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]]
    for f in [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]:
        bm.faces.new([vs[i] for i in f]).material_index = mi


def _to_blender(x, y, z):
    """voxel (x, y=plates, z) -> Blender (X, Y=diepte, Z=omhoog). Voorkant = -Y (voxel z klein)."""
    return x, z, y * PLATE


def build_high(name, vox, seed=1, rough_mix=None):
    """rough_mix: {kleur: [alternatieve tinten]} voor de meerkleurige brick-look."""
    random.seed(seed)
    cells = vox.c
    cols = sorted(set(cells.values()))
    allcols = list(cols)
    for c in cols:
        for alt in (rough_mix or {}).get(c, []):
            if alt not in allcols:
                allcols.append(alt)
    idx = {c: i for i, c in enumerate(allcols)}
    ob = bpy.data.objects.new(name + "_high", bpy.data.meshes.new(name + "_high"))
    st = bpy.data.objects.new(name + "_studs", bpy.data.meshes.new(name + "_studs"))
    for o in (ob, st):
        bpy.context.collection.objects.link(o)
        for c in allcols:
            o.data.materials.append(mat_for(c, glow=c.endswith("!")) if False else mat_for(c.rstrip("!"), glow=c.endswith("!")))

    def occ(k):
        return k in cells

    def exposed(k):
        x, y, z = k
        if not occ((x, y + 1, z)) or not occ((x, y - 1, z)):
            return True
        return any(not occ((x + a, y, z + b)) for a, b in NB4)

    bm, bs = bmesh.new(), bmesh.new()
    G = 0.015
    nb = 0
    by_layer = {}
    for k, c in cells.items():
        by_layer.setdefault(k[1], {})[(k[0], k[2])] = c
    for y, layer in by_layer.items():
        left = dict(layer)
        horiz = y % 2 == 0
        for (x, z) in sorted(layer, key=lambda p: (p[1], p[0]) if horiz else (p[0], p[1])):
            if (x, z) not in left:
                continue
            c = left[(x, z)]
            ln = random.choice([2, 3, 4, 4])
            wid = random.choice([1, 2, 2])
            run, base = [], None
            for w in range(wid):
                row = []
                for t in range(ln):
                    p = (x + t, z + w) if horiz else (x + w, z + t)
                    if left.get(p) == c:
                        row.append(p)
                    else:
                        break
                if base is None:
                    base = len(row)
                if len(row) < base:
                    break
                run += row[:base]
            run = run or [(x, z)]
            for p in run:
                left.pop(p, None)
            if not any(exposed((p[0], y, p[1])) for p in run):
                continue
            alts = (rough_mix or {}).get(c)
            cc = random.choice([c, c, c] + alts) if alts else c
            mi = idx[cc]
            xs = [p[0] for p in run]
            zs = [p[1] for p in run]
            X0, Y0, Z0 = _to_blender(min(xs), y, min(zs))
            X1, Y1, Z1 = _to_blender(max(xs) + 1, y + 1, max(zs) + 1)
            _box(bm, X0 + G, X1 - G, Y0 + G, Y1 - G, Z0, Z1, mi)
            nb += 1
            for p in run:
                if not occ((p[0], y + 1, p[1])):
                    sx, sy, sz = _to_blender(p[0] + 0.5, y, p[1] + 0.5)
                    res = bmesh.ops.create_cone(bs, cap_ends=True, segments=12, radius1=0.3, radius2=0.3, depth=0.17,
                                                matrix=Matrix.Translation((sx, sy, Z1 + 0.085)))
                    for f in {f for v in res["verts"] for f in v.link_faces}:
                        f.material_index = mi
                        f.smooth = True
    bm.to_mesh(ob.data)
    bs.to_mesh(st.data)
    bm.free()
    bs.free()
    bev = ob.modifiers.new("Bevel", "BEVEL")
    bev.width, bev.segments, bev.limit_method = 0.035, 2, "ANGLE"
    return [ob, st], nb


# ---------------- licht model ----------------
def build_low(name, vox):
    """Schil van het voxelmodel met greedy meshing: grote rechthoeken per vlak, kleur maakt niet uit (wordt gebakken)."""
    cells = vox.c
    bm = bmesh.new()
    vmap = {}

    def v(p):
        key = tuple(round(c, 4) for c in p)
        if key not in vmap:
            vmap[key] = bm.verts.new(key)
        return vmap[key]

    for axis in (0, 1, 2):
        u, w = [a for a in (0, 1, 2) if a != axis]
        for sign in (1, -1):
            planes = {}
            for c in cells:
                n = list(c)
                n[axis] += sign
                if tuple(n) in cells:
                    continue
                plane = c[axis] + (1 if sign > 0 else 0)
                planes.setdefault(plane, set()).add((c[u], c[w]))
            for plane, mask in planes.items():
                while mask:
                    a, b = min(mask)
                    wl = 1
                    while (a + wl, b) in mask:
                        wl += 1
                    hl = 1
                    while all((a + i, b + hl) in mask for i in range(wl)):
                        hl += 1
                    for i in range(wl):
                        for j in range(hl):
                            mask.discard((a + i, b + j))
                    corners = []
                    for (du, dw) in ((0, 0), (wl, 0), (wl, hl), (0, hl)):
                        p = [0, 0, 0]
                        p[axis], p[u], p[w] = plane, a + du, b + dw
                        corners.append(Vector(_to_blender(*p)))
                    nrm = (corners[1] - corners[0]).cross(corners[2] - corners[0])
                    want = [0, 0, 0]
                    want[axis] = sign
                    want = Vector(_to_blender(*want)) - Vector(_to_blender(0, 0, 0))
                    if nrm.dot(want) < 0:
                        corners.reverse()
                    bm.faces.new([v(tuple(c)) for c in corners])
    bmesh.ops.triangulate(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def unwrap(ob):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.003)
    bpy.ops.object.mode_set(mode="OBJECT")


def bake(low, highs, outdir, tex=1024):
    sc = bpy.context.scene
    prev = sc.render.engine
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    mat = bpy.data.materials.new(low.name + "_mat")
    mat.use_nodes = True
    nt = mat.node_tree
    low.data.materials.clear()
    low.data.materials.append(mat)
    imgs = {}
    for kind in ("color", "normal", "ao"):
        img = bpy.data.images.new(f"{low.name}_{kind}", tex, tex, alpha=False)
        img.colorspace_settings.name = "sRGB" if kind == "color" else "Non-Color"
        imgs[kind] = img
    t = nt.nodes.new("ShaderNodeTexImage")
    nt.nodes.active = t
    bpy.ops.object.select_all(action="DESELECT")
    for h in highs:
        h.select_set(True)
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    bk = sc.render.bake
    bk.use_selected_to_active, bk.use_cage, bk.cage_extrusion, bk.max_ray_distance, bk.margin = True, False, 0.4, 1.5, 6
    bk.use_pass_direct = bk.use_pass_indirect = False
    bk.use_pass_color = True
    for kind, btype, samples in (("color", "DIFFUSE", 4), ("normal", "NORMAL", 1), ("ao", "AO", 16)):
        sc.cycles.samples = samples
        t.image = imgs[kind]
        bpy.ops.object.bake(type=btype)
    sc.render.engine = prev
    c = np.array(imgs["color"].pixels[:]).reshape(-1, 4)
    a = np.array(imgs["ao"].pixels[:]).reshape(-1, 4)[:, :1]
    ao = globals().get("AO_STRENGTH", 0.28)  # hoeveel AO de kleur donkerder maakt
    c[:, :3] *= (1 - ao) + ao * a
    imgs["color"].pixels = c.ravel().tolist()
    for kind, img in imgs.items():
        img.filepath_raw = os.path.join(outdir, f"{low.name}_{kind}.png")
        img.file_format = "PNG"
        img.save()
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = 0.3
    tc = nt.nodes.new("ShaderNodeTexImage")
    tc.image = imgs["color"]
    tn = nt.nodes.new("ShaderNodeTexImage")
    tn.image = imgs["normal"]
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(tc.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])


def center_base(objs, vox, base=None):
    """Origin = midden van de onderkant (roblox-map verwacht dat). base = bounds van het hele model (losse ledematen)."""
    x0, x1, y0, _, z0, z1 = base or vox.bounds()
    cx, cz = (x0 + x1 + 1) / 2, (z0 + z1 + 1) / 2
    off = Vector((-cx, -cz, -y0 * PLATE))
    for o in objs:
        o.location = off


def make_asset(name, vox, outdir, tex=1024, rough_mix=None, seed=1, base=None):
    """Bouwt zwaar + licht, bakt, en laat het lichte model (met name) achter. Geeft (low, tris, bricks)."""
    for o in list(bpy.data.objects):
        if o.name == name or o.name.startswith(name + "_"):
            bpy.data.objects.remove(o, do_unlink=True)
    highs, nb = build_high(name, vox, seed=seed, rough_mix=rough_mix)
    low = build_low(name, vox)
    center_base(highs + [low], vox, base)
    # Tris-budget: Roblox weigert >20k per MeshPart; mobiel wil minder. Eerst vlakken samenvoegen, dan collapse.
    low.data.calc_loop_triangles()
    n = len(low.data.loop_triangles)
    if n > TRI_BUDGET:
        bpy.context.view_layer.objects.active = low
        d = low.modifiers.new("Budget", "DECIMATE")
        d.decimate_type = "COLLAPSE"
        d.ratio = TRI_BUDGET / n
        bpy.ops.object.select_all(action="DESELECT")
        low.select_set(True)
        bpy.ops.object.modifier_apply(modifier="Budget")
        low.data.calc_loop_triangles()
        print(name, "decimated", n, "->", len(low.data.loop_triangles))
    unwrap(low)
    bake(low, highs, outdir, tex)
    low.data.calc_loop_triangles()
    tris = len(low.data.loop_triangles)
    for h in highs:
        h.hide_set(True)
        h.hide_render = True
    # origin = midden onderkant, transform in de mesh zelf
    low.data.transform(Matrix.Translation(low.location))
    low.location = (0, 0, 0)
    low.data.name = name  # Roblox noemt de MeshPart naar de mesh-data
    return low, tris, nb


# ---------------- afwerken: klei of eindversie ----------------
def finish(name, vox, outdir, rough=None, mode="clay", seed=3):
    """mode "clay": grijze schil om het silhouet met de referentie te vergelijken.
    mode "final": bricks + bake + GLB naar outdir/<name>.glb."""
    os.makedirs(outdir, exist_ok=True)
    for o in list(bpy.data.objects):
        if o.name == name or o.name.startswith(name + "_"):
            bpy.data.objects.remove(o, do_unlink=True)
    x0, x1, y0, y1, z0, z1 = vox.bounds()
    if mode == "clay":
        low = build_low(name + "_clay", vox)
        center_base([low], vox)
        m = bpy.data.materials.get("CLAY") or bpy.data.materials.new("CLAY")
        m.diffuse_color = (0.6, 0.6, 0.6, 1)
        low.data.materials.append(m)
        for o in bpy.data.objects:
            o.hide_set(o is not low)
        print(name, "clay cells", len(vox.c), "w", x1 - x0 + 1, "h", round((y1 - y0 + 1) * PLATE, 1), "d", z1 - z0 + 1)
        return low
    low, tris, nb = make_asset(name, vox, outdir, tex=1024, rough_mix=rough, seed=seed)
    path = os.path.join(outdir, name + ".glb")
    bpy.ops.object.select_all(action="DESELECT")
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format="GLB")
    print(name, "final tris", tris, "bricks", nb, "->", path)
    return low
