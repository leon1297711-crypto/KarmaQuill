"""Blender 5.3 headless low-poly builder for Karma & Quill Godot migration.
Builds three GLB scenes from code: study_island, portal_islands, archive_orbit.
Run: blender --background --factory-startup --python tools/blender_build_models.py
"""
import bpy, math, random, os, sys
from mathutils import Vector

OUT = "D:/KarmaQuill-godot/assets/models"
os.makedirs(OUT, exist_ok=True)
PI = math.pi

# ---------------- utilities ----------------
def clean():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

def rgb(hexstr):
    h = hexstr.lstrip('#')
    return (lin(int(h[0:2], 16)), lin(int(h[2:4], 16)), lin(int(h[4:6], 16)))

_mats = {}
def mat(name, color, rough=0.7, metal=0.0, emit=None, estr=0.0, alpha=1.0):
    key = (name, color, rough, metal, emit, estr, alpha)
    if key in _mats:
        return _mats[key]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    r, g, bl = rgb(color)
    b.inputs["Base Color"].default_value = (r, g, bl, 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit:
        er, eg, eb = rgb(emit)
        b.inputs["Emission Color"].default_value = (er, eg, eb, 1.0)
        b.inputs["Emission Strength"].default_value = estr
    if alpha < 1.0:
        b.inputs["Alpha"].default_value = alpha
        try:
            m.surface_render_method = 'DITHERED'
        except Exception:
            pass
    _mats[key] = m
    return m

def assign(ob, material):
    if material is not None:
        ob.data.materials.append(material)

def _finish(ob, name, material, parent=None, smooth=False, scale=None, rotation=None, apply_rot=False):
    ob.name = name
    if scale is not None:
        ob.scale = scale
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if rotation is not None:
        ob.rotation_euler = rotation
        if apply_rot:
            bpy.context.view_layer.objects.active = ob
            bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    if smooth:
        for p in ob.data.polygons:
            p.use_smooth = True
    assign(ob, material)
    if parent is not None:
        attach(ob, parent)
    return ob

def attach(ob, parent):
    """Parent using the child's current local coords (parent-pivot offsets), identity inverse."""
    ob.parent = parent
    ob.matrix_parent_inverse.identity()
    return ob

def box(name, size, loc, material=None, rot=(0, 0, 0), parent=None, bevel=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    ob = bpy.context.object
    ob = _finish(ob, name, material, parent, smooth=False, scale=size)
    if bevel > 0:
        mod = ob.modifiers.new("Bevel", 'BEVEL')
        mod.width = bevel
        mod.segments = 1
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.modifier_apply(modifier=mod.name)
    return ob

def cyl(name, radius, depth, loc, material=None, vertices=14, rot=(0, 0, 0), parent=None, r2=None, smooth=True, scale=None):
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=loc, rotation=rot)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=vertices, radius1=radius, radius2=r2, depth=depth, location=loc, rotation=rot)
    return _finish(bpy.context.object, name, material, parent, smooth=smooth, scale=scale)

def cone(name, r1, r2, depth, loc, material=None, vertices=8, rot=(0, 0, 0), parent=None, smooth=False, scale=None):
    bpy.ops.mesh.primitive_cone_add(vertices=vertices, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot)
    return _finish(bpy.context.object, name, material, parent, smooth=smooth, scale=scale)

def sphere(name, radius, loc, material=None, seg=16, rings=10, scale=None, parent=None, smooth=True):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=rings, radius=radius, location=loc)
    return _finish(bpy.context.object, name, material, parent, smooth=smooth, scale=scale)

def ico(name, radius, loc, material=None, subdiv=1, scale=None, parent=None, smooth=False):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdiv, radius=radius, location=loc)
    return _finish(bpy.context.object, name, material, parent, smooth=smooth, scale=scale)

def torus(name, major, minor, loc, material=None, rot=(0, 0, 0), mseg=32, nseg=8, parent=None, smooth=True):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=mseg, minor_segments=nseg, location=loc, rotation=rot)
    return _finish(bpy.context.object, name, material, parent, smooth=smooth)

def octa(name, radius, loc, material=None, scale=None, rot=(0, 0, 0), parent=None, smooth=False):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=radius, location=loc, rotation=rot)
    ob = bpy.context.object
    # turn icosphere into an octahedron-like crystal via 6-vertex cone twins is simpler; use ico lowpoly with flat shading
    return _finish(ob, name, material, parent, smooth=smooth, scale=scale)

def cone_crystal(name, radius, depth, loc, material, rot=(0, 0, 0), parent=None, scale=None):
    # elongated diamond: two 4-sided cones joined
    bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=radius, radius2=0.0, depth=depth * 0.55, location=(loc[0], loc[1], loc[2] + depth * 0.275), rotation=rot)
    top = _finish(bpy.context.object, name + "_top", material, parent, smooth=False, scale=scale)
    bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.0, radius2=radius, depth=depth * 0.45, location=(loc[0], loc[1], loc[2] - depth * 0.225), rotation=rot)
    bot = _finish(bpy.context.object, name + "_bot", material, parent, smooth=False, scale=scale)
    return top, bot

def empty(name, loc):
    e = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(e)
    e.location = loc
    e.empty_display_type = 'PLAIN_AXES'
    e.empty_display_size = 0.5
    return e

def text(name, body, loc, size, material, rot=(PI / 2, 0, 0), parent=None, extrude=0.012, align='CENTER'):
    bpy.ops.object.text_add(location=loc, rotation=rot)
    ob = bpy.context.object
    ob.data.body = body
    ob.data.align_x = align
    ob.data.align_y = 'CENTER'
    ob.data.size = size
    ob.data.extrude = extrude
    bpy.ops.object.convert(target='MESH')
    ob = bpy.context.object
    return _finish(ob, name, material, parent, smooth=False)

def rock_under(name, radius, height, top_z, material, seed=1):
    rng = random.Random(seed)
    ob = cyl(name, radius * 0.96, height, (0, 0, top_z - height / 2), material, vertices=11, r2=radius * 0.22, smooth=False)
    # displace a bit for a chunky rock silhouette
    for v in ob.data.vertices:
        if v.co.z < 0:
            v.co.x *= 1.0 + (rng.random() - 0.5) * 0.28
            v.co.y *= 1.0 + (rng.random() - 0.5) * 0.28
            v.co.z += (rng.random() - 0.5) * height * 0.10
    return ob

def hang_crystals(prefix, n, radius, z, material, seed=1, max_len=1.5):
    rng = random.Random(seed)
    for i in range(n):
        a = (i / n) * math.tau + rng.uniform(-0.25, 0.25)
        rr = radius * rng.uniform(0.35, 0.8)
        ln = rng.uniform(0.45, max_len)
        x, y = math.cos(a) * rr, math.sin(a) * rr
        cone(prefix + "_c%d" % i, rr * 0.14 + 0.10, 0.0, ln, (x, y, z - ln * 0.45), material, vertices=5, smooth=False)

def island_under(prefix, radius, top_z, rock_col, crystal_col, seed=7):
    mrock = mat("rock_" + rock_col, rock_col, 0.95)
    mcry = mat("crystal_" + crystal_col, crystal_col, 0.3, 0.25, crystal_col, 1.5)
    rock_under(prefix + "_Rock", radius, radius * 0.95, top_z, mrock, seed)
    hang_crystals(prefix + "_Hang", 7, radius, top_z - radius * 0.55, mcry, seed + 1, radius * 0.55)
    # floating rocks
    rng = random.Random(seed + 2)
    for i in range(6):
        a = rng.uniform(0, math.tau)
        rr = radius * rng.uniform(1.15, 1.5)
        z = top_z - rng.uniform(0.1, radius * 0.55)
        ico(prefix + "_FloatRock%d" % i, rng.uniform(0.10, 0.26), (math.cos(a) * rr, math.sin(a) * rr, z), mrock, 1, smooth=False)

def export_glb(name):
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.object.select_all(action='DESELECT')
    for ob in bpy.context.scene.objects:
        ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=True, export_apply=True, export_yup=True)
    tris = 0
    for ob in bpy.context.scene.objects:
        if ob.type == 'MESH':
            tris += sum(max(1, len(p.vertices) - 2) for p in ob.data.polygons)
    print("EXPORTED %s  objects=%d  tris~%d  bytes=%d" % (path, len(bpy.context.scene.objects), tris, os.path.getsize(path)))

# =====================================================================
# 1. STUDY ISLAND  (launch / home / studio)
# =====================================================================
def build_study():
    clean()
    M = lambda *a, **k: mat(*a, **k)
    grass = M("grass", "#2f5d4f", 0.92)
    rock = M("rock_dark", "#4b3d39", 0.95)
    wood = M("wood_deck", "#5c3d29", 0.82)
    wood_dark = M("wood_dark", "#3a261b", 0.85)
    wood_light = M("wood_light", "#8a5c37", 0.72)
    gold = M("gold_trim", "#d69b45", 0.35, 0.55)
    amber_glow = M("amber_glow", "#ffb347", 0.3, 0.1, "#ff7a22", 2.6)
    cream = M("paper", "#f1e3c7", 0.9)
    ink = M("ink", "#1a2030", 0.55)
    paper_dark = M("paper_dark", "#cbb58e", 0.92)
    orange = M("cat_orange", "#f3a24a", 0.78)
    orange_dark = M("cat_orange_dark", "#d77b2d", 0.82)
    cat_cream = M("cat_cream", "#f6e7cf", 0.85)
    pink = M("cat_pink", "#e8949a", 0.7)
    black = M("cat_black", "#1a1718", 0.45)
    glass = M("glass_teal", "#3b6d78", 0.15, 0.25)
    crystal = M("crystal_teal", "#53d7cf", 0.25, 0.2, "#36c7cf", 1.7)
    crystal2 = M("crystal_blue", "#678bff", 0.25, 0.2, "#4a73ff", 1.7)
    red = M("ribbon_red", "#d3482f", 0.55, 0.0, "#7c1908", 0.55)
    plant = M("plant", "#3f7b52", 0.9)
    plant_dark = M("plant_dark", "#28533c", 0.92)
    quill_cream = M("quill_cream", "#f5ead6", 0.8)
    quill_orange = M("quill_orange", "#f59a4b", 0.78)
    green_book = M("book_green", "#2e6659", 0.7)
    blue_book = M("book_blue", "#355482", 0.7)
    red_book = M("book_red", "#8d3c35", 0.7)
    gold_book = M("book_gold", "#9b7629", 0.7)

    # island top + underside
    cyl("Island_Grass", 3.75, 0.34, (0, 0, -0.17), grass, 28, smooth=True)
    torus("Island_Rim", 3.74, 0.045, (0, 0, -0.02), amber_glow, mseg=64)
    island_under("Island", 3.72, -0.34, "#4d3d39", "#4fd0cf", seed=11)

    # wooden deck platform
    cyl("Deck", 2.62, 0.16, (0, 0, 0.10), wood, 36)
    torus("Deck_Rim", 2.62, 0.05, (0, 0, 0.19), amber_glow, mseg=64)
    cyl("Deck_Rug", 2.12, 0.035, (0, 0, 0.205), M("rug", "#243044", 0.96), 40)
    # rug pattern ring
    torus("Deck_Rug_Ring", 1.55, 0.018, (0, 0, 0.226), M("rug_trim", "#c1803e", 0.8), mseg=48, nseg=6)

    # stepping stones off the deck
    stone = M("stone", "#5b6475", 0.9)
    for i in range(5):
        s = i
        x = -3.3 - s * 0.62
        y = -1.7 - s * 0.26
        z = 0.28 + math.sin(s * 1.4) * 0.30
        cyl("StepStone_%d" % i, 0.24 - s * 0.015, 0.10, (x, y, z), stone, 7, smooth=False)

    # pine trees at back
    def pine(name, x, y, scale=1.0, tone=0):
        base = 0.22 + scale * 0.18
        cyl(name + "_Trunk", 0.10 * scale, 0.75 * scale, (x, y, base + 0.3 * scale), wood_dark, 6, smooth=False)
        cols = ["#28533c", "#3f7b52", "#3a6f4c"]
        for i in range(3):
            r = (0.58 - i * 0.12) * scale
            h = 0.62 * scale
            cone(name + "_Cone%d" % i, r, 0.0, h, (x, y, base + (0.75 + i * 0.34) * scale), M("pine_%d_%d" % (tone, i), cols[i], 0.9), 7)
    pine("Pine_A", -2.9, 1.9, 1.15)
    pine("Pine_B", -2.25, 2.65, 0.85, 1)
    pine("Pine_C", 0.35, 2.95, 0.95, 2)
    pine("Pine_D", 3.05, 1.85, 0.72, 1)

    # crystals around rim
    for i, (x, y, sc, m) in enumerate([(3.1, -1.0, 0.85, crystal), (-3.2, 0.5, 0.7, crystal2), (2.1, 2.1, 0.6, crystal), (-0.9, 2.9, 0.55, crystal2), (3.25, 0.4, 0.55, crystal2)]):
        cone_crystal("RimCrystal_%d" % i, 0.16 * sc, 0.9 * sc, (x, y, 0.17 + 0.42 * sc), m, rot=(0.12 * i, 0.1 * i, 0.3 * i))

    # easel + open book (facing camera = -Y)
    easel_x, easel_y = -0.62, 0.56
    # A-frame easel legs
    for sx in (-1, 1):
        box("Easel_LegF%d" % sx, (0.075, 0.075, 1.95), (easel_x + sx * 0.48, easel_y - 0.28, 1.12), wood_light, rot=(0.12, sx * 0.10, 0))
        box("Easel_LegB%d" % sx, (0.065, 0.065, 2.15), (easel_x + sx * 0.42, easel_y + 0.55, 1.08), wood_light, rot=(-0.38, sx * 0.07, 0))
    box("Easel_Cross", (1.18, 0.06, 0.08), (easel_x, easel_y - 0.32, 0.62), wood_light, rot=(0.12, 0, 0))
    box("Easel_Shelf", (1.72, 0.24, 0.09), (easel_x, easel_y - 0.27, 1.46), wood, rot=(0.16, 0, 0), bevel=0.015)
    # open book on easel, tilted back ~20 degrees
    tilt = math.radians(-18)
    book_c = (easel_x, easel_y - 0.13, 2.10)
    box("Book_Cover", (1.82, 0.075, 1.22), book_c, red_book, rot=(math.pi / 2 + tilt, 0, 0), bevel=0.025)
    for side, sx in (("L", -1), ("R", 1)):
        px = book_c[0] + sx * 0.425
        py = book_c[1] - 0.055
        pz = book_c[2]
        box("Book_Page" + side, (0.79, 0.035, 1.10), (px, py, pz), cream, rot=(math.pi / 2 + tilt, 0, 0))
        # printed lines as ink bars
        for li in range(7):
            lw = 0.60 - (li % 3) * 0.07
            lx = px - 0.34 + lw / 2 + (0.05 if side == "L" else 0)
            # offset in page plane (up the page)
            zoff = 0.33 - li * 0.105
            # approximate y offset for tilt
            box("Book_Line%s%d" % (side, li), (lw, 0.012, 0.028), (lx, py - 0.024 - zoff * math.sin(tilt), pz + zoff * math.cos(tilt)), ink, rot=(math.pi / 2 + tilt, 0, 0))
        text("Book_Heading" + side, "KARMA & QUILL" if side == "L" else "THE DAILY THREAD", (px, py - 0.068 - 0.005, pz + 0.455 * math.cos(tilt)), 0.125, ink, rot=(math.pi / 2 + tilt, 0, 0), extrude=0.004)
    box("Book_Spine", (0.075, 0.11, 1.24), book_c, wood_dark, rot=(math.pi / 2 + tilt, 0, 0))
    box("Book_Ribbon", (0.075, 0.03, 0.62), (book_c[0] + 0.05, book_c[1] - 0.075, book_c[2] - 0.56), red, rot=(PI / 2 + tilt, 0, 0))

    # bookshelf behind right
    bx, by = 2.05, 1.52
    box("Shelf_Back", (1.72, 0.12, 1.85), (bx, by + 0.18, 1.20), wood_dark, bevel=0.02)
    for sx in (-0.86, 0.86):
        box("Shelf_Side%d" % int(sx * 10), (0.11, 0.46, 1.95), (bx + sx, by, 1.20), wood, bevel=0.015)
    for i, sz in enumerate((0.30, 0.86, 1.42, 1.98)):
        box("Shelf_Board%d" % i, (1.78, 0.48, 0.09), (bx, by, sz), wood_light if i else wood, bevel=0.012)
        if i < 3:
            rng = random.Random(200 + i)
            bcols = [green_book, blue_book, red_book, gold_book, M("b_teal", "#276278", 0.7), M("b_cream", "#ad9b7a", 0.75)]
            xcur = -0.74
            for j in range(7):
                w = rng.uniform(0.11, 0.18)
                h = rng.uniform(0.32, 0.48)
                if xcur + w > 0.79:
                    break
                tiltb = rng.choice([0, 0, 0, 0.08, -0.08])
                box("ShelfBook_%d_%d" % (i, j), (w, 0.30, h), (bx + xcur + w / 2, by, sz + 0.055 + h / 2), bcols[j % len(bcols)], rot=(0, tiltb, 0), bevel=0.008)
                xcur += w + 0.028
            # a small orb on each shelf
            sphere("ShelfOrb_%d" % i, 0.075, (bx + 0.63, by - 0.05, sz + 0.19), M("orb_shelf_%d" % i, ["#ffae4a", "#73d9cf", "#ffcf5e"][i], 0.3, 0.1, ["#ff8a2a", "#39c7c0", "#ffc23a"][i], 2.0), 12, 8)

    # lamp (left back)
    lx, ly = -2.05, -0.18
    brass = M("brass", "#b98a3f", 0.32, 0.7)
    cyl("Lamp_Base", 0.38, 0.09, (lx, ly, 0.27), M("lamp_base", "#2b2f3d", 0.55, 0.35), 20)
    cyl("Lamp_Stem", 0.04, 1.78, (lx, ly, 1.18), brass, 10)
    cyl("Lamp_Arm", 0.035, 1.22, (lx + 0.46, ly - 0.03, 2.10), brass, 10, rot=(0, math.radians(66), 0))
    cone("Lamp_Shade", 0.50, 0.16, 0.46, (lx + 0.92, ly - 0.04, 2.34), M("lamp_shade", "#ff8d47", 0.45, 0.25, "#ff5a1a", 1.1), 20, smooth=True)
    sphere("Lamp_Bulb", 0.13, (lx + 0.92, ly - 0.04, 2.15), M("lamp_bulb", "#fff0c8", 0.2, 0.0, "#fff0c8", 5.0), 12, 8)

    # mug + book stack + ink bottle
    cyl("Mug", 0.24, 0.40, (-0.32, -1.42, 0.43), M("mug_cream", "#f1e2c8", 0.55), 20)
    torus("Mug_Rim", 0.22, 0.032, (-0.32, -1.42, 0.64), M("mug_orange", "#ff7a3d", 0.5), mseg=24, nseg=8)
    torus("Mug_Handle", 0.145, 0.035, (-0.03, -1.42, 0.45), M("mug_cream", "#f1e2c8", 0.55), rot=(PI / 2, 0, 0), mseg=20, nseg=8)
    # book stack
    for i, (w, h, d, m, rz) in enumerate([(0.94, 0.14, 0.68, green_book, 0.1), (0.82, 0.12, 0.60, red_book, -0.18), (0.72, 0.12, 0.54, blue_book, 0.25)]):
        box("StackBook_%d" % i, (w, d, h), (-1.72, -1.36, 0.24 + i * 0.145 + 0.07), m, rot=(0, 0, rz), bevel=0.02)
        box("StackPages_%d" % i, (w * 0.90, d * 0.88, h * 0.55), (-1.72, -1.36, 0.24 + i * 0.145 + 0.07), cream, rot=(0, 0, rz))
    # ink bottle
    ix, iy = 0.46, -1.05
    cyl("InkBottle", 0.22, 0.32, (ix, iy, 0.40), glass, 16)
    cyl("InkBottle_Neck", 0.14, 0.13, (ix, iy, 0.63), M("ink_glass_dark", "#1c2233", 0.25, 0.2), 16)
    cyl("InkBottle_NeckTop", 0.10, 0.14, (ix, iy, 0.76), glass, 16)
    cyl("InkBottle_Lid", 0.12, 0.07, (ix, iy, 0.86), brass, 16)
    cyl("InkBottle_Ink", 0.19, 0.16, (ix, iy, 0.36), M("ink_liquid", "#16234a", 0.2), 16)

    # floating quill (pivot empty at location; shaft along +Z tilted)
    qp = empty("QuillPivot", (0.78, -0.95, 2.02))
    shaft_m = cream
    qs = cyl("Quill_Shaft", 0.022, 2.25, (0, 0, 0.15), shaft_m, 7, parent=None)
    attach(qs, qp)
    for i in range(9):
        side = 1 if i % 2 == 0 else -1
        vane = sphere("Quill_Vane%d" % i, 0.21, (side * (0.15 + 0.035 * math.sin(i)), 0.0, 0.40 + i * 0.19), quill_orange if i > 4 else quill_cream, 10, 6, scale=(0.42, 1.0, 0.36), parent=None)
        attach(vane, qp)
    tip = cone("Quill_Tip", 0.04, 0.0, 0.22, (0, 0.0, -1.0), M("quill_tip", "#1c1815", 0.4, 0.4), 7, parent=None)
    attach(tip, qp)
    qp.rotation_euler = (math.radians(-16), math.radians(28), math.radians(-12))

    # scholar cat (orange/cream, round glasses), sitting right-front, facing camera
    cx, cy, cz = 1.62, -0.36, 0.24
    catroot = empty("CatRoot", (cx, cy, cz))
    torso = sphere("Cat_Torso", 0.58, (0, 0, 0.92), orange, 20, 14, scale=(0.98, 0.82, 1.10), parent=None)
    attach(torso, catroot)
    belly = sphere("Cat_Belly", 0.40, (0, -0.34, 0.84), cat_cream, 18, 12, scale=(0.86, 0.48, 0.95), parent=None)
    attach(belly, catroot)
    for sx in (-1, 1):
        paw = sphere("Cat_Paw%d" % sx, 0.17, (sx * 0.25, -0.50, 0.16), cat_cream, 14, 10, scale=(1.0, 1.25, 0.72), parent=None)
        attach(paw, catroot)
        # sleeves / hoodie rim
        sleeve = sphere("Cat_Arm%d" % sx, 0.21, (sx * 0.50, -0.16, 0.72), orange, 14, 10, scale=(0.8, 0.8, 1.25), parent=None)
        attach(sleeve, catroot)
    # red scarf/hoodie collar
    attach(torus("Cat_Collar", 0.36, 0.075, (0, -0.02, 1.40), red, mseg=24, nseg=8, parent=None), catroot)
    # tail: chain of spheres curling left
    tailpts = [(-0.45, 0.20, 0.28), (-0.68, 0.22, 0.34), (-0.86, 0.16, 0.50), (-0.96, 0.05, 0.72), (-0.96, -0.05, 0.95), (-0.88, -0.10, 1.14)]
    for i, p in enumerate(tailpts):
        r = 0.13 - i * 0.012
        tail = sphere("Cat_Tail%d" % i, r, p, cat_cream if i >= 4 else orange, 12, 8, parent=None)
        attach(tail, catroot)

    # head pivot
    head = empty("CatHead", (cx, cy - 0.03, cz + 2.02))
    def hp(ob):
        return attach(ob, head)
    skull = sphere("Cat_Skull", 0.55, (0, 0, 0), orange, 22, 16, scale=(1.06, 0.96, 0.94))
    hp(skull)
    # cream muzzle patches
    for sx in (-1, 1):
        mz = sphere("Cat_Muzzle%d" % sx, 0.19, (sx * 0.15, -0.44, -0.14), cat_cream, 14, 10, scale=(1.0, 0.8, 0.9))
        hp(mz)
    chin = sphere("Cat_Chin", 0.14, (0, -0.42, -0.28), cat_cream, 12, 8, scale=(1.15, 0.8, 0.8))
    hp(chin)
    # ears
    for sx in (-1, 1):
        ear = cone("Cat_Ear%d" % sx, 0.22, 0.0, 0.42, (sx * 0.36, 0.01, 0.47), orange, 4, rot=(0, sx * 0.22, PI / 4))
        hp(ear)
        inner = cone("Cat_EarInner%d" % sx, 0.12, 0.0, 0.23, (sx * 0.36, -0.07, 0.46), pink, 4, rot=(0, sx * 0.22, PI / 4))
        hp(inner)
    # forehead stripes
    for i, sx in enumerate((-0.13, 0.0, 0.13)):
        st = sphere("Cat_Stripe%d" % i, 0.065, (sx, -0.33, 0.38 - abs(sx) * 0.48), orange_dark, 10, 6, scale=(0.62, 0.55, 1.3))
        hp(st)
    # eyes + iris + glints
    for sx in (-1, 1):
        ex = sx * 0.215
        eye = sphere("Cat_Eye%d" % sx, 0.095, (ex, -0.47, 0.075), black, 14, 10)
        hp(eye)
        iris = sphere("Cat_Iris%d" % sx, 0.052, (ex, -0.548, 0.075), M("iris_amber", "#ffb347", 0.25, 0.0, "#ff9f2e", 0.7), 10, 8)
        hp(iris)
        glint = sphere("Cat_Glint%d" % sx, 0.020, (ex + 0.025, -0.592, 0.105), M("glint", "#ffffff", 0.2, 0.0, "#ffffff", 1.4), 8, 6)
        hp(glint)
        # round glasses
        lens = torus("Cat_Glasses%d" % sx, 0.158, 0.020, (ex, -0.535, 0.075), M("glasses_dark", "#201a1c", 0.35, 0.25), rot=(PI / 2, 0, 0), mseg=28, nseg=7)
        hp(lens)
    bridge = box("Cat_Bridge", (0.13, 0.025, 0.025), (0, -0.535, 0.085), M("glasses_dark", "#201a1c", 0.35, 0.25))
    hp(bridge)
    # nose + mouth
    nose = cone("Cat_Nose", 0.058, 0.0, 0.075, (0, -0.60, -0.06), pink, 4, rot=(PI / 2, 0, PI / 4))
    hp(nose)
    for sx in (-1, 1):
        mouth = box("Cat_Mouth%d" % sx, (0.12, 0.018, 0.018), (sx * 0.06, -0.57, -0.17), black, rot=(0, 0, sx * 0.45))
        hp(mouth)
        # whiskers
        for j, wz in enumerate((-0.07, -0.15, -0.22)):
            wh = cyl("Cat_Whisker%d_%d" % (sx, j), 0.006, 0.36, (sx * 0.46, -0.49, wz), cat_cream, 4, rot=(PI / 2, 0, sx * (0.28 - j * 0.1)))
            hp(wh)

    # floating orbs
    for i in range(7):
        a = i / 7 * math.tau + 0.35
        r = 2.25 + (i % 2) * 0.42
        m = amber_glow if i % 2 == 0 else crystal
        sphere("Orb_%d" % i, 0.065, (math.sin(a) * r, math.cos(a) * r * 0.8, 0.72 + (i % 3) * 0.24), m, 10, 8)

    # foreground rim plants
    for i, (a, r) in enumerate([(0.4, 2.95), (2.3, 2.85), (3.4, 3.0)]):
        x, y = math.sin(a) * r, math.cos(a) * r
        for j in range(4):
            cone("GrassTuft_%d_%d" % (i, j), 0.06, 0.0, 0.38 + (j % 2) * 0.14, (x + (j - 1.5) * 0.09, y, 0.30), plant, 4, rot=(0.1 * (j - 1.5), 0.15 * (j - 1.5), 0))

    export_glb("study_island")

# =====================================================================
# 2. PORTAL ISLANDS (campaign)
# =====================================================================
def build_portals():
    clean()
    grass = mat("camp_grass", "#24433f", 0.92)
    rock = mat("camp_rock", "#39353f", 0.95)
    deckm = mat("camp_deck", "#2c3144", 0.72, 0.25)
    wood = mat("camp_wood", "#4a3426", 0.85)
    pathm = mat("camp_path", "#ffa64a", 0.3, 0.2, "#ff7a22", 2.2)
    compass = mat("camp_compass", "#d7a04c", 0.35, 0.6, "#d98a30", 0.5)
    lanternm = mat("camp_lantern", "#ffd07a", 0.3, 0.1, "#ffab45", 3.0)
    colors = ["#ff7a2e", "#5a8dff", "#42d9a5", "#ffc63d", "#ff5a5f"]
    positions = [(-6.4, 1.9, 0.7), (-3.2, -0.9, 0.9), (0.0, 1.6, 0.75), (3.2, -0.95, 0.9), (6.4, 1.45, 0.7)]
    labels = ["1", "2", "3", "4", "5"]

    # global compass platform + ring
    cyl("Compass_Base", 8.4, 0.08, (0, 0, -0.42), mat("compass_base", "#141b2c", 0.7, 0.3), 64)
    torus("CompassRing", 7.9, 0.055, (0, 0, -0.34), compass, mseg=96, nseg=8)
    torus("CompassRing_Inner", 7.2, 0.035, (0, 0, -0.34), compass, mseg=96, nseg=6)
    for i in range(32):
        a = i / 32 * math.tau
        r = 7.9
        sz = 0.30 if i % 4 == 0 else 0.16
        box("CompassTick_%02d" % i, (sz * 0.22, 0.05, 0.03), (math.cos(a) * r, math.sin(a) * r, -0.30), compass, rot=(0, 0, a))
    # compass star points
    for i in range(4):
        a = i / 4 * math.tau
        cone("CompassPoint_%d" % i, 0.24, 0.0, 1.4, (math.cos(a) * 5.9, math.sin(a) * 5.9, -0.37), mat("compass_point", "#9a7a42", 0.4, 0.4), 4, rot=(PI / 2, 0, a + PI / 2))

    # lanterns around
    for i in range(8):
        a = i / 8 * math.tau + 0.2
        r = 7.0
        x, y = math.cos(a) * r, math.sin(a) * r
        cyl("LanternPost_%d" % i, 0.045, 0.88, (x, y, 0.04), mat("lantern_post", "#4b4355", 0.6, 0.3), 8)
        sphere("Lantern_%d" % i, 0.14, (x, y, 0.58), lanternm, 12, 8)
        torus("LanternCap_%d" % i, 0.15, 0.02, (x, y, 0.72), compass, mseg=18, nseg=6)

    # 5 portal islands
    for i, ((x, y, z), col, label) in enumerate(zip(positions, colors, labels)):
        n = i + 1
        mcol = mat("portal_col_%d" % n, col, 0.3, 0.3, col, 1.7)
        msoft = mat("portal_soft_%d" % n, col, 0.5, 0.1, col, 0.8)
        # island
        cyl("PortalIsland_%d_Grass" % n, 1.62, 0.24, (x, y, z - 0.12), grass, 24)
        rock_under("PortalIsland_%d_Rock" % n, 1.6, 1.45, z - 0.24, rock, 40 + i)
        torus("PortalIsland_%d_Rim" % n, 1.62, 0.035, (x, y, z - 0.01), mcol, mseg=44, nseg=6)
        cyl("PortalIsland_%d_Deck" % n, 1.22, 0.07, (x, y, z + 0.08), deckm, 28)
        cyl("PortalIsland_%d_DeckIn" % n, 1.0, 0.025, (x, y, z + 0.13), mat("portal_deck_in_%d" % n, "#141a2b", 0.8), 28)
        # hanging crystals
        for k in range(3):
            a = k / 3 * math.tau + 0.5 + i
            rr = 0.66
            ln = 0.5 + (k % 2) * 0.25
            cone("PortalIsland_%d_Hang%d" % (n, k), 0.12, 0.0, ln, (x + math.cos(a) * rr, y + math.sin(a) * rr, z - 0.95), msoft, 5)
        # portal gate upright facing -Y
        gz = z + 1.62
        torus("PortalRing_%d" % n, 0.95, 0.105, (x, y + 0.28, gz), mcol, rot=(PI / 2, 0, 0), mseg=44, nseg=9)
        torus("PortalRingInner_%d" % n, 0.75, 0.03, (x, y + 0.25, gz), msoft, rot=(PI / 2, 0, 0), mseg=40, nseg=6)
        # portal membrane disc
        bpy.ops.mesh.primitive_circle_add(vertices=36, radius=0.82, fill_type='NGON', location=(x, y + 0.27, gz), rotation=(PI / 2, 0, 0))
        disc = bpy.context.object
        disc.name = "PortalDisc_%d" % n
        assign(disc, mat("portal_disc_%d" % n, col, 0.3, 0.0, col, 1.7, alpha=0.30))
        # pillars
        for sx in (-1, 1):
            box("PortalPillar_%d_%d" % (n, sx), (0.18, 0.18, 1.42), (x + sx * 1.22, y + 0.28, z + 0.78), mat("portal_pillar", "#3c4660", 0.55, 0.3), bevel=0.02)
            box("PortalPillarCap_%d_%d" % (n, sx), (0.26, 0.26, 0.10), (x + sx * 1.22, y + 0.28, z + 1.52), mcol)
            cone_crystal("PortalGem_%d_%d" % (n, sx), 0.10, 0.42, (x + sx * 1.22, y + 0.28, z + 1.80), mcol)
        # top floating gem
        cone_crystal("PortalTopGem_%d" % n, 0.17, 0.56, (x, y + 0.22, gz + 1.30), mcol)
        # number plate above gate
        box("PortalNumberPlate_%d" % n, (0.44, 0.07, 0.44), (x, y + 0.20, gz + 0.98), mat("portal_plate", "#111622", 0.5, 0.2))
        text("PortalNumber_%d" % n, label, (x, y + 0.155, gz + 0.985), 0.30, mat("portal_number_mat", "#ffe7b8", 0.3, 0.0, "#ffd27a", 1.6), extrude=0.006)
        # crystals at base
        for k, (dx, dy, sc) in enumerate([(-0.95, 0.15, 0.6), (0.95, 0.1, 0.7), (0.72, -0.55, 0.45)]):
            cone_crystal("PortalBaseCrystal_%d_%d" % (n, k), 0.10 * sc, 0.65 * sc, (x + dx, y + dy, z + 0.28), mcol, rot=(0.15, 0.12, k))

    # glowing path through portals (curve -> mesh)
    curve_data = bpy.data.curves.new("PathCurve", 'CURVE')
    curve_data.dimensions = '3D'
    curve_data.bevel_depth = 0.052
    curve_data.bevel_resolution = 3
    spline = curve_data.splines.new('BEZIER')
    pts = [(x, y - 0.35, z - 0.02) for (x, y, z) in positions]
    spline.bezier_points.add(len(pts) - 1)
    for bp, p in zip(spline.bezier_points, pts):
        bp.co = p
        bp.handle_left_type = bp.handle_right_type = 'AUTO'
    path_ob = bpy.data.objects.new("Path", curve_data)
    bpy.context.collection.objects.link(path_ob)
    path_ob.data.materials.append(pathm)
    bpy.context.view_layer.objects.active = path_ob
    path_ob.select_set(True)
    bpy.ops.object.convert(target='MESH')
    # stepping stones along path
    for k in range(15):
        t = (k + 0.5) / 15.0
        seg = min(int(t * 4), 3)
        lt = t * 4 - seg
        sx = pts[seg][0] + (pts[seg + 1][0] - pts[seg][0]) * lt
        sy = pts[seg][1] + (pts[seg + 1][1] - pts[seg][1]) * lt
        cyl("PathStep_%02d" % k, 0.20, 0.05, (sx, sy, 0.35 + 0.02 * math.sin(k)), mat("path_step", "#3f485e", 0.85), 9, smooth=False)

    # floating rocks around archipelago
    rng = random.Random(909)
    for i in range(12):
        a = rng.uniform(0, math.tau)
        rr = rng.uniform(4.4, 8.8)
        ico("CampFloatRock_%02d" % i, rng.uniform(0.12, 0.34), (math.cos(a) * rr, math.sin(a) * rr * 0.55, rng.uniform(-0.8, 1.5)), rock, 1, smooth=False)

    export_glb("portal_islands")

# =====================================================================
# 3. ARCHIVE BOOK ORBIT (real threads / notebook / cards / saved / persona)
# =====================================================================
def build_archive():
    clean()
    grass = mat("arc_grass", "#233b46", 0.92)
    rock = mat("arc_rock", "#342f3f", 0.95)
    stone = mat("arc_stone", "#4b5470", 0.8, 0.15)
    gold = mat("arc_gold", "#e0a64a", 0.32, 0.65, "#b97a26", 0.55)
    cyan = mat("arc_cyan", "#53d7e0", 0.25, 0.2, "#31c8da", 1.8)
    blue = mat("arc_blue", "#5c7cff", 0.25, 0.2, "#4768f0", 1.8)
    cream = mat("arc_cream", "#efe1c7", 0.9)
    ink = mat("arc_ink", "#1b2233", 0.55)
    wood_dark = mat("arc_wood_dark", "#3d2a21", 0.85)
    red = mat("arc_red", "#8b3e36", 0.7)
    green = mat("arc_green", "#2e6659", 0.7)
    blueb = mat("arc_blueb", "#355482", 0.7)
    goldb = mat("arc_goldb", "#9b7629", 0.7)
    purple = mat("arc_purple", "#62427c", 0.7)
    plant = mat("arc_plant", "#356a52", 0.9)

    # island
    cyl("ArchiveIsland_Grass", 3.35, 0.30, (0, 0, -0.15), grass, 28)
    torus("ArchiveIsland_Rim", 3.34, 0.04, (0, 0, 0.0), gold, mseg=64, nseg=6)
    island_under("ArchiveIsland", 3.3, -0.30, "#38333e", "#4fd0e0", seed=31)

    # pedestal
    cyl("Archive_PedestalBase", 1.55, 0.22, (0, 0, 0.11), stone, 28)
    cyl("Archive_Pedestal", 1.20, 0.36, (0, 0, 0.36), mat("arc_pedestal", "#343b57", 0.65, 0.2), 28)
    torus("Archive_PedestalRing", 1.22, 0.04, (0, 0, 0.55), gold, mseg=48, nseg=6)

    # open book on pedestal
    bz = 0.72
    box("ArchiveBook_Cover", (2.15, 1.25, 0.075), (0, 0, bz), red, bevel=0.025)
    for sx in (-1, 1):
        box("ArchiveBook_Pages%d" % sx, (1.02, 1.14, 0.065), (sx * 0.52, 0, bz + 0.06), cream, rot=(0, sx * 0.06, 0))
        for li in range(5):
            box("ArchiveBook_Line%d_%d" % (sx, li), (0.68 - (li % 2) * 0.14, 0.026, 0.016), (sx * 0.53, -0.38 + li * 0.16, bz + 0.098), ink)
    box("ArchiveBook_Spine", (0.08, 1.27, 0.11), (0, 0, bz), wood_dark)
    box("ArchiveBook_Ribbon", (0.07, 0.56, 0.016), (0.08, -0.82, bz + 0.05), red, rot=(0.04, 0, 0))

    # central crystal floating above book
    crystal_root = empty("ArchiveCrystalRoot", (0, 0, 2.35))
    for i, (r, d, off, rz) in enumerate([(0.32, 1.75, 0.0, 0), (0.16, 0.95, 0.0, 0)]):
        top, bot = cone_crystal("ArchiveCrystal_%d" % i, r, d, (0.0, 0.0, 0.0), cyan if i == 0 else mat("arc_cyan_light", "#b7f4fb", 0.2, 0.1, "#8deaf7", 2.4), rot=(0.0, 0.0, 0.0))
        for ob in (top, bot):
            attach(ob, crystal_root)
    # tiny floating shards near crystal
    for i in range(5):
        a = i / 5 * math.tau
        top, bot = cone_crystal("ArchiveShard_%d" % i, 0.07, 0.34, (math.cos(a) * 0.85, math.sin(a) * 0.85, 0.2 + 0.35 * math.sin(a * 2)), cyan)
        for ob in (top, bot):
            attach(ob, crystal_root)

    # orbit rings
    torus("OrbitRing_A", 2.45, 0.035, (0, 0, 2.25), gold, rot=(math.radians(18), math.radians(8), 0), mseg=72, nseg=6)
    torus("OrbitRing_B", 3.05, 0.030, (0, 0, 2.15), cyan, rot=(math.radians(-24), math.radians(18), 0), mseg=76, nseg=6)

    # orbiting books grouped under empty
    orbit = empty("BookOrbit", (0, 0, 2.25))
    book_cols = [red, green, blueb, goldb, purple, red, green, blueb, goldb]
    for i in range(9):
        a = i / 9 * math.tau
        rr = 2.55 + (i % 2) * 0.55
        h = (i % 3 - 1) * 0.58
        bx, by = math.cos(a) * rr, math.sin(a) * rr
        b = box("ArchiveBook_%d" % i, (0.46, 0.56, 0.10), (bx, by, h), book_cols[i], rot=(0.18 * (i % 3 - 1), 0.25 * (i % 2 * 2 - 1), a + PI / 2), bevel=0.015)
        attach(b, orbit)
        p = box("ArchiveBookPages_%d" % i, (0.40, 0.49, 0.065), (bx + 0.02 * math.cos(a + 1.57), by + 0.02 * math.sin(a + 1.57), h), cream, rot=(0.18 * (i % 3 - 1), 0.25 * (i % 2 * 2 - 1), a + PI / 2))
        attach(p, orbit)

    # floating sheets of paper around
    rng = random.Random(88)
    for i in range(12):
        a = rng.uniform(0, math.tau)
        rr = rng.uniform(1.7, 3.4)
        zz = rng.uniform(0.8, 3.6)
        box("FloatingPage_%02d" % i, (0.46, 0.60, 0.018), (math.cos(a) * rr, math.sin(a) * rr, zz), cream, rot=(rng.uniform(-0.9, 0.9), rng.uniform(-0.8, 0.8), rng.uniform(0, PI)))
    # quill floating top-left
    qroot = empty("ArchiveQuillRoot", (-2.1, -0.5, 3.3))
    shaft = cyl("ArchiveQuill_Shaft", 0.02, 1.8, (0, 0, 0), cream, 7)
    attach(shaft, qroot)
    for i in range(6):
        side = 1 if i % 2 == 0 else -1
        v = sphere("ArchiveQuill_Vane%d" % i, 0.17, (side * 0.12, 0, -0.3 + i * 0.16), mat("arc_quill", "#f4d8b0", 0.8), 9, 6, scale=(0.4, 1.0, 0.34))
        attach(v, qroot)
    qroot.rotation_euler = (math.radians(20), math.radians(-35), math.radians(18))

    # tree and crystals
    cyl("ArchiveTree_Trunk", 0.13, 0.95, (-2.25, 1.65, 0.62), wood_dark, 6, smooth=False)
    for i in range(3):
        cone("ArchiveTree_Cone%d" % i, 0.62 - i * 0.13, 0.0, 0.74, (-2.25, 1.65, 1.18 + i * 0.36), mat("arc_pine%d" % i, ["#28533c", "#326650", "#3c7457"][i], 0.9), 7)
    for i, (x, y, sc, m) in enumerate([(2.75, 0.6, 0.7, cyan), (2.55, -1.1, 0.55, blue), (-2.7, -0.8, 0.6, blue), (-0.4, 2.55, 0.55, cyan)]):
        cone_crystal("ArchiveRimCrystal_%d" % i, 0.13 * sc, 0.70 * sc, (x, y, 0.20 + 0.34 * sc), m, rot=(0.2 * i, 0.1 * i, 0.2 * i))

    export_glb("archive_orbit")

if __name__ == "__main__":
    build_study()
    build_portals()
    build_archive()
    print("ALL_GLB_DONE")