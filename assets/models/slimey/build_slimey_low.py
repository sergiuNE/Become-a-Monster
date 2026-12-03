# Maakt de lichte Roblox-versie van Slimey en bakt kleur + normal map van de zware versie.
# Vereist dat build_slimey.py al gedraaid heeft in dezelfde Blender-sessie.
# Draaien: exec(open(r"<pad>/build_slimey_low.py").read())
import bpy, bmesh, os
import numpy as np

HERE = r"C:\Users\user1\Desktop\Extras\Roblox\Become-a-Monster\assets\models\slimey"
SLIMEY_NO_BUILD = True
exec(open(os.path.join(HERE, "build_slimey.py"), encoding="utf-8").read())

TEX = 1024
HIGH = ["SlimeyBody", "SlimeyStuds", "SlimeyDrips", "SlimeyDome", "SlimeyEyes", "SlimeyPuddle"]


def voxel_shell():
    """Buitenkant van de brick-stapel als een mesh met grote vlakken."""
    layers = [cells_for(n) for n in SIZES]

    def occ(l, k):
        return 0 <= l < L and k in layers[l]

    bm = bmesh.new()
    vmap = {}

    def v(p):
        key = tuple(round(c, 4) for c in p)
        if key not in vmap:
            vmap[key] = bm.verts.new(key)
        return vmap[key]

    for l, cs in enumerate(layers):
        z0, z1 = l * PLATE, (l + 1) * PLATE
        for k in cs:
            x, y = k[0] / 2, k[1] / 2
            x0, x1, y0, y1 = x - 0.5, x + 0.5, y - 0.5, y + 0.5
            if not occ(l + 1, k):
                bm.faces.new([v((x0, y0, z1)), v((x1, y0, z1)), v((x1, y1, z1)), v((x0, y1, z1))])
            if not occ(l - 1, k):
                bm.faces.new([v((x0, y1, z0)), v((x1, y1, z0)), v((x1, y0, z0)), v((x0, y0, z0))])
            if not occ(l, (k[0] + 2, k[1])):
                bm.faces.new([v((x1, y0, z0)), v((x1, y1, z0)), v((x1, y1, z1)), v((x1, y0, z1))])
            if not occ(l, (k[0] - 2, k[1])):
                bm.faces.new([v((x0, y1, z0)), v((x0, y0, z0)), v((x0, y0, z1)), v((x0, y1, z1))])
            if not occ(l, (k[0], k[1] + 2)):
                bm.faces.new([v((x1, y1, z0)), v((x0, y1, z0)), v((x0, y1, z1)), v((x1, y1, z1))])
            if not occ(l, (k[0], k[1] - 2)):
                bm.faces.new([v((x0, y0, z0)), v((x1, y0, z0)), v((x1, y0, z1)), v((x0, y0, z1))])
    bmesh.ops.dissolve_limit(bm, angle_limit=0.01, verts=bm.verts, edges=bm.edges)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    return bm


def low_copy(name, ratio):
    src = bpy.data.objects[name]
    me = src.data.copy()
    ob = bpy.data.objects.new(name + "_low", me)
    ob.matrix_world = src.matrix_world.copy()
    bpy.context.collection.objects.link(ob)
    if ratio < 1:
        d = ob.modifiers.new("Dec", "DECIMATE")
        d.ratio = ratio
    return ob


def build_low():
    for o in list(bpy.data.objects):
        if o.name.startswith("SlimeyLow") or o.name.endswith("_low"):
            bpy.data.objects.remove(o, do_unlink=True)
    me = bpy.data.meshes.new("SlimeyLow")
    low = bpy.data.objects.new("SlimeyLow", me)
    bpy.context.collection.objects.link(low)
    bm = voxel_shell()
    bm.to_mesh(me)
    bm.free()
    parts = [low_copy("SlimeyDrips", 0.45), low_copy("SlimeyEyes", 0.5),
             low_copy("SlimeyDome", 1.0), low_copy("SlimeyPuddle", 0.5)]
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
        bpy.context.view_layer.objects.active = p
        bpy.ops.object.convert(target="MESH")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for p in parts:
        p.select_set(True)
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    bpy.ops.object.join()
    low.data.materials.clear()
    # UV
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.003)
    bpy.ops.object.mode_set(mode="OBJECT")
    return low


def bake(low):
    sc = bpy.context.scene
    prev_engine = sc.render.engine
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 8
    sc.cycles.device = "CPU"
    # transmissie uit tijdens het bakken (anders donkerder kleur)
    saved = {}
    for m in bpy.data.materials:
        if m.use_nodes:
            for n in m.node_tree.nodes:
                if n.type == "BSDF_PRINCIPLED":
                    for nm in ("Transmission Weight", "Transmission"):
                        if nm in n.inputs:
                            saved[(m.name, nm)] = n.inputs[nm].default_value
                            n.inputs[nm].default_value = 0.0
    mat = bpy.data.materials.get("SlimeyLowMat") or bpy.data.materials.new("SlimeyLowMat")
    mat.use_nodes = True
    nt = mat.node_tree
    low.data.materials.append(mat)
    imgs = {}
    for kind in ("color", "normal", "ao"):
        name = f"slimey_{kind}"
        img = bpy.data.images.get(name) or bpy.data.images.new(name, TEX, TEX, alpha=False)
        img.colorspace_settings.name = "sRGB" if kind == "color" else "Non-Color"
        imgs[kind] = img
    tex = nt.nodes.get("BakeTarget") or nt.nodes.new("ShaderNodeTexImage")
    tex.name = "BakeTarget"
    nt.nodes.active = tex
    bpy.ops.object.select_all(action="DESELECT")
    for n in HIGH:
        bpy.data.objects[n].select_set(True)
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    bk = sc.render.bake
    bk.use_selected_to_active = True
    bk.use_cage = False
    bk.cage_extrusion = 0.3
    bk.max_ray_distance = 0.8
    bk.margin = 8
    tex.image = imgs["color"]
    bk.use_pass_direct = False
    bk.use_pass_indirect = False
    bk.use_pass_color = True
    bpy.ops.object.bake(type="DIFFUSE")
    tex.image = imgs["normal"]
    sc.cycles.samples = 1
    bpy.ops.object.bake(type="NORMAL")
    sc.cycles.samples = 24
    tex.image = imgs["ao"]
    bpy.ops.object.bake(type="AO")
    for (mn, nm), val in saved.items():
        n = next(x for x in bpy.data.materials[mn].node_tree.nodes if x.type == "BSDF_PRINCIPLED")
        n.inputs[nm].default_value = val
    sc.render.engine = prev_engine
    # AO in de kleur vermenigvuldigen (naden en studs krijgen diepte)
    c = np.array(imgs["color"].pixels[:]).reshape(-1, 4)
    a = np.array(imgs["ao"].pixels[:]).reshape(-1, 4)[:, :1]
    c[:, :3] *= 0.45 + 0.55 * a
    imgs["color"].pixels = c.ravel().tolist()
    for kind, img in imgs.items():
        img.filepath_raw = os.path.join(HERE, f"slimey_{kind}.png")
        img.file_format = "PNG"
        img.save()
    # materiaal van de lichte versie: kleur + normal
    for n in list(nt.nodes):
        if n.name != "BakeTarget":
            nt.nodes.remove(n)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = 0.25
    tex.image = imgs["color"]
    ntex = nt.nodes.new("ShaderNodeTexImage")
    ntex.image = imgs["normal"]
    nmap = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(ntex.outputs["Color"], nmap.inputs["Color"])
    nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])


low = build_low()
low.data.calc_loop_triangles()
print("SlimeyLow tris:", len(low.data.loop_triangles))
bake(low)
print("gebakken:", [f for f in os.listdir(HERE) if f.endswith(".png")])
