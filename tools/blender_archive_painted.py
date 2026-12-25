"""Karma & Quill v4.0 — R06 painted Tide Archive hall (Blender 5.3 headless).

Builds an original low-poly painterly archive hall on a floating harbour island:
  - mossy floating rock island, elliptical cobbled forecourt, rim balustrade & orb gate
  - central stone hall with half-timbered front gable, arched double door, rose window
  - ribbed verdigris copper dome with lantern cupola and windows
  - round left book-tower (conical slate roof) + square right tower (copper pyramid)
  - left open reading loggia (3 glowing arches, roof-terrace with giant books)
  - right reading annex (arched bay window, copper shed roof)
  - giant outdoor bookcase with ladder, giant book stack with bookmark, card catalog,
    lectern with giant open book, open-book forecourt mosaic, lamp posts, banner poles
  - tide pool with paper boats, pines, shrubs, flowers, grass blades, floating pages,
    ember orbs, chimney steam and weathervane quill

Exports assets/models/archive_hall.glb (old GLBs untouched) and renders
docs/screenshots/v4_round-06_archive_preview.png.

Run:
  blender --background --factory-startup --python tools/blender_archive_painted.py
"""
import os
import sys
import math
import random

import bpy
from mathutils import Vector, Euler

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_painted_common import (  # noqa: E402
    ROOT, MODELS_DIR, SHOTS_DIR, PI, TAU,
    painted_material, plain_material, clean_scene, empty, attach, mesh_from,
    box, lathe, cyl, cone, sphere, torus, ico_blob, tube, join_objects,
    model_stats, export_glb, setup_preview_world, setup_preview_rig,
    add_area_light, add_point_light, render_preview,
)

M = {}
TARGET_TRIS = 185000
MAX_TRIS = 238000
FRONT_Y = -1.5
BASE_Z = 0.45


# ------------------------------------------------------------------ materials
def build_materials():
    m = {}
    m["wall"] = painted_material("ar_wall_stone", ("#55534a", "#857e6c", "#b4a88b"), seed=301, rough=0.92)
    m["wall_dark"] = painted_material("ar_wall_dark", ("#363832", "#59574d", "#827d6b"), seed=302, rough=0.93)
    m["stone"] = painted_material("ar_stone", ("#3a3f3b", "#606960", "#8c9383"), seed=303, rough=0.9)
    m["stone_light"] = painted_material("ar_stone_light", ("#68665a", "#98927d", "#c4b89b"), seed=304, rough=0.88)
    m["stone_dark"] = painted_material("ar_stone_dark", ("#212825", "#38413d", "#576059"), seed=305, rough=0.93)
    m["paving"] = painted_material("ar_paving", ("#2e3836", "#485652", "#6a7770"), seed=306, rough=0.78)
    m["paving_light"] = painted_material("ar_paving_light", ("#4c5953", "#707d75", "#96a094"), seed=307, rough=0.8)
    m["rock"] = painted_material("ar_rock", ("#151d1c", "#2a3734", "#475750"), seed=308, rough=0.95)
    m["roof"] = painted_material("ar_roof_slate", ("#152422", "#263d3a", "#3e5b56"), seed=309, rough=0.82)
    m["roof_dark"] = painted_material("ar_roof_slate_dark", ("#0f1917", "#1d2e2c", "#324946"), seed=310, rough=0.84)
    m["copper"] = painted_material("ar_copper", ("#1f4740", "#347066", "#58988a"), seed=311, rough=0.6, metallic=0.25)
    m["copper_light"] = painted_material("ar_copper_light", ("#3d6a5d", "#6aa08d", "#9ec9b3"), seed=312, rough=0.58, metallic=0.2)
    m["wood_dark"] = painted_material("ar_wood_dark", ("#211711", "#3e2b1e", "#624630"), seed=313, rough=0.86)
    m["wood_warm"] = painted_material("ar_wood_warm", ("#3a2719", "#694528", "#966b42"), seed=314, rough=0.84)
    m["wood_plank"] = painted_material("ar_wood_plank", ("#4a3526", "#74543a", "#9d7650"), seed=315, rough=0.85)
    m["ochre"] = painted_material("ar_ochre", ("#664520", "#a6763b", "#d1a25a"), seed=316, rough=0.62, metallic=0.12)
    m["brass"] = painted_material("ar_brass", ("#5d421c", "#9b7132", "#cfa35c"), seed=317, rough=0.42, metallic=0.5)
    m["rust"] = painted_material("ar_rust", ("#4b1f1a", "#7e3027", "#a84a36"), seed=318, rough=0.82)
    m["teal"] = painted_material("ar_teal", ("#12302e", "#214f4a", "#367468"), seed=319, rough=0.85)
    m["teal_dark"] = painted_material("ar_teal_dark", ("#0e2120", "#1a3a36", "#2c554d"), seed=320, rough=0.86)
    m["mist"] = painted_material("ar_mist", ("#35494f", "#566f78", "#7f9aa0"), seed=321, rough=0.85)
    # book covers (256px, small surfaces)
    m["book_blue"] = painted_material("ar_book_blue", ("#1c3044", "#2e4c6b", "#476f92"), seed=322, rough=0.8, size=256)
    m["book_moss"] = painted_material("ar_book_moss", ("#1b372e", "#2e5a47", "#4b7c60"), seed=323, rough=0.82, size=256)
    m["book_plum"] = painted_material("ar_book_plum", ("#38232f", "#58364b", "#7d556c"), seed=324, rough=0.8, size=256)
    m["book_cream"] = painted_material("ar_book_cream", ("#8a7655", "#c0aa80", "#e2d2ad"), seed=325, rough=0.85, size=256)
    m["book_rust"] = painted_material("ar_book_rust", ("#5c2a20", "#8c4531", "#b86a4c"), seed=326, rough=0.82, size=256)
    m["book_ochre"] = painted_material("ar_book_ochre", ("#6f4a20", "#a87638", "#d4a45a"), seed=327, rough=0.8, size=256)
    m["book_teal"] = painted_material("ar_book_teal", ("#113230", "#1f5751", "#357c70"), seed=328, rough=0.82, size=256)
    m["paper"] = painted_material("ar_paper", ("#8f7c5d", "#c9b58d", "#efe2c4"), seed=329, rough=0.94, style="paper")
    m["paper_light"] = painted_material("ar_paper_light", ("#ad9a77", "#dcccaa", "#f4e9d0"), seed=330, rough=0.94, style="paper")
    m["paper_shade"] = painted_material("ar_paper_shade", ("#6f5d44", "#a08a66", "#c8b58d"), seed=331, rough=0.95, style="paper")
    m["leather"] = painted_material("ar_leather", ("#2f1d15", "#513324", "#744a31"), seed=332, rough=0.78)
    m["leather_red"] = painted_material("ar_leather_red", ("#4a1d1a", "#7c2f28", "#a34a3c"), seed=333, rough=0.78)
    m["moss"] = painted_material("ar_moss", ("#1a2e27", "#2f4c3a", "#4c6e4c"), seed=334, rough=0.95)
    m["moss_light"] = painted_material("ar_moss_light", ("#2a4430", "#476a40", "#6e9150"), seed=335, rough=0.95)
    m["pine"] = painted_material("ar_pine", ("#11211f", "#1f3a34", "#325a4b"), seed=336, rough=0.92)
    m["pine_light"] = painted_material("ar_pine_light", ("#1b332c", "#30523f", "#4f7650"), seed=337, rough=0.92)
    m["grass"] = painted_material("ar_grass", ("#1d3324", "#365536", "#58794a"), seed=338, rough=0.95)
    m["grass_light"] = painted_material("ar_grass_light", ("#35502d", "#58773f", "#7d9a55"), seed=339, rough=0.95)
    m["flower_rust"] = painted_material("ar_flower_rust", ("#7d2f27", "#c1503a", "#ef946e"), seed=340, rough=0.9, size=256)
    m["flower_ochre"] = painted_material("ar_flower_ochre", ("#99621e", "#e0a43c", "#f7d37e"), seed=341, rough=0.9, size=256)
    m["water"] = painted_material("ar_water", ("#102a2c", "#1d4a4a", "#3a7470"), seed=342, rough=0.2, alpha=0.9, size=256)
    # plain emissive / glass accents
    m["glow"] = plain_material("ar_glow", "#ffb45a", rough=0.35, emission="#ffb45a", emission_strength=2.6)
    m["glow_soft"] = plain_material("ar_glow_soft", "#f7c98a", rough=0.5, emission="#ffb45a", emission_strength=1.35)
    m["glow_mist"] = plain_material("ar_glow_mist", "#6fcfd6", rough=0.3, emission="#6fcfd6", emission_strength=2.0)
    m["glass_warm"] = plain_material("ar_glass_warm", "#f2aa58", rough=0.35, emission="#f09a44", emission_strength=0.95)
    m["glass_cool"] = plain_material("ar_glass_cool", "#7fb8c2", rough=0.35, emission="#5fa9b6", emission_strength=0.95)
    m["rose_amber"] = plain_material("ar_rose_amber", "#f6bd62", rough=0.3, emission="#ffae4a", emission_strength=1.35)
    m["rose_rust"] = plain_material("ar_rose_rust", "#c95a48", rough=0.35, emission="#b84436", emission_strength=1.15)
    m["rose_teal"] = plain_material("ar_rose_teal", "#3f918a", rough=0.35, emission="#3fb3a6", emission_strength=1.05)
    m["rose_cream"] = plain_material("ar_rose_cream", "#f1ddb0", rough=0.35, emission="#ffe2a8", emission_strength=1.25)
    m["glass_dark"] = plain_material("ar_glass_dark", "#142126", rough=0.2, metallic=0.2)
    m["ink"] = plain_material("ar_ink", "#17130f", rough=0.8)
    m["steam"] = plain_material("ar_steam", "#e9dfca", rough=0.9, emission="#e9dfca", emission_strength=0.2, alpha=0.28)
    m["smoke"] = plain_material("ar_smoke", "#878b82", rough=0.95, emission="#878b82", emission_strength=0.1, alpha=0.20)
    m["foam"] = plain_material("ar_foam", "#eaf0e2", rough=0.6, emission="#d7e4d8", emission_strength=0.3, alpha=0.75)
    m["eye_dark"] = plain_material("ar_eye_dark", "#100d0f", rough=0.12)
    M.update(m)
    return m


# ------------------------------------------------------------------ batch mesh helper
class Batch:
    """Accumulate many boxes into a single multi-material mesh (local coords)."""

    def __init__(self, name, uv_scale=0.45):
        self.name = name
        self.verts = []
        self.faces = []
        self.uvs = []
        self.face_mats = []
        self.mat_order = []
        self.uv_scale = uv_scale

    def _mi(self, mat):
        if mat not in self.mat_order:
            self.mat_order.append(mat)
        return self.mat_order.index(mat)

    def add_box(self, size, loc, mat, rot=(0, 0, 0), uv_scale=None):
        sx, sy, sz = size[0] / 2.0, size[1] / 2.0, size[2] / 2.0
        R = Euler(rot, "XYZ").to_matrix()
        L = Vector(loc)
        c = [Vector(p) for p in [(-sx, -sy, -sz), (sx, -sy, -sz), (sx, sy, -sz), (-sx, sy, -sz),
                                 (-sx, -sy, sz), (sx, -sy, sz), (sx, sy, sz), (-sx, sy, sz)]]
        base = len(self.verts)
        for v in c:
            w = R @ v + L
            self.verts.append((w.x, w.y, w.z))
        us = uv_scale if uv_scale is not None else self.uv_scale
        for v in c:
            self.uvs.append(((v.x + v.y) * us + 0.5, (v.z + v.x * 0.37) * us + 0.5))
        faces = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (2, 3, 7, 6), (0, 4, 7, 3), (1, 2, 6, 5)]
        mi = self._mi(mat)
        for f in faces:
            self.faces.append(tuple(base + i for i in f))
            self.face_mats.append(mi)

    def build(self, parent=None, name=None):
        nm = name or self.name
        me = bpy.data.meshes.new(nm)
        me.from_pydata(self.verts, [], self.faces)
        uvl = me.uv_layers.new(name="UVMap")
        for li, loop in enumerate(me.loops):
            uvl.data[li].uv = self.uvs[loop.vertex_index]
        for mt in self.mat_order:
            me.materials.append(mt)
        for p, mi in zip(me.polygons, self.face_mats):
            p.material_index = mi
        me.validate()
        me.update()
        ob = bpy.data.objects.new(nm, me)
        bpy.context.collection.objects.link(ob)
        if parent is not None:
            attach(ob, parent)
        return ob


def A(ob, parent):
    attach(ob, parent)
    return ob


# ------------------------------------------------------------------ panel helpers
def arch_panel(name, w, h, loc, mat, yaw=0.0, thickness=0.0, seg=8, parent=None):
    """Rounded-top arch panel in local XZ, front normal -Y, bottom at local z=0."""
    r = w / 2.0
    hs = h - r
    pts = [(-r, 0.0), (r, 0.0), (r, hs)]
    for i in range(1, seg):
        a = PI * i / seg
        pts.append((r * math.cos(a), hs + r * math.sin(a)))
    pts.append((-r, hs))
    n = len(pts)
    verts = [(x, 0.0, z) for x, z in pts]
    uvs = [(x / w + 0.5, z / h) for x, z in pts]
    faces = [tuple(range(n))]
    if thickness > 0:
        base = len(verts)
        for x, z in pts:
            verts.append((x, thickness, z))
            uvs.append((x / w + 0.5, z / h))
        faces.append(tuple(base + i for i in reversed(range(n))))
        for i in range(n):
            j = (i + 1) % n
            faces.append((i, base + i, base + j, j))
    ob = mesh_from(name, verts, faces, mat, smooth=False, uvs=uvs)
    ob.location = loc
    ob.rotation_euler = (0.0, 0.0, yaw)
    if parent is not None:
        attach(ob, parent)
    return ob


def tri_panel(name, half_w, h, loc, mat, yaw=0.0, thickness=0.2, parent=None):
    pts = [(-half_w, 0.0), (half_w, 0.0), (0.0, h)]
    verts = [(x, 0.0, z) for x, z in pts]
    uvs = [(x / (2 * half_w) + 0.5, z / h) for x, z in pts]
    faces = [(0, 1, 2)]
    if thickness > 0:
        base = len(verts)
        for x, z in pts:
            verts.append((x, thickness, z))
            uvs.append((x / (2 * half_w) + 0.5, z / h))
        faces.append((base + 2, base + 1, base + 0))
        for i in range(3):
            j = (i + 1) % 3
            faces.append((i, base + i, base + j, j))
    ob = mesh_from(name, verts, faces, mat, smooth=False, uvs=uvs)
    ob.location = loc
    ob.rotation_euler = (0.0, 0.0, yaw)
    if parent is not None:
        attach(ob, parent)
    return ob


def arch_window(prefix, loc, yaw=0.0, w=0.9, h=2.2, glass=None, frame=None,
                parent=None, mullions=True, sill=True, seg=8):
    """Arched window group (frame + glowing glass + mullions + sill), local front -Y."""
    frame = frame or M["stone_light"]
    glass = glass or M["glass_warm"]
    wr = empty(prefix + "_win", loc, rot=(0, 0, yaw), parent=parent)
    fw, fh = w + 0.28, h + 0.24
    A(arch_panel(prefix + "_frame", fw, fh, (0, -0.035, -0.08), frame, thickness=0.07, seg=seg), wr)
    A(arch_panel(prefix + "_trim", w + 0.10, h + 0.09, (0, -0.065, -0.03), M["wood_dark"], thickness=0.03, seg=seg), wr)
    A(arch_panel(prefix + "_glass", w, h, (0, -0.085, 0.0), glass, seg=seg), wr)
    if mullions:
        A(box(prefix + "_mv", (0.055, 0.045, h * 0.88), (0, -0.105, h * 0.46), M["wood_dark"]), wr)
        for k, zf in enumerate((0.30, 0.60, 0.86)):
            A(box(prefix + "_mh%d" % k, (w * 0.92, 0.045, 0.055), (0, -0.106, h * zf), M["wood_dark"]), wr)
    if sill:
        A(box(prefix + "_sill", (w + 0.48, 0.34, 0.13), (0, -0.12, -0.12), M["stone_light"], bevel=0.025), wr)
    return wr


# ------------------------------------------------------------------ small props
def wall_lantern(name, loc, parent, scale=1.0, glow_mat=None, chain=0.0):
    root = empty(name + "_root", loc, parent=parent)
    s = scale
    if chain > 0:
        A(cyl(name + "_chain", 0.022 * s, chain, (0, 0, -chain / 2), M["brass"], verts=6), root)
    top = -chain
    A(cone(name + "_cap", 0.20 * s, 0.045 * s, 0.16 * s, (0, 0, top - 0.06 * s), M["copper"], verts=6), root)
    A(cyl(name + "_capring", 0.075 * s, 0.07 * s, (0, 0, top + 0.05 * s), M["brass"], verts=8), root)
    A(cyl(name + "_glass", 0.135 * s, 0.30 * s, (0, 0, top - 0.28 * s), glow_mat or M["glass_warm"], verts=6, r2=0.175 * s), root)
    for k in range(6):
        a = TAU * k / 6
        A(box(name + "_bar%d" % k, (0.024 * s, 0.024 * s, 0.34 * s),
              (0.165 * s * math.cos(a), 0.165 * s * math.sin(a), top - 0.28 * s), M["brass"],
              rot=(0, 0, a)), root)
    A(cyl(name + "_base", 0.10 * s, 0.07 * s, (0, 0, top - 0.46 * s), M["brass"], verts=6), root)
    A(sphere(name + "_drop", 0.045 * s, (0, 0, top - 0.52 * s), M["brass"], seg=8, rings=5), root)
    return root


def lamp_post(name, loc, parent, height=2.9, scale=1.0, yaw=0.0, cool=False):
    root = empty(name + "_root", loc, rot=(0, 0, yaw), parent=parent)
    s = scale
    A(cyl(name + "_base", 0.24 * s, 0.20 * s, (0, 0, 0.10 * s), M["stone_light"], verts=10, bevel=0.03 * s), root)
    A(cyl(name + "_base2", 0.15 * s, 0.22 * s, (0, 0, 0.31 * s), M["stone_dark"], verts=10, r2=0.10 * s), root)
    A(cyl(name + "_pole", 0.062 * s, height * s, (0, 0, (0.35 + height / 2) * s), M["brass"], verts=10), root)
    A(torus(name + "_collar", 0.085 * s, 0.03 * s, (0, 0, (0.42 + height * 0.62) * s), M["brass"], mseg=12, nseg=5), root)
    ztop = (0.35 + height) * s
    A(cyl(name + "_lantern_base", 0.14 * s, 0.07 * s, (0, 0, ztop - 0.02 * s), M["brass"], verts=6), root)
    A(cyl(name + "_glass", 0.21 * s, 0.42 * s, (0, 0, ztop + 0.23 * s), M["glass_cool"] if cool else M["glass_warm"], verts=6, r2=0.26 * s), root)
    for k in range(6):
        a = TAU * k / 6 + PI / 6
        A(box(name + "_bar%d" % k, (0.03 * s, 0.03 * s, 0.46 * s),
              (0.25 * s * math.cos(a), 0.25 * s * math.sin(a), ztop + 0.23 * s), M["brass"]), root)
    A(cone(name + "_roof", 0.34 * s, 0.04 * s, 0.22 * s, (0, 0, ztop + 0.54 * s), M["copper"], verts=6), root)
    A(sphere(name + "_finial", 0.06 * s, (0, 0, ztop + 0.69 * s), M["brass"], seg=10, rings=6), root)
    return root


def pine_tree(name, x, y, z=0.0, scale=1.0, seed=0, parent=None, lit=False):
    rng = random.Random(seed)
    root = empty(name + "_root", (x, y, z), rot=(0, 0, rng.uniform(0, TAU)), parent=parent)
    s = scale
    A(cyl(name + "_trunk", 0.16 * s, 1.3 * s, (0, 0, 0.65 * s), M["wood_dark"], verts=8, r2=0.10 * s), root)
    tiers = [(1.02, 1.15, 0.95), (0.83, 1.05, 1.75), (0.62, 0.95, 2.45), (0.40, 0.82, 3.08)]
    for k, (r1, hh, zz) in enumerate(tiers):
        rj = r1 * s * rng.uniform(0.93, 1.07)
        cone_ob = cone("%s_tier%d" % (name, k), rj, 0.03, hh * s, (rng.uniform(-0.05, 0.05) * s, rng.uniform(-0.05, 0.05) * s, zz * s),
                       M["pine"] if k % 2 == 0 else M["pine_light"], verts=11)
        A(cone_ob, root)
    if lit:
        wall_lantern(name + "_hang", (0.42 * s, 0.0, 1.72 * s), root, scale=0.6, chain=0.18)
    return root


def floating_page(name, loc, rot, scale=1.0, parent=None, mat=None):
    mat = mat or M["paper_light"]
    nx, nz = 4, 3
    w, h = 0.52 * scale, 0.68 * scale
    verts, uvs, faces = [], [], []
    for iz in range(nz):
        for ix in range(nx):
            u = ix / (nx - 1)
            v = iz / (nz - 1)
            x = (u - 0.5) * w
            z = (v - 0.5) * h
            y = 0.10 * scale * math.sin((u - 0.2) * PI * 1.4) * math.cos((v - 0.5) * PI * 0.8)
            verts.append((x, y, z))
            uvs.append((u, v))
    for iz in range(nz - 1):
        for ix in range(nx - 1):
            a = iz * nx + ix
            faces.append((a, a + 1, a + nx + 1, a + nx))
    ob = mesh_from(name, verts, faces, mat, smooth=True, uvs=uvs)
    ob.location = loc
    ob.rotation_euler = rot
    if parent is not None:
        attach(ob, parent)
    return ob


def paper_boat(name, loc, yaw=0.0, scale=1.0, parent=None):
    root = empty(name + "_root", loc, rot=(0, 0, yaw), parent=parent)
    s = scale
    # hull: two slanted quads + floor + sail-like folded peak
    hull = [(-0.42, 0, 0.12), (0, 0, 0.0), (0.42, 0, 0.12), (0.30, 0, 0.20), (0.0, 0, 0.30), (-0.30, 0, 0.20)]
    v = [(p[0] * s, p[1] * s, p[2] * s) for p in hull]
    # build simple solid folded boat from boxes / panels
    A(box(name + "_floor", (0.56 * s, 0.24 * s, 0.06 * s), (0, 0, 0.06 * s), M["paper_light"]), root)
    A(box(name + "_sideL", (0.50 * s, 0.05 * s, 0.24 * s), (-0.24 * s, 0, 0.16 * s), M["paper_light"], rot=(0, -0.62, 0)), root)
    A(box(name + "_sideR", (0.50 * s, 0.05 * s, 0.24 * s), (0.24 * s, 0, 0.16 * s), M["paper_light"], rot=(0, 0.62, 0)), root)
    A(box(name + "_sideF", (0.42 * s, 0.05 * s, 0.18 * s), (0, -0.13 * s, 0.15 * s), M["paper"], rot=(0.55, 0, 0)), root)
    A(box(name + "_peak", (0.22 * s, 0.20 * s, 0.24 * s), (0, 0.0, 0.26 * s), M["paper_light"], rot=(0, 0, 0.78)), root)
    return root


def steam_puffs(name, loc, parent, n=4, scale=1.0, mat=None, rise=0.55, spread=0.22):
    mat = mat or M["steam"]
    rng = random.Random(hash(name) & 0xFFFF)
    for k in range(n):
        r = (0.18 + k * 0.065) * scale
        p = (loc[0] + rng.uniform(-spread, spread) * k * 0.6, loc[1] + rng.uniform(-spread, spread) * k * 0.5,
             loc[2] + k * rise * scale)
        sp = sphere("%s_%d" % (name, k), r, p, mat, seg=12, rings=8, scale=(1.0, 0.9, 1.15))
        A(sp, parent)


def banner(name, loc, w, h, yaw=0.0, cloth=None, trim=None, emblem=None, parent=None, hanging=True):
    """Vertical cloth banner hanging from a horizontal rod (local front -Y)."""
    cloth = cloth or M["teal"]
    trim = trim or M["ochre"]
    emblem = emblem or M["glow"]
    root = empty(name + "_root", loc, rot=(0, 0, yaw), parent=parent)
    top_z = 0.0
    if hanging:
        A(cyl(name + "_rod", 0.035, w + 0.25, (0, 0, 0), M["brass"], verts=8, rot=(0, PI / 2, 0)), root)
        for sx in (-1, 1):
            A(sphere(name + "_knob%d" % sx, 0.06, (sx * (w / 2 + 0.14), 0, 0), M["brass"], seg=10, rings=6), root)
        A(box(name + "_cloth", (w, 0.045, h), (0, 0, -h / 2 - 0.04), cloth, bevel=0.015), root)
        A(box(name + "_trim_bottom", (w * 1.02, 0.055, 0.12), (0, 0, -h - 0.02), trim), root)
        A(box(name + "_trim_top", (w * 1.02, 0.055, 0.10), (0, 0, -0.10), trim), root)
        for sx in (-1, 1):
            A(box(name + "_trim_side%d" % sx, (0.07, 0.055, h), (sx * (w / 2 - 0.035), 0, -h / 2 - 0.04), trim), root)
        # emblem: open book (two tilted pages)
        ez = -h * 0.42
        A(box(name + "_emL", (w * 0.28, 0.06, w * 0.34), (-w * 0.14, -0.035, ez), emblem, rot=(0, -0.16, 0)), root)
        A(box(name + "_emR", (w * 0.28, 0.06, w * 0.34), (w * 0.14, -0.035, ez), emblem, rot=(0, 0.16, 0)), root)
        A(torus(name + "_emRing", w * 0.25, 0.022, (0, -0.035, ez), trim, rot=(PI / 2, 0, 0), mseg=20, nseg=5), root)
    return root


# ------------------------------------------------------------------ island
def build_island(root):
    # cliff layers (elliptical stacked rock)
    A(cyl("CliffTop", 1.0, 0.95, (0, 0.4, -0.70), M["rock"], verts=40, scale=(9.85, 7.25, 1.0), bevel=0.12), root)
    A(cyl("CliffMid", 1.0, 0.95, (0, 0.35, -1.52), M["stone_dark"], verts=36, scale=(8.55, 6.15, 1.0), bevel=0.12), root)
    A(cyl("CliffLow", 1.0, 0.95, (0, 0.25, -2.33), M["rock"], verts=32, scale=(6.85, 4.75, 1.0), bevel=0.14), root)
    A(cyl("CliffRoot", 1.0, 0.85, (0, 0.10, -3.05), M["stone_dark"], verts=26, scale=(4.7, 3.15, 1.0), bevel=0.16), root)
    rng = random.Random(61)
    for k in range(16):
        a = TAU * k / 16 + rng.uniform(-0.1, 0.1)
        rx, ry = 9.7, 7.15
        x = rx * math.cos(a) * rng.uniform(0.94, 1.04)
        y = 0.4 + ry * math.sin(a) * rng.uniform(0.94, 1.04)
        z = rng.uniform(-1.35, -0.55)
        r = rng.uniform(0.55, 1.15)
        A(ico_blob("CliffBoulder%d" % k, r, (x, y, z), M["rock"] if k % 2 else M["stone_dark"], subdiv=1,
                   scale=(1.25, 1.0, rng.uniform(0.75, 1.15)), seed=600 + k, jitter=0.26), root)
    # turf top
    A(cyl("IslandTurf", 1.0, 0.26, (0, 0.4, -0.08), M["moss"], verts=48, scale=(10.55, 7.85, 1.0), bevel=0.07), root)
    # gentle mossy mounds near rim
    mounds = [(-8.3, 1.6, 0.45, 1.2, 632), (8.1, 2.6, 0.40, 1.0, 633), (-6.8, 4.3, 0.35, 1.05, 634),
              (5.9, 5.3, 0.38, 1.15, 635), (-3.7, 6.3, 0.34, 0.95, 636)]
    for i, (x, y, z, r, sd) in enumerate(mounds):
        A(ico_blob("TurfMound%d" % i, r, (x, y, z), M["moss_light"] if i % 2 else M["moss"], subdiv=2,
                   scale=(1.0, 0.85, 0.42), seed=sd, jitter=0.2), root)
    # elliptical cobbled forecourt (top z=0.11)
    A(lathe("ForecourtPaving", [(0, 0.0), (7.9, 0.0), (7.9, 0.11), (7.55, 0.135), (0, 0.135)], mat=M["paving"],
            loc=(0, -3.1, 0.0), seg=46, scale=(1.0, 4.2 / 7.9, 1.0), smooth=False), root)
    A(lathe("ForecourtKerb", [(7.72, 0.0), (8.02, 0.0), (8.02, 0.16), (7.72, 0.16)], mat=M["stone"],
            loc=(0, -3.1, 0.0), seg=46, smooth=False, scale=(1.0, 4.2 / 7.9, 1.0)), root)
    # scattered raised cobbles
    cb = Batch("ForecourtCobbles", uv_scale=0.55)
    for k in range(120):
        a = rng.uniform(0, TAU)
        rr = math.sqrt(rng.uniform(0, 0.94))
        x = rr * 7.5 * math.cos(a)
        y = -3.1 + rr * 3.95 * math.sin(a)
        if abs(x) < 1.1 and y < -3.25:
            continue
        w = rng.uniform(0.45, 0.95)
        d = rng.uniform(0.3, 0.55)
        cb.add_box((w, d, 0.045), (x, y, 0.135), M["paving_light"] if k % 3 else M["stone"], rot=(0, 0, rng.uniform(-0.4, 0.4)))
    cb.build(parent=root)
    # terrace plinth for the hall
    A(box("HallTerrace", (14.4, 6.6, 0.45), (0, 1.4, 0.225), M["stone"], bevel=0.06), root)
    A(box("HallTerraceTop", (8.8, 6.4, 0.10), (0, 1.3, 0.45), M["stone_light"], bevel=0.04), root)
    # front steps
    step_mats = [M["paving_light"], M["stone_light"], M["paving_light"]]
    for k in range(3):
        wdt = 3.7 + k * 0.55
        A(box("PortalStep%d" % k, (wdt, 0.42, 0.15), (0, -1.85 - k * 0.38, 0.375 - k * 0.15), step_mats[k], bevel=0.03), root)
    # front balustrade segments + orb gate pillars
    for sx in (-1, 1):
        x0 = sx * 1.45
        x1 = sx * 3.05
        cx = (x0 + x1) / 2
        A(box("RimRailTop%d" % sx, (1.75, 0.24, 0.13), (cx, -7.02, 0.82), M["stone_light"], bevel=0.03), root)
        A(box("RimRailBase%d" % sx, (1.75, 0.28, 0.14), (cx, -7.02, 0.22), M["stone"], bevel=0.03), root)
        for b in range(5):
            bx = x0 + sx * (0.18 + b * 0.34)
            A(cyl("RimBaluster%d_%d" % (sx, b), 0.07, 0.48, (bx, -7.02, 0.52), M["stone_light"], verts=8, r2=0.05), root)
        # gate pillar
        px = sx * 1.38
        A(box("GatePillar%d" % sx, (0.52, 0.52, 1.18), (px, -7.05, 0.66), M["stone_light"], bevel=0.05), root)
        A(box("GatePillarCap%d" % sx, (0.66, 0.66, 0.16), (px, -7.05, 1.32), M["stone"], bevel=0.04), root)
        A(cyl("GatePillarCup%d" % sx, 0.16, 0.14, (px, -7.05, 1.46), M["brass"], verts=10, r2=0.22), root)
        A(sphere("GateOrb%d" % sx, 0.23, (px, -7.05, 1.76), M["glow"], seg=18, rings=12), root)
        A(torus("GateOrbRing%d" % sx, 0.25, 0.035, (px, -7.05, 1.76), M["brass"], rot=(PI / 2.4, 0, 0), mseg=20, nseg=5), root)
    return root


# ------------------------------------------------------------------ rose window
def build_rose_window(root, cx, cy, cz, r=0.72):
    wr = empty("RoseWindowRoot", (cx, cy, cz), parent=root)
    A(cyl("RoseBack", r + 0.22, 0.12, (0, 0.04, 0), M["stone_light"], verts=30, rot=(PI / 2, 0, 0)), wr)
    A(cyl("RoseGlass", r - 0.02, 0.06, (0, -0.055, 0), M["rose_amber"], verts=30, rot=(PI / 2, 0, 0)), wr)
    A(torus("RoseOuterStone", r + 0.16, 0.085, (0, -0.10, 0), M["stone_light"], rot=(PI / 2, 0, 0), mseg=32, nseg=7), wr)
    A(torus("RoseBrassRing", r - 0.01, 0.045, (0, -0.115, 0), M["brass"], rot=(PI / 2, 0, 0), mseg=32, nseg=6), wr)
    A(torus("RoseInnerRing", 0.25, 0.032, (0, -0.125, 0), M["brass"], rot=(PI / 2, 0, 0), mseg=24, nseg=5), wr)
    petal_mats = [M["rose_amber"], M["rose_rust"], M["rose_teal"], M["rose_cream"]]
    for k in range(12):
        a = TAU * k / 12 + PI / 12
        A(box("RosePetal%02d" % k, (0.19, 0.05, 0.34),
              (0.44 * math.sin(a), -0.125, 0.44 * math.cos(a)), petal_mats[k % 4], rot=(0, a, 0)), wr)
    for k in range(8):
        a = TAU * k / 8 + PI / 8
        A(box("RoseSpoke%02d" % k, (0.04, 0.055, 0.62),
              (0.33 * math.sin(a), -0.145, 0.33 * math.cos(a)), M["brass"], rot=(0, a, 0)), wr)
    A(sphere("RoseHub", 0.15, (0, -0.16, 0), M["brass"], seg=16, rings=10, scale=(1, 0.55, 1)), wr)
    A(sphere("RoseHubGlow", 0.085, (0, -0.22, 0), M["glow"], seg=12, rings=8, scale=(1, 0.5, 1)), wr)
    for k in range(12):
        a = TAU * k / 12
        A(sphere("RoseStud%02d" % k, 0.055, ((r + 0.16) * math.sin(a), -0.13, (r + 0.16) * math.cos(a)),
                 M["stone"], seg=8, rings=5), wr)
    # carved little arch hood above
    A(torus("RoseHood", r + 0.34, 0.075, (0, -0.05, 0.02), M["stone_light"], rot=(PI / 2, 0, 0), mseg=32, nseg=6, scale=(1, 1, 0.62)), wr)
    return wr


# ------------------------------------------------------------------ main hall
def build_main_hall(root):
    wall_h = 5.05
    wall_d = 5.6
    cy = 1.3
    top_z = BASE_Z + wall_h  # 5.5
    A(box("HallWalls", (7.2, wall_d, wall_h), (0, cy, BASE_Z + wall_h / 2), M["wall"], bevel=0.04), root)
    # corner quoins (front corners, alternating blocks)
    for sx in (-1, 1):
        for k in range(9):
            wq = 0.62 if k % 2 == 0 else 0.42
            A(box("Quoin%d_%d" % (sx, k), (wq, 0.22, 0.54),
                  (sx * (3.6 - wq / 2 + 0.06), FRONT_Y - 0.06, BASE_Z + 0.28 + k * 0.56),
                  M["stone_light"], bevel=0.03), root)
    # timber framing on facade lower wall
    for sx in (-1, 1):
        A(box("FacadePost%d" % sx, (0.20, 0.18, 3.85), (sx * 3.18, FRONT_Y - 0.05, BASE_Z + 1.95), M["wood_dark"], bevel=0.025), root)
        A(box("FacadePostIn%d" % sx, (0.17, 0.16, 3.85), (sx * 1.74, FRONT_Y - 0.05, BASE_Z + 1.95), M["wood_dark"], bevel=0.02), root)
        # diagonal braces
        A(box("FacadeBrace%d" % sx, (1.72, 0.14, 0.16), (sx * 2.48, FRONT_Y - 0.06, BASE_Z + 3.62), M["wood_dark"], rot=(0, sx * 0.52, 0)), root)
    A(box("FacadeBeam", (7.3, 0.2, 0.24), (0, FRONT_Y - 0.06, top_z - 0.28), M["wood_dark"], bevel=0.03), root)
    A(box("FacadeBelt", (7.24, 0.12, 0.16), (0, FRONT_Y - 0.04, BASE_Z + 0.30), M["stone"], bevel=0.02), root)
    # left side wall timber posts & buttresses
    for k, yy in enumerate((-0.9, 1.15, 3.35)):
        A(box("LeftButtress%d" % k, (0.38, 0.42, 4.1), (-3.74, yy, BASE_Z + 2.05), M["stone_light"], bevel=0.04), root)
        A(box("LeftButtressCap%d" % k, (0.46, 0.5, 0.22), (-3.74, yy, BASE_Z + 4.2), M["stone"], bevel=0.05), root)
    A(box("LeftBeam", (0.16, 0.18, 4.9), (-3.64, 3.0, BASE_Z + 2.5), M["wood_dark"]), root)

    # gable front + back
    gable_h = 2.35
    A(tri_panel("FrontGable", 3.48, gable_h, (0, FRONT_Y, top_z), M["wall"], thickness=0.45), root)
    A(tri_panel("BackGable", 3.48, gable_h, (0, cy + wall_d / 2 - 0.05, top_z), M["wall"], yaw=PI, thickness=0.4), root)
    # gable raking beams
    slope_ang = math.atan2(gable_h, 3.48)
    slope_len = math.hypot(gable_h, 3.48)
    for sx in (-1, 1):
        A(box("GableRake%d" % sx, (slope_len + 0.15, 0.16, 0.20),
              (sx * 1.74, FRONT_Y - 0.08, top_z + gable_h / 2 - 0.06), M["wood_dark"], rot=(0, sx * slope_ang, 0)), root)
    A(box("GableTie", (7.0, 0.18, 0.20), (0, FRONT_Y - 0.08, top_z + 0.06), M["wood_dark"]), root)
    A(box("GableKingPost", (0.18, 0.16, 2.0), (0, FRONT_Y - 0.08, top_z + 1.05), M["wood_dark"]), root)
    # gable oculus finial
    A(cyl("GableFinialPost", 0.07, 0.85, (0, 0, 0), M["brass"], verts=8), root).location = (0, FRONT_Y - 0.05, top_z + gable_h + 0.34)
    A(sphere("GableFinialBall", 0.15, (0, FRONT_Y - 0.05, top_z + gable_h + 0.80), M["brass"], seg=14, rings=8, scale=(1, 1, 1.2)), root)

    # main roof slabs (ridge along Y at z = top_z + gable_h)
    ridge_z = top_z + gable_h
    half = 3.98
    rise = 2.5
    eave_z = ridge_z - rise
    L = math.hypot(half, rise)
    ang = math.atan2(rise, half)
    roof_y0, roof_y1 = FRONT_Y - 0.38, cy + wall_d / 2 + 0.40
    roof_len = roof_y1 - roof_y0
    roof_cy = (roof_y0 + roof_y1) / 2
    for sx in (-1, 1):
        A(box("RoofSlope%d" % sx, (L + 0.18, roof_len, 0.17),
              (sx * half / 2, roof_cy, (ridge_z + eave_z) / 2 + 0.06), M["roof"], rot=(0, sx * ang, 0), bevel=0.03), root)
        # bargeboards
        A(box("RoofBarge%d" % sx, (L + 0.22, 0.14, 0.26),
              (sx * half / 2, roof_y0 - 0.04, (ridge_z + eave_z) / 2 - 0.02), M["wood_dark"], rot=(0, sx * ang, 0)), root)
    A(box("RoofRidgeCap", (0.30, roof_len + 0.1, 0.22), (0, roof_cy, ridge_z + 0.10), M["copper"], bevel=0.04), root)
    # layered slate tile lines + copper patches (batch)
    tb = Batch("RoofTiles", uv_scale=0.5)
    for sx in (-1, 1):
        for r in range(6):
            t = (r + 0.5) / 6.0
            x = sx * half * t
            z = ridge_z - rise * t + 0.155
            tb.add_box((0.17, roof_len - 0.1, 0.065), (x, roof_cy, z), M["roof_dark"], rot=(0, sx * ang, 0), uv_scale=0.5)
        for k, (tx, ty, sw, sd) in enumerate(((0.62, -0.65, 0.95, 1.15), (0.36, 2.1, 0.82, 0.95), (0.72, 3.4, 0.7, 0.9))):
            if sx == -1:
                zz = ridge_z - rise * tx + 0.21
                tb.add_box((sw, sd, 0.05), (sx * half * tx, ty, zz), M["copper_light"] if k % 2 else M["copper"], rot=(0, sx * ang, 0), uv_scale=0.5)
        # copper patch right slope
        if sx == 1:
            zz = ridge_z - rise * 0.55 + 0.21
            tb.add_box((0.8, 1.05, 0.05), (sx * half * 0.55, 1.1, zz), M["copper"], rot=(0, sx * ang, 0), uv_scale=0.5)
    tb.build(parent=root)

    # two dormers on the camera-facing (left) slope
    for k, (dy, t) in enumerate(((-0.35, 0.58), (1.95, 0.58))):
        dx = -half * t
        dz = ridge_z - rise * t
        dr = empty("Dormer%dRoot" % k, (dx, dy, dz), parent=root)
        A(box("DormerBody%d" % k, (0.95, 0.9, 1.05), (0, 0, 0.48), M["wall"], bevel=0.04), dr)
        arch_window("Dormer%d" % k, (-0.0, -0.455, 0.12), yaw=0.0, w=0.46, h=0.66, glass=M["glass_warm"], frame=M["wood_warm"], parent=dr, sill=False)
        A(box("DormerRoofBase%d" % k, (1.12, 1.05, 0.10), (0, 0, 1.06), M["copper"], rot=(0.0, 0.0, 0.0)), dr)
        A(cone("DormerRoof%d" % k, 0.64, 0.03, 0.44, (0, 0, 1.30), M["roof_dark"], verts=4), dr).rotation_euler = (0, 0, PI / 4)
        A(box("DormerKerb%d" % k, (0.98, 0.10, 0.14), (0, -0.47, 0.0), M["wood_dark"]), dr)

    # chimneys + steam
    for k, (cx, cyy, top) in enumerate(((-2.95, 3.35, 9.05), (2.55, 3.55, 8.75))):
        ch = empty("Chimney%dRoot" % k, (cx, cyy, 0), parent=root)
        A(box("ChimneyStack%d" % k, (0.68, 62 * 0.01, top - 5.9), (0, 0, (top + 5.9) / 2), M["stone_light"], bevel=0.05), ch)
        A(box("ChimneyCap%d" % k, (0.88, 0.86, 0.18), (0, 0, top + 0.05), M["stone"], bevel=0.04), ch)
        for j, px in enumerate((-0.18, 0.18)):
            A(cyl("ChimneyPot%d_%d" % (k, j), 0.13, 0.42, (px, 0, top + 0.33), M["rust"], verts=10, r2=0.10), ch)
            steam_puffs("ChimneySmoke%d_%d" % (k, j), (px, 0, top + 0.66), ch, n=4, scale=0.85, mat=M["smoke"], rise=0.62, spread=0.3)

    # portal
    portal = empty("PortalRoot", (0, 0, 0), parent=root)
    A(arch_panel("PortalSurround", 2.44, 2.98, (0, FRONT_Y - 0.05, BASE_Z - 0.06), M["stone_light"], thickness=0.10), portal)
    A(arch_panel("PortalFrame", 2.10, 2.74, (0, FRONT_Y - 0.085, BASE_Z - 0.02), M["ochre"], thickness=0.05), portal)
    A(arch_panel("PortalDoor", 1.84, 2.54, (0, FRONT_Y - 0.105, BASE_Z), M["wood_dark"], thickness=0.05), portal)
    # door leaves inset panels
    for sx in (-1, 1):
        A(arch_panel("PortalLeaf%d" % sx, 0.80, 2.05, (sx * 0.44, FRONT_Y - 0.145, BASE_Z + 0.12), M["teal_dark"], thickness=0.03), portal)
    A(box("PortalSeam", (0.08, 0.07, 2.35), (0, FRONT_Y - 0.17, BASE_Z + 1.12), M["brass"]), portal)
    for k, zz in enumerate((0.55, 1.25, 1.95)):
        A(box("PortalBand%d" % k, (1.72, 0.055, 0.10), (0, FRONT_Y - 0.175, BASE_Z + zz), M["brass"]), portal)
    db = Batch("PortalStuds")
    for sx in (-1, 1):
        for ix in range(3):
            for iz in range(5):
                db.add_box((0.075, 0.05, 0.075), (sx * (0.30 + ix * 0.22), FRONT_Y - 0.18, BASE_Z + 0.35 + iz * 0.40), M["brass"])
    db.build(parent=portal)
    for sx in (-1, 1):
        A(torus("PortalRing%d" % sx, 0.12, 0.028, (sx * 0.21, FRONT_Y - 0.22, BASE_Z + 1.18), M["brass"], rot=(PI / 2, 0, 0), mseg=18, nseg=6), portal)
    # keystone with glowing open-book emblem
    A(box("PortalKeystone", (0.34, 0.18, 0.48), (0, FRONT_Y - 0.15, BASE_Z + 2.94), M["stone_light"], bevel=0.04), portal)
    A(box("PortalBookL", (0.11, 0.05, 0.17), (-0.055, FRONT_Y - 0.25, BASE_Z + 2.94), M["glow_soft"], rot=(0, -0.16, 0)), portal)
    A(box("PortalBookR", (0.11, 0.05, 0.17), (0.055, FRONT_Y - 0.25, BASE_Z + 2.94), M["glow_soft"], rot=(0, 0.16, 0)), portal)
    # pilasters
    for sx in (-1, 1):
        A(box("PortalPilaster%d" % sx, (0.40, 0.26, 2.50), (sx * 1.42, FRONT_Y - 0.11, BASE_Z + 1.25), M["stone_light"], bevel=0.04), portal)
        A(box("PortalPilasterBase%d" % sx, (0.52, 0.34, 0.28), (sx * 1.42, FRONT_Y - 0.13, BASE_Z + 0.14), M["stone"], bevel=0.04), portal)
        A(box("PortalPilasterCap%d" % sx, (0.54, 0.36, 0.20), (sx * 1.42, FRONT_Y - 0.13, BASE_Z + 2.55), M["stone"], bevel=0.04), portal)
        # bracket + hanging lantern
        A(tube("PortalBracket%d" % sx, [(sx * 1.30, FRONT_Y - 0.10, 2.55), (sx * 1.62, FRONT_Y - 0.36, 2.66),
                                         (sx * 1.86, FRONT_Y - 0.40, 2.58)], 0.035, M["brass"], radial=6), portal)
        wall_lantern("PortalLantern%d" % sx, (sx * 1.86, FRONT_Y - 0.40, 2.58), portal, scale=1.0, chain=0.20)

    # front flanking tall windows
    for sx in (-1, 1):
        arch_window("FrontWin%d" % sx, (sx * 2.52, FRONT_Y - 0.045, BASE_Z + 2.05), yaw=0.0, w=0.92, h=2.45,
                    glass=M["glass_warm"], frame=M["stone_light"], parent=root)
        # window sill mini books + tiny potted plant
        sb = Batch("FrontSillBooks%d" % sx, uv_scale=0.6)
        mats = [M["book_blue"], M["book_rust"], M["book_moss"], M["book_ochre"], M["book_plum"]]
        for j in range(4):
            bh = 0.26 + (j % 2) * 0.07
            sb.add_box((0.075, 0.2, bh), (sx * 2.52 - 0.32 + j * 0.09, FRONT_Y - 0.26, BASE_Z + 1.93 + 0.03 + bh / 2), mats[(j + (sx > 0)) % len(mats)],
                       rot=(0, 0.05 if j == 3 else 0, 0))
        sb.build(parent=root)
        # small hanging banner below gable
        banner("FacadeBanner%d" % sx, (sx * 1.67, FRONT_Y - 0.14, top_z + 0.68), 0.50, 1.15, yaw=0.0,
               cloth=M["teal"] if sx < 0 else M["rust"], trim=M["ochre"], emblem=M["glow_soft"], parent=root)

    # left side wall windows (toward camera-left)
    for k, yy in enumerate((0.15, 2.25)):
        arch_window("LeftWallWin%d" % k, (-3.64, yy, BASE_Z + 1.55), yaw=-PI / 2, w=0.92, h=2.15,
                    glass=M["glass_warm"], frame=M["stone_light"], parent=root)
    # right wall single window
    arch_window("RightWallWin0", (3.64, 1.6, BASE_Z + 1.9), yaw=PI / 2, w=0.86, h=2.0, glass=M["glass_warm"], frame=M["stone_light"], parent=root)

    # rose window above portal
    build_rose_window(root, 0.0, FRONT_Y - 0.10, 6.55, r=0.72)
    return root


# ------------------------------------------------------------------ dome
def build_dome(root, cx=0.25, cy=1.45):
    dr = empty("DomeRoot", (cx, cy, 0), parent=root)
    A(cyl("DomeDrum", 1.78, 1.35, (0, 0, 6.95), M["stone_light"], verts=24, bevel=0.05), dr)
    A(torus("DomeDrumBase", 1.84, 0.11, (0, 0, 6.32), M["stone"], mseg=24, nseg=6), dr)
    A(torus("DomeCornice", 1.90, 0.13, (0, 0, 7.64), M["copper_light"], mseg=24, nseg=7), dr)
    # pilasters + 8 glowing arched windows around drum
    for k in range(8):
        a = TAU * k / 8 + PI / 8
        px, py = 1.81 * math.cos(a), 1.81 * math.sin(a)
        A(box("DomePilaster%d" % k, (0.22, 0.22, 1.22), (px, py, 6.96), M["stone"], rot=(0, 0, a + PI / 4)), dr)
    for k in range(8):
        a = TAU * k / 8
        px, py = 1.79 * math.cos(a), 1.79 * math.sin(a)
        arch_window("DomeWin%d" % k, (px, py, 6.50), yaw=a + PI / 2, w=0.54, h=0.96,
                    glass=M["glass_warm"] if k % 2 == 0 else M["glass_cool"], frame=M["stone"], parent=dr, mullions=False, sill=False)
    # copper hemisphere dome
    prof = []
    for i in range(9):
        lat = (PI / 2) * i / 8.0
        prof.append((1.76 * math.cos(lat) if i < 8 else 0.0, 1.68 * math.sin(lat)))
    prof = [(0.0, 0.0)] + [(1.76 * math.cos((PI / 2) * i / 8.0), 1.68 * math.sin((PI / 2) * i / 8.0)) for i in range(1, 8)] + [(0.0, 1.68)]
    A(lathe("DomeShell", prof, loc=(0, 0, 7.64), mat=M["copper"], seg=28, smooth=True), dr)
    # ribs + ring
    for k in range(8):
        a = TAU * k / 8
        pts = []
        for i in range(7):
            lat = (PI / 2) * i / 7.0
            rr = 1.78 * math.cos(lat)
            zz = 7.64 + 1.70 * math.sin(lat) + 0.01
            pts.append((rr * math.cos(a), rr * math.sin(a), zz))
        A(tube("DomeRib%d" % k, pts, 0.048, M["brass"], radial=6, radii=[1.1, 1.0, 0.95, 0.9, 0.85, 0.8, 0.7]), dr)
    A(torus("DomeMidRing", 1.52, 0.045, (0, 0, 8.50), M["brass"], mseg=24, nseg=5), dr)
    # lantern cupola
    A(cyl("DomeLanternBase", 0.52, 0.14, (0, 0, 9.30), M["brass"], verts=12, bevel=0.03), dr)
    A(cyl("DomeLantern", 0.42, 0.62, (0, 0, 9.66), M["teal_dark"], verts=12), dr)
    for k in range(6):
        a = TAU * k / 6
        A(arch_panel("DomeLanternWin%d" % k, 0.30, 0.56, (0.43 * math.cos(a), 0.43 * math.sin(a), 9.39), M["glow"], yaw=a + PI / 2, seg=5), dr)
    A(cone("DomeLanternRoof", 0.56, 0.04, 0.42, (0, 0, 10.19), M["copper_light"], verts=12), dr)
    A(sphere("DomeFinial", 0.11, (0, 0, 10.46), M["brass"], seg=12, rings=8), dr)
    A(cyl("DomeSpire", 0.035, 0.55, (0, 0, 10.80), M["brass"], verts=8), dr)
    # pennant on spire
    A(box("DomePennant", (0.52, 0.035, 0.24), (0.30, 0, 10.90), M["rust"], rot=(0, 0, 0)), dr)
    # weathervane quill
    A(box("DomeArrow", (1.05, 0.045, 0.045), (0.28, 0, 11.06), M["brass"]), dr)
    A(cone("DomeArrowHead", 0.11, 0.02, 0.24, (0.86, 0, 11.06), M["brass"], verts=4, rot=(0, PI / 2, 0)), dr)
    A(ico_blob("DomeQuillFeather", 0.20, (-0.22, 0, 11.14), M["copper_light"], subdiv=1, scale=(0.32, 1.25, 0.55), seed=77, jitter=0.1), dr)
    return dr


# ------------------------------------------------------------------ towers
def build_left_tower(root, cx=-4.85, cy=1.35):
    tr = empty("LeftTowerRoot", (cx, cy, BASE_Z), parent=root)
    H = 7.9
    A(cyl("LTowerBase", 1.52, 0.66, (0, 0, 0.33), M["stone_dark"], verts=24, bevel=0.05), tr)
    A(cyl("LTowerShaft", 1.32, H, (0, 0, H / 2), M["wall"], verts=26, bevel=0.03), tr)
    for k, zz in enumerate((2.55, 5.05, 7.55)):
        A(torus("LTowerBand%d" % k, 1.36, 0.10, (0, 0, zz), M["stone_light"], mseg=26, nseg=6), tr)
    # small stone corbels under roof
    for k in range(12):
        a = TAU * k / 12
        A(box("LTowerCorbel%d" % k, (0.22, 0.26, 0.26), (1.38 * math.cos(a), 1.38 * math.sin(a), 7.78), M["stone"], rot=(0, 0, a + PI / 2)), tr)
    A(cone("LTowerRoof", 1.62, 0.05, 2.35, (0, 0, H + 1.17), M["roof_dark"], verts=22), tr)
    A(cone("LTowerRoofRim", 1.68, 1.56, 0.18, (0, 0, H + 0.06), M["copper"], verts=22), tr)
    A(sphere("LTowerFinial", 0.13, (0, 0, H + 2.38), M["brass"], seg=12, rings=8), tr)
    A(cyl("LTowerSpire", 0.035, 0.9, (0, 0, H + 2.86), M["brass"], verts=8), tr)
    A(box("LTowerFlag", (0.62, 0.035, 0.30), (0.36, 0, H + 3.05), M["ochre"]), tr)
    # windows facing camera-left
    for i, (adeg, zz, ww, hh) in enumerate(((-128, 1.25, 0.58, 1.55), (-72, 1.45, 0.56, 1.45),
                                            (-112, 3.65, 0.60, 1.70), (-55, 3.85, 0.54, 1.40),
                                            (-150, 3.75, 0.52, 1.45), (-100, 5.90, 0.58, 1.55),
                                            (-48, 5.95, 0.52, 1.35))):
        a = math.radians(adeg)
        arch_window("LTowerWin%d" % i, (1.335 * math.cos(a), 1.335 * math.sin(a), zz), yaw=a + PI / 2,
                    w=ww, h=hh, glass=M["glass_warm"], frame=M["stone_light"], parent=tr, sill=False, mullions=False)
    # banner pole on tower balcony
    return tr


def build_right_tower(root, cx=4.85, cy=1.9):
    tr = empty("RightTowerRoot", (cx, cy, BASE_Z), parent=root)
    H = 6.55
    A(box("RTowerBase", (2.30, 2.30, 0.55), (0, 0, 0.275), M["stone_dark"], bevel=0.05), tr)
    A(box("RTowerShaft", (2.08, 2.08, H), (0, 0, H / 2), M["wall"], bevel=0.04), tr)
    for sx in (-1, 1):
        for k in range(10):
            wq = 0.36 if k % 2 == 0 else 0.24
            A(box("RTowerQuoin%d_%d" % (sx, k), (wq, 0.20, 0.56),
                  (sx * (1.04 - wq / 2 + 0.03), -1.10, 0.32 + k * 0.58), M["stone_light"], bevel=0.03), tr)
    A(box("RTowerCornice", (2.38, 2.38, 0.22), (0, 0, H + 0.02), M["stone_light"], bevel=0.04), tr)
    # pyramid copper roof (4-sided cone)
    rp = cone("RTowerRoof", 1.78, 0.03, 1.95, (0, 0, H + 1.12), M["copper"], verts=4)
    rp.rotation_euler = (0, 0, PI / 4)
    A(rp, tr)
    A(cyl("RTowerFinialPole", 0.035, 0.95, (0, 0, H + 2.5), M["brass"], verts=8), tr)
    A(sphere("RTowerFinial", 0.12, (0, 0, H + 2.14), M["brass"], seg=12, rings=8), tr)
    A(box("RTowerVane", (0.72, 0.04, 0.05), (0.24, 0, H + 2.86), M["brass"]), tr)
    A(cone("RTowerVaneHead", 0.10, 0.02, 0.22, (0.64, 0, H + 2.86), M["brass"], verts=4, rot=(0, PI / 2, 0)), tr)
    # windows front + left
    arch_window("RTowerWin0", (0.0, -1.09, 2.0), yaw=0.0, w=0.68, h=1.50, glass=M["glass_warm"], frame=M["stone_light"], parent=tr, sill=False)
    arch_window("RTowerWin1", (0.0, -1.09, 4.25), yaw=0.0, w=0.58, h=1.25, glass=M["glass_warm"], frame=M["stone_light"], parent=tr, sill=False, mullions=False)
    arch_window("RTowerWin2", (-1.09, 0.0, 3.15), yaw=-PI / 2, w=0.58, h=1.35, glass=M["glass_cool"], frame=M["stone_light"], parent=tr, sill=False, mullions=False)
    arch_window("RTowerWin3", (1.09, -0.1, 1.75), yaw=PI / 2, w=0.56, h=1.35, glass=M["glass_warm"], frame=M["stone_light"], parent=tr, sill=False, mullions=False)
    return tr


# ------------------------------------------------------------------ wings
def build_left_loggia(root, cx=-4.95, cy=-2.05):
    wr = empty("LeftLoggiaRoot", (cx, cy, BASE_Z), parent=root)
    wdt, dep, hh = 2.75, 1.85, 2.45
    A(box("LoggiaBase", (wdt + 0.24, dep + 0.24, 0.30), (0, 0, 0.15), M["stone_dark"], bevel=0.04), wr)
    A(box("LoggiaBody", (wdt, dep, hh), (0, 0.12, 0.30 + hh / 2), M["wall"], bevel=0.04), wr)
    # three glowing arches on the front face (local y = 0.12 - dep/2 = -0.805)
    fy = 0.12 - dep / 2
    for k, lx in enumerate((-0.86, 0.0, 0.86)):
        arch_window("LoggiaArch%d" % k, (lx, fy - 0.04, 0.52), yaw=0.0, w=0.62, h=1.78,
                    glass=M["glass_warm"], frame=M["stone_light"], parent=wr, mullions=False, sill=False)
    for sx in (-1, 1):
        A(box("LoggiaColumn%d" % sx, (0.24, 0.28, 1.90), (sx * 1.31, fy - 0.10, 0.30 + 0.95), M["stone_light"], bevel=0.04), wr)
        A(box("LoggiaColumnBase%d" % sx, (0.36, 0.38, 0.20), (sx * 1.31, fy - 0.10, 0.38), M["stone"], bevel=0.03), wr)
        A(box("LoggiaColumnCap%d" % sx, (0.36, 0.38, 0.18), (sx * 1.31, fy - 0.10, 2.24), M["stone"], bevel=0.03), wr)
    # roof terrace slab + balustrade
    top = 0.30 + hh
    A(box("LoggiaTerrace", (wdt + 0.45, dep + 0.40, 0.20), (0, 0.02, top + 0.10), M["stone_light"], bevel=0.05), wr)
    A(box("LoggiaTerraceBase", (wdt + 0.28, dep + 0.22, 0.16), (0, 0.06, top - 0.06), M["stone"], bevel=0.04), wr)
    ry = 0.02 - (dep + 0.40) / 2
    A(box("LoggiaRailTop", (wdt + 0.40, 0.16, 0.11), (0, ry, top + 0.78), M["stone_light"], bevel=0.03), wr)
    A(box("LoggiaRailLow", (wdt + 0.40, 0.16, 0.12), (0, ry, top + 0.28), M["stone"], bevel=0.02), wr)
    for k in range(8):
        bx = -1.25 + k * 0.357
        A(cyl("LoggiaBaluster%d" % k, 0.055, 0.40, (bx, ry, top + 0.52), M["stone_light"], verts=8, r2=0.04), wr)
    for sx in (-1, 1):
        A(box("LoggiaSideRail%d" % sx, (0.16, dep + 0.30, 0.11), (sx * (wdt / 2 + 0.14), 0.05, top + 0.78), M["stone_light"], bevel=0.03), wr)
        A(box("LoggiaSideRailLow%d" % sx, (0.16, dep + 0.30, 0.12), (sx * (wdt / 2 + 0.14), 0.05, top + 0.28), M["stone"]), wr)
    # giant books on the roof terrace (seen above balustrade)
    bb = Batch("LoggiaGiantBooks")
    bb.add_box((1.55, 0.85, 0.26), (-0.25, 0.1, top + 0.35), M["leather_red"], rot=(0, 0, 0.18))
    bb.add_box((1.42, 0.77, 0.17), (-0.25, 0.1, top + 0.35), M["paper"], rot=(0, 0, 0.18))
    bb.add_box((1.30, 0.92, 0.28), (0.10, 0.05, top + 0.63), M["teal"], rot=(0, 0, -0.22))
    bb.add_box((1.20, 0.84, 0.19), (0.10, 0.05, top + 0.63), M["paper_light"], rot=(0, 0, -0.22))
    bb.add_box((0.36, 0.88, 0.32), (-0.42, 0.06, top + 0.97), M["ochre"], rot=(0, 0.12, 0.28))
    bb.add_box((0.28, 0.78, 0.24), (-0.60, 0.03, top + 0.94), M["paper_light"], rot=(0, 0.12, 0.28))
    bb.build(parent=wr)
    return wr


def build_right_annex(root, cx=5.05, cy=-1.95):
    wr = empty("RightAnnexRoot", (cx, cy, BASE_Z), parent=root)
    wdt, dep, hh = 2.45, 1.95, 2.55
    A(box("AnnexBase", (wdt + 0.24, dep + 0.24, 0.28), (0, 0, 0.14), M["stone_dark"], bevel=0.04), wr)
    A(box("AnnexBody", (wdt, dep, hh), (0, 0, 0.28 + hh / 2), M["wall"], bevel=0.04), wr)
    fy = -dep / 2
    # big arched bay window with warm glow
    arch_window("AnnexBay", (0.0, fy - 0.04, 0.55), yaw=0.0, w=1.28, h=1.92, glass=M["glass_warm"], frame=M["stone_light"], parent=wr, sill=True)
    # small side window on left face
    arch_window("AnnexSideWin", (-wdt / 2 - 0.03, 0.1, 0.85), yaw=-PI / 2, w=0.62, h=1.25, glass=M["glass_cool"], frame=M["stone_light"], parent=wr, sill=False)
    # mono-pitch copper-slate roof (rises to the back)
    A(box("AnnexRoof", (wdt + 0.34, dep + 0.46, 0.16), (0, 0.05, 0.28 + hh + 0.18), M["roof"], rot=(0.24, 0, 0), bevel=0.03), wr)
    A(box("AnnexRoofCopper", (wdt + 0.38, 0.55, 0.07), (0, -dep / 2 - 0.05, 0.28 + hh + 0.03), M["copper_light"], rot=(0.24, 0, 0)), wr)
    A(box("AnnexRidge", (wdt + 0.36, 0.16, 0.14), (0, dep / 2 + 0.16, 0.28 + hh + 0.34), M["brass"]), wr)
    # banner pole + pennant on corner
    A(cyl("AnnexPole", 0.045, 1.9, (wdt / 2 - 0.12, fy - 0.18, 0.28 + hh + 0.96), M["wood_dark"], verts=8), wr)
    A(box("AnnexPennant", (0.74, 0.04, 0.34), (wdt / 2 - 0.48, fy - 0.18, 0.28 + hh + 1.66), M["teal"]), wr)
    A(box("AnnexPennantTrim", (0.10, 0.05, 0.36), (wdt / 2 - 0.14, fy - 0.18, 0.28 + hh + 1.66), M["ochre"]), wr)
    return wr


# ------------------------------------------------------------------ books
def build_bookcase(root, name, loc, yaw, w=2.25, h=3.25, d=0.62, rows=5, seed=1, parent=None):
    rng = random.Random(seed)
    if len(loc) == 2:
        loc = (loc[0], loc[1], 0.0)
    br = empty(name + "_Root", loc, rot=(0, 0, yaw), parent=parent or root)
    wood, wood_d = M["wood_warm"], M["wood_dark"]
    # carcass
    A(box(name + "_Back", (w, 0.07, h), (0, d / 2 - 0.035, h / 2), wood_d), br)
    A(box(name + "_SideL", (0.12, d, h), (-w / 2 + 0.06, 0, h / 2), wood, bevel=0.02), br)
    A(box(name + "_SideR", (0.12, d, h), (w / 2 - 0.06, 0, h / 2), wood, bevel=0.02), br)
    A(box(name + "_Top", (w + 0.16, d + 0.12, 0.16), (0, -0.02, h + 0.02), wood_d, bevel=0.03), br)
    A(box(name + "_Crown", (w + 0.30, d + 0.20, 0.12), (0, -0.02, h + 0.15), M["ochre"], bevel=0.03), br)
    A(box(name + "_Plinth", (w + 0.10, d + 0.14, 0.24), (0, -0.02, 0.12), wood_d, bevel=0.03), br)
    # little crest: open book disk on crown
    A(cyl(name + "_Crest", 0.28, 0.07, (0, -d / 2 - 0.06, h + 0.17), M["brass"], verts=18, rot=(PI / 2, 0, 0)), br)
    A(box(name + "_CrestBookL", (0.15, 0.05, 0.20), (-0.075, -d / 2 - 0.10, h + 0.17), M["glow_soft"], rot=(0, -0.18, 0)), br)
    A(box(name + "_CrestBookR", (0.15, 0.05, 0.20), (0.075, -d / 2 - 0.10, h + 0.17), M["glow_soft"], rot=(0, 0.18, 0)), br)
    # shelves + books
    inner_w = w - 0.24
    row_h = (h - 0.30) / rows
    shelf_zs = []
    sb = Batch(name + "_Books", uv_scale=0.65)
    covers = [M["book_blue"], M["book_moss"], M["book_plum"], M["book_cream"], M["book_rust"], M["book_ochre"],
              M["book_teal"], M["leather"], M["teal"], M["rust"], M["ochre"], M["mist"], M["leather_red"]]
    labels = [M["paper"], M["paper_light"], M["ochre"], M["brass"]]
    for r in range(rows + 1):
        z = 0.24 + r * row_h
        shelf_zs.append(z)
        if 0 < r < rows:
            A(box("%s_Shelf%d" % (name, r), (inner_w + 0.10, d - 0.06, 0.08), (0, 0.0, z), wood, bevel=0.015), br)
    for r in range(rows):
        zbase = shelf_zs[r] + 0.045
        gap = shelf_zs[r + 1] - shelf_zs[r] - 0.085
        if r == rows - 1:
            gap = (h + 0.0) - shelf_zs[r] - 0.10
        # manual row
        x = -inner_w / 2 + 0.06
        x_end = inner_w / 2 - 0.05
        lean_done = False
        while x < x_end - 0.08:
            # occasional gaps
            if rng.random() < 0.07:
                x += rng.uniform(0.10, 0.24)
                continue
            th = rng.uniform(0.075, 0.165)
            if x + th > x_end:
                break
            bh = gap * rng.uniform(0.68, 0.93)
            bd = rng.uniform(0.30, 0.44)
            mat = covers[rng.randrange(len(covers))]
            y = -d / 2 + 0.10 + bd / 2 + rng.uniform(-0.02, 0.03)
            z = zbase + bh / 2
            rot = (0.0, 0.0, 0.0)
            if (not lean_done) and rng.random() < 0.09 and x < x_end - 0.35:
                rot = (0.0, rng.choice((-1, 1)) * rng.uniform(0.12, 0.22), 0.0)
                lean_done = True
                x += 0.06
            sb.add_box((th, bd, bh), (x + th / 2, y, z), mat, rot=rot)
            # spine label strip on front (y = y - bd/2 - 0.008)
            ly = y - bd / 2 - 0.010
            if bh > 0.27:
                sb.add_box((th * 0.72, 0.022, bh * 0.12), (x + th / 2, ly, zbase + bh * 0.72), labels[rng.randrange(len(labels))])
                sb.add_box((th * 0.86, 0.022, 0.026), (x + th / 2, ly, zbase + bh * 0.20), M["brass"])
            # some book blocks lying flat at row end
            x += th + rng.uniform(0.008, 0.026)
        # a horizontal pile on two rows
        if r in (1, 3):
            px = x_end - 0.42
            pz = zbase
            for j in range(3):
                tw = rng.uniform(0.26, 0.34)
                td = rng.uniform(0.30, 0.40)
                tth = rng.uniform(0.07, 0.10)
                sb.add_box((tw, td, tth), (px + rng.uniform(-0.03, 0.03), -d / 2 + 0.14 + td / 2, pz + tth / 2),
                           covers[(r * 3 + j) % len(covers)], rot=(0, 0, rng.uniform(-0.15, 0.15)))
                pz += tth + 0.012
    sb.build(parent=br)
    return br


def build_book_stack(root, name, loc, yaw, parent=None):
    br = empty(name + "_Root", loc, rot=(0, 0, yaw), parent=parent or root)
    bb = Batch(name + "_Books")
    specs = [((2.55, 1.70, 0.46), 0.0, 0.0, M["leather"], M["brass"], 0.0, M["paper"]),
             ((2.22, 1.48, 0.42), 0.07, 0.50, M["teal"], M["ochre"], 0.05, M["paper_light"]),
             ((1.92, 1.28, 0.38), -0.11, 0.95, M["rust"], M["brass"], -0.07, M["paper"]),
             ((1.30, 1.00, 0.30), 0.20, 1.34, M["book_ochre"], M["brass"], 0.16, M["paper_light"])]
    zbase = 0.0
    for i, (size, rz, dz, cover, band, dx, page) in enumerate(specs):
        ww, dd, th = size
        # pages block slightly inset, cover top + bottom slabs and spine
        bb.add_box((ww - 0.14, dd - 0.12, th - 0.12), (dx, 0, zbase + th / 2), page, rot=(0, 0, rz))
        bb.add_box((ww, dd, 0.075), (dx, 0, zbase + 0.037), cover, rot=(0, 0, rz))
        bb.add_box((ww, dd, 0.075), (dx, 0, zbase + th - 0.037), cover, rot=(0, 0, rz))
        # spine toward outside: place on -X side of the book (visible from front-left camera)
        bb.add_box((0.14, dd, th), (dx - ww / 2 + 0.07, 0, zbase + th / 2), cover, rot=(0, 0, rz))
        for j in range(2):
            bb.add_box((0.16, 0.12, th * 0.86), (dx - ww / 2 + 0.065, -dd * 0.25 + j * dd * 0.5, zbase + th / 2), band, rot=(0, 0, rz))
        zbase += dz
    # top open mini book + ribbon bookmark hanging down the front
    top_z = zbase
    bb.add_box((1.15, 0.72, 0.06), (0.02, 0.0, top_z + 0.06), M["book_plum"], rot=(0, 0, 0.16))
    bb.add_box((0.50, 0.62, 0.07), (-0.22, 0.0, top_z + 0.13), M["paper_light"], rot=(0.0, -0.12, 0.16))
    bb.add_box((0.50, 0.62, 0.07), (0.26, 0.0, top_z + 0.13), M["paper_light"], rot=(0.0, 0.12, 0.16))
    # ribbon bookmark draping over front edge
    bb.add_box((0.11, 0.025, 1.55), (0.62, -0.86, 0.95), M["rust"], rot=(0.05, 0.12, 0.0))
    bb.add_box((0.11, 0.025, 0.55), (0.66, -0.90, 0.24), M["ochre"], rot=(0.0, -0.12, 0.0))
    bb.build(parent=br)
    # little brass reading lamp on top
    A(cyl("BookStackLampBase", 0.13, 0.06, (-0.45, -0.1, top_z + 0.03), M["brass"], verts=12), br)
    A(cyl("BookStackLampPole", 0.03, 0.45, (-0.45, -0.1, top_z + 0.27), M["brass"], verts=8), br)
    A(cone("BookStackLampShade", 0.16, 0.09, 0.18, (-0.45, -0.1, top_z + 0.55), M["glow_soft"], verts=12), br)
    return br


def build_card_catalog(root, name, loc, yaw, parent=None):
    br = empty(name + "_Root", loc, rot=(0, 0, yaw), parent=parent or root)
    bw, bd, bh = 1.52, 0.74, 1.30
    z0 = 0.36
    A(box(name + "_Body", (bw, bd, bh), (0, 0, z0 + bh / 2), M["wood_warm"], bevel=0.04), br)
    A(box(name + "_Top", (bw + 0.14, bd + 0.12, 0.10), (0, 0, z0 + bh + 0.04), M["wood_dark"], bevel=0.03), br)
    A(box(name + "_Lip", (bw + 0.10, bd + 0.08, 0.12), (0, 0, z0 - 0.02), M["wood_dark"], bevel=0.03), br)
    for sx in (-1, 1):
        for sy in (-1, 1):
            A(box("%s_Leg%d_%d" % (name, sx, sy), (0.13, 0.13, z0), (sx * (bw / 2 - 0.09), sy * (bd / 2 - 0.08), z0 / 2), M["wood_dark"], bevel=0.02), br)
    db = Batch(name + "_Drawers", uv_scale=0.7)
    cols, rows_n = 5, 5
    dw = (bw - 0.20) / cols
    dh = (bh - 0.16) / rows_n
    for r in range(rows_n):
        for c in range(cols):
            dx = -bw / 2 + 0.10 + dw * (c + 0.5)
            dz = z0 + 0.08 + dh * (r + 0.5)
            db.add_box((dw - 0.05, 0.045, dh - 0.055), (dx, -bd / 2 - 0.022, dz), M["ochre"] if (r + c) % 3 else M["wood_plank"])
            db.add_box((dw * 0.52, 0.05, dh * 0.20), (dx, -bd / 2 - 0.052, dz + dh * 0.17), M["paper_light"])
            db.add_box((0.062, 0.065, 0.062), (dx, -bd / 2 - 0.062, dz - dh * 0.12), M["brass"])
    db.build(parent=br)
    # open ledger + ink bottle + little candle on top
    tz = z0 + bh + 0.09
    lb = Batch(name + "_Ledger")
    lb.add_box((0.82, 0.50, 0.05), (0.0, 0.02, tz + 0.03), M["leather_red"], rot=(0, 0, 0.08))
    lb.add_box((0.38, 0.44, 0.055), (-0.20, 0.02, tz + 0.07), M["paper_light"], rot=(-0.10, 0, 0.08))
    lb.add_box((0.38, 0.44, 0.055), (0.20, 0.02, tz + 0.07), M["paper_light"], rot=(0.10, 0, 0.08))
    for j in range(4):
        lb.add_box((0.28 - (j % 2) * 0.05, 0.018, 0.012), (-0.20, -0.14 + j * 0.075, tz + 0.104), M["ink"], rot=(-0.10, 0, 0.08))
        lb.add_box((0.28 - ((j + 1) % 2) * 0.05, 0.018, 0.012), (0.20, -0.14 + j * 0.075, tz + 0.104), M["ink"], rot=(0.10, 0, 0.08))
    lb.build(parent=br)
    A(cyl(name + "_InkBottle", 0.085, 0.16, (0.62, -0.18, tz + 0.08), M["teal_dark"], verts=10, bevel=0.02), br)
    A(cyl(name + "_InkCap", 0.055, 0.06, (0.62, -0.18, tz + 0.19), M["brass"], verts=10), br)
    wall_lantern(name + "_Lamp", (0.64, 0.19, tz + 0.42), br, scale=0.58, chain=0.0)
    A(cyl(name + "_LampStand", 0.035, 0.18, (0.64, 0.19, tz + 0.09), M["brass"], verts=8), br)
    A(cyl(name + "_LampBase", 0.11, 0.045, (0.64, 0.19, tz + 0.02), M["brass"], verts=10), br)
    return br


def build_lectern(root, name, loc, yaw, parent=None):
    br = empty(name + "_Root", loc, rot=(0, 0, yaw), parent=parent or root)
    A(cyl(name + "_Base", 0.42, 0.14, (0, 0, 0.07), M["stone_light"], verts=8, bevel=0.03), br)
    A(cyl(name + "_Step", 0.27, 0.12, (0, 0, 0.20), M["stone"], verts=8, r2=0.18), br)
    A(box(name + "_Column", (0.18, 0.18, 1.05), (0, 0, 0.76), M["wood_dark"], bevel=0.03), br)
    A(box(name + "_Collar", (0.28, 0.28, 0.10), (0, 0, 1.28), M["brass"], bevel=0.03), br)
    # slanted top
    tx = -0.52
    A(box(name + "_Desk", (1.25, 0.88, 0.09), (0, -0.06, 1.34), M["wood_warm"], rot=(tx, 0, 0), bevel=0.025), br)
    A(box(name + "_DeskLip", (1.30, 0.10, 0.14), (0, -0.50, 1.21), M["wood_dark"], rot=(tx, 0, 0)), br)
    # giant open book
    R = Euler((tx, 0, 0), "XYZ").to_matrix()
    def P(local):
        v = R @ Vector(local)
        return (v.x, v.y - 0.06, v.z + 1.41)
    bb = Batch(name + "_Book")
    bb.add_box((1.16, 0.80, 0.055), P((0, 0, 0.01)), M["leather_red"], rot=(tx, 0, 0), uv_scale=0.5)
    bb.add_box((0.52, 0.72, 0.065), P((-0.285, 0, 0.065)), M["paper_light"], rot=(tx, -0.14, 0), uv_scale=0.6)
    bb.add_box((0.52, 0.72, 0.065), P((0.285, 0, 0.065)), M["paper_light"], rot=(tx, 0.14, 0), uv_scale=0.6)
    for j in range(7):
        ln = 0.36 - (j % 3) * 0.05
        bb.add_box((ln, 0.022, 0.018), P((-0.285, -0.25 + j * 0.082, 0.105)), M["ink"], rot=(tx, -0.14, 0), uv_scale=0.6)
        ln2 = 0.36 - ((j + 1) % 3) * 0.05
        bb.add_box((ln2, 0.022, 0.018), P((0.285, -0.25 + j * 0.082, 0.105)), M["ink"], rot=(tx, 0.14, 0), uv_scale=0.6)
    bb.add_box((0.075, 0.025, 0.62), P((-0.05, -0.46, -0.20)), M["rust"], rot=(tx + 0.12, 0.04, 0.0), uv_scale=0.6)
    bb.build(parent=br)
    # reading candle lamp perched on right corner
    A(cyl(name + "_CandleBase", 0.10, 0.045, (0.62, -0.06, 1.54), M["brass"], verts=10), br)
    A(cyl(name + "_Candle", 0.046, 0.22, (0.62, -0.06, 1.67), M["paper_light"], verts=8), br)
    A(sphere(name + "_Flame", 0.055, (0.62, -0.06, 1.84), M["glow"], seg=10, rings=6, scale=(0.8, 0.8, 1.45)), br)
    return br


def build_open_book_mosaic(root, cx=0.55, cy=-5.05):
    mr = empty("OpenBookMosaicRoot", (cx, cy, 0.135), rot=(0, 0, -0.08), parent=root)
    A(box("MosaicCover", (3.65, 2.05, 0.045), (0, 0, 0.005), M["leather"], bevel=0.04), mr)
    A(box("MosaicSpine", (0.16, 2.10, 0.06), (0, 0, 0.02), M["brass"]), mr)
    for sx in (-1, 1):
        A(box("MosaicPage%d" % sx, (1.58, 1.86, 0.04), (sx * 0.87, 0, 0.03), M["paper_shade"], rot=(0, sx * 0.035, 0)), mr)
        for j in range(6):
            ln = 1.15 - (j % 3) * 0.22
            A(box("MosaicLine%d_%d" % (sx, j), (ln, 0.075, 0.022), (sx * (0.45 + ln / 2), -0.66 + j * 0.26, 0.056), M["ink"],
                  rot=(0, sx * 0.035, 0)), mr)
        A(box("MosaicCorner%d" % sx, (0.22, 0.22, 0.05), (sx * 1.62, -0.88, 0.02), M["brass"], rot=(0, 0, PI / 4)), mr)
    A(box("MosaicRibbon", (0.13, 0.95, 0.035), (0.22, 0.95, 0.025), M["rust"], rot=(0, 0, 0.25)), mr)
    return mr


def build_giant_bookcase(root, loc=(-5.5, -4.25), yaw=0.42):
    br = build_bookcase(root, "GiantBookcase", loc, yaw, w=2.25, h=3.25, d=0.62, rows=5, seed=611)
    br.name = "GiantBookcaseRoot"
    # rolling ladder leaning on the front, local coords
    lad = empty("GiantBookcaseLadderRoot", (0, 0, 0), parent=br)
    for sx in (-1, 1):
        A(box("LadderRail%d" % sx, (0.07, 0.09, 3.25), (0.58 + sx * 0.21, -0.56, 1.55), M["wood_plank"], rot=(-0.16, 0, 0), bevel=0.02), lad)
    for k in range(7):
        zz = 0.42 + k * 0.42
        yy = -0.56 - (zz - 1.55) * 0.16 - 0.01
        A(box("LadderRung%d" % k, (0.52, 0.07, 0.06), (0.58, yy, zz), M["wood_warm"], bevel=0.015), lad)
    # little brass top hook
    A(tube("LadderHook", [(0.37, -0.25, 3.16), (0.37, -0.34, 3.30), (0.46, -0.44, 3.28)], 0.03, M["brass"], radial=5), lad)
    return br


# ------------------------------------------------------------------ forecourt props
def build_forecourt_props(root):
    pr = empty("ForecourtPropsRoot", (0, 0, 0), parent=root)
    build_lectern(pr, "Lectern", (-1.55, -5.25, 0.13), 0.30)
    build_card_catalog(pr, "CardCatalog", (2.55, -5.45, 0.14), -0.22)
    build_book_stack(pr, "GiantBookStack", (5.65, -4.15, 0.13), -0.38)
    build_open_book_mosaic(pr, 0.55, -5.05)
    # lamp posts around forecourt
    lamp_post("LampLeftFront", (-3.35, -6.25, 0.13), pr, height=2.9, scale=0.88, yaw=0.3)
    lamp_post("LampRightFront", (0.75, -6.85, 0.13), pr, height=2.9, scale=0.86, yaw=-0.2)
    lamp_post("LampRightBack", (5.95, -6.25, 0.13), pr, height=2.9, scale=0.82, yaw=-0.4)
    lamp_post("LampLeftBack", (-6.65, -3.05, 0.13), pr, height=2.8, scale=0.82, yaw=0.5)
    # banner poles near the steps
    for sx in (-1, 1):
        px, py = sx * 2.30, -3.62
        A(cyl("BannerPole%d" % sx, 0.055, 3.75, (px, py, 0.13 + 1.875), M["wood_dark"], verts=8), pr)
        A(cyl("BannerPoleBase%d" % sx, 0.22, 0.16, (px, py, 0.21), M["stone_light"], verts=10, bevel=0.03), pr)
        A(sphere("BannerPoleFinial%d" % sx, 0.08, (px, py, 3.94), M["brass"], seg=10, rings=6), pr)
        A(box("BannerPoleArm%d" % sx, (0.80, 0.06, 0.06), (px - sx * 0.36, py - 0.02, 3.70), M["brass"]), pr)
        banner("PoleBanner%d" % sx, (px - sx * 0.36, py - 0.04, 3.66), 0.62, 1.55, yaw=0.0,
               cloth=M["ochre"] if sx < 0 else M["teal"], trim=M["rust"] if sx < 0 else M["ochre"], emblem=M["glow_soft"], parent=pr)
        # little cluster of books at pole base
        bb = Batch("PoleBooks%d" % sx, uv_scale=0.65)
        for j in range(4):
            bh = 0.24 + (j % 2) * 0.06
            bb.add_box((0.085, 0.24, bh), (px + 0.34 + j * 0.10, py - 0.08, 0.14 + bh / 2), M["book_plum"] if j % 2 else M["book_moss"], rot=(0, 0, 0.1 * j))
        bb.build(parent=pr)
    return pr


def build_tide_pool(root, cx=7.1, cy=-2.15):
    pr = empty("TidePoolRoot", (cx, cy, 0.0), parent=root)
    # dark wet basin + water disc + foam ring
    A(lathe("TideBasin", [(0, 0.02), (2.30, 0.02), (2.30, 0.13), (2.10, 0.16), (0, 0.16)], mat=M["stone_dark"], seg=30,
            scale=(1.0, 0.72, 1.0), smooth=False), pr)
    A(lathe("TideWater", [(0, 0.15), (2.02, 0.15), (1.95, 0.18), (0, 0.18)], mat=M["water"], seg=30,
            scale=(1.0, 0.72, 1.0), smooth=False), pr)
    A(torus("TideFoam", 1.98, 0.055, (0, 0, 0.175), M["foam"], mseg=30, nseg=5, scale=(1.0, 0.72, 1.0)), pr)
    for k, (bx, by, sc, yw) in enumerate(((0.55, -0.35, 1.05, 0.5), (-0.45, 0.20, 0.8, -0.8), (0.05, 0.45, 0.65, 0.2))):
        paper_boat("PoolBoat%d" % k, (bx, by, 0.18), yaw=yw, scale=sc, parent=pr)
    # reeds by the back edge
    rb = Batch("PoolReeds")
    rng = random.Random(612)
    for k in range(16):
        rx = rng.uniform(-1.5, 1.4)
        ry = rng.uniform(0.55, 0.85)
        hh = rng.uniform(0.45, 0.95)
        rb.add_box((0.035, 0.035, hh), (rx, ry, 0.15 + hh / 2), M["moss_light"] if k % 2 else M["moss"], rot=(rng.uniform(-0.1, 0.1), rng.uniform(-0.1, 0.1), 0))
    rb.build(parent=pr)
    for k, (lx, ly, lz) in enumerate(((0.1, 0.0, 0.85), (-0.9, -0.2, 0.6), (0.95, 0.25, 0.65))):
        A(sphere("TideMote%d" % k, 0.075 + k * 0.025, (lx, ly, lz), M["glow_mist"], seg=12, rings=8), pr)
    # little wooden jetty stub at right edge
    for k in range(4):
        A(box("PoolJetty%d" % k, (0.95, 0.16, 0.07), (1.22 + k * 0.25, -0.92, 0.16 + k * 0.01), M["wood_plank"], rot=(0, 0, 0.32), bevel=0.015), pr)
    for k in range(2):
        A(cyl("PoolPost%d" % k, 0.07, 0.62, (1.35 + k * 0.54, -1.06 - k * 0.20, 0.26), M["wood_dark"], verts=8), pr)
    return pr


# ------------------------------------------------------------------ foliage / atmosphere
def build_pines_and_flowers(root):
    fr = empty("FoliageRoot", (0, 0, 0), parent=root)
    pines = [("PineLeftBig", -8.35, 0.90, 1.32, 621), ("PineLeftBack", -6.35, 4.15, 1.05, 622),
             ("PineRightBack", 7.85, 2.85, 1.15, 623), ("PineRight", 8.05, -0.35, 0.95, 624),
             ("PineFrontLeft", -7.85, -2.65, 0.86, 625), ("PineBackCenter", 1.90, 6.55, 1.0, 626)]
    for nm, x, y, sc, sd in pines:
        pine_tree(nm, x, y, 0.06, sc, sd, parent=fr, lit=(nm == "PineLeftBig" or nm == "PineRight"))
    # shrubs along rim
    rng = random.Random(627)
    for k in range(10):
        a = rng.uniform(0, TAU)
        if -2.2 < a - PI < 0.5 and rng.random() < 0.4:
            pass
        rx, ry = 9.2, 6.7
        x = rx * math.cos(a) * rng.uniform(0.86, 1.01)
        y = 0.4 + ry * math.sin(a) * rng.uniform(0.86, 1.01)
        r = rng.uniform(0.45, 0.85)
        ico = ico_blob("Shrub%d" % k, r, (x, y, r * 0.35), M["pine_light"] if k % 2 else M["moss_light"], subdiv=2,
                       scale=(1.15, 1.0, 0.72), seed=630 + k, jitter=0.24)
        A(ico, fr)
    # flower clumps (batch) scattered outside paving
    fb = Batch("FlowerBatch", uv_scale=0.8)
    cols = [M["flower_rust"], M["flower_ochre"], M["paper_light"], M["mist"]]
    for k in range(190):
        a = rng.uniform(0, TAU)
        rr = rng.uniform(0.0, 1.0) ** 0.7
        x = 9.9 * rr * math.cos(a)
        y = 0.4 + 7.4 * rr * math.sin(a)
        if (x / 8.15) ** 2 + ((y + 3.1) / 4.45) ** 2 < 1.0:
            continue
        if ((x - 7.1) / 2.35) ** 2 + ((y + 2.15) / 1.72) ** 2 < 1.0:
            continue
        hh = rng.uniform(0.16, 0.34)
        fb.add_box((0.05, 0.05, hh), (x, y, 0.06 + hh / 2), M["moss_light"])
        cm = cols[rng.randrange(len(cols))]
        for t in range(3):
            fb.add_box((0.12, 0.12, 0.09), (x + rng.uniform(-0.06, 0.06), y + rng.uniform(-0.06, 0.06), 0.06 + hh + rng.uniform(0.0, 0.06)), cm,
                       rot=(rng.uniform(0, 0.5), rng.uniform(0, 0.5), rng.uniform(0, 1.0)))
    fb.build(parent=fr)
    return fr


def build_grass(root, target_tris=TARGET_TRIS):
    st = model_stats()
    remaining = target_tris - st["tris"]
    if remaining <= 0:
        print("[archive] grass skipped, already at %d tris" % st["tris"])
        return None
    n_blades = int(remaining / 2.0)  # 2 tris per blade (double-sided pair)
    rng = random.Random(640)
    verts, faces, fmats, uvs = [], [], [], []
    count = 0
    tries = 0
    while count < n_blades and tries < n_blades * 30:
        tries += 1
        a = rng.uniform(0, TAU)
        rr = math.sqrt(rng.uniform(0.0, 1.0))
        x = 10.25 * rr * math.cos(a)
        y = 0.4 + 7.6 * rr * math.sin(a)
        # keep paving + pool + tiny front mosaic clear
        if (x / 8.18) ** 2 + ((y + 3.1) / 4.46) ** 2 < 1.0:
            continue
        if ((x - 7.1) / 2.45) ** 2 + ((y + 2.15) / 1.85) ** 2 < 1.0:
            continue
        # patchy growth: skip some spots for moss/mud
        if rng.random() < 0.16:
            continue
        h = rng.uniform(0.22, 0.56)
        w = rng.uniform(0.06, 0.11)
        ang = rng.uniform(0, PI)
        dx, dy = math.cos(ang) * w, math.sin(ang) * w
        lean_x, lean_y = rng.uniform(-0.10, 0.10), rng.uniform(-0.10, 0.10)
        z = 0.055
        base = len(verts)
        tx, ty = x + lean_x, y + lean_y
        hx, hy = dx * 0.22, dy * 0.22
        verts.append((x - dx, y - dy, z))
        verts.append((x + dx, y + dy, z))
        verts.append((tx + hx, ty + hy, z + h))
        verts.append((tx - hx, ty - hy, z + h))
        uvs.extend([(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)])
        faces.append((base, base + 1, base + 2, base + 3))
        fmats.append(count & 1)
        count += 1
    me = bpy.data.meshes.new("GrassField")
    me.from_pydata(verts, [], faces)
    uvl = me.uv_layers.new(name="UVMap")
    for li, loop in enumerate(me.loops):
        uvl.data[li].uv = uvs[loop.vertex_index]
    me.materials.append(M["grass"])
    me.materials.append(M["grass_light"])
    for p, mi in zip(me.polygons, fmats):
        p.material_index = mi
    me.validate()
    me.update()
    ob = bpy.data.objects.new("GrassField", me)
    bpy.context.collection.objects.link(ob)
    attach(ob, root)
    print("[archive] grass blades=%d tris=%d" % (count, count * 2))
    return ob


def build_atmosphere(root):
    ar = empty("AtmosphereRoot", (0, 0, 0), parent=root)
    rng = random.Random(650)
    # floating pages around towers/dome and over forecourt
    pages = [(-5.6, -2.6, 5.2, 1.15, 0.5, 0.12), (-4.1, -4.4, 4.6, 1.0, -0.4, 0.5), (4.2, -3.9, 5.4, 1.1, 0.35, -0.45),
             (6.0, -2.6, 4.5, 0.95, -0.25, 0.3), (-7.3, 0.2, 6.3, 1.05, 0.7, -0.2), (7.6, 1.8, 7.2, 1.0, -0.55, 0.35),
             (-2.4, 0.2, 8.6, 1.15, 0.4, 0.15), (2.2, 0.9, 9.3, 1.0, -0.35, -0.3), (-0.8, -4.6, 4.2, 0.85, 0.5, 0.25),
             (1.4, -6.1, 3.8, 0.9, -0.45, -0.2), (0.2, 3.0, 10.9, 0.95, 0.3, 0.4), (-6.8, 3.3, 5.4, 0.9, 0.5, -0.4),
             (3.6, 2.4, 8.8, 0.9, -0.25, 0.3), (-2.8, -6.2, 3.1, 0.75, 0.35, 0.4)]
    for k, (x, y, z, sc, ry, rz) in enumerate(pages):
        floating_page("FloatPage%02d" % k, (x, y, z), (ry, rz, rng.uniform(-0.6, 0.6)), scale=sc, parent=ar,
                      mat=M["paper_light"] if k % 3 else M["paper"])
    # glowing ember orbs
    orbs = [(0.7, -3.6, 4.4, 0.10, "glow"), (-3.2, -4.0, 3.4, 0.085, "glow"), (3.5, -3.4, 4.6, 0.10, "glow"),
            (-5.1, -1.4, 5.9, 0.085, "glow"), (5.9, -1.2, 5.6, 0.09, "glow"), (1.9, -6.4, 2.4, 0.075, "glow"),
            (-7.9, 1.0, 6.2, 0.08, "glow"), (7.4, 1.8, 6.3, 0.08, "glow"), (0.2, 2.0, 11.6, 0.085, "glow"),
            (-2.2, -5.0, 2.0, 0.07, "glow_mist"), (6.4, -2.9, 1.3, 0.07, "glow_mist"), (3.2, -6.8, 1.4, 0.06, "glow_mist"),
            (-6.1, -4.8, 3.9, 0.07, "glow_mist"), (1.2, 4.2, 9.5, 0.065, "glow_mist")]
    for k, (x, y, z, r, mk) in enumerate(orbs):
        A(sphere("FloatOrb%02d" % k, r, (x, y, z), M[mk], seg=12, rings=8), ar)
    # tiny paper scraps / petals near forecourt
    for k in range(10):
        x = rng.uniform(-6.4, 6.4)
        y = rng.uniform(-6.8, -3.0)
        floating_page("GroundPage%02d" % k, (x, y, 0.17), (rng.uniform(-0.04, 0.04), rng.uniform(-0.04, 0.04), rng.uniform(0, TAU)),
                      scale=rng.uniform(0.32, 0.52), parent=ar, mat=M["paper_light"] if k % 2 else M["paper_shade"])
    return ar


# ------------------------------------------------------------------ main
def main():
    clean_scene()
    build_materials()
    hall = empty("ArchiveHallRoot", (0, 0, 0))
    island = empty("IslandRoot", (0, 0, 0), parent=hall)
    build_island(island)
    print("[archive] island:", model_stats())
    build_main_hall(hall)
    print("[archive] hall:", model_stats())
    build_dome(hall)
    build_left_tower(hall)
    build_right_tower(hall)
    print("[archive] dome+towers:", model_stats())
    build_left_loggia(hall)
    build_right_annex(hall)
    print("[archive] wings:", model_stats())
    build_giant_bookcase(hall)
    props = build_forecourt_props(hall)
    print("[archive] bookcase+props:", model_stats())
    build_tide_pool(hall)
    print("[archive] tide pool:", model_stats())
    build_pines_and_flowers(island)
    print("[archive] pines+flowers:", model_stats())
    build_grass(island, TARGET_TRIS)
    build_atmosphere(hall)
    st = model_stats()
    print("[archive] FINAL MODEL:", st)
    if st["tris"] > MAX_TRIS:
        print("[archive] WARNING tris > %d budget!" % MAX_TRIS)

    info = export_glb("archive_hall")
    print("[archive] exported_bytes=%d tris=%d (budget 120000-240000, <=100MB: %s)" % (
        info["bytes"], info["tris"],
        "OK" if (info["bytes"] <= 100 * 1024 * 1024 and 120000 <= info["tris"] <= 240000) else "CHECK"))

    # preview render (not exported)
    bd = setup_preview_world("#48675f", "#0a1210", "archive_backdrop")
    bd.location = (0.2, 11.0, 2.6)
    bd.scale = (2.8, 1.0, 2.6)
    setup_preview_rig(cam_pos=(-9.85, -25.4, 9.9), cam_look=(0.15, -0.05, 3.82), lens=35.0,
                      resolution=(1440, 860), samples=48)
    add_area_light("PvKey", (-8.0, -12.5, 16.5), (0.4, 0.2, 4.0), 3100, 11.0, "#b8d6d8")
    add_area_light("PvFill", (11.0, -8.5, 8.0), (2.0, -1.0, 3.5), 880, 9.0, "#ffb45a")
    add_area_light("PvFrontSoft", (0.0, -21.0, 9.0), (0.4, 0.0, 4.2), 1250, 16.0, "#cfe2da")
    add_area_light("PvRim", (1.5, 11.5, 13.0), (0.3, 1.5, 5.5), 1900, 10.0, "#7fa9a1")
    add_point_light("PvPortal", (0.0, -2.8, 2.4), 80, "#ffb45a", 0.35)
    add_point_light("PvRose", (0.0, -2.4, 6.4), 34, "#ffb45a", 0.3)
    add_point_light("PvLoggia", (-4.95, -3.6, 1.7), 55, "#ffb45a", 0.3)
    add_point_light("PvPool", (7.0, -2.2, 1.0), 40, "#8fd4db", 0.3)
    add_point_light("PvLampL", (-3.35, -6.25, 3.0), 42, "#ffb45a", 0.25)
    add_point_light("PvGate", (0.0, -6.8, 1.9), 40, "#ffb45a", 0.25)
    render_preview(SHOTS_DIR + "/v4_round-06_archive_preview.png")
    print("[archive] DONE")


if __name__ == "__main__":
    main()