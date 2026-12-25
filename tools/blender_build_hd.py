"""Karma & Quill v3 — high-detail Blender builder (Blender 5.3 headless).

Generates three richly modeled, PBR-textured GLB scenes into assets/models:
  study_island.glb     study desk island + scholar cat + easel + bookshelf
  portal_islands.glb   compass dais + five themed portal islands + glowing path
  archive_orbit.glb    archive library island + crystal + orbit rings + books

Textures come from assets/textures (gen_textures.py). Geometry is deliberately
dense (beveled/subdivided/ornamented) and uses smooth shading, image-based PBR
materials and embedded textures. Run:
  blender --background --factory-startup --python tools/blender_build_hd.py
Scenes can be limited with env KQ_SCENES=study,portal,archive or args after --.
"""
import bpy, bmesh, math, random, os, sys
from mathutils import Vector, Euler, noise

OUT = "D:/KarmaQuill-godot/assets/models"
TEX = "D:/KarmaQuill-godot/assets/textures"
os.makedirs(OUT, exist_ok=True)
PI = math.pi
TAU = math.tau


# ------------------------------------------------------------------ basics
def clean():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()
    _imgs.clear()


def lin(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def rgb(hexstr):
    h = hexstr.lstrip('#')
    return (lin(int(h[0:2], 16)), lin(int(h[2:4], 16)), lin(int(h[4:6], 16)))


def attach(ob, parent):
    ob.parent = parent
    ob.matrix_parent_inverse.identity()
    return ob


def empty(name, loc, rot=(0, 0, 0)):
    e = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(e)
    e.location = loc
    e.rotation_euler = rot
    e.empty_display_type = 'PLAIN_AXES'
    e.empty_display_size = 0.4
    return e


def active(ob):
    bpy.ops.object.select_all(action='DESELECT')
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob


def apply_mod(ob, modname):
    active(ob)
    bpy.ops.object.modifier_apply(modifier=modname)


def apply_xform(ob, rot=False, scale=True, loc=False):
    active(ob)
    bpy.ops.object.transform_apply(location=loc, rotation=rot, scale=scale)


def smooth(ob, on=True):
    for p in ob.data.polygons:
        p.use_smooth = on
    return ob


def subdiv(ob, levels=1, do_apply=True):
    m = ob.modifiers.new("Subsurf", 'SUBSURF')
    m.levels = levels
    m.render_levels = levels
    if do_apply:
        apply_mod(ob, m.name)
    return ob


def bevel(ob, width=0.02, segments=2, do_apply=True):
    m = ob.modifiers.new("Bevel", 'BEVEL')
    m.width = width
    m.segments = segments
    m.limit_method = 'ANGLE'
    m.angle_limit = math.radians(35)
    if do_apply:
        apply_mod(ob, m.name)
    return ob


def join(obs, name, do_smooth=None):
    obs = [o for o in obs if o is not None and o.name in bpy.data.objects]
    if not obs:
        return None
    if len(obs) == 1:
        obs[0].name = name
        return obs[0]
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.join()
    ob = bpy.context.object
    ob.name = name
    if do_smooth is not None:
        smooth(ob, do_smooth)
    return ob


# ------------------------------------------------------------------ materials
_mats = {}
_imgs = {}


def _img(fname, noncolor=False):
    key = (fname, noncolor)
    if key in _imgs:
        return _imgs[key]
    im = bpy.data.images.load(os.path.join(TEX, fname), check_existing=True)
    if noncolor:
        im.colorspace_settings.name = 'Non-Color'
    _imgs[key] = im
    return im


def mat(name, color, rough=0.7, metal=0.0, emit=None, estr=0.0, alpha=1.0):
    key = ("c", name, color, rough, metal, emit, estr, alpha)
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


TEXSETS = {
    # name: (base, nrm, rgh, default_rough, metal)
    "deck_wood": ("deck_wood_base.png", "deck_wood_nrm.png", "deck_wood_rgh.png", 0.65, 0.0),
    "dark_wood": ("dark_wood_base.png", "dark_wood_nrm.png", "dark_wood_rgh.png", 0.55, 0.0),
    "paper": ("paper_base.png", "paper_nrm.png", None, 0.88, 0.0),
    "parchment": ("parchment_base.png", "parchment_nrm.png", None, 0.85, 0.0),
    "leather": ("leather_base.png", "leather_nrm.png", "leather_rgh.png", 0.6, 0.0),
    "book_cover": ("book_cover_base.png", "book_cover_nrm.png", None, 0.5, 0.15),
    "rock": ("rock_base.png", "rock_nrm.png", "rock_rgh.png", 0.85, 0.0),
    "grass": ("grass_base.png", "grass_nrm.png", None, 0.9, 0.0),
    "brass": ("brass_base.png", "brass_nrm.png", "brass_rgh.png", 0.35, 0.75),
    "fabric": ("fabric_base.png", "fabric_nrm.png", None, 0.9, 0.0),
    "fur": ("fur_base.png", "fur_nrm.png", None, 0.82, 0.0),
    "ceramic": ("ceramic_base.png", None, "ceramic_rgh.png", 0.3, 0.0),
    "marble": ("marble_base.png", "marble_nrm.png", None, 0.35, 0.05),
    "starmap": ("starmap_base.png", None, None, 0.6, 0.0),
    "iron": ("iron_base.png", None, "iron_rgh.png", 0.55, 0.6),
}


def pbr(name, texset, rough=None, metal=None, emit=None, estr=0.0, alpha=1.0, nrm_strength=1.0):
    key = ("p", name, texset, rough, metal, emit, estr, alpha, nrm_strength)
    if key in _mats:
        return _mats[key]
    base_f, nrm_f, rgh_f, def_rough, def_metal = TEXSETS[texset]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tb = nt.nodes.new("ShaderNodeTexImage")
    tb.image = _img(base_f)
    tb.location = (-520, 260)
    nt.links.new(tb.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = def_rough if rough is None else rough
    bsdf.inputs["Metallic"].default_value = def_metal if metal is None else metal
    if rgh_f:
        tr = nt.nodes.new("ShaderNodeTexImage")
        tr.image = _img(rgh_f, True)
        tr.location = (-520, -40)
        nt.links.new(tr.outputs["Color"], bsdf.inputs["Roughness"])
    if nrm_f:
        tn = nt.nodes.new("ShaderNodeTexImage")
        tn.image = _img(nrm_f, True)
        tn.location = (-780, -340)
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nm.location = (-420, -340)
        nm.inputs["Strength"].default_value = nrm_strength
        nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    if emit:
        er, eg, eb = rgb(emit)
        bsdf.inputs["Emission Color"].default_value = (er, eg, eb, 1.0)
        bsdf.inputs["Emission Strength"].default_value = estr
    if alpha < 1.0:
        bsdf.inputs["Alpha"].default_value = alpha
        try:
            m.surface_render_method = 'DITHERED'
        except Exception:
            pass
    _mats[key] = m
    return m


def pbr_emit_tex(name, texfile, emit_hex, estr=1.5, rough=0.4, metal=0.0):
    key = ("pe", name, texfile, emit_hex, estr, rough, metal)
    if key in _mats:
        return _mats[key]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tb = nt.nodes.new("ShaderNodeTexImage")
    tb.image = _img(texfile)
    nt.links.new(tb.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(tb.outputs["Color"], bsdf.inputs["Emission Color"])
    bsdf.inputs["Emission Strength"].default_value = estr
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    _mats[key] = m
    return m


# ------------------------------------------------------------------ primitives
def _finish(ob, name, material, parent=None, sm=False):
    ob.name = name
    if sm:
        smooth(ob)
    if material is not None:
        ob.data.materials.append(material)
    if parent is not None:
        attach(ob, parent)
    return ob


def box(name, size, loc, material=None, rot=(0, 0, 0), parent=None, bev=0.0, seg=2):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    ob = bpy.context.object
    ob.scale = size
    apply_xform(ob, rot=False, scale=True)
    ob = _finish(ob, name, material, parent, sm=False)
    if bev > 0:
        bevel(ob, bev, seg)
        smooth(ob)
    return ob


def cyl(name, r, depth, loc, material=None, verts=32, rot=(0, 0, 0), parent=None, r2=None, sm=True, bev=0.0, seg=2):
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc, rotation=rot)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r2, depth=depth, location=loc, rotation=rot)
    ob = bpy.context.object
    ob = _finish(ob, name, material, parent, sm)
    if bev > 0:
        bevel(ob, bev, seg)
        smooth(ob)
    return ob


def cone(name, r1, r2, depth, loc, material=None, verts=24, rot=(0, 0, 0), parent=None, sm=True):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc, rotation=rot)
    return _finish(bpy.context.object, name, material, parent, sm)


def sphere(name, r, loc, material=None, seg=32, rings=20, scale=None, parent=None, sm=True):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=rings, radius=r, location=loc)
    ob = bpy.context.object
    if scale is not None:
        ob.scale = scale
        apply_xform(ob, scale=True)
    return _finish(ob, name, material, parent, sm)


def ico(name, r, loc, material=None, subd=2, scale=None, parent=None, sm=True):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subd, radius=r, location=loc)
    ob = bpy.context.object
    if scale is not None:
        ob.scale = scale
        apply_xform(ob, scale=True)
    return _finish(ob, name, material, parent, sm)


def torus(name, major, minor, loc, material=None, rot=(0, 0, 0), mseg=96, nseg=16, parent=None, sm=True, scale=None):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=mseg, minor_segments=nseg,
                                     location=loc, rotation=rot)
    ob = bpy.context.object
    if scale is not None:
        ob.scale = scale
        apply_xform(ob, scale=True)
    return _finish(ob, name, material, parent, sm)


def lathe(name, profile, material, loc=(0, 0, 0), seg=64, parent=None, sm=True, subsurf=0, rot=(0, 0, 0), scale=None, uv=True):
    """Surface of revolution around Z. profile = [(radius, z), ...] bottom->top."""
    verts, uvs = [], []
    nr = len(profile)
    for i, (r, z) in enumerate(profile):
        for j in range(seg):
            th = j / seg * TAU
            verts.append((r * math.cos(th), r * math.sin(th), z))
            uvs.append((j / seg, i / max(1, nr - 1)))
    faces = []
    for i in range(nr - 1):
        for j in range(seg):
            a = i * seg + j
            b = i * seg + (j + 1) % seg
            c = (i + 1) * seg + (j + 1) % seg
            d = (i + 1) * seg + j
            faces.append((a, b, c, d))
    me = bpy.data.meshes.new(name + "_mesh")
    me.from_pydata(verts, [], faces)
    me.update()
    if uv:
        uvl = me.uv_layers.new(name="UVMap")
        for poly in me.polygons:
            for li in poly.loop_indices:
                vi = me.loops[li].vertex_index
                uvl.data[li].uv = uvs[vi]
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    ob.location = loc
    ob.rotation_euler = rot
    if scale is not None:
        ob.scale = scale
        apply_xform(ob, scale=True)
    _finish(ob, name, material, parent, sm)
    if subsurf > 0:
        subdiv(ob, subsurf)
    return ob


def tube(name, pts, radius, material, parent=None, res=10, bres=5, radii=None, sm=True, caps=True, cyclic=False):
    """Smooth tube through points (bezier auto handles)."""
    cu = bpy.data.curves.new(name + "_cu", 'CURVE')
    cu.dimensions = '3D'
    cu.bevel_depth = radius
    cu.bevel_resolution = bres
    cu.resolution_u = res
    cu.use_fill_caps = caps
    sp = cu.splines.new('BEZIER')
    sp.bezier_points.add(len(pts) - 1)
    sp.use_cyclic_u = cyclic
    for i, (bp, p) in enumerate(zip(sp.bezier_points, pts)):
        bp.co = p
        bp.handle_left_type = bp.handle_right_type = 'AUTO'
        if radii is not None:
            bp.radius = radii[i]
    ob = bpy.data.objects.new(name, cu)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.select_all(action='DESELECT')
    ob.select_set(True)
    bpy.ops.object.convert(target='MESH')
    ob = bpy.context.object
    _finish(ob, name, material, parent, sm)
    return ob


def text3d(name, body, loc, size, material, rot=(PI / 2, 0, 0), parent=None, extrude=0.012, align='CENTER'):
    bpy.ops.object.text_add(location=loc, rotation=rot)
    ob = bpy.context.object
    ob.data.body = body
    ob.data.align_x = align
    ob.data.align_y = 'CENTER'
    ob.data.size = size
    ob.data.extrude = extrude
    ob.data.bevel_depth = extrude * 0.12
    ob.data.bevel_resolution = 1
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.convert(target='MESH')
    ob = bpy.context.object
    _finish(ob, name, material, parent, sm=True)
    return ob


def crystal(name, r, depth, loc, material, rot=(0, 0, 0), parent=None, sides=6, sm=False, tip=0.38):
    """Faceted crystal: hexagonal lower pyramid + prism + upper pyramid, single mesh."""
    z0 = -depth / 2
    z_sh = z0 + depth * (1 - tip) * 0.45
    z_sh2 = z0 + depth * (1 - tip)
    z1 = depth / 2
    verts = [(0, 0, z0)]
    for j in range(sides):
        a = j / sides * TAU
        verts.append((r * math.cos(a), r * math.sin(a), z_sh))
    for j in range(sides):
        a = (j + 0.5) / sides * TAU
        verts.append((r * 0.92 * math.cos(a), r * 0.92 * math.sin(a), z_sh2))
    verts.append((0, 0, z1))
    faces = []
    for j in range(sides):
        j2 = (j + 1) % sides
        faces.append((0, 1 + j2, 1 + j))
        faces.append((1 + j, 1 + j2, 1 + sides + j))
        faces.append((1 + j2, 1 + sides + j2, 1 + sides + j))
        faces.append((1 + sides + j, 1 + sides + j2, 1 + 2 * sides))
    me = bpy.data.meshes.new(name + "_mesh")
    me.from_pydata(verts, [], faces)
    me.update()
    uvl = me.uv_layers.new(name="UVMap")
    for poly in me.polygons:
        for li in poly.loop_indices:
            v = me.vertices[me.loops[li].vertex_index].co
            uvl.data[li].uv = (0.5 + v.x * 0.8, 0.5 + v.z / max(1e-4, depth))
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    ob.location = loc
    ob.rotation_euler = rot
    _finish(ob, name, material, parent, sm)
    return ob


def seam_between(a, b, count, jitter=0.0, seed=0):
    rng = random.Random(seed)
    return []


# ------------------------------------------------------------------ shared natural pieces
def island_rock(prefix, radius, top_z, height, mat_rock, mat_crystal, seed=1, with_grass=True, mat_grass=None, seg=72, cx=0.0, cy=0.0):
    """High-detail floating island: stratified lathe body + rim + stalactites + crystals."""
    rng = random.Random(seed)
    # chunky underside profile
    prof = [(0.02, top_z - height * 1.04)]
    layers = 16
    for i in range(layers):
        t = i / (layers - 1)
        # exponent profile: wide near top, tapering with knobbly steps
        rr = radius * (1.0 - t ** 1.25 * 0.93) * (0.88 + 0.12 * math.sin(t * 9.0 + seed))
        zz = top_z - height * (t ** 0.92)
        prof.append((max(0.05, rr), zz))
    # add ledge bumps by perturbing vertices after creation
    body = lathe(prefix + "_RockBody", prof, mat_rock, loc=(cx, cy, 0), seg=seg, sm=True)
    for v in body.data.vertices:
        d = math.hypot(v.co.x, v.co.y)
        if d > 0.08:
            a = math.atan2(v.co.y, v.co.x)
            n = math.sin(a * 7.0 + seed) * math.sin(v.co.z * 2.7 + seed * 0.7) * 0.5 + math.sin(a * 13.0 + v.co.z * 5.0) * 0.22
            f = 1.0 + n * 0.13
            v.co.x *= f
            v.co.y *= f
            v.co.z += math.sin(a * 5.0 + seed) * 0.06
    # top grass plateau: high-res disc slightly domed
    if with_grass and mat_grass is not None:
        prof_top = [(0.0, top_z + 0.02)]
        steps = 8
        for i in range(1, steps + 1):
            t = i / steps
            prof_top.append((radius * 0.985 * t, top_z + 0.03 + math.sin(t * PI) * 0.035))
        lathe(prefix + "_GrassTop", prof_top, mat_grass, loc=(cx, cy, 0), seg=seg * 2, sm=True)
    # hanging crystal stalactites
    n_hang = max(5, int(radius * 2.2))
    for i in range(n_hang):
        a = (i / n_hang) * TAU + rng.uniform(-0.2, 0.2)
        rr = radius * rng.uniform(0.25, 0.78)
        ln = rng.uniform(0.35, 1.0) * (radius ** 0.7)
        zc = top_z - height * rng.uniform(0.55, 0.92)
        crystal(prefix + "_HangCrystal%d" % i, rng.uniform(0.10, 0.22) * radius ** 0.4, ln,
                (cx + math.cos(a) * rr, cy + math.sin(a) * rr, zc), mat_crystal,
                rot=(rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5), rng.uniform(0, TAU)), sides=5)
    # small stalactite rock teeth
    for i in range(n_hang + 4):
        a = (i / (n_hang + 4)) * TAU + 0.3
        rr = radius * rng.uniform(0.18, 0.62)
        ln = rng.uniform(0.25, 0.8) * radius ** 0.5
        cone(prefix + "_Tooth%d" % i, rng.uniform(0.12, 0.3) * radius ** 0.5, 0.0, ln,
             (cx + math.cos(a) * rr, cy + math.sin(a) * rr, top_z - height * 0.86 - ln * 0.2), mat_rock, verts=7, sm=False)
    # drift rocks orbiting island
    for i in range(max(4, int(radius * 1.4))):
        a = rng.uniform(0, TAU)
        rr = radius * rng.uniform(1.12, 1.45)
        zz = top_z - rng.uniform(0.05, height * 0.55)
        rock = ico(prefix + "_DriftRock%d" % i, rng.uniform(0.12, 0.32) * radius ** 0.35, (cx + math.cos(a) * rr, cy + math.sin(a) * rr, zz),
                   mat_rock, subd=2, sm=True)
        for v in rock.data.vertices:
            v.co *= 1.0 + noise.noise(v.co * 3.0 + Vector((seed, i, 0.3))) * 0.35
        rock.rotation_euler = (rng.uniform(0, 3), rng.uniform(0, 3), rng.uniform(0, 3))


def crystal_cluster(name, loc, mat, n=9, scale=1.0, seed=1, parent=None, mat_light=None):
    rng = random.Random(seed)
    grp = []
    for i in range(n):
        a = (i / n) * TAU + rng.uniform(-0.35, 0.35)
        rr = rng.uniform(0.08, 0.42) * scale
        h = rng.uniform(0.45, 1.25) * scale * (1.0 if i > 1 else 0.55)
        r = rng.uniform(0.10, 0.20) * scale
        tilt = rng.uniform(0.15, 0.55) * (0.4 if i == 0 else 1.0)
        rot = (math.cos(a) * tilt, math.sin(a) * tilt, rng.uniform(0, TAU))
        m = mat if (i % 3 != 0 or mat_light is None) else mat_light
        c = crystal("%s_C%d" % (name, i), r, h, (loc[0] + math.cos(a) * rr, loc[1] + math.sin(a) * rr, loc[2] + h * 0.38), m, rot=rot, sides=6)
        grp.append(c)
    ob = join(grp, name)
    if parent is not None:
        attach(ob, parent)
    return ob


def small_plant(name, x, y, z, mat_leaf, mat_flower=None, seed=1, scale=1.0, parent=None, fan=True):
    """Curved broad leaf / fern tuft (combined mesh)."""
    rng = random.Random(seed)
    verts, faces, uvs = [], [], []
    n_leaves = rng.randint(7, 12)
    for k in range(n_leaves):
        a = rng.uniform(0, TAU)
        ln = rng.uniform(0.25, 0.55) * scale
        wd = rng.uniform(0.06, 0.12) * scale
        bend = rng.uniform(0.25, 0.6) * scale
        segs = 6
        base = len(verts)
        for s in range(segs + 1):
            t = s / segs
            w = math.sin(t * PI) ** 0.7 * wd
            rad = t * ln
            h = math.sin(t * PI * 0.75) * bend + 0.02
            cx, cy = x + math.cos(a) * rad, y + math.sin(a) * rad
            px, py = -math.sin(a) * w, math.cos(a) * w
            verts += [(cx - px, cy - py, z + h), (cx + px, cy + py, z + h)]
            uvs += [(0.0, t), (1.0, t)]
        for s in range(segs):
            i0 = base + s * 2
            faces.append((i0, i0 + 1, i0 + 3, i0 + 2))
    me = bpy.data.meshes.new(name + "_mesh")
    me.from_pydata(verts, [], faces)
    me.update()
    uvl = me.uv_layers.new(name="UVMap")
    for poly in me.polygons:
        for li in poly.loop_indices:
            uvl.data[li].uv = uvs[me.loops[li].vertex_index]
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    _finish(ob, name, mat_leaf, None, True)
    # flowers
    if mat_flower is not None:
        for f in range(rng.randint(2, 5)):
            a = rng.uniform(0, TAU)
            rr = rng.uniform(0.05, 0.25) * scale
            flower = ico("%s_F%d" % (name, f), rng.uniform(0.025, 0.045) * scale,
                         (x + math.cos(a) * rr, y + math.sin(a) * rr, z + rng.uniform(0.16, 0.36) * scale),
                         mat_flower, subd=1, sm=True)
            flower.select_set(False)
    if parent is not None:
        attach(ob, parent)
    return ob


def grass_tufts(name, mat_grass, count, rmin, rmax, z, seed=1, height=0.22, avoid=None):
    """Combined mesh of many grass blades around an annulus."""
    rng = random.Random(seed)
    verts, faces, uvs = [], [], []
    for k in range(count):
        a = rng.uniform(0, TAU)
        rr = rng.uniform(rmin, rmax)
        x, y = math.cos(a) * rr, math.sin(a) * rr
        if avoid is not None and avoid(x, y):
            continue
        nblades = rng.randint(3, 6)
        for b in range(nblades):
            aa = rng.uniform(0, TAU)
            ln = rng.uniform(0.5, 1.2) * height
            w = rng.uniform(0.015, 0.03)
            bend = rng.uniform(-0.15, 0.15)
            ox, oy = x + rng.uniform(-0.06, 0.06), y + rng.uniform(-0.06, 0.06)
            dx, dy = math.cos(aa), math.sin(aa)
            px, py = -dy * w, dx * w
            base = len(verts)
            verts += [(ox - px, oy - py, z - 0.02), (ox + px, oy + py, z - 0.02),
                      (ox + dx * ln * 0.5 + px * 0.6 + bend, oy + dy * ln * 0.5 + py * 0.6, z + ln * 0.55),
                      (ox + dx * ln + bend * 1.6, oy + dy * ln + bend * 1.6, z + ln)]
            uvs += [(0, 0), (1, 0), (0.5, 0.6), (0.5, 1)]
            faces += [(base, base + 1, base + 2), (base, base + 2, base + 3)]
    me = bpy.data.meshes.new(name + "_mesh")
    me.from_pydata(verts, [], faces)
    me.update()
    uvl = me.uv_layers.new(name="UVMap")
    for poly in me.polygons:
        for li in poly.loop_indices:
            uvl.data[li].uv = uvs[me.loops[li].vertex_index]
    for p in me.polygons:
        p.use_smooth = True
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    ob.data.materials.append(mat_grass)
    return ob


def flower_patch(name, mat_stem, mats_flower, count, rmin, rmax, z, seed=1, avoid=None):
    rng = random.Random(seed)
    stems_v, stems_f = [], []
    flowers = []
    for k in range(count):
        a = rng.uniform(0, TAU)
        rr = rng.uniform(rmin, rmax)
        x, y = math.cos(a) * rr, math.sin(a) * rr
        if avoid is not None and avoid(x, y):
            continue
        h = rng.uniform(0.12, 0.30)
        stems_v += [(x, y, z - 0.01), (x + rng.uniform(-0.03, 0.03), y + rng.uniform(-0.03, 0.03), z + h)]
        stems_f.append((len(stems_v) - 2, len(stems_v) - 1))
        fm = rng.choice(mats_flower)
        f = ico("%s_F%d" % (name, k), rng.uniform(0.035, 0.06), (x, y, z + h), fm, subd=1, sm=True)
        flowers.append(f)
    # stems as thin boxes (cheap) -> join all flowers
    return join(flowers, name)


def make_book(name, loc, size=(0.5, 0.36, 0.12), cover=None, pages=None, rot=(0, 0, 0), bands=None, parent=None,
              bev=0.012, detail=True):
    """Book with rounded cover, inset pages, spine bands and optional page edge stripes."""
    w, d, h = size
    parts = []
    cv = box(name + "_Cover", (w, d, h), (0, 0, 0), cover, bev=min(0.02, h * 0.22), seg=3)
    parts.append(cv)
    pg = box(name + "_Pages", (w * 0.94, d * 0.93, h * 0.78), (0.012, 0.005, 0), pages, bev=0.004, seg=1)
    parts.append(pg)
    # spine ridge on -X side (so book's spine faces -X)
    sp = box(name + "_Spine", (w * 0.06, d * 0.985, h * 1.02), (-w * 0.48, 0, 0), cover, bev=0.01, seg=2)
    parts.append(sp)
    if detail and bands is not None:
        for k in range(2):
            bb = box(name + "_Band%d" % k, (w * 0.08, d * 1.02, h * 0.95), (-w * 0.48, (-0.28 + 0.56 * k) * d, 0), bands, bev=0.006, seg=1)
            parts.append(bb)
    if detail:
        # gold corner protectors
        for sx in (-1, 1):
            for sy in (-1, 1):
                c = box(name + "_Corner%d%d" % (sx, sy), (w * 0.10, d * 0.10, h * 1.03), (sx * w * 0.455, sy * d * 0.455, 0), bands, bev=0.006, seg=1)
                parts.append(c)
        # page edge lines on +X face
        for k in range(3):
            ln = box(name + "_Edge%d" % k, (w * 0.005, d * 0.88, h * 0.03), (w * 0.472, 0, (k - 1) * h * 0.22), pages, bev=0.0)
            parts.append(ln)
    ob = join(parts, name)
    ob.location = loc
    ob.rotation_euler = rot
    if parent is not None:
        attach(ob, parent)
    return ob


def open_book(name, loc, scale=1.0, cover=None, pages=None, ink=None, red=None, gold=None, page_lines=9):
    """Open book lying flat (spine along Z in local, pages facing +Z)."""
    parts = []
    W, D = 1.9 * scale, 1.22 * scale
    cv = box(name + "_Cover", (W, D, 0.055 * scale), (0, 0, 0), cover, bev=0.02 * scale, seg=3)
    parts.append(cv)
    # curved page blocks (two halves) using 12x12 grids rising to a valley/arch
    for side in (-1, 1):
        nx, ny = 16, 20
        verts, faces, uvs = [], [], []
        for iy in range(ny + 1):
            v = iy / ny
            for ix in range(nx + 1):
                u = ix / nx  # 0 at spine -> 1 outer edge
                x = side * (0.035 * scale + u * W * 0.47)
                # page block thickness arching near spine
                z = 0.06 * scale + (math.sin(min(1.0, u * 2.2) * PI * 0.5) ** 0.7) * 0.065 * scale + math.sin(v * PI) * 0.025 * scale
                z += (1 - u) * 0.055 * scale
                y = (v - 0.5) * D * 0.94
                verts.append((x, y, z))
                uvs.append((u * 0.5 + (0.0 if side < 0 else 0.5), v))
        for iy in range(ny):
            for ix in range(nx):
                a = iy * (nx + 1) + ix
                b = a + 1
                c = a + nx + 2
                d = a + nx + 1
                if side > 0:
                    faces.append((a, b, c, d))
                else:
                    faces.append((a, d, c, b))
        me = bpy.data.meshes.new(name + "_PageMesh%d" % side)
        me.from_pydata(verts, [], faces)
        me.update()
        uvl = me.uv_layers.new(name="UVMap")
        for poly in me.polygons:
            for li in poly.loop_indices:
                uvl.data[li].uv = uvs[me.loops[li].vertex_index]
        po = bpy.data.objects.new(name + "_Pages%d" % side, me)
        bpy.context.collection.objects.link(po)
        _finish(po, po.name, pages, None, True)
        # thickness side walls
        parts.append(po)
        # printed ink lines following page curvature
        if ink is not None:
            for li in range(page_lines):
                v = 0.12 + li / page_lines * 0.78
                if li == 0:
                    continue
                u0, u1 = 0.12, 0.86 - (li % 3) * 0.10
                if side < 0:
                    x0 = -0.035 * scale - u0 * W * 0.47
                    x1 = -0.035 * scale - u1 * W * 0.47
                else:
                    x0 = 0.035 * scale + u0 * W * 0.47
                    x1 = 0.035 * scale + u1 * W * 0.47
                zz = 0.06 * scale + 0.105 * scale + math.sin(v * PI) * 0.025 * scale + (side * 0.0)
                y = (v - 0.5) * D * 0.94
                # split into short bars following curve
                nseg = 4
                for sg in range(nseg):
                    xa = x0 + (x1 - x0) * sg / nseg
                    xb = x0 + (x1 - x0) * (sg + 1) / nseg
                    xm = (xa + xb) / 2
                    u_m = abs(xm) / (W * 0.47)
                    zm = 0.060 * scale + (math.sin(min(1.0, u_m * 2.2) * PI * 0.5) ** 0.7) * 0.065 * scale + math.sin(v * PI) * 0.025 * scale + (1 - u_m) * 0.055 * scale + 0.006
                    bar = box("%s_Line%d_%d_%d" % (name, side + 2, li, sg), (abs(xb - xa) * 0.92, 0.027 * scale, 0.004 * scale), (xm, y, zm), ink, bev=0.0)
                    parts.append(bar)
    # spine strip + ribbon bookmark
    if red is not None:
        rb = box(name + "_Ribbon", (0.075 * scale, D * 0.85, 0.015 * scale), (0.06 * scale, -D * 0.68, 0.075 * scale), red, bev=0.004)
        parts.append(rb)
        parts.append(box(name + "_RibbonEnd", (0.09 * scale, 0.16 * scale, 0.012 * scale), (0.06 * scale, -D * 1.10, 0.085 * scale), red, rot=(0.7, 0, 0.0), bev=0.003))
    ob = join(parts, name)
    # fix: joining objects loses per-object materials? Blender join keeps them as slots.
    ob.location = loc
    return ob


def scroll(name, loc, rot=(0, 0, 0), length=0.9, radius=0.11, mat_paper=None, mat_wood=None, mat_ribbon=None, parent=None):
    parts = []
    c = cyl(name + "_Roll", radius, length, (0, 0, 0), mat_paper, verts=48, rot=(PI / 2, 0, 0), sm=True)
    parts.append(c)
    for k in range(5):
        t = cyl(name + "_Layer%d" % k, radius * (0.45 + 0.11 * k), length * 0.985, (0, 0, 0), mat_paper, verts=40, rot=(PI / 2, 0, 0), sm=True)
        for v in t.data.vertices:
            pass
        parts.append(t)
    for sy in (-1, 1):
        parts.append(cyl(name + "_Cap%d" % sy, radius * 0.35, 0.03, (0, sy * length * 0.5, 0), mat_paper, verts=24, rot=(PI / 2, 0, 0)))
        parts.append(cyl(name + "_Rod%d" % sy, radius * 0.22, 0.12, (0, sy * (length * 0.5 + 0.04), 0), mat_wood, verts=24, rot=(PI / 2, 0, 0), bev=0.01))
    if mat_ribbon is not None:
        parts.append(torus(name + "_Ribbon", radius * 1.02, 0.025, (0, 0, 0), mat_ribbon, rot=(PI / 2, 0, 0), mseg=48, nseg=10))
        parts.append(box(name + "_Tassel", (0.055, 0.03, 0.26), (0, 0.02, -radius * 1.1), mat_ribbon, bev=0.01))
    ob = join(parts, name)
    ob.location = loc
    ob.rotation_euler = rot
    if parent is not None:
        attach(ob, parent)
    return ob


def candle(name, loc, scale=1.0, mat_wax=None, mat_flame=None, mat_brass=None):
    parts = []
    parts.append(lathe(name + "_Dish", [(0.0, 0.0), (0.18 * scale, 0.0), (0.21 * scale, 0.025 * scale), (0.2 * scale, 0.045 * scale), (0.05 * scale, 0.055 * scale), (0.0, 0.06 * scale)], mat_brass, seg=48))
    parts.append(lathe(name + "_Wax", [(0.0, 0.05 * scale), (0.095 * scale, 0.05 * scale), (0.10 * scale, 0.10 * scale), (0.098 * scale, 0.52 * scale), (0.09 * scale, 0.56 * scale), (0.07 * scale, 0.55 * scale), (0.06 * scale, 0.53 * scale), (0.0, 0.53 * scale)], mat_wax, seg=40))
    # drips
    for i in range(4):
        a = i * 1.7
        parts.append(sphere(name + "_Drip%d" % i, 0.026 * scale, (math.cos(a) * 0.099 * scale, math.sin(a) * 0.099 * scale, 0.42 * scale + 0.06 * scale * i), mat_wax, seg=16, rings=10, scale=(1.0, 1.0, 2.0)))
    # wick + flame
    parts.append(cyl(name + "_Wick", 0.008 * scale, 0.08 * scale, (0, 0, 0.58 * scale), mat("wick", "#1a1410", 0.9), verts=10))
    fl = lathe(name + "_Flame", [(0.0, 0.0), (0.045 * scale, 0.02 * scale), (0.06 * scale, 0.08 * scale), (0.035 * scale, 0.19 * scale), (0.0, 0.30 * scale)], mat_flame, loc=(0, 0, 0.60 * scale), seg=28, sm=True)
    parts.append(fl)
    ob = join(parts, name)
    ob.location = loc
    return ob


def make_mug(name, loc, mat_ceramic, mat_band, mat_coffee):
    parts = []
    # outer wall + inner wall via lathe profile
    prof = [(0.0, 0.0), (0.19, 0.0), (0.225, 0.025), (0.235, 0.06), (0.24, 0.38), (0.245, 0.40), (0.225, 0.405),
            (0.215, 0.39), (0.205, 0.36), (0.20, 0.08), (0.17, 0.06), (0.0, 0.06)]
    parts.append(lathe(name + "_Body", prof, mat_ceramic, seg=64))
    parts.append(torus(name + "_RimBand", 0.238, 0.022, (0, 0, 0.395), mat_band, mseg=64, nseg=14))
    parts.append(torus(name + "_BaseBand", 0.222, 0.012, (0, 0, 0.048), mat_band, mseg=64, nseg=10))
    # handle
    parts.append(tube(name + "_Handle", [(0.22, 0, 0.32), (0.36, 0, 0.35), (0.43, 0, 0.25), (0.38, 0, 0.13), (0.235, 0, 0.14)], 0.035, mat_ceramic, res=14, bres=8, radii=[1.1, 1.0, 1.0, 1.0, 1.05]))
    parts.append(lathe(name + "_Coffee", [(0.0, 0.0), (0.198, 0.0), (0.198, 0.012), (0.0, 0.012)], mat_coffee, loc=(0, 0, 0.35), seg=48))
    # embossed emblem: small golden ring + quill shape
    parts.append(torus(name + "_Emblem", 0.085, 0.012, (0, -0.235, 0.23), mat_band, rot=(PI / 2, 0, 0), mseg=48, nseg=10))
    ob = join(parts, name)
    ob.location = loc
    return ob


# ------------------------------------------------------------------ STUDY scene
def build_study():
    clean()
    grass = pbr("grass_tex", "grass")
    rock = pbr("rock_tex", "rock")
    deck = pbr("deck_wood_tex", "deck_wood")
    dark = pbr("dark_wood_tex", "dark_wood")
    paper = pbr("paper_tex", "paper")
    parch = pbr("parchment_tex", "parchment")
    leather = pbr("leather_tex", "leather")
    cover_blue = pbr("book_cover_tex", "book_cover")
    brass = pbr("brass_tex", "brass", metal=0.85)
    fabric = pbr("fabric_tex", "fabric")
    fur = pbr("fur_tex", "fur")
    ceramic = pbr("ceramic_tex", "ceramic")
    marble = pbr("marble_tex", "marble")
    starmap = pbr("starmap_tex", "starmap")
    iron = pbr("iron_tex", "iron", metal=0.65)
    crystal_mat = pbr_emit_tex("crystal_glow_mat", "crystal_glow.png", "#3fd7e6", 1.15, 0.15, 0.25)
    amber_glow = mat("amber_glow", "#ffb347", 0.3, 0.1, "#ff7a22", 2.2)
    warm_bulb = mat("lamp_bulb", "#fff0c8", 0.2, 0.0, "#ffcf8a", 4.0)
    cream = mat("cat_cream", "#f6e7cf", 0.85)
    orange_dark = mat("cat_orange_dark", "#d77b2d", 0.82)
    pink = mat("cat_pink", "#e8949a", 0.7)
    black = mat("cat_black", "#171416", 0.35)
    glass_dark = mat("glasses_dark", "#241a16", 0.32, 0.55)
    lens_glass = mat("lens_glass", "#cfe6ff", 0.05, 0.0, "#9fc4ff", 0.25, alpha=0.16)
    ink_dark = mat("ink_dark", "#161b2c", 0.5)
    red_ribbon = pbr("fabric_ribbon", "fabric")
    green_book = mat("book_green", "#1f5449", 0.62, 0.05)
    red_book = pbr("book_red_tex", "leather")
    blue_book = mat("book_blue", "#26446e", 0.58, 0.08)
    gold_book = mat("book_gold", "#8c6a22", 0.55, 0.25)
    teal_book = mat("book_teal", "#1d4a5e", 0.58, 0.08)
    purple_book = mat("book_purple", "#4c2e66", 0.6, 0.06)
    pine_a = pbr("pine_a", "grass")
    quill_cream = mat("quill_cream", "#f5ead6", 0.72)
    quill_orange = mat("quill_orange", "#f59a4b", 0.72)
    glass_teal = mat("glass_teal", "#3b6d78", 0.12, 0.15, "#2e8b96", 0.25, alpha=0.36)
    envelope_m = pbr("envelope_mat", "parchment")
    wax_m = mat("wax_red", "#a51f28", 0.4, 0.05, "#5a0a10", 0.25)

    # ---------------- island & deck
    island_rock("Island", 3.85, 0.02, 3.6, rock, crystal_mat, seed=11, mat_grass=grass, seg=80)
    # torch/rim glow ring
    torus("Deck_Rim", 2.64, 0.045, (0, 0, 0.21), amber_glow, mseg=160, nseg=14)
    deck_ob = lathe("Deck", [(0.0, 0.215), (1.2, 0.215), (2.3, 0.215), (2.59, 0.21), (2.63, 0.19), (2.63, 0.11), (2.56, 0.07), (0.0, 0.07)], deck, seg=128)
    # deck edge banding + brass nails
    torus("Deck_Band", 2.635, 0.024, (0, 0, 0.14), brass, mseg=160, nseg=12)
    for i in range(24):
        a = i / 24 * TAU
        sphere("Deck_Nail_%d" % i, 0.032, (math.cos(a) * 2.45, math.sin(a) * 2.45, 0.219), brass, seg=16, rings=8, scale=(1, 1, 0.5))
    # rug: layered rings with ornate starmap center medallion
    lathe("Deck_Rug", [(0.0, 0.219), (1.3, 0.219), (2.05, 0.219), (2.1, 0.213), (2.1, 0.2), (0.0, 0.2)], fabric, seg=128)
    torus("Rug_TrimA", 1.72, 0.028, (0, 0, 0.226), brass, mseg=128, nseg=10)
    torus("Rug_TrimB", 1.92, 0.016, (0, 0, 0.226), brass, mseg=128, nseg=8)
    # medallion disc with starmap on rug front-center
    cyl("Rug_Medallion", 0.62, 0.012, (0.15, -0.72, 0.228), starmap, verts=64, sm=True, bev=0.004)
    torus("Rug_MedallionRing", 0.64, 0.022, (0.15, -0.72, 0.232), brass, mseg=96, nseg=10)

    # stepping stones off deck (left-front)
    stone_m = pbr("stone_path", "rock")
    for i in range(6):
        x = -3.25 - i * 0.55
        y = -1.75 - i * 0.24
        z = 0.33 + math.sin(i * 1.2) * 0.22
        s = cyl("StepStone_%d" % i, 0.28 - i * 0.02, 0.13, (x, y, z), stone_m, verts=32, sm=True, bev=0.035, seg=2)
        for v in s.data.vertices:
            v.co.x += math.sin(v.co.y * 13 + i) * 0.015
            v.co.y += math.cos(v.co.x * 11 + i) * 0.015

    # ---------------- pines (fluffy layered high-res)
    def pine(name, x, y, scale=1.0, tone=0, seed=0):
        rng = random.Random(seed)
        base_z = 0.10
        # trunk with root flares
        trunk = lathe(name + "_Trunk", [(0.0, 0.0), (0.18 * scale, 0.0), (0.12 * scale, 0.25 * scale), (0.085 * scale, 0.9 * scale),
                                        (0.06 * scale, 1.8 * scale), (0.03 * scale, 2.35 * scale), (0.0, 2.4 * scale)], dark,
                      loc=(x, y, base_z), seg=20)
        for v in trunk.data.vertices:
            if v.co.z < 0.5 * scale:
                a = math.atan2(v.co.y, v.co.x)
                v.co.x *= 1.0 + 0.45 * (math.sin(a * 5 + seed) * 0.5 + 0.5) * (1 - v.co.z / (0.6 * scale))
                v.co.y *= 1.0 + 0.45 * (math.cos(a * 4 + seed) * 0.5 + 0.5) * (1 - v.co.z / (0.6 * scale))
        # tiers of scalloped foliage
        tiers = 7
        for i in range(tiers):
            t = i / (tiers - 1)
            rr = (1.05 - 0.76 * t) * scale * rng.uniform(0.92, 1.06)
            zc = base_z + (0.72 + t * 1.75) * scale
            h = (0.62 - 0.18 * t) * scale
            # lathe with 3 rings: drooping skirt with scalloped radius
            prof = [(0.0, 0.0), (rr * 0.62, h * 0.18), (rr, h * 0.30), (rr * 0.84, h * 0.20), (rr * 0.6, h * 0.55), (rr * 0.3, h * 0.95), (0.0, h * 1.25)]
            fol = lathe("%s_Tier%d" % (name, i), prof, pine_a, loc=(x + rng.uniform(-0.05, 0.05), y + rng.uniform(-0.05, 0.05), zc), seg=56)
            for v in fol.data.vertices:
                a = math.atan2(v.co.y, v.co.x)
                d = math.hypot(v.co.x, v.co.y)
                if d > 0.05:
                    f = 1.0 + 0.16 * math.sin(a * 9 + i * 1.7 + seed) + 0.08 * math.sin(a * 17 + v.co.z * 7.0)
                    v.co.x *= f
                    v.co.y *= f
                    v.co.z += math.sin(a * 7 + seed) * 0.04 * scale
            # hanging lantern on one tier
            if i in (1, 3):
                a = 0.6 + i * 2.1 + seed
                lx, ly = x + math.cos(a) * rr * 0.92, y + math.sin(a) * rr * 0.92
                lz = zc + h * 0.22
                tube("%s_LanternCord%d" % (name, i), [(lx, ly, lz), (lx, ly, lz - 0.16 * scale)], 0.012 * scale, brass, res=4, bres=3)
                sphere("%s_Lantern%d" % (name, i), 0.085 * scale, (lx, ly, lz - 0.25 * scale), mat("pine_lantern", "#ffd48a", 0.3, 0.0, "#ffab45", 4.0), seg=24, rings=16)
                torus("%s_LanternCap%d" % (name, i), 0.075 * scale, 0.016 * scale, (lx, ly, lz - 0.15 * scale), brass, mseg=32, nseg=8)
                torus("%s_LanternBase%d" % (name, i), 0.07 * scale, 0.014 * scale, (lx, ly, lz - 0.345 * scale), brass, mseg=32, nseg=8)

    pine("Pine_A", -3.0, 1.95, 1.12, seed=1)
    pine("Pine_B", -2.2, 2.72, 0.82, seed=2)
    pine("Pine_C", 0.45, 3.05, 0.92, seed=3)
    pine("Pine_D", 3.1, 1.9, 0.72, seed=4)

    # rim crystals clusters
    for i, (x, y, sc, sd) in enumerate([(3.2, -1.0, 0.85, 1), (-3.35, 0.55, 0.7, 2), (2.15, 2.15, 0.55, 3), (-1.0, 2.95, 0.5, 4), (3.25, 0.45, 0.55, 5), (-3.1, -1.1, 0.42, 6)]):
        crystal_cluster("RimCrystal_%d" % i, (x, y, 0.1), crystal_mat, n=7, scale=sc * 0.9, seed=sd)

    # ---------------- easel + big open book (hero, upper-left-center)
    easel_x, easel_y = -0.72, 0.58
    el = pbr("easel_wood", "dark_wood")
    for sx in (-1, 1):
        box("Easel_LegF%d" % sx, (0.085, 0.09, 2.15), (easel_x + sx * 0.52, easel_y - 0.30, 1.16), el, rot=(0.13, sx * 0.10, 0), bev=0.025, seg=3)
        box("Easel_LegB%d" % sx, (0.075, 0.075, 2.42), (easel_x + sx * 0.44, easel_y + 0.58, 1.10), el, rot=(-0.36, sx * 0.08, 0), bev=0.02, seg=3)
        sphere("Easel_Foot%d" % sx, 0.095, (easel_x + sx * 0.52, easel_y - 0.43, 0.26), brass, seg=24, rings=14, scale=(1, 1, 0.7))
        sphere("Easel_BackFoot%d" % sx, 0.075, (easel_x + sx * 0.44, easel_y + 0.99, 0.24), brass, seg=24, rings=14, scale=(1, 1, 0.7))
    box("Easel_Cross", (1.28, 0.07, 0.10), (easel_x, easel_y - 0.34, 0.60), el, rot=(0.13, 0, 0), bev=0.025, seg=3)
    box("Easel_Shelf", (1.86, 0.30, 0.10), (easel_x, easel_y - 0.30, 1.42), el, rot=(0.15, 0, 0), bev=0.035, seg=3)
    # brass hinge + butterfly knobs
    for sx in (-1, 1):
        torus("Easel_Hinge%d" % sx, 0.09, 0.028, (easel_x + sx * 0.62, easel_y - 0.36, 0.62), brass, rot=(0, PI / 2, 0), mseg=40, nseg=12)
    # open book on easel tilted back
    tilt = math.radians(-17)
    book_c = (easel_x, easel_y - 0.10, 2.13)
    parts = []
    parts.append(box("HeroCover", (1.96, 0.085, 1.34), book_c, leather, rot=(PI / 2 + tilt, 0, 0), bev=0.035, seg=3))
    # page blocks: curved sheets left/right with layered page edges
    for side, sx in (("L", -1), ("R", 1)):
        px = book_c[0] + sx * 0.455
        # stacked pages block (thick, with stepped page edges)
        for layer in range(4):
            off = layer * 0.012
            pg = box("HeroPages%s_%d" % (side, layer), (0.82 - layer * 0.012, 0.028, 1.16 - layer * 0.01),
                     (px + sx * off * 0.3, book_c[1] - 0.05 - off * 0.7, book_c[2] + off * 0.3), paper, rot=(PI / 2 + tilt, 0, 0), bev=0.012, seg=2)
            parts.append(pg)
        # top page curved sheet
        nx, nz = 14, 22
        verts, faces, uvs = [], [], []
        for iz in range(nz + 1):
            v = iz / nz
            for ix in range(nx + 1):
                u = ix / nx  # 0 spine -> 1 outer
                lx = sx * (0.035 + u * 0.80)
                # local page plane: X across, Z up; arch near spine (for left, x negative)
                lz = (1 - math.sin(min(1.0, (1 - u if True else u)) * PI * 0.5)) * 0.0
                # page curls up at outer + spine valley
                curl = math.sin(u * PI) * 0.035 + (1 - u) ** 2 * 0.04
                ly = -0.085 - curl
                verts.append((lx, ly, (v - 0.5) * 1.20))
                uvs.append((u * 0.5, v))
        for iz in range(nz):
            for ix in range(nx):
                a = iz * (nx + 1) + ix
                b = a + 1
                c = a + nx + 2
                d = a + nx + 1
                if (side == "R"):
                    faces.append((a, b, c, d))
                else:
                    faces.append((a, d, c, b))
        me = bpy.data.meshes.new("HeroPageSheet" + side)
        me.from_pydata(verts, [], faces)
        me.update()
        uvl = me.uv_layers.new(name="UVMap")
        for poly in me.polygons:
            for li in poly.loop_indices:
                uvl.data[li].uv = uvs[me.loops[li].vertex_index]
        po = bpy.data.objects.new("HeroPageSheet" + side, me)
        bpy.context.collection.objects.link(po)
        _finish(po, po.name, paper, None, True)
        po.location = (px, book_c[1] - 0.065, book_c[2])
        po.rotation_euler = (tilt, 0, 0)
        parts.append(po)
        # ink text bars following page curve
        lines = 9
        for li in range(lines):
            v = 0.86 - li * 0.074
            lw = 0.66 - (li % 4) * 0.085
            if li == 0:
                continue
            for seg in range(5):
                u0 = 0.10 + (lw / 0.82) * seg / 5.0
                u1 = 0.10 + (lw / 0.82) * (seg + 1) / 5.0
                xm = sx * (0.035 + (u0 + u1) * 0.5 * 0.80)
                curl = math.sin((u0 + u1) * 0.5 * PI) * 0.035 + (1 - (u0 + u1) * 0.5) ** 2 * 0.04
                bar = box("HeroLine%s_%d_%d" % (side, li, seg), (abs(u1 - u0) * 0.80 * 0.92, 0.010, 0.022),
                          (px + xm, book_c[1] - 0.105 - curl, book_c[2] + (v - 0.5) * 1.16), ink_dark, rot=(tilt, 0, 0), bev=0.0)
                parts.append(bar)
        # headings
        heading = "KARMA & QUILL" if side == "L" else "THE DAILY THREAD"
        ht = mat("head_ink_%s" % side, "#1a2030", 0.45)
        hx = px + sx * 0.34
        hz = book_c[2] + 0.455
        hy = book_c[1] - 0.115 - 0.035
        parts.append(text3d("Book_Heading" + side, heading, (hx, hy, hz), 0.128, ht, rot=(PI / 2 + tilt, 0, 0), extrude=0.004))
        # gold corner guards
        for cz in (-0.62, 0.62):
            for cx in (-0.86, 0.86):
                parts.append(box("HeroCorner%s%s%s" % (side, cx, cz), (0.14, 0.095, 0.14), (book_c[0] + cx, book_c[1] - 0.02, book_c[2] + cz), brass, rot=(PI / 2 + tilt, 0, 0), bev=0.02, seg=2))
    parts.append(box("HeroSpine", (0.09, 0.125, 1.36), book_c, dark, rot=(PI / 2 + tilt, 0, 0), bev=0.025, seg=3))
    parts.append(box("Book_Ribbon", (0.085, 0.026, 0.76), (book_c[0] + 0.07, book_c[1] - 0.115, book_c[2] - 0.86), red_ribbon, rot=(PI / 2 + tilt, 0, 0), bev=0.006))
    parts.append(box("Book_RibbonTail", (0.085, 0.19, 0.012), (book_c[0] + 0.07, book_c[1] - 0.36, book_c[2] - 1.25), red_ribbon, rot=(0.5, 0, 0), bev=0.004))
    book_hero = join(parts, "Easel_BookHero")

    # ---------------- bookshelf behind right (tall, ornate)
    bx, by = 2.12, 1.62
    sh_parts = []
    sh_parts.append(box("Shelf_Back", (2.05, 0.12, 2.55), (bx, by + 0.22, 1.46), dark, bev=0.03, seg=3))
    # arched crown on top
    sh_parts.append(lathe("Shelf_Crown", [(0.0, 0.0), (1.18, 0.0), (1.22, 0.04), (1.10, 0.10), (0.75, 0.18), (0.3, 0.28), (0.0, 0.31)], dark, loc=(bx, by, 2.72), seg=48, scale=(1.0, 0.46, 1.0)))
    for sx in (-1.02, 1.02):
        sh_parts.append(box("Shelf_Side%d" % int(sx * 10), (0.13, 0.52, 2.66), (bx + sx, by, 1.48), dark, bev=0.03, seg=3))
        # pilaster columns
        sh_parts.append(cyl("Shelf_Col%d" % int(sx * 10), 0.075, 2.50, (bx + sx - 0.02 * (1 if sx > 0 else -1), by - 0.26, 1.50), deck, verts=32, bev=0.012, seg=2))
        sh_parts.append(sphere("Shelf_ColBase%d" % int(sx * 10), 0.10, (bx + sx - 0.02 * (1 if sx > 0 else -1), by - 0.26, 0.24), brass, seg=24, rings=14, scale=(1, 1, 0.7)))
        sh_parts.append(sphere("Shelf_ColCap%d" % int(sx * 10), 0.11, (bx + sx - 0.02 * (1 if sx > 0 else -1), by - 0.26, 2.66), brass, seg=24, rings=14, scale=(1, 1, 0.6)))
    shelves = (0.26, 0.86, 1.46, 2.06, 2.63)
    for i, sz in enumerate(shelves):
        sh_parts.append(box("Shelf_Board%d" % i, (2.12, 0.54, 0.10), (bx, by, sz), deck if i % 2 == 0 else dark, bev=0.02, seg=3))
        if i < len(shelves):
            rng = random.Random(300 + i)
            xcur = -0.88
            cols = [green_book, red_book, blue_book, gold_book, teal_book, purple_book, cover_blue, leather]
            bm = brass
            while xcur < 0.82:
                w = rng.uniform(0.11, 0.22)
                if xcur + w > 0.92:
                    break
                hh = rng.uniform(0.34, 0.48)
                if i == 0:
                    hh = rng.uniform(0.36, 0.44)
                if i == 3:
                    hh = rng.uniform(0.30, 0.40)
                dd = rng.uniform(0.30, 0.38)
                tiltb = rng.choice([0, 0, 0, 0, 0.10, -0.09, 0.16])
                cm = cols[rng.randrange(len(cols))]
                bk = make_book("ShelfBook_%d_%d" % (i, int(xcur * 100)), (bx + xcur + w / 2, by - 0.04 + rng.uniform(-0.03, 0.03), sz + 0.055 + hh / 2),
                               (w, dd, hh), cm, paper, rot=(0, tiltb, 0), bands=bm, detail=(w > 0.13))
                sh_parts.append(bk)
                xcur += w + rng.uniform(0.012, 0.04)
            # decorative objects on some shelves
            if i == 0:
                # stacked horizontal books + small globe
                for k in range(2):
                    sh_parts.append(box("ShelfFlatBook%d" % k, (0.52, 0.34, 0.09), (bx + 0.52, by - 0.08, sz + 0.10 + k * 0.095), cols[k], rot=(0, 0, 0.12 * (k * 2 - 1)), bev=0.02, seg=2))
            if i == 2:
                sh_parts.append(sphere("ShelfGlobe", 0.17, (bx + 0.60, by - 0.10, sz + 0.30), starmap, seg=48, rings=28))
                sh_parts.append(torus("ShelfGlobeRing", 0.20, 0.018, (bx + 0.60, by - 0.10, sz + 0.30), brass, rot=(0.4, 0.25, 0), mseg=56, nseg=10))
                sh_parts.append(lathe("ShelfGlobeStand", [(0.0, 0.0), (0.13, 0.0), (0.10, 0.045), (0.035, 0.06), (0.025, 0.20), (0.0, 0.21)], brass, loc=(bx + 0.60, by - 0.10, sz + 0.05), seg=32))
            if i == 3:
                # lantern + crystal
                sh_parts.append(cyl("ShelfLanternBase", 0.13, 0.03, (bx - 0.52, by - 0.10, sz + 0.075), brass, verts=32, bev=0.008))
                sh_parts.append(sphere("ShelfLanternBody", 0.12, (bx - 0.52, by - 0.10, sz + 0.20), mat("shelf_lantern_glow", "#ffd48a", 0.3, 0.0, "#ffb04a", 3.2), seg=32, rings=20))
                sh_parts.append(lathe("ShelfLanternTop", [(0.0, 0.0), (0.16, 0.0), (0.12, 0.06), (0.04, 0.11), (0.0, 0.12)], brass, loc=(bx - 0.52, by - 0.10, sz + 0.27), seg=32))
                sh_parts.append(crystal_cluster("ShelfCrystal", (bx + 0.48, by - 0.08, sz + 0.05), crystal_mat, n=6, scale=0.38, seed=5))
    shelf_ob = join(sh_parts, "Bookshelf")

    # ---------------- floor lamp (left back)
    lx, ly = -2.96, 0.38
    lamp_parts = []
    lamp_parts.append(lathe("Lamp_Base", [(0.0, 0.0), (0.34, 0.0), (0.38, 0.035), (0.36, 0.07), (0.22, 0.10), (0.10, 0.12), (0.075, 0.20), (0.0, 0.20)], brass, loc=(lx, ly, 0.21), seg=48, subsurf=1))
    for k in range(3):
        a = k / 3 * TAU + 0.4
        lamp_parts.append(tube("Lamp_Foot%d" % k, [(lx + math.cos(a) * 0.12, ly + math.sin(a) * 0.12, 0.28), (lx + math.cos(a) * 0.3, ly + math.sin(a) * 0.3, 0.245), (lx + math.cos(a) * 0.4, ly + math.sin(a) * 0.4, 0.22)], 0.028, brass, res=8, bres=5, radii=[1.2, 1.0, 0.85]))
    lamp_parts.append(cyl("Lamp_Stem", 0.038, 1.82, (lx, ly, 1.22), brass, verts=32, bev=0.01, seg=2))
    for zz in (0.62, 1.22, 1.82):
        lamp_parts.append(torus("Lamp_Knob%.2f" % zz, 0.06, 0.022, (lx, ly, zz), brass, mseg=36, nseg=12))
    lamp_parts.append(tube("Lamp_Arm", [(lx, ly, 2.10), (lx + 0.14, ly - 0.02, 2.28), (lx + 0.34, ly - 0.04, 2.30), (lx + 0.54, ly - 0.04, 2.22)], 0.032, brass, res=14, bres=7, radii=[1.1, 1.0, 0.95, 0.8]))
    # ornate shade: double layered lathe with scalloped edge + ribs (compact so it never hides the easel book)
    shade_profile = [(0.0, 0.30), (0.14, 0.285), (0.35, 0.10), (0.43, 0.0), (0.415, -0.012), (0.33, 0.085), (0.13, 0.26), (0.0, 0.275)]
    shx, shy, shz = lx + 0.57, ly - 0.04, 2.26
    lamp_parts.append(lathe("Lamp_Shade", shade_profile, mat("lamp_shade_glow", "#ff9a55", 0.55, 0.0, "#ff6a25", 0.72), loc=(shx, shy, shz), seg=64, sm=True))
    for k in range(8):
        a = k / 8 * TAU
        lamp_parts.append(tube("Lamp_ShadeRib%d" % k, [(shx + math.cos(a) * 0.13, shy + math.sin(a) * 0.13, shz + 0.275), (shx + math.cos(a) * 0.30, shy + math.sin(a) * 0.30, shz + 0.145), (shx + math.cos(a) * 0.425, shy + math.sin(a) * 0.425, shz + 0.005)], 0.011, brass, res=6, bres=4))
    lamp_parts.append(sphere("Lamp_Bulb", 0.105, (shx, shy, shz + 0.085), warm_bulb, seg=32, rings=20))
    lamp_parts.append(tube("Lamp_Chain", [(shx - 0.16, shy - 0.07, shz + 0.12), (shx - 0.16, shy - 0.07, shz - 0.22)], 0.008, brass, res=4, bres=3))
    lamp_parts.append(sphere("Lamp_ChainBead", 0.028, (shx - 0.16, shy - 0.07, shz - 0.255), brass, seg=20, rings=12))
    lamp_ob = join(lamp_parts, "FloorLamp")

    # ---------------- desk props (front)
    # mug
    make_mug("Mug", (-0.32, -1.44, 0.225), ceramic, mat("mug_orange_glaze", "#e06a2e", 0.25, 0.05), pbr("coffee_mat", "leather"))
    # book stack left-front
    for i, (w, d, h, m, rz) in enumerate([(1.0, 0.72, 0.17, green_book, 0.10), (0.88, 0.63, 0.14, red_book, -0.18), (0.78, 0.56, 0.13, cover_blue, 0.25)]):
        b = make_book("StackBook_%d" % i, (-1.72, -1.36, 0.225 + 0.095 + i * 0.165), (w, d, h), m, paper, rot=(0, 0, rz), bands=brass, detail=True)
    # loose parchment scroll on stack
    scroll("StackScroll", (-1.63, -1.30, 0.225 + 0.165 * 3 + 0.10), rot=(0.25, 0.15, 0.6), length=0.72, radius=0.10, mat_paper=parch, mat_wood=dark, mat_ribbon=red_ribbon)
    # ink bottle + quill stand
    ix, iy = 0.52, -1.10
    ink_parts = []
    ink_parts.append(lathe("InkBottle", [(0.0, 0.0), (0.20, 0.0), (0.24, 0.03), (0.24, 0.20), (0.22, 0.27), (0.14, 0.31), (0.12, 0.36), (0.145, 0.38), (0.145, 0.43), (0.11, 0.44), (0.0, 0.44)], glass_dark, seg=48, subsurf=1))
    ink_parts.append(cyl("InkBottle_Ink", 0.205, 0.11, (0, 0, 0.12), mat("ink_liquid", "#0e1b3a", 0.12, 0.1, "#163a78", 0.25), verts=48))
    ink_parts.append(cyl("InkBottle_Lid", 0.16, 0.075, (0, 0, 0.475), brass, verts=48, bev=0.018, seg=3))
    ink_parts.append(sphere("InkBottle_LidTop", 0.06, (0, 0, 0.535), brass, seg=32, rings=16, scale=(1, 1, 0.55)))
    ink_parts.append(torus("InkBottle_NeckRing", 0.15, 0.018, (0, 0, 0.40), brass, mseg=64, nseg=12))
    # parchment label
    label = box("InkBottle_Label", (0.26, 0.015, 0.16), (0, -0.238, 0.18), parch, bev=0.004)
    ink_parts.append(label)
    ink_ob = join(ink_parts, "InkBottle")
    ink_ob.location = (ix, iy, 0.225)

    # envelope + wax seal (front center)
    ex, ey = -0.78, -1.92
    env_parts = []
    env_parts.append(box("Envelope", (0.92, 0.60, 0.028), (0, 0, 0), parch, rot=(0, 0, 0.22), bev=0.012, seg=3))
    env_parts.append(box("EnvelopeFlap", (0.92, 0.30, 0.018), (0.0, -0.10, 0.025), paper, rot=(0, 0, 0.22), bev=0.01, seg=2))
    # wax seal
    seal_c = (ex + 0.02, ey + 0.02, 0.225 + 0.055)
    env_parts.append(lathe("WaxSeal", [(0.0, 0.0), (0.105, 0.0), (0.115, 0.018), (0.095, 0.038), (0.06, 0.046), (0.0, 0.048)], wax_m, loc=(ex + 0.04, ey + 0.05, 0.225 + 0.025), seg=48, subsurf=1))
    env_parts.append(torus("WaxSealRing", 0.065, 0.010, (ex + 0.04, ey + 0.05, 0.225 + 0.068), brass, mseg=44, nseg=10))
    env_ob = join(env_parts, "EnvelopeLetter")

    # loose sheets + pen + magnifier + hourglass + candle near books
    for i, (px, py, rz) in enumerate([(-2.25, -0.85, 0.5), (-2.05, -0.95, -0.25), (-1.45, -2.02, 0.35)]):
        sheet = box("LooseSheet_%d" % i, (0.58, 0.78, 0.010), (px, py, 0.228), paper, rot=(0, 0, rz), bev=0.004)
        for li in range(6):
            lx2 = px + math.cos(rz) * (-0.22 + 0.0) - math.sin(rz) * ((li - 2.5) * 0.085)
            ly2 = py + math.sin(rz) * 0.0 + math.cos(rz) * ((li - 2.5) * 0.085)
            box("SheetLine%d_%d" % (i, li), (0.36 - (li % 3) * 0.05, 0.018, 0.004), (lx2 + 0.03, ly2, 0.235), ink_dark, rot=(0, 0, rz), bev=0.0)
    # brass pen
    tube("BrassPen", [(-1.35, -1.82, 0.25), (-1.05, -1.93, 0.25)], 0.028, brass, res=6, bres=6, radii=[1.0, 0.35])
    tube("BrassPenTip", [(-1.02, -1.94, 0.25), (-0.96, -1.955, 0.25)], 0.018, dark, res=4, bres=4, radii=[0.8, 0.1])
    # magnifying glass
    mg_c = (0.92, -1.78, 0.26)
    mg = []
    mg.append(torus("Magnifier_Frame", 0.17, 0.024, (mg_c[0], mg_c[1], mg_c[2] + 0.02), brass, mseg=64, nseg=14))
    mg.append(cyl("Magnifier_Lens", 0.16, 0.012, (mg_c[0], mg_c[1], mg_c[2] + 0.02), lens_glass, verts=48))
    mg.append(tube("Magnifier_Handle", [(mg_c[0] + 0.15, mg_c[1] - 0.11, mg_c[2] + 0.02), (mg_c[0] + 0.42, mg_c[1] - 0.33, mg_c[2] + 0.03)], 0.032, dark, res=6, bres=6, radii=[0.8, 1.05]))
    mg.append(torus("Magnifier_HandleEnd", 0.034, 0.014, (mg_c[0] + 0.43, mg_c[1] - 0.34, mg_c[2] + 0.03), brass, mseg=32, nseg=10))
    # candle on left deck
    candle("DeskCandle", (-2.25, 0.15, 0.22), scale=1.15, mat_wax=mat("candle_wax", "#ead9bd", 0.55), mat_flame=mat("candle_flame", "#ffd27a", 0.2, 0.0, "#ffb347", 3.6), mat_brass=brass)
    # hourglass near bookshelf
    hg_parts = []
    hgx, hgy, hgz = 0.25, 0.55, 0.228
    hg_parts.append(lathe("Hourglass_Profile", [(0.0, 0.0), (0.16, 0.0), (0.17, 0.02), (0.13, 0.05), (0.05, 0.17), (0.04, 0.22), (0.05, 0.27), (0.13, 0.39), (0.17, 0.42), (0.16, 0.44), (0.0, 0.44)], lens_glass, loc=(hgx, hgy, hgz + 0.12), seg=40))
    hg_parts.append(lathe("Hourglass_SandTop", [(0.0, 0.0), (0.085, 0.0), (0.04, 0.08), (0.0, 0.10)], mat("sand_gold", "#e3b96a", 0.8), loc=(hgx, hgy, hgz + 0.33), seg=28))
    hg_parts.append(lathe("Hourglass_SandBot", [(0.0, 0.0), (0.12, 0.0), (0.10, 0.03), (0.0, 0.09)], mat("sand_gold", "#e3b96a", 0.8), loc=(hgx, hgy, hgz + 0.145), seg=28))
    for sz in (0.10, 0.58):
        hg_parts.append(cyl("Hourglass_Cap%.2f" % sz, 0.185, 0.04, (hgx, hgy, hgz + sz), dark, verts=48, bev=0.012, seg=2))
        hg_parts.append(torus("Hourglass_Ring%.2f" % sz, 0.17, 0.016, (hgx, hgy, hgz + sz), brass, mseg=48, nseg=10))
    for k in range(3):
        a = k / 3 * TAU
        hg_parts.append(cyl("Hourglass_Post%d" % k, 0.018, 0.46, (hgx + math.cos(a) * 0.155, hgy + math.sin(a) * 0.155, hgz + 0.34), brass, verts=14))
    join(hg_parts, "Hourglass")

    # ---------------- floating quill (custom feather vanes, high-detail)
    qp = empty("QuillPivot", (0.40, -1.12, 2.24))
    q_parts = []
    q_parts.append(tube("Quill_Shaft", [(0, 0, -1.05), (0, 0, 0.1), (0.03, 0, 1.0), (0.07, 0, 1.92)], 0.026, quill_cream, res=20, bres=8, radii=[0.35, 0.75, 0.85, 0.15]))
    # feather vane: two fan-shaped meshes around shaft, with barb ridges
    for side in (-1, 1):
        n_u, n_v = 10, 36
        verts, faces, uvs = [], [], []
        for iv in range(n_v + 1):
            t = iv / n_v
            zc = 0.38 + t * 1.52
            width = (math.sin(min(1.0, t * 1.12) * PI) ** 0.62) * 0.34 * (1.0 - 0.25 * t)
            for iu in range(n_u + 1):
                u = iu / n_u
                # swept back fan
                x = side * (0.018 + u * width)
                y = -0.12 * u * u + math.sin(t * PI) * 0.02 - 0.07 * t
                z = zc - u * 0.22 * (1 - 0.4 * t) + 0.02 * math.sin(u * 9.0 + t * 2.0)
                verts.append((x, y, z))
                uvs.append((u, t))
        for iv in range(n_v):
            for iu in range(n_u):
                a = iv * (n_u + 1) + iu
                b = a + 1
                c = a + n_u + 2
                d = a + n_u + 1
                faces.append((a, d, c, b) if side > 0 else (a, b, c, d))
        me = bpy.data.meshes.new("Quill_VaneMesh%d" % side)
        me.from_pydata(verts, [], faces)
        me.update()
        uvl = me.uv_layers.new(name="UVMap")
        for poly in me.polygons:
            for li in poly.loop_indices:
                uvl.data[li].uv = uvs[me.loops[li].vertex_index]
        vo = bpy.data.objects.new("Quill_Vane%d" % side, me)
        bpy.context.collection.objects.link(vo)
        _finish(vo, vo.name, quill_orange if side > 0 else quill_cream, None, True)
        # make sure normals upward
        vo.data.materials.clear()
        vo.data.materials.append(quill_cream if side < 0 else quill_orange)
        q_parts.append(vo)
        # barb ridges (thin tubes)
        for k in range(7):
            t = 0.08 + k * 0.125
            zc = 0.38 + t * 1.52
            width = (math.sin(min(1.0, t * 1.12) * PI) ** 0.62) * 0.34 * (1.0 - 0.25 * t)
            pts = []
            for s in range(4):
                u = s / 3.0
                pts.append((side * (0.02 + u * width), -0.12 * u * u - 0.07 * t, zc - u * 0.22 * (1 - 0.4 * t) + 0.02))
            q_parts.append(tube("Quill_Barb%d_%d" % (side + 1, k), pts, 0.008, quill_orange if side < 0 else quill_cream, res=4, bres=3))
    q_parts.append(cyl("Quill_Band", 0.045, 0.06, (0, 0, 0.32), brass, verts=32, bev=0.01))
    quill_ob = join(q_parts, "Quill_Mesh")
    attach(quill_ob, qp)
    quill_ob.scale = (0.46, 0.46, 0.46)
    qp.rotation_euler = (math.radians(-10), math.radians(22), math.radians(-10))

    # ---------------- scholar cat (hero, right-front)
    cx, cy, cz = 1.62, -0.38, 0.235
    catroot = empty("CatRoot", (cx, cy, cz))
    cp = []  # static body parts

    # body: lathe pear shape sitting (front faces -Y; use UV sphere scaled + extra chest/belly)
    torso = lathe("Cat_Torso", [(0.0, 0.0), (0.34, 0.0), (0.47, 0.10), (0.53, 0.34), (0.50, 0.62), (0.44, 0.86), (0.38, 1.05), (0.29, 1.20), (0.20, 1.30), (0.0, 1.34)], fur, seg=72, loc=(0, 0, 0.02), subsurf=1)
    # flatten Y slightly to sit in front-back
    for v in torso.data.vertices:
        v.co.y *= 0.82
    cp.append(torso)
    # belly / chest cream patch (squashed ellipsoid embedded in front)
    belly = sphere("Cat_Belly", 0.38, (0, -0.34, 0.78), cream, seg=64, rings=40, scale=(0.82, 0.42, 1.22))
    cp.append(belly)
    # cream chest ruff (scalloped layers)
    for k in range(3):
        cp.append(sphere("Cat_Ruff%d" % k, 0.24 - k * 0.035, (0, -0.41, 1.17 - k * 0.09), cream, seg=48, rings=28, scale=(1.15 - k * 0.12, 0.42, 0.55)))
    # hoodie / scholar waistcoat (open front: two lapel panels)
    vest_m1 = mat("vest_teal", "#1e4e57", 0.75, 0.02)
    vest_m2 = mat("vest_trim", "#c98a3e", 0.4, 0.45)
    for sx in (-1, 1):
        panel = sphere("Cat_Vest%d" % sx, 0.46, (sx * 0.26, -0.06, 0.80), vest_m1, seg=56, rings=36, scale=(0.56, 0.84, 1.05))
        cp.append(panel)
        # lapel trim
        pts = [(sx * 0.31, -0.38, 1.24), (sx * 0.36, -0.44, 1.06), (sx * 0.40, -0.44, 0.84), (sx * 0.38, -0.42, 0.56), (sx * 0.34, -0.38, 0.28)]
        cp.append(tube("Cat_Lapel%d" % sx, pts, 0.028, vest_m2, res=12, bres=6, radii=[0.6, 1.0, 1.0, 1.0, 0.75]))
        # sleeve (arms resting forward on desk edge)
        arm = tube("Cat_Arm%d" % sx, [(sx * 0.36, -0.02, 1.02), (sx * 0.55, -0.18, 0.86), (sx * 0.52, -0.46, 0.56), (sx * 0.44, -0.62, 0.36)][::(1 if sx > 0 else 1)], 0.155, vest_m1, res=14, bres=8, radii=[1.15, 1.0, 0.95, 0.82])
        cp.append(arm)
        # paw + toes (cream mittens)
        paw = sphere("Cat_Paw%d" % sx, 0.165, (sx * 0.44, -0.70, 0.24), cream, seg=48, rings=30, scale=(1.05, 1.28, 0.82))
        cp.append(paw)
        for t in (-1, 0, 1):
            toe = sphere("Cat_Toe%d_%d" % (sx, t), 0.055, (sx * 0.44 + t * 0.085, -0.87 + abs(t) * 0.018, 0.21), cream, seg=28, rings=18, scale=(1.0, 1.15, 0.9))
            cp.append(toe)
            bean = sphere("Cat_Bean%d_%d" % (sx, t), 0.024, (sx * 0.44 + t * 0.085, -0.925 + abs(t) * 0.018, 0.265), pink, seg=18, rings=12, scale=(1.0, 0.9, 0.5))
            cp.append(bean)
        # cuff
        cp.append(torus("Cat_Cuff%d" % sx, 0.16, 0.04, (sx * 0.44, -0.62, 0.37), vest_m2, rot=(math.radians(62), 0, sx * 0.2), mseg=56, nseg=16))
        # vest buttons
        for b in range(3):
            cp.append(sphere("Cat_Button%d_%d" % (sx, b), 0.032, (sx * 0.22, -0.45, 0.70 - b * 0.17), brass, seg=22, rings=14, scale=(1, 0.45, 1)))
    # pocket watch chain across vest
    cp.append(tube("Cat_WatchChain", [(-0.16, -0.46, 0.72), (0.0, -0.50, 0.62), (0.18, -0.445, 0.54)], 0.014, brass, res=14, bres=5))
    cp.append(torus("Cat_Watch", 0.075, 0.018, (0.20, -0.45, 0.48), brass, mseg=44, nseg=12))
    disc = cyl("Cat_WatchFace", 0.062, 0.016, (0.20, -0.466, 0.48), mat("watch_face", "#f1e5c8", 0.35, 0.1), verts=36, rot=(PI / 2, 0, 0))
    cp.append(disc)

    # red scarf around neck (thick torus + folds + hanging tails)
    cp.append(torus("Cat_Scarf", 0.315, 0.095, (0, -0.03, 1.345), fabric, mseg=72, nseg=22, scale=(1.0, 0.92, 0.95)))
    cp.append(torus("Cat_ScarfFold", 0.322, 0.045, (0, -0.03, 1.405), fabric, mseg=72, nseg=16, scale=(1.0, 0.93, 0.9)))
    tail_scarf1 = box("Cat_ScarfTailA", (0.18, 0.10, 0.56), (0.25, -0.42, 1.10), fabric, rot=(0.25, -0.2, 0.12), bev=0.03, seg=3)
    cp.append(tail_scarf1)
    cp.append(box("Cat_ScarfTailB", (0.15, 0.09, 0.42), (0.36, -0.40, 1.22), fabric, rot=(0.52, -0.38, 0.25), bev=0.028, seg=3))
    # scarf fringe
    for k in range(7):
        cp.append(cyl("Cat_ScarfFringe%d" % k, 0.014, 0.12, (0.165 + k * 0.038, -0.48 + k * 0.01, 0.79 - k * 0.008), fabric, verts=10, rot=(0.25, -0.2, 0.12)))

    # tail: thick smooth tube curling around left side, with stripes via fur texture and cream tip
    tail_pts = [(-0.30, 0.22, 0.16), (-0.62, 0.32, 0.14), (-0.92, 0.26, 0.24), (-1.10, 0.05, 0.48), (-1.13, -0.16, 0.82), (-1.02, -0.26, 1.14), (-0.88, -0.24, 1.36)]
    cp.append(tube("Cat_Tail", tail_pts, 0.155, fur, res=18, bres=12, radii=[1.22, 1.12, 1.04, 0.96, 0.88, 0.78, 0.56]))
    cp.append(sphere("Cat_TailTip", 0.09, tail_pts[-1], cream, seg=40, rings=26))

    # scarf knot front
    cp.append(sphere("Cat_ScarfKnot", 0.12, (-0.06, -0.42, 1.28), fabric, seg=40, rings=26, scale=(1.0, 0.75, 1.0)))
    body_ob = join(cp, "Cat_Body")
    attach(body_ob, catroot)

    # head pivot (so Scene3D can rotate it)
    head = empty("CatHead", (cx, cy - 0.03, cz + 2.04))
    hp = []

    def H(ob):
        hp.append(ob)
        return ob

    # skull: slightly wide, with cheek fluff
    skull = sphere("Cat_Skull", 0.56, (0, 0, 0), fur, seg=96, rings=64, scale=(1.06, 0.94, 0.93))
    H(skull)
    # cheeks fluff (3 tufts each side)
    for sx in (-1, 1):
        for k in range(3):
            H(sphere("Cat_Cheek%d_%d" % (sx, k), 0.13, (sx * (0.45 - k * 0.02), -0.22 + k * 0.06, -0.14 - k * 0.075), fur, seg=36, rings=24, scale=(1.0, 0.85, 0.65)))
        # ear: thick base cone + rounded inner
        ear = cone("Cat_Ear%d" % sx, 0.25, 0.0, 0.48, (sx * 0.35, 0.02, 0.46), fur, verts=48, rot=(0.05, sx * 0.26, PI / 4))
        # make ear rounded, not sharp: scale y flat & bevel? Use subdiv + smooth
        H(ear)
        H(sphere("Cat_EarBase%d" % sx, 0.19, (sx * 0.33, 0.0, 0.25), fur, seg=44, rings=28, scale=(1.0, 0.62, 0.8)))
        inner = cone("Cat_EarInner%d" % sx, 0.15, 0.0, 0.30, (sx * 0.33, -0.095, 0.45), pink, verts=40, rot=(0.05, sx * 0.26, PI / 4))
        H(inner)
        # cream ear tuft
        for k in range(3):
            H(tube("Cat_EarTuft%d_%d" % (sx, k), [(sx * 0.34 + (k - 1) * 0.04, -0.03, 0.58), (sx * 0.34 + (k - 1) * 0.07, -0.05, 0.74 + 0.03 * k)], 0.018, cream, res=5, bres=4, radii=[1.2, 0.1]))
    # muzzle (cream) + chin
    for sx in (-1, 1):
        H(sphere("Cat_Muzzle%d" % sx, 0.205, (sx * 0.145, -0.415, -0.135), cream, seg=56, rings=36, scale=(1.05, 0.82, 0.86)))
        # whisker pads dots
        for k in range(3):
            H(sphere("Cat_WhiskerDot%d_%d" % (sx, k), 0.018, (sx * (0.17 + k * 0.035), -0.565 + k * 0.012, -0.11 - k * 0.035), mat("whisker_dot", "#7a4a2a", 0.7), seg=14, rings=10))
    H(sphere("Cat_Chin", 0.155, (0, -0.40, -0.30), cream, seg=52, rings=32, scale=(1.15, 0.78, 0.76)))
    # forehead stripes: three dark tufts (fur texture orange_dark)
    for i, sx in enumerate((-0.16, 0.0, 0.16)):
        H(sphere("Cat_Stripe%d" % i, 0.075, (sx, -0.33, 0.40 - abs(sx) * 0.42), orange_dark, seg=32, rings=20, scale=(0.55 + (i == 1) * 0.1, 0.45, 1.45)))
    # cheek stripes
    for sx in (-1, 1):
        for k in range(2):
            H(sphere("Cat_CheekStripe%d_%d" % (sx, k), 0.065, (sx * 0.43, -0.24, -0.02 - k * 0.11), orange_dark, seg=28, rings=18, scale=(0.9, 0.5, 1.35)))
    # eyes: dark glossy orb + amber iris + black pupil + glints
    eye_m = mat("eye_black", "#0d0c10", 0.08, 0.05)
    iris_m = mat("iris_amber", "#ffad3d", 0.18, 0.0, "#ff8a22", 1.1)
    pupil_m = mat("pupil_black", "#050508", 0.04)
    glint_m = mat("glint", "#ffffff", 0.1, 0.0, "#ffffff", 3.0)
    for sx in (-1, 1):
        ex = sx * 0.225
        H(sphere("Cat_Eye%d" % sx, 0.108, (ex, -0.45, 0.075), eye_m, seg=56, rings=36, scale=(1.0, 0.74, 1.05)))
        H(sphere("Cat_Iris%d" % sx, 0.072, (ex, -0.512, 0.072), iris_m, seg=44, rings=28, scale=(1.0, 0.42, 1.02)))
        H(sphere("Cat_Pupil%d" % sx, 0.040, (ex, -0.533, 0.072), pupil_m, seg=36, rings=22, scale=(0.72, 0.3, 1.25)))
        H(sphere("Cat_Glint%d" % sx, 0.019, (ex + 0.028, -0.548, 0.108), glint_m, seg=22, rings=14))
        H(sphere("Cat_Glint2%d" % sx, 0.009, (ex - 0.02, -0.549, 0.045), glint_m, seg=16, rings=10))
        # round glasses with thick tortoise frames, lenses, temples
        H(torus("Cat_Glasses%d" % sx, 0.165, 0.026, (ex, -0.545, 0.072), glass_dark, rot=(PI / 2, 0, 0), mseg=80, nseg=18))
        H(torus("Cat_GlassesRim%d" % sx, 0.19, 0.012, (ex, -0.535, 0.072), glass_dark, rot=(PI / 2, 0, 0), mseg=80, nseg=10))
        lens = cyl("Cat_Lens%d" % sx, 0.155, 0.012, (ex, -0.540, 0.072), lens_glass, verts=64, rot=(PI / 2, 0, 0))
        H(lens)
        # temple arm along skull side
        pts = [(sx * 0.37, -0.53, 0.085), (sx * 0.53, -0.25, 0.09), (sx * 0.55, 0.10, 0.06)]
        H(tube("Cat_Temple%d" % sx, pts, 0.018, glass_dark, res=10, bres=5))
        H(sphere("Cat_GlassesJoint%d" % sx, 0.035, (sx * 0.37, -0.53, 0.085), brass, seg=24, rings=16))
    H(tube("Cat_Bridge", [(-0.065, -0.555, 0.10), (0.0, -0.60, 0.125), (0.065, -0.555, 0.10)], 0.022, glass_dark, res=10, bres=5))
    # nose (rounded triangular) + philtrum + mouth
    H(sphere("Cat_Nose", 0.060, (0, -0.605, -0.065), pink, seg=40, rings=26, scale=(1.15, 0.7, 0.8)))
    H(tube("Cat_Philtrum", [(0, -0.592, -0.10), (0, -0.582, -0.175)], 0.012, mat("mouth_dark", "#3a2220", 0.6), res=6, bres=4))
    for sx in (-1, 1):
        H(tube("Cat_Mouth%d" % sx, [(0, -0.582, -0.175), (sx * 0.055, -0.572, -0.205), (sx * 0.115, -0.552, -0.185)], 0.012, mat("mouth_dark", "#3a2220", 0.6), res=8, bres=4))
        # whiskers: long tapered
        for j, wz in enumerate((-0.10, -0.17, -0.24)):
            p0 = (sx * 0.38, -0.48, wz)
            p1 = (sx * 0.66, -0.50, wz + 0.02 + j * 0.02)
            p2 = (sx * 0.92, -0.44, wz + 0.07 + j * 0.05)
            H(tube("Cat_Whisker%d_%d" % (sx, j), [p0, p1, p2], 0.011, cream, res=8, bres=4, radii=[1.0, 0.65, 0.12]))
        # eyebrow whiskers
        for j in range(2):
            H(tube("Cat_Brow%d_%d" % (sx, j), [(sx * 0.20, -0.42, 0.30), (sx * 0.28, -0.46, 0.42 + 0.04 * j), (sx * 0.34, -0.44, 0.50 + 0.05 * j)], 0.010, cream, res=6, bres=4, radii=[1.0, 0.6, 0.1]))
    head_ob = join(hp, "Cat_HeadMesh")
    attach(head_ob, head)

    # ---------------- floating orbs / fireflies
    orb_parts = []
    for i in range(12):
        a = i / 12 * TAU + 0.35
        rr = 2.45 + (i % 2) * 0.42
        mm = amber_glow if i % 2 == 0 else mat("orb_cyan", "#5fe8f2", 0.25, 0.1, "#35d5e6", 2.0)
        orb_parts.append(sphere("Orb_%d" % i, 0.055 + (i % 3) * 0.012, (math.sin(a) * rr, math.cos(a) * rr * 0.78, 0.85 + (i % 4) * 0.26), mm, seg=24, rings=16))
    join(orb_parts, "Study_Orbs")

    # grass rim + flowers + ferns + glowing mushrooms
    grass_tufts("GrassRim", grass, 380, 2.76, 3.72, 0.06, seed=5, height=0.26,
                avoid=lambda x, y: (x < -2.6 and y < 0.0) or (x > 2.7 and -2.0 < y < 0.8))
    flower_patch("GrassFlowers", grass, [mat("fl_white", "#f5e9c8", 0.7), mat("fl_pink", "#f0a4b8", 0.7), mat("fl_gold", "#ffd36a", 0.7, 0.0, "#ffb347", 0.4)], 46, 2.85, 3.68, 0.05, seed=6,
                 avoid=lambda x, y: (x < -2.6 and y < 0.0))
    for i, (a, rr, sc, sd) in enumerate([(0.55, 3.02, 1.25, 11), (2.35, 2.92, 1.05, 12), (3.35, 3.12, 1.15, 13), (4.35, 2.88, 0.95, 14), (5.45, 3.05, 1.10, 15)]):
        x, y = math.sin(a) * rr, math.cos(a) * rr
        plant = small_plant("Fern_%d" % i, x, y, 0.04, mat("fern_green", "#2f6b49", 0.85), mat("fern_flower", "#f7d67c", 0.6), seed=sd, scale=sc)
    # glowing mushrooms near pines
    for i, (x, y, sc) in enumerate([(-2.62, 2.25, 0.8), (-1.72, 2.82, 0.65), (0.95, 2.85, 0.7), (3.15, 1.2, 0.6)]):
        stem = lathe("MushStem_%d" % i, [(0.0, 0.0), (0.05 * sc, 0.0), (0.035 * sc, 0.16 * sc), (0.055 * sc, 0.24 * sc), (0.0, 0.26 * sc)], pbr("parchment_tex", "parchment"), loc=(x, y, 0.05), seg=28)
        cap = lathe("MushCap_%d" % i, [(0.0, 0.0), (0.13 * sc, 0.0), (0.17 * sc, 0.04 * sc), (0.14 * sc, 0.11 * sc), (0.06 * sc, 0.16 * sc), (0.0, 0.17 * sc)], mat("mush_glow", "#b9f3ff", 0.35, 0.0, "#4ad9f0", 1.15), loc=(x, y, 0.05 + 0.24 * sc), seg=36)

    export_glb("study_island")


# ------------------------------------------------------------------ PORTAL scene helpers
def fluted_column(name, x, y, z, height, radius, mat_col, mat_trim, seg=48, broken=False, rot=(0, 0, 0)):
    """Classical column with fluting, base torus, capital."""
    parts = []
    prof = [(0.0, 0.0), (radius * 1.42, 0.0), (radius * 1.42, 0.05), (radius * 1.25, 0.09), (radius * 1.15, 0.16),
            (radius * 1.05, 0.24), (radius * 1.0, height * 0.5), (radius * 0.93, height - 0.26),
            (radius * 1.15, height - 0.22), (radius * 1.25, height - 0.14), (radius * 1.45, height - 0.07), (radius * 1.45, height), (0.0, height)]
    col = lathe(name + "_Shaft", prof, mat_col, loc=(x, y, z), seg=seg, rot=rot)
    for v in col.data.vertices:
        lz = v.co.z
        if 0.26 < lz < height - 0.28:
            a = math.atan2(v.co.y, v.co.x)
            d = math.hypot(v.co.x, v.co.y)
            if d > radius * 0.5:
                f = 1.0 + 0.035 * math.sin(a * 20)
                v.co.x *= f
                v.co.y *= f
    parts.append(col)
    parts.append(torus(name + "_BaseRing", radius * 1.30, 0.035, (x, y, z + 0.085), mat_trim, mseg=seg, nseg=12))
    parts.append(torus(name + "_CapRing", radius * 1.28, 0.032, (x, y, z + height - 0.12), mat_trim, mseg=seg, nseg=12))
    ob = join(parts, name)
    ob.rotation_euler = rot
    return ob


def themed_banner(name, x, y, z, h, mat_cloth, mat_pole, mat_trim, facing=0.0):
    parts = []
    parts.append(cyl(name + "_Pole", 0.035, h, (0, 0, h / 2), mat_pole, verts=24, bev=0.008))
    parts.append(sphere(name + "_Finial", 0.075, (0, 0, h + 0.05), mat_trim, seg=28, rings=16))
    parts.append(torus(name + "_FinialRing", 0.065, 0.016, (0, 0, h - 0.05), mat_trim, mseg=36, nseg=10))
    # hanging cloth with folds: grid mesh
    nx, nz = 16, 24
    verts, faces, uvs = [], [], []
    W, H = 0.48, h * 0.52
    for iz in range(nz + 1):
        v = iz / nz
        for ix in range(nx + 1):
            u = ix / nx
            lx = (u - 0.5) * W + 0.30
            ly = 0.02 + math.sin(u * PI * 4.0) * 0.035 * (0.5 + v)
            lz = h - 0.14 - v * H - math.sin(u * PI) * 0.05 * v
            verts.append((lx, ly, lz))
            uvs.append((u, 1 - v))
    for iz in range(nz):
        for ix in range(nx):
            a = iz * (nx + 1) + ix
            faces.append((a, a + 1, a + nx + 2, a + nx + 1))
    me = bpy.data.meshes.new(name + "_ClothMesh")
    me.from_pydata(verts, [], faces)
    me.update()
    uvl = me.uv_layers.new(name="UVMap")
    for poly in me.polygons:
        for li in poly.loop_indices:
            uvl.data[li].uv = uvs[me.loops[li].vertex_index]
    cl = bpy.data.objects.new(name + "_Cloth", me)
    bpy.context.collection.objects.link(cl)
    _finish(cl, cl.name, mat_cloth, None, True)
    parts.append(cl)
    # crossbar
    parts.append(cyl(name + "_Bar", 0.025, W + 0.16, (0.30, 0.03, h - 0.13), mat_pole, verts=20, rot=(0, PI / 2, 0)))
    for sx in (-1, 1):
        parts.append(sphere(name + "_BarEnd%d" % sx, 0.04, (0.30 + sx * (W / 2 + 0.09), 0.03, h - 0.13), mat_trim, seg=20, rings=12))
    # trim fringe
    parts.append(box(name + "_Fringe", (W * 0.9, 0.03, 0.05), (0.30, 0.02, h - 0.14 - H - 0.03), mat_trim, bev=0.01))
    ob = join(parts, name)
    ob.location = (x, y, z)
    ob.rotation_euler = (0, 0, facing)
    return ob


def rose_arch(name, x, y, z, radius, mat_leaf, mat_rose, mat_rose2, mat_frame, seed=1, n_roses=46):
    rng = random.Random(seed)
    parts = []
    # arch frame: half circle + 2 posts
    pts = [(x - radius, y, z), (x - radius, y, z + radius * 1.25)]
    for k in range(1, 12):
        a = PI - k / 12 * PI
        pts.append((x + math.cos(a) * radius, y + math.sin(k / 12 * PI) * 0.12, z + radius * 1.25 + math.sin(a) * radius))
    pts += [(x + radius, y, z + radius * 1.25), (x + radius, y, z)]
    parts.append(tube(name + "_Frame", pts, 0.065, mat_frame, res=10, bres=5))
    # leaves and roses around arch
    for k in range(90):
        t = k / 90
        a = PI - t * PI
        px = x + math.cos(a) * (radius + rng.uniform(-0.08, 0.08))
        py = y + math.sin(t * PI) * 0.10 + rng.uniform(-0.09, 0.09)
        pz = z + radius * 1.25 + math.sin(a) * radius + rng.uniform(-0.08, 0.08)
        if k % 3 == 0:
            lf = sphere("%s_Leaf%d" % (name, k), rng.uniform(0.07, 0.11), (px, py, pz), mat_leaf, seg=18, rings=12, scale=(1.3, 0.55, 0.9))
        else:
            lf = sphere("%s_Leaf%d" % (name, k), rng.uniform(0.045, 0.075), (px, py, pz), mat_leaf, seg=16, rings=10, scale=(1.2, 0.5, 0.85))
        parts.append(lf)
    for k in range(n_roses):
        t = rng.uniform(0.03, 0.97)
        a = PI - t * PI
        px = x + math.cos(a) * (radius + rng.uniform(-0.11, 0.11))
        py = y + rng.uniform(-0.14, 0.16)
        pz = z + radius * 1.25 + math.sin(a) * radius + rng.uniform(-0.12, 0.12)
        rm = mat_rose if k % 3 else mat_rose2
        rose = sphere("%s_Rose%d" % (name, k), rng.uniform(0.055, 0.085), (px, py, pz), rm, seg=20, rings=14, scale=(1.0, 0.7, 0.95))
        parts.append(rose)
        # spiral petals
        parts.append(torus("%s_RoseSwirl%d" % (name, k), 0.035, 0.012, (px, py - 0.045, pz), mat_rose2 if k % 3 else mat_rose, rot=(PI / 2, 0, 0), mseg=20, nseg=8))
    ob = join(parts, name)
    return ob


def alphabet_block(name, letter, loc, size, mat_block, mat_text, rot=(0, 0, 0)):
    parts = []
    s = size
    parts.append(box(name + "_Block", (s, s, s), (0, 0, 0), mat_block, bev=s * 0.09, seg=3))
    # beveled frame rim on front (-Y)
    parts.append(torus(name + "_Rim", s * 0.34, s * 0.035, (0, -s * 0.495, 0), mat_text, rot=(PI / 2, 0, 0), mseg=40, nseg=10))
    parts.append(text3d(name + "_Letter", letter, (0, -s * 0.52, 0), s * 0.58, mat_text, rot=(PI / 2, 0, 0), extrude=s * 0.035))
    ob = join(parts, name)
    ob.location = loc
    ob.rotation_euler = rot
    return ob


def balance_scales(name, loc, mat_brass, mat_base, mat_stone, scale=1.0):
    parts = []
    parts.append(lathe(name + "_Base", [(0.0, 0.0), (0.42, 0.0), (0.46, 0.04), (0.40, 0.09), (0.22, 0.14), (0.12, 0.18), (0.08, 0.30), (0.0, 0.31)], mat_base, seg=48, subsurf=1))
    parts.append(cyl(name + "_Post", 0.045, 1.55 * scale, (0, 0, 1.05), mat_brass, verts=32, bev=0.01))
    parts.append(sphere(name + "_PostOrb", 0.12, (0, 0, 1.86 * scale), mat_brass, seg=40, rings=24))
    parts.append(sphere(name + "_PostTop", 0.07, (0, 0, 2.52 * scale), mat_brass, seg=32, rings=20))
    # beam with slight tilt
    tilt = math.radians(7)
    bx = box(name + "_Beam", (1.62 * scale, 0.07, 0.07), (0, 0, 2.22 * scale), mat_brass, rot=(0, tilt, 0), bev=0.022, seg=3)
    # decorations along beam
    parts.append(bx)
    for sx in (-1, 1):
        ex = sx * math.cos(tilt) * 0.78 * scale
        ez = 2.22 * scale + sx * math.sin(tilt) * 0.78 * scale
        parts.append(sphere(name + "_BeamTip%d" % sx, 0.07, (ex, 0, ez), mat_brass, seg=28, rings=18))
        # chains (3 each)
        pan_z = ez - 0.72 * scale
        for k in range(3):
            a = k / 3 * TAU
            parts.append(tube(name + "_Chain%d_%d" % (sx, k), [(ex, 0, ez), (ex + math.cos(a) * 0.28 * scale, math.sin(a) * 0.28 * scale, pan_z + 0.06 * scale)], 0.010 * scale, mat_brass, res=4, bres=3))
        # pan: shallow wide bowl
        prof = [(0.0, 0.0), (0.12 * scale, 0.0), (0.26 * scale, 0.06 * scale), (0.34 * scale, 0.14 * scale), (0.355 * scale, 0.16 * scale), (0.34 * scale, 0.155 * scale), (0.25 * scale, 0.075 * scale), (0.11 * scale, 0.02 * scale), (0.0, 0.02 * scale)]
        parts.append(lathe(name + "_Pan%d" % sx, prof, mat_brass, loc=(ex, 0, pan_z), seg=56))
        # a small glowing weight / scroll on each pan
        parts.append(sphere(name + "_Weight%d" % sx, 0.10 * scale, (ex, 0, pan_z + 0.10 * scale), mat_stone, seg=28, rings=18, scale=(1.0, 1.0, 0.6)))
    ob = join(parts, name)
    ob.location = loc
    return ob


# ------------------------------------------------------------------ PORTAL scene
def build_portals():
    clean()
    grass = pbr("camp_grass_tex", "grass")
    rock = pbr("camp_rock_tex", "rock")
    marble = pbr("camp_marble_tex", "marble", metal=0.05)
    deck = pbr("camp_deck_tex", "dark_wood")
    starmap = pbr("camp_starmap_tex", "starmap")
    brass = pbr("camp_brass_tex", "brass", metal=0.85)
    iron = pbr("camp_iron_tex", "iron", metal=0.65)
    paper = pbr("camp_paper_tex", "paper")
    parch = pbr("camp_parch_tex", "parchment")
    leather = pbr("camp_leather_tex", "leather")
    ceramic = pbr("camp_ceramic_tex", "ceramic")
    fabric_red = pbr("camp_fabric_red", "fabric")
    marble_plain = mat("camp_marble_plain", "#e6e3de", 0.28, 0.05)
    marble_dark = mat("camp_marble_dark", "#1c2740", 0.3, 0.08)
    gold_plain = mat("camp_gold_plain", "#e8b45c", 0.28, 0.75)
    cyan_mat = pbr_emit_tex("camp_crystal_tex", "crystal_glow.png", "#4fe4f0", 1.8, 0.15, 0.25)
    amber_mat = mat("camp_amber_glow", "#ffb347", 0.3, 0.1, "#ff7a22", 2.2)
    lantern_glow = mat("camp_lantern_glow", "#ffd48a", 0.3, 0.1, "#ffab45", 2.5)
    leaf_green = mat("camp_leaf_green", "#2f6b3e", 0.85)
    leaf_dark = mat("camp_leaf_dark", "#1e4b31", 0.88)
    flower_pink = mat("camp_flower_pink", "#f08aa0", 0.7, 0.0, "#7a2a3a", 0.2)
    flower_cream = mat("camp_flower_cream", "#f4e3b8", 0.7)
    colors = ["#ff7a2e", "#5a8dff", "#42d9a5", "#ffc63d", "#ff5a5f"]
    positions = [(-6.4, 1.9, 0.7), (-3.2, -0.9, 0.9), (0.0, 1.6, 0.75), (3.2, -0.95, 0.9), (6.4, 1.45, 0.7)]

    # ---------------- giant compass dais (layered)
    # base stone drum with stepped rings
    lathe("Compass_Base", [(0.0, -1.25), (7.3, -1.25), (8.3, -0.95), (8.75, -0.62), (8.82, -0.46), (8.7, -0.42), (8.55, -0.38), (8.55, -0.34), (0.0, -0.34)], marble_dark, seg=192, subsurf=0)
    torus("Compass_BaseEdge", 8.62, 0.075, (0, 0, -0.44), brass, mseg=240, nseg=16)
    torus("Compass_BaseEdge2", 8.3, 0.05, (0, 0, -0.86), iron, mseg=240, nseg=12)
    # hanging roots / chains below dais
    for i in range(14):
        a = i / 14 * TAU + 0.1
        rr = 6.9 + (i % 3) * 0.4
        ln = 0.7 + (i % 4) * 0.35
        tube("Compass_Chain%d" % i, [(math.cos(a) * rr, math.sin(a) * rr, -0.9), (math.cos(a + 0.05) * rr * 0.9, math.sin(a + 0.05) * rr * 0.9, -0.9 - ln * 0.5), (math.cos(a - 0.05) * rr * 0.8, math.sin(a - 0.05) * rr * 0.8, -0.9 - ln)], 0.035, iron, res=8, bres=4)
        crystal("Compass_UnderCrystal%d" % i, 0.13 + (i % 2) * 0.06, ln * 1.4, (math.cos(a) * rr * 0.82, math.sin(a) * rr * 0.82, -0.9 - ln * 1.15), cyan_mat if i % 3 else mat("camp_crystal_amber", "#ffc66a", 0.25, 0.2, "#ff9a2e", 2.0), sides=5,
                rot=(math.cos(a) * 0.4, math.sin(a) * 0.4, i * 0.7))
    # top surface: big starmap disc + marble plaza ring
    cyl("Compass_TopDisc", 8.55, 0.025, (0, 0, -0.335), starmap, verts=160, sm=True)
    torus("Compass_RimTop", 8.5, 0.075, (0, 0, -0.30), brass, mseg=240, nseg=18)
    torus("Compass_RimInner", 7.6, 0.045, (0, 0, -0.30), brass, mseg=200, nseg=14)
    # central marble medallion dais for compass rose
    lathe("Compass_Medallion", [(0.0, -0.32), (3.4, -0.32), (3.55, -0.27), (3.62, -0.2), (3.5, -0.15), (0.0, -0.15)], marble_dark, seg=128)
    torus("Compass_MedallionRing", 3.58, 0.055, (0, 0, -0.18), brass, mseg=180, nseg=16)
    torus("Compass_MedallionRing2", 3.28, 0.032, (0, 0, -0.145), gold_plain, mseg=150, nseg=12)
    # compass rose: 16-point layered star (brass and inlaid dark stone)
    def star_point(name, angle, r_base, r_tip, half_angle, z, mat_m, thickness=0.035):
        # flat diamond shape lying on XY, point outward along angle
        ca, sa = math.cos(angle), math.sin(angle)
        # four corners: base-left, base-right, center-back, tip
        bl = (math.cos(angle - half_angle) * r_base, math.sin(angle - half_angle) * r_base)
        br = (math.cos(angle + half_angle) * r_base, math.sin(angle + half_angle) * r_base)
        tip = (math.cos(angle) * r_tip, math.sin(angle) * r_tip)
        back = (-math.cos(angle) * 0.12, -math.sin(angle) * 0.12)
        verts = []
        for zz in (z, z + thickness):
            verts += [(bl[0], bl[1], zz), (tip[0], tip[1], zz), (br[0], br[1], zz)]
        faces = [(0, 1, 2), (3, 5, 4), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)]
        me = bpy.data.meshes.new(name + "_mesh")
        me.from_pydata(verts, [], faces)
        me.update()
        ob = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(ob)
        _finish(ob, name, mat_m, None, False)
        return ob
    for i in range(8):
        a = i / 8 * TAU
        star_point("CompassRose_Long_%d" % i, a, 0.85, 3.42, 0.13, -0.145, brass if i % 2 == 0 else gold_plain, 0.045)
    for i in range(8):
        a = (i + 0.5) / 8 * TAU
        star_point("CompassRose_Short_%d" % i, a, 0.7, 2.25, 0.14, -0.13, marble_plain, 0.035)
    for i in range(16):
        a = (i / 16) * TAU
        star_point("CompassRose_Mid_%d" % i, a, 0.9, 1.55 if i % 2 else 1.95, 0.085, -0.125, mat("rose_mid_gold", "#d9a34c", 0.3, 0.8) if i % 2 else mat("rose_mid_teal", "#2c7b86", 0.35, 0.35), 0.03)
    lathe("CompassRose_Hub", [(0.0, -0.13), (0.62, -0.13), (0.7, -0.09), (0.62, -0.03), (0.34, 0.02), (0.0, 0.04)], brass, seg=96, subsurf=1)
    torus("CompassRose_HubGem", 0.26, 0.065, (0, 0, 0.01), mat("compass_hub_gem", "#ffd27a", 0.2, 0.2, "#ffae45", 1.6), mseg=72, nseg=18)
    cyl("CompassRose_HubGlass", 0.22, 0.06, (0, 0, 0.05), cyan_mat, verts=64, bev=0.02, seg=3)

    # CompassRing (animated node) + inner static rings + ticks
    compass_ring = torus("CompassRing", 7.9, 0.065, (0, 0, -0.28), brass, mseg=240, nseg=18)
    torus("CompassRing_Inner", 7.25, 0.045, (0, 0, -0.28), gold_plain, mseg=220, nseg=14)
    for i in range(64):
        a = i / 64 * TAU
        rr = 7.9
        sz = 0.5 if i % 8 == 0 else (0.34 if i % 4 == 0 else 0.2)
        ob = box("CompassTick_%02d" % i, (sz * 0.24, 0.085, 0.055), (math.cos(a) * rr, math.sin(a) * rr, -0.225), brass if i % 4 else mat("tick_glow", "#ffe3a8", 0.3, 0.2, "#ffb24a", 1.2), rot=(0, 0, a), bev=0.015, seg=2)
    # rune plaques around compass ring
    for i in range(12):
        a = i / 12 * TAU + 0.26
        px, py = math.cos(a) * 8.15, math.sin(a) * 8.15
        box("Compass_Plaque_%d" % i, (0.44, 0.30, 0.06), (px, py, -0.30), deck, rot=(0, 0, a + PI / 2), bev=0.03, seg=2)
        box("Compass_PlaqueGlow_%d" % i, (0.26, 0.035, 0.075), (px, py, -0.27), mat("rune_glow_cyan", "#a5f5ff", 0.25, 0.0, "#4fe1f2", 2.4), rot=(0, 0, a + PI / 2), bev=0.01)
    # lantern posts around dais (10)
    for i in range(10):
        a = i / 10 * TAU + 0.12
        r = 8.05
        x, y = math.cos(a) * r, math.sin(a) * r
        post = lathe("LanternPost_%d" % i, [(0.0, 0.0), (0.16, 0.0), (0.12, 0.07), (0.07, 0.14), (0.055, 0.9), (0.09, 0.95), (0.11, 1.02), (0.05, 1.08), (0.0, 1.09)], iron, loc=(x, y, -0.26), seg=24)
        torus("LanternPost_Ring%d" % i, 0.10, 0.025, (x, y, 0.68), brass, mseg=32, nseg=10)
        # hanging lantern cage: 6 ribs + glass orb + caps + chain
        lz = 1.28
        tube("Lantern_Chain%d" % i, [(x, y, 0.82), (x, y, lz + 0.18)], 0.018, brass, res=4, bres=3)
        torus("Lantern_Cap%d" % i, 0.15, 0.03, (x, y, lz + 0.14), brass, mseg=40, nseg=12)
        sphere("Lantern_%d" % i, 0.19, (x, y, lz), lantern_glow, seg=40, rings=24)
        for k in range(6):
            aa = k / 6 * TAU
            pts = []
            for s in range(5):
                t = s / 4
                ang = -PI / 2 + t * PI
                rr = 0.21
                pts.append((x + math.cos(aa) * math.cos(ang) * rr, y + math.sin(aa) * math.cos(ang) * rr, lz + math.sin(ang) * rr * 1.2))
            tube("Lantern_Rib%d_%d" % (i, k), pts, 0.012, brass, res=5, bres=3)
        lathe("Lantern_Finial%d" % i, [(0.0, 0.0), (0.12, 0.0), (0.08, 0.06), (0.025, 0.10), (0.0, 0.11)], brass, loc=(x, y, lz - 0.30), seg=28)
        sphere("Lantern_FinialTip%d" % i, 0.05, (x, y, lz - 0.34), brass, seg=24, rings=14)
    # floating rocks + small crystal shards around archipelago
    rng = random.Random(909)
    for i in range(22):
        a = rng.uniform(0, TAU)
        rr = rng.uniform(5.2, 10.6)
        zz = rng.uniform(-1.6, 1.9)
        rk = ico("CampFloatRock_%02d" % i, rng.uniform(0.16, 0.46), (math.cos(a) * rr, math.sin(a) * rr * 0.62, zz), rock, subd=2, sm=True)
        for v in rk.data.vertices:
            v.co *= 1.0 + noise.noise(v.co * 3.0 + Vector((i, 2.0, 0.4))) * 0.4
        rk.rotation_euler = (rng.uniform(0, 3), rng.uniform(0, 3), rng.uniform(0, 3))
        crystal("CampFloatCrystal_%02d" % i, rng.uniform(0.07, 0.15), rng.uniform(0.3, 0.8), (math.cos(a) * rr + 0.2, math.sin(a) * rr * 0.62, zz + 0.4), cyan_mat if i % 3 else amber_mat, sides=5, rot=(0.3, 0.2, i))

    # ---------------- 5 portal islands
    for i, ((x, y, z), col, label) in enumerate(zip(positions, colors, "12345")):
        n = i + 1
        mcol = mat("portal_col_%d" % n, col, 0.3, 0.25, col, 1.15)
        msoft = mat("portal_soft_%d" % n, col, 0.5, 0.1, col, 0.75)
        mgem = mat("portal_gem_%d" % n, col, 0.18, 0.2, col, 1.7)
        white_col = mat("portal_core_%d" % n, "#ffffff", 0.2, 0.0, "#ffffff", 1.35)
        # island
        island_rock("PortalIsland_%d" % n, 1.78, z, 1.95, rock, mcol, seed=40 + i, mat_grass=grass, seg=72, cx=x, cy=y)
        torus("PortalIsland_%d_Rim" % n, 1.72, 0.055, (x, y, z + 0.02), mcol, mseg=120, nseg=14)
        # deck terraces
        lathe("PortalIsland_%d_Deck" % n, [(0.0, z + 0.10), (0.85, z + 0.10), (1.38, z + 0.11), (1.45, z + 0.09), (1.45, z + 0.02), (0.0, z + 0.02)], deck, loc=(x, y, 0), seg=96)
        lathe("PortalIsland_%d_DeckIn" % n, [(0.0, z + 0.14), (0.8, z + 0.14), (0.92, z + 0.13), (0.92, z + 0.105), (0.0, z + 0.105)], marble_dark, loc=(x, y, 0), seg=80)
        torus("PortalIsland_%d_DeckRing" % n, 1.38, 0.028, (x, y, z + 0.115), brass, mseg=110, nseg=12)
        torus("PortalIsland_%d_DeckRingIn" % n, 0.94, 0.022, (x, y, z + 0.13), mcol, mseg=96, nseg=10)
        # radial inlay wedges on deck
        for k in range(8):
            a = k / 8 * TAU
            box("PortalIsland_%d_Wedge%d" % (n, k), (0.44, 0.075, 0.02), (x + math.cos(a) * 1.16, y + math.sin(a) * 1.16, z + 0.128), brass, rot=(0, 0, a), bev=0.012)
        # hanging crystals underneath
        for k in range(6):
            a = k / 6 * TAU + 0.4 + i
            rr = 0.56 + (k % 2) * 0.24
            ln = 0.55 + (k % 3) * 0.28
            crystal("PortalIsland_%d_Hang%d" % (n, k), 0.10 + 0.03 * (k % 2), ln, (x + math.cos(a) * rr, y + math.sin(a) * rr, z - 0.6 - ln * 0.3), mgem, rot=(math.cos(a) * 0.35, math.sin(a) * 0.35, k), sides=5)

        # gate
        gz = z + 1.72
        gy = y + 0.28
        # PortalRing_n : animated single object
        torus("PortalRing_%d" % n, 0.98, 0.115, (x, gy, gz), mcol, rot=(PI / 2, 0, 0), mseg=144, nseg=22)
        torus("PortalRingInner_%d" % n, 0.78, 0.035, (x, gy - 0.01, gz), msoft, rot=(PI / 2, 0, 0), mseg=128, nseg=14)
        torus("PortalOrnateOuter_%d" % n, 1.20, 0.052, (x, gy + 0.02, gz), brass, rot=(PI / 2, 0, 0), mseg=144, nseg=16)
        torus("PortalOrnateThin_%d" % n, 1.315, 0.022, (x, gy + 0.04, gz), brass, rot=(PI / 2, 0, 0), mseg=144, nseg=10)
        # 20 rune blocks around the ring
        for k in range(20):
            a = k / 20 * TAU
            px, pz = x + math.cos(a) * 1.20, gz + math.sin(a) * 1.20
            box("PortalRune_%d_%d" % (n, k), (0.16, 0.10, 0.16), (px, gy - 0.03, pz), brass, rot=(0, -a + PI / 4, 0), bev=0.025, seg=2)
            box("PortalRuneGlow_%d_%d" % (n, k), (0.075, 0.115, 0.075), (px, gy - 0.045, pz), mcol, rot=(0, -a + PI / 4, 0), bev=0.015)
        # energy membrane + swirl rings + rays
        disc_verts = [(x, gy + 0.04, gz)]
        for k in range(72):
            a = k / 72 * TAU
            rr = 0.80 * (1.0 + 0.035 * math.sin(a * 6.0 + i))
            disc_verts.append((x + math.cos(a) * rr, gy + 0.04 + 0.05 * math.sin(a * 4 + i), gz + math.sin(a) * rr))
        df = [(0, 1 + k, 1 + (k + 1) % 72) for k in range(72)]
        me = bpy.data.meshes.new("PortalDisc_%d_mesh" % n)
        me.from_pydata(disc_verts, [], df)
        me.update()
        uvl = me.uv_layers.new(name="UVMap")
        for poly in me.polygons:
            for li in poly.loop_indices:
                v = me.vertices[me.loops[li].vertex_index].co
                uvl.data[li].uv = (0.5 + (v.x - x) / 1.7, 0.5 + (v.z - gz) / 1.7)
        disc = bpy.data.objects.new("PortalDisc_%d" % n, me)
        bpy.context.collection.objects.link(disc)
        _finish(disc, disc.name, mat("portal_disc_%d" % n, col, 0.15, 0.0, col, 1.2, alpha=0.78), None, True)
        # swirl arcs
        for k in range(3):
            pts = []
            for s in range(17):
                t = s / 16
                ang = t * PI * 1.25 + k * TAU / 3 + i
                rr = 0.25 + 0.48 * t
                pts.append((x + math.cos(ang) * rr, gy + 0.01, gz + math.sin(ang) * rr))
            tube("PortalSwirl_%d_%d" % (n, k), pts, 0.028, white_col, res=10, bres=4, radii=[0.2] + [1.0] * 15 + [0.15])
        for k in range(5):
            a = k / 5 * TAU + 0.4 + i
            sphere("PortalSpark_%d_%d" % (n, k), 0.045, (x + math.cos(a) * 0.5, gy, gz + math.sin(a) * 0.5), white_col, seg=20, rings=14)
        # gate columns + arch + plinths + side braziers
        for sx in (-1, 1):
            px = x + sx * 1.42
            # stepped plinth
            box("PortalPlinth_%d_%d" % (n, sx), (0.58, 0.58, 0.22), (px, y + 0.26, z + 0.23), marble, bev=0.04, seg=3)
            box("PortalPlinth2_%d_%d" % (n, sx), (0.46, 0.46, 0.16), (px, y + 0.26, z + 0.40), marble_dark, bev=0.035, seg=3)
            fluted_column("PortalColumn_%d_%d" % (n, sx), px, y + 0.26, z + 0.46, 1.55, 0.17, marble, brass, seg=48)
            box("PortalCapital_%d_%d" % (n, sx), (0.52, 0.52, 0.16), (px, y + 0.26, z + 2.08), gold_plain, bev=0.04, seg=3)
            # brazier bowl on column
            lathe("PortalBrazier_%d_%d" % (n, sx), [(0.0, 0.0), (0.2, 0.0), (0.25, 0.05), (0.27, 0.13), (0.22, 0.12), (0.15, 0.05), (0.0, 0.05)], iron, loc=(px, y + 0.26, z + 2.18), seg=36)
            sphere("PortalBrazierFlame_%d_%d" % (n, sx), 0.13, (px, y + 0.26, z + 2.36), mat("brazier_flame_%d" % n, col, 0.2, 0.0, col, 2.4), seg=28, rings=18, scale=(1.0, 1.0, 1.5))
            # gem on column top
            crystal("PortalGem_%d_%d" % (n, sx), 0.085, 0.36, (px + sx * 0.02, y + 0.26, z + 2.56), mgem, sides=6)
            # side scroll / banner pole beside portal
            if sx == 1:
                bp = themed_banner("PortalBanner_%d" % n, x + 2.02, y + 0.42, z, 2.85, mat("portal_banner_%d" % n, col, 0.8), iron, gold_plain, facing=PI * 0.5 * 0.0)
        # arch between columns (curved lintel above ring, without covering gem)
        arch_pts = []
        for k in range(15):
            a = PI - k / 14 * PI
            arch_pts.append((x + math.cos(a) * 1.42, y + 0.26, z + 2.62 + math.sin(a) * 0.78))
        tube("PortalArch_%d" % n, arch_pts, 0.115, marble, res=10, bres=6)
        for k in range(1, 14, 1):
            a = PI - k / 14 * PI
            px, pz = x + math.cos(a) * 1.42, z + 2.62 + math.sin(a) * 0.78
            box("PortalArchStone_%d_%d" % (n, k), (0.26, 0.34, 0.16), (px, y + 0.26, pz), marble if k % 2 else marble_dark, rot=(0, -a + PI / 2, 0), bev=0.035, seg=2)
        # top floating gem: empty node + crystal cluster children (animated by Scene3D)
        gem_root = empty("PortalTopGem_%d" % n, (x, y + 0.20, gz + 1.50))
        for k, (dx, dz, r, dep, rot_) in enumerate([(0.0, 0.0, 0.16, 0.62, 0.0), (-0.15, -0.05, 0.09, 0.38, 0.6), (0.15, -0.03, 0.09, 0.36, -2.2), (0.03, 0.14, 0.07, 0.30, 2.6)]):
            gc = crystal("PortalTopGemChild_%d_%d" % (n, k), r, dep, (dx, 0, dz), mgem if k == 0 else msoft, rot=(0.15 * k, 0.25 * k, rot_), sides=6)
            attach(gc, gem_root)
        torus("PortalTopGemHalo_%d" % n, 0.38, 0.018, (0, 0, 0.02), brass, mseg=80, nseg=10, parent=gem_root, rot=(PI / 2, 0, 0))
        # number plate above gate
        pr_z = gz + 1.02
        box("PortalNumberPlate_%d" % n, (0.62, 0.10, 0.62), (x, y + 0.12, pr_z), deck, bev=0.05, seg=3)
        torus("PortalNumberPlateRim_%d" % n, 0.40, 0.035, (x, y + 0.055, pr_z), brass, rot=(PI / 2, 0, 0), mseg=72, nseg=12)
        text3d("PortalNumber_%d" % n, label, (x, y + 0.04, pr_z), 0.44, gold_plain, extrude=0.02)

        # -------- themed island decoration
        ox, oy = x, y
        if n == 1:  # AskHistorians: classical ruins, amphora, scrolls, lectern, banners
            for k, (dx, dy, hh, br) in enumerate([(-1.15, 0.45, 1.1, 0.0), (-0.95, 0.78, 0.65, 0.06), (1.22, 0.55, 1.25, -0.04)]):
                fluted_column("Hist_Col%d" % k, ox + dx, oy + dy, z + 0.10, hh, 0.13, marble, brass, seg=36, rot=(br, 0.03 * (k - 1), 0), broken=False)
            # broken architrave across two columns
            box("Hist_Lintel", (1.45, 0.32, 0.18), (ox - 1.04, oy + 0.60, z + 1.36), marble, rot=(0, 0.05, 0.25), bev=0.04, seg=3)
            box("Hist_LintelTrim", (1.30, 0.36, 0.05), (ox - 1.04, oy + 0.60, z + 1.45), gold_plain, rot=(0, 0.05, 0.25), bev=0.02)
            # amphora
            amp = lathe("Hist_Amphora", [(0.0, 0.0), (0.16, 0.0), (0.13, 0.07), (0.28, 0.26), (0.34, 0.48), (0.28, 0.68), (0.14, 0.80), (0.12, 0.92), (0.18, 0.99), (0.16, 1.02), (0.09, 0.97), (0.10, 0.86), (0.0, 0.84)], ceramic, loc=(ox - 1.55, oy + 0.12, z + 0.11), seg=48, subsurf=1)
            for sx in (-1, 1):
                tube("Hist_AmphoraHandle%d" % sx, [(ox - 1.55 + sx * 0.13, oy + 0.12, z + 0.95), (ox - 1.55 + sx * 0.34, oy + 0.12, z + 0.86), (ox - 1.55 + sx * 0.35, oy + 0.12, z + 0.66), (ox - 1.55 + sx * 0.26, oy + 0.12, z + 0.58)], 0.035, ceramic, res=10, bres=6, radii=[0.9, 1.0, 0.9, 0.7])
            # scroll rack + scrolls
            box("Hist_ScrollRack", (1.15, 0.34, 0.08), (ox + 1.05, oy - 0.38, z + 0.26), deck, rot=(0, 0, 0.15), bev=0.025, seg=2)
            box("Hist_ScrollRack2", (1.05, 0.08, 0.46), (ox + 1.05, oy - 0.22, z + 0.50), deck, rot=(0, 0, 0.15), bev=0.02, seg=2)
            for k in range(4):
                scroll("Hist_Scroll%d" % k, (ox + 0.68 + k * 0.23, oy - 0.40 - k * 0.03, z + 0.42), rot=(0, 0.25, 0.15 + 0.2 * (k % 2)), length=0.5, radius=0.085, mat_paper=parch, mat_wood=deck, mat_ribbon=fabric_red)
            # lectern with open book
            lect = box("Hist_Lectern", (0.58, 0.44, 0.06), (ox - 0.42, oy - 0.74, z + 0.72), deck, rot=(0.38, 0, 0.2), bev=0.025, seg=2)
            box("Hist_LecternPost", (0.11, 0.11, 0.66), (ox - 0.42, oy - 0.70, z + 0.42), deck, bev=0.025, seg=2)
            ob = open_book("Hist_Book", (ox - 0.42, oy - 0.74, z + 0.75), scale=0.36, cover=leather, pages=paper, ink=mat("camp_ink", "#18203a", 0.5), red=fabric_red, gold=brass, page_lines=6)
            ob.rotation_euler = (0.38, 0, 0.2)
            small_plant("Hist_Laurel", ox - 1.45, oy - 0.5, z + 0.1, leaf_green, flower_cream, seed=3, scale=1.2)
            small_plant("Hist_Laurel2", ox + 1.52, oy + 0.1, z + 0.1, leaf_dark, flower_cream, seed=4, scale=1.0)
        elif n == 2:  # NeutralPolitics: marble pavilion, scales, law books, globe
            # mini tholos dome & columns left-back
            thx, thy = ox - 1.05, oy + 0.38
            lathe("Pol_PavilionBase", [(0.0, 0.0), (0.55, 0.0), (0.60, 0.05), (0.55, 0.1), (0.48, 0.12), (0.0, 0.12)], marble, loc=(thx, thy, z + 0.10), seg=56)
            for k in range(4):
                a = k / 4 * TAU + PI / 4
                fluted_column("Pol_PavCol%d" % k, thx + math.cos(a) * 0.36, thy + math.sin(a) * 0.36, z + 0.22, 0.86, 0.07, marble_plain, brass, seg=32)
            lathe("Pol_PavilionRoof", [(0.0, 0.0), (0.48, 0.0), (0.52, 0.05), (0.42, 0.22), (0.22, 0.38), (0.06, 0.46), (0.0, 0.52)], marble_dark, loc=(thx, thy, z + 1.12), seg=48, subsurf=1)
            torus("Pol_PavRoofRim", 0.50, 0.035, (thx, thy, z + 1.16), gold_plain, mseg=64, nseg=12)
            sphere("Pol_PavFinial", 0.085, (thx, thy, z + 1.68), brass, seg=32, rings=18)
            # scales of justice right
            balance_scales("Pol_Scales", (ox + 1.05, oy + 0.05, z + 0.1), brass, marble_dark, marble, scale=0.82)
            # law book stack + gavel
            for k, (w, d, h, m, rz) in enumerate([(0.62, 0.44, 0.12, leather, 0.12), (0.54, 0.38, 0.11, mat("pol_law_blue", "#1d355e", 0.55, 0.05), -0.16), (0.46, 0.34, 0.10, mat("pol_law_gold", "#8c6a22", 0.55, 0.25), 0.22)]):
                make_book("Pol_LawBook%d" % k, (ox + 0.52, oy - 0.68, z + 0.27 + k * 0.115), (w, d, h), m, paper, rot=(0, 0, rz), bands=brass)
            # column capital + globe on stand left-front
            lathe("Pol_GlobeStand", [(0.0, 0.0), (0.18, 0.0), (0.12, 0.05), (0.05, 0.1), (0.035, 0.2), (0.0, 0.21)], brass, loc=(ox - 0.55, oy - 0.62, z + 0.14), seg=32)
            sphere("Pol_Globe", 0.19, (ox - 0.55, oy - 0.62, z + 0.50), starmap, seg=48, rings=28)
            torus("Pol_GlobeRing", 0.225, 0.022, (ox - 0.55, oy - 0.62, z + 0.50), brass, rot=(0.35, 0.25, 0.2), mseg=60, nseg=12)
            # marble benches & planters
            box("Pol_Bench", (0.7, 0.26, 0.08), (ox - 1.08, oy - 0.35, z + 0.28), marble, rot=(0, 0, 0.5), bev=0.03, seg=3)
            for sx in (-1, 1):
                box("Pol_BenchLeg%d" % sx, (0.09, 0.22, 0.2), (ox - 1.08 + sx * 0.26 * math.cos(0.5), oy - 0.35 + sx * 0.26 * math.sin(0.5), z + 0.16), marble_dark, rot=(0, 0, 0.5), bev=0.02)
            small_plant("Pol_Plant1", ox + 1.48, oy + 0.58, z + 0.09, leaf_green, flower_cream, seed=21, scale=1.1)
            small_plant("Pol_Plant2", ox - 1.48, oy + 0.72, z + 0.09, leaf_dark, flower_pink, seed=22, scale=0.9)
            themed_banner("Pol_Banner", ox - 1.25, oy + 0.46, z + 0.1, 2.3, mat("pol_banner_cloth", "#3559a6", 0.8), iron, gold_plain)
        elif n == 3:  # AmItheAsshole: rose arch, gavel, letters, bench
            # rose arch spanning the gate (behind/around portal ring, slightly larger)
            rose_arch("Aita_RoseArch", ox, oy + 0.44, z + 0.05, 1.30, leaf_green, flower_pink, flower_cream, iron, seed=31, n_roses=48)
            # gavel on plinth left-front
            gx, gy_, gz_ = ox - 0.92, oy - 0.55, z + 0.13
            box("Aita_GavelPlinth", (0.38, 0.38, 0.26), (gx, gy_, gz_ + 0.13), marble, rot=(0, 0, 0.3), bev=0.035, seg=3)
            box("Aita_GavelBlock", (0.30, 0.30, 0.06), (gx, gy_, gz_ + 0.30), deck, rot=(0, 0, 0.3), bev=0.02)
            # mallet lying on block
            gavel = []
            gavel.append(cyl("Aita_MalletHead", 0.10, 0.36, (gx, gy_, gz_ + 0.45), deck, verts=40, rot=(0, 0.2, 0.5), bev=0.025, seg=3))
            for sy in (-1, 1):
                gavel.append(torus("Aita_MalletBand%d" % sy, 0.101, 0.018, (gx + sy * 0.15 * math.cos(0.5), gy_ + sy * 0.15 * math.sin(0.5), gz_ + 0.45), brass, rot=(0, 0.2, 0.5), mseg=40, nseg=10))
            gavel.append(cyl("Aita_MalletHandle", 0.032, 0.56, (gx + 0.16, gy_ + 0.15, gz_ + 0.50), deck, verts=24, rot=(0, 1.05, 0.9), bev=0.01))
            join(gavel, "Aita_Gavel")
            # love letters + envelopes on deck right-front
            for k in range(4):
                px, py = ox + 0.62 + k * 0.10, oy - 0.65 + (k % 2) * 0.08
                box("Aita_Letter%d" % k, (0.46, 0.30, 0.018), (px, py, z + 0.145 + k * 0.015), parch, rot=(0, 0, 0.2 * k - 0.3), bev=0.008, seg=2)
                sphere("Aita_Seal%d" % k, 0.045, (px + 0.04, py, z + 0.17 + k * 0.015), mat("camp_wax", "#a51f28", 0.4, 0.05), seg=24, rings=14, scale=(1, 1, 0.45))
            small_plant("Aita_Rose1", ox + 1.42, oy + 0.45, z + 0.09, leaf_dark, flower_pink, seed=33, scale=1.15)
            small_plant("Aita_Rose2", ox - 1.42, oy + 0.4, z + 0.09, leaf_green, flower_cream, seed=34, scale=1.0)
            # heart lantern on post right
            hx_, hy_ = ox + 1.34, oy - 0.22
            tube("Aita_HeartPost", [(hx_, hy_, z + 0.1), (hx_, hy_, z + 1.0), (hx_ + 0.18, hy_, z + 1.15), (hx_ + 0.34, hy_, z + 1.02)], 0.028, iron, res=10, bres=5)
            for sx in (-1, 1):
                sphere("Aita_HeartLobe%d" % sx, 0.12, (hx_ + 0.34 + sx * 0.09, hy_, z + 0.93), mat("heart_glow", "#ff7a96", 0.25, 0.0, "#ff4a70", 3.0), seg=32, rings=20)
            sphere("Aita_HeartTip", 0.09, (hx_ + 0.34, hy_, z + 0.82), mat("heart_glow", "#ff7a96", 0.25, 0.0, "#ff4a70", 3.0), seg=24, rings=16, scale=(1.25, 1.0, 1.3))
        elif n == 4:  # ExplainLikeImFive: ABC blocks, giant books, balloons, lightbulb
            alphabet_block("Eli_BlockA", "A", (ox - 0.78, oy - 0.62, z + 0.40), 0.44, mat("block_red", "#c94a3e", 0.55), gold_plain, rot=(0, 0, 0.25))
            alphabet_block("Eli_BlockB", "B", (ox - 0.36, oy - 0.86, z + 0.35), 0.36, mat("block_teal", "#2b7d86", 0.55), paper, rot=(0, 0, -0.15))
            alphabet_block("Eli_BlockC", "C", (ox - 0.98, oy - 0.95, z + 0.29), 0.30, mat("block_gold", "#d9a146", 0.55), mat("camp_ink", "#18203a", 0.5), rot=(0, 0, 0.55))
            # giant story book open, left
            gb = open_book("Eli_BigBook", (ox - 1.08, oy + 0.05, z + 0.16), scale=0.62, cover=mat("block_red", "#c94a3e", 0.55), pages=paper, ink=mat("camp_ink", "#18203a", 0.5), red=fabric_red, gold=brass, page_lines=7)
            gb.rotation_euler = (0, 0, 0.45)
            # stacked books right-front
            for k, (w, d, h, m, rz) in enumerate([(0.64, 0.46, 0.13, leather, 0.1), (0.56, 0.4, 0.12, mat("eli_blue", "#2c5c99", 0.55, 0.05), -0.2), (0.5, 0.34, 0.11, mat("eli_green", "#2f7a55", 0.55, 0.05), 0.3)]):
                make_book("Eli_BookStack%d" % k, (ox + 0.68, oy - 0.58, z + 0.26 + k * 0.125), (w, d, h), m, paper, rot=(0, 0, rz), bands=brass)
            # giant glowing lightbulb on pedestal right
            lx_, ly_ = ox + 1.12, oy - 0.10
            lathe("Eli_BulbPedestal", [(0.0, 0.0), (0.24, 0.0), (0.28, 0.04), (0.22, 0.1), (0.13, 0.16), (0.11, 0.34), (0.17, 0.38), (0.0, 0.39)], marble_dark, loc=(lx_, ly_, z + 0.10), seg=48, subsurf=1)
            cyl("Eli_BulbBase", 0.11, 0.16, (lx_, ly_, z + 0.56), brass, verts=40, bev=0.02, seg=3)
            for k in range(3):
                torus("Eli_BulbThread%d" % k, 0.11, 0.014, (lx_, ly_, z + 0.52 + k * 0.04), iron, mseg=40, nseg=8)
            lathe("Eli_BulbGlass", [(0.0, 0.0), (0.10, 0.0), (0.145, 0.08), (0.20, 0.22), (0.22, 0.38), (0.19, 0.53), (0.11, 0.62), (0.0, 0.65)], mat("bulb_glass_glow", "#ffe7a0", 0.15, 0.0, "#ffc247", 1.5, alpha=0.85), loc=(lx_, ly_, z + 0.64), seg=64, subsurf=1)
            # filament
            tube("Eli_Filament", [(lx_ - 0.05, ly_, z + 0.72), (lx_ - 0.08, ly_, z + 0.95), (lx_, ly_, z + 1.02), (lx_ + 0.08, ly_, z + 0.95), (lx_ + 0.05, ly_, z + 0.72)], 0.010, mat("filament", "#fff4cf", 0.2, 0.0, "#ffd27a", 6.0), res=12, bres=4)
            # balloons on strings (cluster back-right)
            for k in range(5):
                bx_ = ox + 1.28 + math.sin(k * 1.7) * 0.19
                by_ = oy + 0.42 + math.cos(k * 1.3) * 0.12
                bz_ = z + 2.15 + (k % 3) * 0.28
                bc = [mat("bal_red", "#e5554c", 0.35, 0.0, "#7a1a14", 0.3), mat("bal_blue", "#4f8ee8", 0.35, 0.0, "#163a78", 0.3), mat("bal_gold", "#f2c14e", 0.35, 0.0, "#7a5410", 0.3), mat("bal_teal", "#44c7b0", 0.35, 0.0, "#0e5a4d", 0.3), mat("bal_pink", "#f28aa6", 0.35, 0.0, "#7a2338", 0.3)][k]
                sphere("Eli_Balloon%d" % k, 0.19, (bx_, by_, bz_), bc, seg=40, rings=26, scale=(1.0, 0.95, 1.22))
                cone("Eli_BalloonKnot%d" % k, 0.035, 0.0, 0.07, (bx_, by_, bz_ - 0.25), bc, verts=16, rot=(PI, 0, 0))
                tube("Eli_BalloonString%d" % k, [(bx_, by_, bz_ - 0.27), (ox + 1.08 + (k - 2) * 0.03, oy + 0.2, z + 0.9), (ox + 1.0, oy + 0.1, z + 0.25)], 0.008, paper, res=6, bres=3)
            small_plant("Eli_Flower1", ox - 1.45, oy + 0.5, z + 0.09, leaf_green, flower_cream, seed=41, scale=1.1)
            small_plant("Eli_Flower2", ox + 1.46, oy + 0.36, z + 0.09, leaf_dark, flower_pink, seed=42, scale=0.9)
        else:  # HistoryMemes: arcade cabinet, controller, trophy, CRT
            # arcade cabinet left-back
            ax, ay = ox - 1.02, oy + 0.35
            box("Meme_ArcadeBody", (0.62, 0.44, 1.10), (ax, ay, z + 0.66), mat("arcade_purple", "#4a2b6e", 0.55, 0.05), rot=(0, 0, 0.35), bev=0.04, seg=3)
            box("Meme_ArcadeHead", (0.62, 0.5, 0.30), (ax, ay - 0.02, z + 1.26), mat("arcade_purple", "#4a2b6e", 0.55, 0.05), rot=(0.14, 0, 0.35), bev=0.04, seg=3)
            # emissive screen with pixel text
            scr = box("Meme_ArcadeScreen", (0.48, 0.03, 0.30), (ax + 0.01, ay - 0.27, z + 1.12), mat("arcade_screen", "#3ec9ff", 0.2, 0.0, "#2ea8ff", 2.4), rot=(0.12, 0, 0.35), bev=0.015)
            text3d("Meme_ArcadeLOL", "LOL", (ax - 0.02, ay - 0.295, z + 1.12), 0.16, mat("arcade_text", "#fff0a8", 0.2, 0.0, "#ffd257", 3.0), rot=(PI / 2 - 0.12, 0, 0.35), extrude=0.01)
            box("Meme_ArcadePanel", (0.58, 0.30, 0.06), (ax + 0.02, ay - 0.34, z + 0.86), mat("arcade_dark", "#161426", 0.45, 0.2), rot=(0.35, 0, 0.35), bev=0.02)
            sphere("Meme_ArcadeStick", 0.045, (ax - 0.12, ay - 0.40, z + 0.93), mat("arcade_red", "#e0483e", 0.35, 0.0, "#7a1410", 0.3), seg=24, rings=16)
            for k in range(3):
                sphere("Meme_ArcadeBtn%d" % k, 0.035, (ax + 0.10 + k * 0.075, ay - 0.39 - k * 0.02, z + 0.90 - k * 0.01), [mat("btn_yellow", "#f2c14e", 0.35), mat("btn_cyan", "#44c7b0", 0.35), mat("btn_pink", "#f28aa6", 0.35)][k], seg=20, rings=14)
            # trophy cup right
            tx, ty = ox + 1.05, oy + 0.28
            lathe("Meme_TrophyBase", [(0.0, 0.0), (0.26, 0.0), (0.28, 0.05), (0.20, 0.09), (0.10, 0.12), (0.07, 0.24), (0.0, 0.25)], deck, loc=(tx, ty, z + 0.10), seg=48)
            lathe("Meme_TrophyCup", [(0.0, 0.0), (0.10, 0.0), (0.11, 0.14), (0.20, 0.22), (0.32, 0.32), (0.36, 0.50), (0.33, 0.52), (0.29, 0.34), (0.16, 0.25), (0.0, 0.24)], brass, loc=(tx, ty, z + 0.60), seg=56, subsurf=1)
            for sx in (-1, 1):
                tube("Meme_TrophyHandle%d" % sx, [(tx + sx * 0.32, ty, z + 1.02), (tx + sx * 0.50, ty, z + 0.96), (tx + sx * 0.48, ty, z + 0.80), (tx + sx * 0.28, ty, z + 0.74)], 0.038, brass, res=12, bres=6, radii=[0.8, 1.0, 0.9, 0.7])
            sphere("Meme_TrophyGem", 0.075, (tx, ty, z + 1.46), mat("trophy_gem", "#ff6a6a", 0.2, 0.1, "#ff3a3a", 1.6), seg=32, rings=20, scale=(1, 1, 1.3))
            # big game controller front-center-left
            cx_, cy_, cz_ = ox - 0.38, oy - 0.78, z + 0.24
            ctrl = []
            ctrl.append(lathe("Meme_PadBody", [(0.0, 0.0), (0.30, 0.0), (0.38, 0.04), (0.38, 0.10), (0.30, 0.14), (0.0, 0.15)], mat("pad_gray", "#434a63", 0.45, 0.05), loc=(cx_, cy_, cz_), seg=56, scale=(1.6, 0.92, 1.0)))
            for sx in (-1, 1):
                ctrl.append(sphere("Meme_PadGrip%d" % sx, 0.16, (cx_ + sx * 0.42, cy_, cz_ - 0.01), mat("pad_gray", "#434a63", 0.45, 0.05), seg=36, rings=24, scale=(0.9, 0.72, 1.05)))
            ctrl.append(cyl("Meme_PadDPadH", 0.035, 0.26, (cx_ - 0.22, cy_ - 0.01, cz_ + 0.15), mat("pad_dark", "#161a26", 0.45), verts=20, rot=(0, PI / 2, 0), bev=0.01))
            ctrl.append(cyl("Meme_PadDPadV", 0.035, 0.26, (cx_ - 0.22, cy_, cz_ + 0.15), mat("pad_dark", "#161a26", 0.45), verts=20, rot=(PI / 2, 0, 0), bev=0.01))
            for k, (dx, dy, cm) in enumerate([(0.26, -0.09, "btn_yellow"), (0.32, 0.0, "btn_red"), (0.20, 0.0, "btn_cyan"), (0.26, 0.09, "btn_pink")]):
                ctrl.append(sphere("Meme_PadBtn%d" % k, 0.05, (cx_ + dx, cy_ + dy, cz_ + 0.15), mat(cm, {"btn_yellow": "#f2c14e", "btn_red": "#e5554c", "btn_cyan": "#44c7b0", "btn_pink": "#f28aa6"}[cm], 0.35), seg=24, rings=16, scale=(1, 1, 0.6)))
            for sx in (-1, 1):
                ctrl.append(cyl("Meme_PadStickBase%d" % sx, 0.075, 0.04, (cx_ + sx * 0.12 - 0.08, cy_ - sx * 0.08, cz_ + 0.15), mat("pad_dark", "#161a26", 0.45), verts=28))
                ctrl.append(cyl("Meme_PadStick%d" % sx, 0.04, 0.10, (cx_ + sx * 0.12 - 0.08, cy_ - sx * 0.08, cz_ + 0.21), mat("pad_dark", "#161a26", 0.45), verts=28, bev=0.012))
            join(ctrl, "Meme_Controller")
            small_plant("Meme_Plant1", ox + 1.45, oy + 0.62, z + 0.09, leaf_green, flower_cream, seed=51, scale=1.05)
            # little pixel stars / coins floating
            for k in range(6):
                a = k * 1.1 + 0.3
                px, py, pz = ox + math.cos(a) * 1.25, oy + math.sin(a) * 0.7 + 0.25, z + 1.6 + (k % 3) * 0.28
                cyl("Meme_Coin%d" % k, 0.075, 0.028, (px, py, pz), gold_plain, verts=24, rot=(PI / 2, k * 0.4, 0), bev=0.008)

    # ---------------- glowing path across the dais + stepping stones
    pts = [(x, y - 0.45, z - 0.15) for (x, y, z) in positions]
    # route curves via central medallion
    path_pts = [(positions[0][0], positions[0][1] - 0.55, -0.20), (-4.8, 0.6, -0.18), (-3.2, -0.25, -0.16), (-1.6, 0.4, -0.10), (0.0, 0.95, -0.02), (1.6, 0.4, -0.10), (3.2, -0.25, -0.16), (4.8, 0.6, -0.18), (positions[4][0], positions[4][1] - 0.55, -0.20)]
    tube("Path", path_pts, 0.055, amber_mat, res=22, bres=7)
    tube("Path_Core", [(p[0], p[1], p[2] + 0.055) for p in path_pts], 0.022, mat("path_core_glow", "#fff1c8", 0.2, 0.0, "#ffd68a", 2.2), res=22, bres=5)
    # stepping stones along the path (coarse interpolation between control points)
    def catmull(seq, t):
        n_ = len(seq) - 1
        ft = min(0.9999, max(0.0, t)) * n_
        si = int(ft)
        lt = ft - si
        p0 = Vector(seq[max(0, si - 1)])
        p1 = Vector(seq[si])
        p2 = Vector(seq[min(n_, si + 1)])
        p3 = Vector(seq[min(n_, si + 2)])
        return 0.5 * ((2 * p1) + (-p0 + p2) * lt + (2 * p0 - 5 * p1 + 4 * p2 - p3) * lt * lt + (-p0 + 3 * p1 - 3 * p2 + p3) * lt * lt * lt)
    for k in range(26):
        t = (k + 0.5) / 26.0
        p = catmull(path_pts, t)
        rr = 0.24 + 0.05 * (k % 2)
        cyl("PathStep_%02d" % k, rr, 0.07, (p.x, p.y, p.z - 0.02), marble if k % 2 else marble_dark, verts=28, sm=True, bev=0.025, seg=2)
        torus("PathStepRing_%02d" % k, rr * 0.72, 0.014, (p.x, p.y, p.z + 0.022), brass, mseg=32, nseg=8)
    # little glowing crystals along path
    for k in range(12):
        t = (k + 0.5) / 12.0
        p = catmull(path_pts, t)
        side = 1 if k % 2 == 0 else -1
        crystal("PathCrystal_%02d" % k, 0.055, 0.24, (p.x + side * 0.34, p.y + 0.12, p.z + 0.14), amber_mat, sides=5, rot=(0.15 * side, 0.2, k))

    export_glb("portal_islands")


# ------------------------------------------------------------------ ARCHIVE scene
def build_archive():
    clean()
    grass = pbr("arc_grass_tex", "grass")
    rock = pbr("arc_rock_tex", "rock")
    marble = pbr("arc_marble_tex", "marble")
    dark = pbr("arc_dark_wood", "dark_wood")
    deck = pbr("arc_deck_wood", "deck_wood")
    brass = pbr("arc_brass", "brass", metal=0.85)
    paper = pbr("arc_paper", "paper")
    parch = pbr("arc_parch", "parchment")
    leather = pbr("arc_leather", "leather")
    cover = pbr("arc_cover", "book_cover")
    fabric = pbr("arc_fabric", "fabric")
    iron = pbr("arc_iron", "iron", metal=0.65)
    ceramic = pbr("arc_ceramic", "ceramic")
    starmap = pbr("arc_starmap", "starmap")
    crystal_tex = pbr_emit_tex("arc_crystal_tex", "crystal_glow.png", "#5fe6f4", 1.15, 0.12, 0.2)
    crystal_cyan = mat("arc_cyan", "#49d6e2", 0.18, 0.15, "#2fc8dc", 1.5)
    crystal_blue = mat("arc_blue", "#5c7cff", 0.18, 0.15, "#3f62f0", 1.5)
    crystal_white = mat("arc_cyan_light", "#d6fbff", 0.12, 0.1, "#a2effa", 1.9)
    cyan_glow = mat("arc_glow_cyan", "#8df2ff", 0.3, 0.0, "#45d9ec", 2.0)
    amber_glow = mat("arc_glow_amber", "#ffd48a", 0.3, 0.0, "#ffab45", 2.2)
    ink = mat("arc_ink", "#18203a", 0.5)
    ink_bottle = mat("arc_ink_glass", "#14253f", 0.15, 0.15, "#1c4c8a", 0.25, alpha=0.85)
    red_book = mat("arc_book_red", "#8a2f2c", 0.55, 0.05)
    green_book = mat("arc_book_green", "#1f5646", 0.55, 0.05)
    blue_book = mat("arc_book_blue", "#25456e", 0.55, 0.05)
    gold_book = mat("arc_book_gold", "#8c6a22", 0.5, 0.25)
    purple_book = mat("arc_book_purple", "#4c2e66", 0.55, 0.05)
    teal_book = mat("arc_book_teal", "#1d4a5e", 0.55, 0.08)
    plant = mat("arc_plant", "#2f6b4d", 0.85)
    plant_dark = mat("arc_plant_dark", "#1f4b37", 0.88)
    flower_cyan = mat("arc_flower_cyan", "#a7f4ff", 0.45, 0.0, "#4fd8ea", 0.9)
    flower_cream = mat("arc_flower_cream", "#f4e4bd", 0.7)

    # ---------------- floating island
    island_rock("ArchiveIsland", 3.55, 0.0, 3.2, rock, crystal_tex, seed=31, mat_grass=grass, seg=96)
    torus("ArchiveIsland_Rim", 3.43, 0.05, (0, 0, 0.015), brass, mseg=180, nseg=14)

    # paved circular courtyard
    lathe("Archive_Courtyard", [(0.0, 0.035), (1.65, 0.035), (2.55, 0.04), (2.95, 0.028), (3.02, 0.0), (2.95, -0.04), (0.0, -0.04)], marble, seg=128)
    torus("Archive_CourtyardRingA", 2.97, 0.04, (0, 0, 0.02), brass, mseg=160, nseg=12)
    torus("Archive_CourtyardRingB", 2.44, 0.028, (0, 0, 0.045), brass, mseg=140, nseg=10)
    torus("Archive_CourtyardRingC", 1.66, 0.024, (0, 0, 0.045), brass, mseg=120, nseg=10)
    # marble tiles pattern via radial wedge grooves
    for i in range(16):
        a = i / 16 * TAU
        box("Archive_TileInlay_%02d" % i, (0.86, 0.06, 0.02), (math.cos(a) * 2.72, math.sin(a) * 2.72, 0.045), brass, rot=(0, 0, a), bev=0.012)

    # grand staircase (front = -Y) descending from courtyard
    for k in range(4):
        w = 2.1 - k * 0.18
        box("Archive_Step_%d" % k, (w, 0.42, 0.11), (0, -3.15 - k * 0.36, -0.06 - k * 0.10), marble if k % 2 == 0 else dark, bev=0.03, seg=3)
        box("Archive_StepTrim_%d" % k, (w + 0.06, 0.06, 0.035), (0, -3.15 - k * 0.36 - 0.18, -0.01 - k * 0.10), brass, bev=0.012)
    # balustrades beside stairs
    for sx in (-1, 1):
        for k in range(4):
            px, py, pz = sx * (1.12 - k * 0.02), -3.1 - k * 0.36, 0.02 - k * 0.09
            lathe("Archive_Baluster_%d_%d" % (sx, k), [(0.0, 0.0), (0.09, 0.0), (0.07, 0.04), (0.035, 0.10), (0.05, 0.22), (0.07, 0.30), (0.085, 0.34), (0.0, 0.36)], marble, loc=(px, py, pz), seg=24)
            sphere("Archive_BalusterTop_%d_%d" % (sx, k), 0.065, (px, py, pz + 0.40), brass, seg=24, rings=16)
        tube("Archive_Handrail_%d" % sx, [(sx * 1.12, -2.95, 0.58), (sx * 1.08, -3.4, 0.43), (sx * 1.04, -3.95, 0.28)], 0.04, brass, res=10, bres=5)

    # balustrade posts around courtyard edge with lantern orbs
    for i in range(14):
        a = i / 14 * TAU + 0.1
        if abs(math.sin(a) + 1.0) < 0.26:  # leave gap for stairs at front (-Y)
            continue
        rr = 3.18
        px, py = math.cos(a) * rr, math.sin(a) * rr
        lathe("Archive_Post_%d" % i, [(0.0, 0.0), (0.12, 0.0), (0.14, 0.04), (0.08, 0.10), (0.055, 0.30), (0.075, 0.36), (0.11, 0.40), (0.09, 0.44), (0.0, 0.45)], marble, loc=(px, py, 0.03), seg=28)
        sphere("Archive_PostOrb_%d" % i, 0.085, (px, py, 0.56), amber_glow if i % 2 else cyan_glow, seg=32, rings=20)
        torus("Archive_PostRing_%d" % i, 0.09, 0.018, (px, py, 0.47), brass, mseg=32, nseg=10)

    # ---------------- central pedestal
    lathe("Archive_PedestalBase", [(0.0, 0.05), (1.55, 0.05), (1.62, 0.11), (1.58, 0.19), (1.42, 0.24), (1.36, 0.26), (1.32, 0.32), (1.28, 0.36), (1.20, 0.38), (1.18, 0.42), (1.24, 0.48), (1.24, 0.54), (1.12, 0.58), (0.0, 0.58)], pbr("arc_pedestal_marble", "marble"), seg=96, subsurf=0)
    torus("Archive_PedestalRing", 1.24, 0.045, (0, 0, 0.56), brass, mseg=120, nseg=16)
    torus("Archive_PedestalRing2", 1.48, 0.03, (0, 0, 0.21), brass, mseg=120, nseg=12)
    # glowing rune ring on pedestal top
    for k in range(12):
        a = k / 12 * TAU
        box("Archive_Rune_%d" % k, (0.11, 0.04, 0.05), (math.cos(a) * 1.02, math.sin(a) * 1.02, 0.60), cyan_glow if k % 3 else amber_glow, rot=(0, 0, a + PI / 2), bev=0.012)
        box("Archive_RunePlaque_%d" % k, (0.18, 0.12, 0.035), (math.cos(a + 0.26) * 1.02, math.sin(a + 0.26) * 1.02, 0.60), dark, rot=(0, 0, a + 0.26 + PI / 2), bev=0.02)

    # big open archive tome on pedestal
    ab = open_book("ArchiveBook", (0, 0, 0.66), scale=1.05, cover=leather, pages=parch, ink=ink, red=fabric, gold=brass, page_lines=11)
    # fix page block thickness: add stacked page layers underneath
    box("ArchiveBook_ExtraPages", (1.86, 1.06, 0.085), (0, 0, 0.70), paper, bev=0.018, seg=2)
    box("ArchiveBook_RibbonTag", (0.10, 0.52, 0.016), (0.12, -0.86, 0.78), fabric, rot=(0.06, 0, 0), bev=0.006)
    text3d("ArchiveBook_Title", "THE ARCHIVE", (0, -0.42, 0.842), 0.145, mat("arc_title_ink", "#2a1c10", 0.45), rot=(PI / 2, 0, 0), extrude=0.003)

    # inkwell + standing quill + spectacles on pedestal left edge
    lathe("Archive_Inkwell", [(0.0, 0.0), (0.12, 0.0), (0.14, 0.025), (0.13, 0.12), (0.10, 0.17), (0.065, 0.19), (0.07, 0.23), (0.0, 0.24)], ink_bottle, loc=(-0.94, -0.58, 0.60), seg=36, subsurf=1)
    torus("Archive_InkwellRing", 0.085, 0.018, (-0.94, -0.58, 0.83), brass, mseg=36, nseg=10)
    lathe("Archive_InkwellCap", [(0.0, 0.0), (0.075, 0.0), (0.08, 0.015), (0.04, 0.045), (0.0, 0.05)], brass, loc=(-0.94, -0.58, 0.86), seg=32)
    # standing quill in bottle
    tube("Archive_StandQuillShaft", [(-0.94, -0.58, 0.86), (-0.90, -0.56, 1.30), (-0.82, -0.52, 1.78), (-0.72, -0.46, 2.12)], 0.020, paper, res=12, bres=6, radii=[0.4, 0.8, 0.85, 0.15])
    for side in (-1, 1):
        verts, faces, uvs = [], [], []
        n_u, n_v = 8, 22
        for iv in range(n_v + 1):
            t = iv / n_v
            zc = 0.0 + t * 1.05
            width = (math.sin(min(1.0, t * 1.1) * PI) ** 0.62) * 0.24 * (1.0 - 0.25 * t)
            for iu in range(n_u + 1):
                u = iu / n_u
                x = side * (0.012 + u * width)
                y = -0.10 * u * u - 0.05 * t
                z = zc - u * 0.18 * (1 - 0.4 * t)
                verts.append((x, y, z)); uvs.append((u, t))
        for iv in range(n_v):
            for iu in range(n_u):
                a = iv * (n_u + 1) + iu
                b = a + 1; c = a + n_u + 2; d = a + n_u + 1
                faces.append((a, d, c, b) if side > 0 else (a, b, c, d))
        me = bpy.data.meshes.new("ArcQuillVaneMesh%d" % side)
        me.from_pydata(verts, [], faces); me.update()
        uvl = me.uv_layers.new(name="UVMap")
        for poly in me.polygons:
            for li in poly.loop_indices:
                uvl.data[li].uv = uvs[me.loops[li].vertex_index]
        vo = bpy.data.objects.new("ArcQuillVane%d" % side, me)
        bpy.context.collection.objects.link(vo)
        _finish(vo, vo.name, mat("arc_quill_cream" if side < 0 else "arc_quill_amber", "#f4e3c4" if side < 0 else "#e9b06a", 0.75), None, True)
        vo.rotation_euler = (0, -0.22, 0.65)
        vo.location = (-0.86, -0.54, 1.12)

    # spectacles on pedestal right-front
    sx_, sy_, sz_ = 0.82, -0.72, 0.676
    for sx in (-1, 1):
        torus("Archive_Specs%d" % sx, 0.075, 0.012, (sx_ + sx * 0.088, sy_, sz_ + 0.02), brass, rot=(0.25, 0, 0), mseg=40, nseg=10)
        cyl("Archive_SpecsLens%d" % sx, 0.068, 0.006, (sx_ + sx * 0.088, sy_, sz_ + 0.02), mat("arc_lens", "#cfe6ff", 0.05, 0.0, "#9fc4ff", 0.25, alpha=0.22), verts=36, rot=(0.25, 0, 0))
    tube("Archive_SpecsBridge", [(sx_ - 0.02, sy_, sz_ + 0.03), (sx_, sy_ - 0.01, sz_ + 0.045), (sx_ + 0.02, sy_, sz_ + 0.03)], 0.008, brass, res=6, bres=3)
    for sx in (-1, 1):
        tube("Archive_SpecsTemple%d" % sx, [(sx_ + sx * 0.16, sy_, sz_ + 0.03), (sx_ + sx * 0.23, sy_ + 0.12, sz_ + 0.02), (sx_ + sx * 0.28, sy_ + 0.26, sz_ + 0.015)], 0.008, brass, res=6, bres=3)

    # candles + small books + scroll on pedestal edge
    candle("Archive_CandleA", (-0.55, 0.78, 0.60), scale=0.85, mat_wax=mat("arc_wax", "#ead9bd", 0.55), mat_flame=mat("arc_flame", "#ffd27a", 0.2, 0.0, "#ffb347", 4.0), mat_brass=brass)
    candle("Archive_CandleB", (-0.34, 0.88, 0.60), scale=0.65, mat_wax=mat("arc_wax", "#ead9bd", 0.55), mat_flame=mat("arc_flame", "#ffd27a", 0.2, 0.0, "#ffb347", 4.0), mat_brass=brass)

    # ---------------- crystal cluster (animated root)
    croot = empty("ArchiveCrystalRoot", (0, 0, 2.42))
    def child_crystal(name, r, depth, loc, material, rot=(0, 0, 0), sides=6):
        ob = crystal(name, r, depth, loc, material, rot=rot, sides=sides)
        attach(ob, croot)
        return ob
    child_crystal("ArchiveCrystal_0", 0.33, 2.05, (0, 0, 0.05), crystal_tex, rot=(0.06, 0.08, 0.2), sides=6)
    child_crystal("ArchiveCrystal_1", 0.14, 0.95, (0.16, 0.06, -0.28), crystal_white, rot=(0.35, 0.42, 1.1), sides=6)
    child_crystal("ArchiveCrystal_2", 0.11, 0.72, (-0.20, 0.05, -0.22), crystal_cyan, rot=(-0.3, -0.5, 0.4), sides=6)
    child_crystal("ArchiveCrystal_3", 0.09, 0.55, (0.04, -0.18, -0.35), crystal_blue, rot=(0.8, 0.1, 2.0), sides=6)
    child_crystal("ArchiveCrystal_4", 0.08, 0.46, (-0.06, 0.2, -0.40), crystal_cyan, rot=(-0.6, 0.5, 0.8), sides=5)
    rng = random.Random(77)
    for i in range(9):
        a = i / 9 * TAU + rng.uniform(-0.3, 0.3)
        rr = rng.uniform(0.78, 1.22)
        child_crystal("ArchiveShard_%d" % i, rng.uniform(0.035, 0.075), rng.uniform(0.26, 0.52),
                      (math.cos(a) * rr, math.sin(a) * rr, rng.uniform(-0.45, 0.55)), crystal_cyan if i % 3 else crystal_white,
                      rot=(rng.uniform(-0.6, 0.6), rng.uniform(-0.6, 0.6), rng.uniform(0, 6)), sides=5)
    child_crystal("ArchiveShard_9", 0.07, 0.42, (0.0, 0.0, 1.28), crystal_white, rot=(0.1, 0.1, 0.5), sides=6)

    # ---------------- orbit rings (animated empties with children)
    def make_ring_empty(name, major, minor, z, mat_r, tilt, count=24):
        e = empty(name, (0, 0, z), rot=tilt)
        # ring geometry local at 0; parent empty carries rotation & position
        t_ob = torus(name + "_Torus", major, minor, (0, 0, 0), mat_r, mseg=200, nseg=16)
        attach(t_ob, e)
        for k in range(count):
            a = k / count * TAU
            tick = box(name + "_Tick%02d" % k, (0.24 if k % 4 == 0 else 0.13, 0.055, 0.055),
                       (math.cos(a) * major, math.sin(a) * major, 0.0), mat_r, rot=(0, 0, a), bev=0.014)
            attach(tick, e)
        for k in range(4):
            a = k / 4 * TAU + PI / 4
            gem = crystal(name + "_Gem%d" % k, 0.085, 0.26, (math.cos(a) * major, math.sin(a) * major, 0.06), crystal_cyan if k % 2 else amber_glow, rot=(PI / 2, 0, a), sides=6)
            attach(gem, e)
        return e
    make_ring_empty("OrbitRing_A", 2.45, 0.026, 2.28, brass, (math.radians(16), math.radians(6), 0))
    make_ring_empty("OrbitRing_B", 3.02, 0.020, 2.14, mat("arc_ring_b_glow", "#ffd89a", 0.3, 0.0, "#ffb45a", 0.75), (math.radians(-22), math.radians(16), 0), count=28)

    # ---------------- orbiting books (BookOrbit animated)
    orbit = empty("BookOrbit", (0, 0, 2.28))
    book_mats = [cover, red_book, green_book, blue_book, gold_book, purple_book, teal_book, cover, leather, red_book, blue_book]
    for i in range(11):
        a = i / 11 * TAU
        rr = 2.52 + (i % 2) * 0.52
        h = ((i % 3) - 1) * 0.56
        bx, by = math.cos(a) * rr, math.sin(a) * rr
        size = (0.52 + (i % 3) * 0.05, 0.66 + (i % 2) * 0.06, 0.115 + (i % 2) * 0.02)
        cv = book_mats[i % len(book_mats)]
        bk = make_book("ArchiveBook_%d" % i, (bx, by, h), size, cv, paper, rot=(0.20 * ((i % 3) - 1), 0.28 * ((i % 2) * 2 - 1), a + PI / 2), bands=brass, detail=True)
        attach(bk, orbit)
        # small bookmark ribbon on each book (world local coords attached to orbit)
        rb = box("ArchiveBookRibbon_%d" % i, (0.06, 0.30, 0.012), (bx + math.cos(a + PI / 2) * 0.32, by + math.sin(a + PI / 2) * 0.32, h + 0.04), fabric,
                 rot=(0.20 * ((i % 3) - 1), 0.28 * ((i % 2) * 2 - 1), a + PI / 2), bev=0.004)
        attach(rb, orbit)

    # ---------------- floating pages (curved sheets) around the archive
    rng = random.Random(88)
    def floating_page(name, loc, rot, size=(0.46, 0.62), mat_m=paper, curl=0.1):
        nx, nz = 10, 14
        verts, faces, uvs = [], [], []
        w, h = size
        for iz in range(nz + 1):
            v = iz / nz
            for ix in range(nx + 1):
                u = ix / nx
                x = (u - 0.5) * w
                z = (v - 0.5) * h
                y = math.sin(u * PI) * curl * 0.5 + math.sin(v * PI) * curl * 0.35 + math.sin((u + v) * PI) * curl * 0.15
                verts.append((x, y, z)); uvs.append((u, v))
        for iz in range(nz):
            for ix in range(nx):
                a = iz * (nx + 1) + ix
                faces.append((a, a + 1, a + nx + 2, a + nx + 1))
        me = bpy.data.meshes.new(name + "_mesh")
        me.from_pydata(verts, [], faces); me.update()
        uvl = me.uv_layers.new(name="UVMap")
        for poly in me.polygons:
            for li in poly.loop_indices:
                uvl.data[li].uv = uvs[me.loops[li].vertex_index]
        ob = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(ob)
        _finish(ob, name, mat_m, None, True)
        ob.location = loc; ob.rotation_euler = rot
        return ob
    arc_page_mat = mat("arc_floating_page", "#d8c19a", 0.92)
    for i in range(11):
        a = rng.uniform(0, TAU)
        rr = rng.uniform(2.0, 3.15)
        zz = rng.uniform(1.15, 3.35)
        floating_page("FloatingPage_%02d" % i, (math.cos(a) * rr, math.sin(a) * rr, zz),
                      (rng.uniform(-0.9, 0.9), rng.uniform(-0.8, 0.8), rng.uniform(0, TAU)),
                      size=(rng.uniform(0.22, 0.34), rng.uniform(0.30, 0.44)), mat_m=parch if i % 4 == 0 else arc_page_mat, curl=rng.uniform(0.06, 0.14))
        if i % 3 == 0:
            # ink lines on some pages (attached in local page? just small bars near page center following approximate orientation is hard; skip)
            pass

    # ---------------- giant floating quill (ArchiveQuillRoot animated)
    qroot = empty("ArchiveQuillRoot", (-2.25, -0.55, 2.95))
    # shaft: local coordinates around zero
    qs = tube("ArchiveQuill_Shaft", [(0, 0, -1.15), (0.02, 0, -0.2), (0.04, 0, 0.8), (0.10, 0, 1.72)], 0.028, paper, res=20, bres=8, radii=[0.25, 0.75, 0.85, 0.12])
    attach(qs, qroot)
    for side in (-1, 1):
        nx, nv = 10, 34
        verts, faces, uvs = [], [], []
        for iv in range(nv + 1):
            t = iv / nv
            zc = 0.22 + t * 1.36
            width = (math.sin(min(1.0, t * 1.12) * PI) ** 0.62) * 0.30 * (1.0 - 0.2 * t)
            for iu in range(nx + 1):
                u = iu / nx
                x = side * (0.02 + u * width)
                y = -0.11 * u * u - 0.06 * t + math.sin(t * PI) * 0.02
                z = zc - u * 0.20 * (1 - 0.4 * t)
                verts.append((x, y, z)); uvs.append((u, t))
        for iv in range(nv):
            for iu in range(nx):
                a = iv * (nx + 1) + iu
                b = a + 1; c = a + nx + 2; d = a + nx + 1
                faces.append((a, d, c, b) if side > 0 else (a, b, c, d))
        me = bpy.data.meshes.new("ArchiveQuill_VaneMesh%d" % side)
        me.from_pydata(verts, [], faces); me.update()
        uvl = me.uv_layers.new(name="UVMap")
        for poly in me.polygons:
            for li in poly.loop_indices:
                uvl.data[li].uv = uvs[me.loops[li].vertex_index]
        vo = bpy.data.objects.new("ArchiveQuill_Vane%d" % side, me)
        bpy.context.collection.objects.link(vo)
        _finish(vo, vo.name, mat("arc_quill_vane_cream" if side < 0 else "arc_quill_vane_amber", "#f4e2c2" if side < 0 else "#e7ae6a", 0.75), None, True)
        attach(vo, qroot)
    band = torus("ArchiveQuill_Band", 0.055, 0.022, (0, 0, 0.18), brass, mseg=40, nseg=12)
    attach(band, qroot)
    qroot.rotation_euler = (math.radians(20), math.radians(-32), math.radians(18))
    qroot.scale = (0.56, 0.56, 0.56)

    # ---------------- starmap backdrop arches / banners behind the pedestal
    for sx, xoff, ry in ((-1, -2.05, 0.35), (1, 2.05, -0.35)):
        # tall brass arch with hanging starmap tapestry
        arch_pts = []
        bx0, by0 = xoff, 1.55
        for k in range(17):
            a = PI - k / 16 * PI
            arch_pts.append((bx0 + math.cos(a) * 0.62, by0 + 0.12 * math.sin(k / 16 * PI), 1.15 + math.sin(a) * 0.95))
        # two vertical posts + arch
        tube("ArcBanner_PostA_%d" % sx, [(bx0 - 0.62, by0, 0.05), (bx0 - 0.62, by0, 1.22)], 0.045, brass, res=12, bres=6)
        tube("ArcBanner_PostB_%d" % sx, [(bx0 + 0.62, by0, 0.05), (bx0 + 0.62, by0, 1.22)], 0.045, brass, res=12, bres=6)
        tube("ArcBanner_Arch_%d" % sx, arch_pts, 0.055, brass, res=14, bres=7)
        for px in (bx0 - 0.62, bx0 + 0.62):
            sphere("ArcBanner_Finial_%d_%.2f" % (sx, px), 0.075, (px, by0, 1.28), brass, seg=28, rings=18)
        # tapestry cloth grid (starmap) hanging from arch
        nxx, nzz = 16, 22
        verts, faces, uvs = [], [], []
        W, H = 1.06, 1.52
        for iz in range(nzz + 1):
            v = iz / nzz
            for ix in range(nxx + 1):
                u = ix / nxx
                lx = bx0 - W / 2 + u * W
                ly = by0 - 0.02 - math.sin(u * PI) * 0.05 * (0.3 + v) + math.sin(v * PI) * 0.012
                lz = 2.12 - v * H
                verts.append((lx, ly, lz)); uvs.append((u, 1 - v))
        for iz in range(nzz):
            for ix in range(nxx):
                a = iz * (nxx + 1) + ix
                faces.append((a, a + 1, a + nxx + 2, a + nxx + 1))
        me = bpy.data.meshes.new("ArcTapestryMesh_%d" % sx)
        me.from_pydata(verts, [], faces); me.update()
        uvl = me.uv_layers.new(name="UVMap")
        for poly in me.polygons:
            for li in poly.loop_indices:
                uvl.data[li].uv = uvs[me.loops[li].vertex_index]
        to = bpy.data.objects.new("ArcTapestry_%d" % sx, me)
        bpy.context.collection.objects.link(to)
        _finish(to, to.name, starmap, None, True)
        # bottom brass rod
        tube("ArcTapestry_Rod_%d" % sx, [(bx0 - W / 2 - 0.08, by0 - 0.07, 2.12 - H), (bx0 + W / 2 + 0.08, by0 - 0.07, 2.12 - H)], 0.032, brass, res=8, bres=5)
        for ex_ in (bx0 - W / 2 - 0.08, bx0 + W / 2 + 0.08):
            sphere("ArcTapestry_Knob_%d_%.2f" % (sx, ex_), 0.055, (ex_, by0 - 0.07, 2.12 - H), brass, seg=24, rings=16)

    # ---------------- star globe / orrery left-front
    oxr, oyr = -2.15, -1.25
    lathe("Orrery_Base", [(0.0, 0.04), (0.34, 0.04), (0.38, 0.09), (0.30, 0.14), (0.16, 0.18), (0.10, 0.30), (0.08, 0.38), (0.0, 0.39)], dark, loc=(oxr, oyr, 0.04), seg=48, subsurf=1)
    for k in range(3):
        a = k / 3 * TAU + 0.3
        tube("Orrery_Leg%d" % k, [(oxr + math.cos(a) * 0.15, oyr + math.sin(a) * 0.15, 0.42), (oxr + math.cos(a) * 0.32, oyr + math.sin(a) * 0.32, 0.15), (oxr + math.cos(a) * 0.42, oyr + math.sin(a) * 0.42, 0.06)], 0.030, brass, res=8, bres=5, radii=[1.0, 0.9, 0.8])
    torus("Orrery_RingA", 0.56, 0.028, (oxr, oyr, 1.05), brass, rot=(0.4, 0.25, 0), mseg=96, nseg=14)
    torus("Orrery_RingB", 0.74, 0.024, (oxr, oyr, 1.05), brass, rot=(-0.25, 0.45, 0.6), mseg=110, nseg=12)
    sphere("Orrery_Center", 0.16, (oxr, oyr, 1.05), mat("orrery_sun", "#ffd27a", 0.25, 0.1, "#ffab3a", 2.0), seg=48, rings=28)
    for k, (rr, sz, cm) in enumerate([(0.56, 0.075, crystal_cyan), (0.74, 0.06, crystal_blue), (0.40, 0.05, amber_glow)]):
        a = k * 2.1 + 0.5
        sphere("Orrery_Planet%d" % k, sz, (oxr + math.cos(a) * rr, oyr + math.sin(a) * rr * 0.72, 1.05 + math.sin(a * 1.3) * 0.16), cm, seg=28, rings=18)
        tube("Orrery_Arm%d" % k, [(oxr, oyr, 1.05), (oxr + math.cos(a) * rr, oyr + math.sin(a) * rr * 0.72, 1.05 + math.sin(a * 1.3) * 0.16)], 0.011, brass, res=6, bres=3)

    # ---------------- big archive tree right-back with lanterns & crystals
    tx, ty = 2.15, 1.55
    trunk_pts = [(tx, ty, 0.02), (tx - 0.10, ty + 0.05, 0.55), (tx + 0.08, ty - 0.02, 1.15), (tx - 0.06, ty + 0.06, 1.75), (tx + 0.02, ty, 2.30)]
    tube("ArchiveTree_Trunk", trunk_pts, 0.16, dark, res=18, bres=10, radii=[1.25, 1.0, 0.82, 0.65, 0.42])
    for k in range(4):
        a = k / 4 * TAU + 0.6
        tube("ArchiveTree_Root%d" % k, [(tx, ty, 0.16), (tx + math.cos(a) * 0.25, ty + math.sin(a) * 0.25, 0.08), (tx + math.cos(a) * 0.5, ty + math.sin(a) * 0.5, 0.015)], 0.075, dark, res=10, bres=6, radii=[1.2, 0.9, 0.35])
    branch_pts = [
        [(tx + 0.0, ty, 1.6), (tx + 0.45, ty - 0.15, 2.05), (tx + 0.78, ty - 0.25, 2.35)],
        [(tx - 0.04, ty, 1.75), (tx - 0.5, ty + 0.18, 2.2), (tx - 0.78, ty + 0.35, 2.5)],
        [(tx + 0.02, ty, 2.25), (tx + 0.1, ty - 0.3, 2.72), (tx - 0.05, ty - 0.55, 2.95)],
        [(tx - 0.2, ty + 0.25, 2.0), (tx - 0.48, ty + 0.55, 2.42), (tx - 0.62, ty + 0.8, 2.62)],
    ]
    for k, pts_ in enumerate(branch_pts):
        tube("ArchiveTree_Branch%d" % k, pts_, 0.085, dark, res=12, bres=7, radii=[1.0, 0.65, 0.3])
    rng = random.Random(133)
    for k in range(13):
        a = k / 13 * TAU + rng.uniform(-0.4, 0.4)
        rr = rng.uniform(0.28, 0.92)
        cx_, cy_, cz_ = tx + math.cos(a) * rr, ty + math.sin(a) * rr * 0.85, rng.uniform(2.2, 3.05)
        ball = ico("ArchiveTree_Canopy%d" % k, rng.uniform(0.32, 0.48), (cx_, cy_, cz_), plant if k % 3 == 0 else plant_dark, subd=3, sm=True)
        for v in ball.data.vertices:
            n = noise.noise(v.co * 3.1 + Vector((k, 1.0, 0.3)))
            v.co *= 1.0 + n * 0.30
        ball.location = (cx_, cy_, cz_)
    # hanging lanterns in tree
    for k, (lx_, ly_, lz_) in enumerate([(tx + 0.62, ty - 0.28, 2.55), (tx - 0.58, ty + 0.35, 2.55), (tx + 0.06, ty - 0.52, 3.0), (tx - 0.42, ty + 0.08, 2.92)]):
        tube("ArchiveTree_LanternCord%d" % k, [(lx_, ly_, lz_ + 0.45), (lx_, ly_, lz_ + 0.14)], 0.012, iron, res=4, bres=3)
        sphere("ArchiveTree_Lantern%d" % k, 0.095, (lx_, ly_, lz_), amber_glow if k % 2 == 0 else cyan_glow, seg=32, rings=20)
        torus("ArchiveTree_LanternCap%d" % k, 0.085, 0.018, (lx_, ly_, lz_ + 0.12), brass, mseg=36, nseg=10)
        torus("ArchiveTree_LanternBase%d" % k, 0.075, 0.015, (lx_, ly_, lz_ - 0.115), brass, mseg=36, nseg=10)

    # ---------------- satellite islands (3 small floating islets)
    for k, (sx_, sy_, sz_, sc, sd) in enumerate([(-3.6, -0.4, 0.85, 0.62, 201), (3.75, 1.0, 0.75, 0.55, 202), (-1.6, 2.9, 1.2, 0.46, 203)]):
        island_rock("ArcSatellite_%d" % k, 1.05 * sc + 0.25, sz_, 1.6, rock, crystal_tex, seed=sd, mat_grass=grass, seg=36, cx=sx_, cy=sy_)
        lathe("ArcSatellite_%d_Base" % k, [(0.0, sz_ + 0.02), (0.42 * sc, sz_ + 0.02), (0.46 * sc, sz_ + 0.06), (0.40 * sc, sz_ + 0.10), (0.0, sz_ + 0.11)], marble, loc=(sx_, sy_, 0), seg=40)
        if k == 0:
            fluted_column("ArcSatellite_%d_Col" % k, sx_, sy_, sz_ + 0.10, 0.9 * sc, 0.09 * sc + 0.03, marble, brass, seg=32)
            crystal("ArcSatellite_%d_Crystal" % k, 0.11, 0.52, (sx_, sy_, sz_ + 0.12 + 0.9 * sc + 0.28), crystal_cyan, sides=6)
        elif k == 1:
            scroll("ArcSatellite_%d_Scroll" % k, (sx_, sy_, sz_ + 0.20), rot=(0.2, 0.1, 0.5), length=0.55, radius=0.09, mat_paper=parch, mat_wood=dark, mat_ribbon=fabric)
            crystal_cluster("ArcSatellite_%d_Crystal" % k, (sx_, sy_, sz_ + 0.15), crystal_cyan, n=5, scale=0.45, seed=9)
        else:
            # small open book + brazier
            ob = open_book("ArcSatellite_%d_Book" % k, (sx_, sy_, sz_ + 0.16), scale=0.32, cover=red_book, pages=paper, ink=ink, red=fabric, gold=brass, page_lines=5)
            ob.rotation_euler = (0, 0, 0.6)
            sphere("ArcSatellite_%d_Orb" % k, 0.10, (sx_, sy_, sz_ + 0.68), cyan_glow, seg=28, rings=18)

    # rim crystals + foliage + grass
    for i, (x, y, sc, sd) in enumerate([(2.85, 0.55, 0.8, 1), (2.6, -1.15, 0.62, 2), (-2.82, -0.75, 0.68, 3), (-0.45, 2.72, 0.62, 4), (-2.4, 2.4, 0.5, 5), (3.0, -0.2, 0.45, 6)]):
        crystal_cluster("ArchiveRimCrystal_%d" % i, (x, y, 0.06), crystal_cyan if i % 2 else crystal_blue, n=7, scale=sc * 0.95, seed=sd, mat_light=crystal_white)
    # grass + ferns + flowers around the rim
    grass_tufts("ArchiveGrass", grass, 420, 2.9, 3.55, 0.0, seed=8, height=0.24,
                avoid=lambda x, y: (abs(x) < 1.3 and y < -2.5))
    flower_patch("ArchiveFlowers", grass, [flower_cream, flower_cyan], 54, 2.95, 3.52, 0.01, seed=9,
                 avoid=lambda x, y: (abs(x) < 1.3 and y < -2.5))
    for i, (a, rr, sc, sd) in enumerate([(0.75, 3.1, 1.15, 71), (2.55, 2.92, 1.0, 72), (3.55, 3.08, 1.05, 73), (4.6, 2.98, 0.95, 74), (5.4, 3.1, 1.0, 75)]):
        x, y = math.sin(a) * rr, math.cos(a) * rr
        small_plant("ArchiveFern_%d" % i, x, y, 0.02, plant, flower_cyan, seed=sd, scale=sc)

    export_glb("archive_orbit")


def export_glb(name):
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.object.select_all(action='DESELECT')
    for ob in bpy.context.scene.objects:
        ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=True, export_apply=True,
                              export_yup=True, export_tangents=True, export_materials='EXPORT',
                              export_image_format='AUTO', export_texcoords=True, export_normals=True)
    tris = 0
    verts = 0
    for ob in bpy.context.scene.objects:
        if ob.type == 'MESH':
            verts += len(ob.data.vertices)
            tris += sum(max(1, len(p.vertices) - 2) for p in ob.data.polygons)
    print("EXPORTED %s  objects=%d  verts=%d  tris~%d  bytes=%d (%.1f MB)" % (
        path, len(bpy.context.scene.objects), verts, tris, os.path.getsize(path), os.path.getsize(path) / 1e6))


def main():
    scenes = os.environ.get("KQ_SCENES", "study,portal,archive")
    # allow scenes after "--" too: blender ... -- python ... study,portal
    if "--" in sys.argv:
        extra = sys.argv[sys.argv.index("--") + 1:]
        if extra:
            scenes = extra[0]
    print("KQ_SCENES =", scenes)
    if "study" in scenes:
        build_study()
    if "portal" in scenes:
        build_portals()
    if "archive" in scenes:
        build_archive()
    print("ALL_HD_GLB_DONE")


if __name__ == "__main__":
    main()