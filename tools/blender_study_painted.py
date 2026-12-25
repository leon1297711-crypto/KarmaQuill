"""Karma & Quill v4.0 — R04 painted study desk island (Blender 5.3 headless).

Builds an original low-poly painterly floating study island in the v4 palette:
  - uneven mossy rock island + plank deck + woven painted rug
  - hero oversized open manuscript on a crooked reading easel
  - tall crooked bookshelf full of painted books, globe, shelf lantern
  - floor lamp with glowing petal shade, mug with painted steam, book stack + scroll
  - ink bottle, envelope + wax seal, loose sheets, magnifier, candle
  - original scholar cat (orange fur, round glasses, scholar cap, teal coat, rust scarf)
  - floating quill (QuillPivot), pine trees, lantern, boulders, vines, mushrooms, stepping stones
  - rim grass + flowers auto-filled to the 12–22万 triangles art-bible budget
  - floating ember orbs and drifting pages

Exports assets/models/study_island_painted.glb (old GLBs untouched) and renders
docs/screenshots/v4_round-04_study_blender.png.

Run:
  blender --background --factory-startup --python tools/blender_study_painted.py
"""
import os
import sys
import math
import random

import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from blender_painted_common import (  # noqa: E402
    ROOT, MODELS_DIR, SHOTS_DIR, PI, TAU,
    painted_material, plain_material, clean_scene, empty, attach, mesh_from,
    box, lathe, cyl, cone, sphere, torus, ico_blob, tube, join_objects,
    model_stats, export_glb, setup_preview_world, setup_preview_rig,
    add_area_light, add_point_light, render_preview,
)

M = {}
TARGET_TRIS = 140000
MAX_TRIS = 218000


# ------------------------------------------------------------------ materials
def build_materials():
    m = {}
    # wood / stone / ground
    m["wood_dark"] = painted_material("pw_wood_dark", ("#201712", "#3f2c1f", "#634832"), seed=101, rough=0.86)
    m["wood_warm"] = painted_material("pw_wood_warm", ("#3b2719", "#6a4529", "#936b42"), seed=102, rough=0.82)
    m["deck"] = painted_material("pw_deck", ("#3f2e22", "#63462f", "#8a6645"), seed=103, rough=0.84, size=512)
    m["stone"] = painted_material("pw_stone", ("#202a29", "#3b4a46", "#5d6e66"), seed=104, rough=0.92)
    m["rock_dark"] = painted_material("pw_rock_dark", ("#151d1d", "#2b3836", "#495a52"), seed=105, rough=0.94)
    m["moss"] = painted_material("pw_moss", ("#1a2e27", "#2f4c3a", "#4c6e4c"), seed=106, rough=0.95)
    m["moss_light"] = painted_material("pw_moss_light", ("#2a4430", "#476a40", "#6e9150"), seed=107, rough=0.95)
    m["pine"] = painted_material("pw_pine", ("#11211f", "#1f3a34", "#325a4b"), seed=108, rough=0.92, style="brush")
    m["pine_light"] = painted_material("pw_pine_light", ("#1b332c", "#30523f", "#4f7650"), seed=109, rough=0.92)
    # paper / fabric
    m["paper"] = painted_material("pw_paper", ("#8f7c5d", "#c9b58d", "#efe2c4"), seed=110, rough=0.94, style="paper")
    m["paper_light"] = painted_material("pw_paper_light", ("#ad9a77", "#dcccaa", "#f4e9d0"), seed=111, rough=0.94, style="paper")
    m["paper_shade"] = painted_material("pw_paper_shade", ("#6f5d44", "#a08a66", "#c8b58d"), seed=112, rough=0.95, style="paper")
    m["rug_teal"] = painted_material("pw_rug_teal", ("#142725", "#244a44", "#3c6a5c"), seed=113, rough=0.95, style="fabric")
    m["rug_rust"] = painted_material("pw_rug_rust", ("#4c201c", "#7c352a", "#a84f3a"), seed=114, rough=0.94, style="fabric")
    m["rug_ochre"] = painted_material("pw_rug_ochre", ("#5a3f20", "#8f6534", "#c08d4b"), seed=115, rough=0.92, style="fabric")
    m["leather"] = painted_material("pw_leather", ("#2f1d15", "#513324", "#744a31"), seed=116, rough=0.78)
    m["rust"] = painted_material("pw_rust", ("#4b1f1a", "#7e3027", "#a84a36"), seed=117, rough=0.82)
    m["ochre"] = painted_material("pw_ochre", ("#664520", "#a6763b", "#d1a25a"), seed=118, rough=0.62, metallic=0.15)
    m["ochre_light"] = painted_material("pw_ochre_light", ("#8a5f2c", "#c69355", "#e3bc7c"), seed=119, rough=0.68, metallic=0.1)
    m["brass"] = painted_material("pw_brass", ("#5d421c", "#9b7132", "#cfa35c"), seed=120, rough=0.42, metallic=0.55)
    m["teal"] = painted_material("pw_teal", ("#12302e", "#214f4a", "#367468"), seed=121, rough=0.85)
    m["teal_dark"] = painted_material("pw_teal_dark", ("#0e2120", "#1a3a36", "#2c554d"), seed=122, rough=0.86)
    m["mist"] = painted_material("pw_mist", ("#35494f", "#566f78", "#7f9aa0"), seed=123, rough=0.85)
    m["blue_book"] = painted_material("pw_blue_book", ("#1c3044", "#2e4c6b", "#476f92"), seed=124, rough=0.78)
    m["moss_book"] = painted_material("pw_moss_book", ("#1b372e", "#2e5a47", "#4b7c60"), seed=125, rough=0.82)
    m["ink"] = painted_material("pw_ink", ("#11161a", "#1c2527", "#2e3838"), seed=126, rough=0.85)
    # cat
    m["cat_orange"] = painted_material("pw_cat_orange", ("#9c4f20", "#cf7c35", "#eaab5d"), seed=127, rough=0.92, style="brush")
    m["cat_dark"] = painted_material("pw_cat_dark", ("#6b3417", "#9d5224", "#c47938"), seed=128, rough=0.92)
    m["cat_cream"] = painted_material("pw_cat_cream", ("#b9a889", "#ddcfb2", "#f4ead4"), seed=129, rough=0.92, style="brush")
    m["pink"] = painted_material("pw_pink", ("#7b3f43", "#b0656a", "#d99898"), seed=130, rough=0.75)
    # glow / glass
    m["glow"] = painted_material("pw_glow", ("#c47427", "#ffb45a", "#ffe2ac"), seed=131, rough=0.4,
                                 emission="#ffb45a", emission_strength=2.8)
    m["glow_shade"] = painted_material("pw_glow_shade", ("#a64c20", "#e08b3c", "#ffc978"), seed=132, rough=0.55,
                                       emission="#ff9b45", emission_strength=1.15)
    m["glow_mist"] = painted_material("pw_glow_mist", ("#3c6d78", "#6fb6c1", "#c9f1ee"), seed=133, rough=0.3,
                                      emission="#6fcfd6", emission_strength=2.2)
    m["glass_dark"] = painted_material("pw_glass_dark", ("#0d1518", "#1b2c31", "#324a50"), seed=134, rough=0.2, metallic=0.15)
    m["ink_liquid"] = plain_material("pw_ink_liquid", "#0d1a24", rough=0.15, metallic=0.1, emission="#12323e", emission_strength=0.4)
    m["coffee"] = plain_material("pw_coffee", "#2c1a10", rough=0.25)
    m["lens"] = plain_material("pw_lens", "#bcd8d8", rough=0.08, metallic=0.0, emission="#9fc8c8", emission_strength=0.15, alpha=0.22)
    m["steam"] = plain_material("pw_steam", "#e9dfca", rough=0.9, emission="#e9dfca", emission_strength=0.25, alpha=0.42)
    m["wax"] = painted_material("pw_wax", ("#8b7350", "#c9b38c", "#e8dcc0"), seed=135, rough=0.6)
    m["flame"] = plain_material("pw_flame", "#ffd98a", rough=0.2, emission="#ffb347", emission_strength=5.0)
    # tiny accents
    m["eye_dark"] = plain_material("pw_eye_dark", "#100d0f", rough=0.12)
    m["iris"] = plain_material("pw_iris", "#f0a13a", rough=0.2, emission="#c46a1a", emission_strength=0.55)
    m["pupil"] = plain_material("pw_pupil", "#070608", rough=0.08)
    m["glint"] = plain_material("pw_glint", "#fff6e2", rough=0.1, emission="#fff6e2", emission_strength=2.0)
    m["mouth"] = plain_material("pw_mouth", "#3a2420", rough=0.7)
    m["whisker"] = plain_material("pw_whisker", "#f4ead4", rough=0.85)
    M.update(m)
    return m


# ------------------------------------------------------------------ helpers
def sheet_grid(name, w, h, nx, nz, mat, loc=(0, 0, 0), rot=(0, 0, 0),
               curl=0.035, edge_drop=0.0, flip=False, uvs_scale=None):
    """Curved sheet in XZ plane facing -Y (front), centered at origin."""
    verts, faces, uvs = [], [], []
    for iz in range(nz + 1):
        v = iz / nz
        for ix in range(nx + 1):
            u = ix / nx
            x = (u - 0.5) * w
            z = (v - 0.5) * h
            y = -curl * math.sin(u * PI) - edge_drop * (1 - v)
            verts.append((x, y, z))
            uvs.append((u, v))
    for iz in range(nz):
        for ix in range(nx):
            a = iz * (nx + 1) + ix
            b = a + 1
            c = a + nx + 2
            d = a + nx + 1
            faces.append((a, d, c, b) if flip else (a, b, c, d))
    ob = mesh_from(name, verts, faces, mat, smooth=True, uvs=uvs)
    ob.location = loc
    ob.rotation_euler = rot
    return ob


def make_book(name, center, size, cover, page_mat, rot=(0, 0, 0), bevel=0.014,
              band_mat=None, parent=None, bands=True, title_plate=True):
    """Painted book: root Empty with beveled cover, page block + spine bands.

    size = (width_x, thickness_y, height_z). Front/spine faces -Y.
    """
    band_mat = band_mat or M["ochre"]
    w, d, h = size
    root = empty(name, center, rot)
    if parent is not None:
        attach(root, parent)
    cover_ob = box(name + "_cover", (w, d, h), (0, 0, 0), cover, bevel=bevel, seg=1)
    attach(cover_ob, root)
    # page block peeks out at top/back
    pages = box(name + "_pages", (w * 0.84, d * 0.96, h * 0.88), (0.0, 0.035 * d, 0.0),
                page_mat, bevel=min(0.008, bevel * 0.6), seg=1)
    attach(pages, root)
    if bands and h > 0.16:
        for k, zz in enumerate((-h * 0.27, h * 0.27)):
            b = box("%s_band%d" % (name, k), (w * 0.93, max(0.014, d * 0.08), h * 0.085),
                    (0.0, -d * 0.5 - 0.006, zz), band_mat, bevel=0.004)
            attach(b, root)
    if title_plate and w > 0.12 and h > 0.24:
        tp = box(name + "_plate", (w * 0.52, max(0.012, d * 0.045), h * 0.2),
                 (0.0, -d * 0.5 - 0.010, h * 0.02), M["paper_shade"], bevel=0.003)
        attach(tp, root)
    return root


def add_book_stack(prefix, center, items, page_mat=None):
    """items = [(w, d, h, cover_mat, yaw, dx, dy)] stacked upward."""
    page_mat = page_mat or M["paper_shade"]
    cx, cy, cz = center
    z = cz
    roots = []
    for i, (w, d, h, cover, yaw, dx, dy) in enumerate(items):
        z += h * 0.5
        root = make_book("%s_%d" % (prefix, i), (cx + dx, cy + dy, z), (w, d, h),
                         cover, page_mat, rot=(0, 0, yaw), bevel=min(0.03, h * 0.22))
        roots.append(root)
        z += h * 0.5 - 0.005
    return roots, z


# ------------------------------------------------------------------ island + deck
def build_island():
    # mossy top terrain (deformed outer rim)
    top = lathe("IslandTerrain", [(0.0, 0.035), (2.55, 0.045), (3.0, 0.065),
                                  (3.45, 0.060), (3.95, 0.030)],
                mat=M["moss"], seg=56, smooth=True)
    for v in top.data.vertices:
        r = math.hypot(v.co.x, v.co.y)
        if r > 2.45:
            a = math.atan2(v.co.y, v.co.x)
            wob = 0.88 + 0.05 * math.sin(3 * a + 0.5) + 0.03 * math.sin(5 * a + 1.3)
            v.co.x *= wob
            v.co.y *= wob
            v.co.z += 0.028 * math.sin(4 * a + r * 2.2) + 0.018 * math.sin(9 * a)
    # rock cliff under terrain
    cliff = lathe("IslandCliff", [(0.0, -2.05), (0.95, -1.92), (1.8, -1.58),
                                  (2.5, -1.05), (3.05, -0.48), (3.55, -0.12),
                                  (3.98, 0.01), (3.9, 0.04), (3.5, 0.02)],
                  mat=M["stone"], seg=56, smooth=True)
    rng = random.Random(44)
    for v in cliff.data.vertices:
        r = math.hypot(v.co.x, v.co.y)
        if r > 0.5:
            a = math.atan2(v.co.y, v.co.x)
            wob = 0.88 + 0.055 * math.sin(3 * a + 0.5) + 0.035 * math.sin(5 * a + 1.3)
            if v.co.z < -0.15:
                wob += 0.035 * math.sin(7 * a + v.co.z * 2.5)
            v.co.x *= wob
            v.co.y *= wob
            v.co.z += 0.07 * math.sin(6 * a + v.co.z * 3.0) * min(1.0, -v.co.z + 0.25)

    # hanging rock chunks underneath
    chunks = [(-1.1, 0.3, -1.65, 0.62, 1.1, 11), (0.8, -0.6, -1.8, 0.75, 1.35, 12),
              (1.5, 0.8, -1.45, 0.55, 0.95, 13), (-0.2, 1.0, -1.75, 0.60, 1.2, 14),
              (-1.9, -0.4, -1.15, 0.45, 0.8, 15), (0.2, 0.2, -2.15, 0.62, 1.15, 16)]
    for i, (x, y, z, s, sz, sd) in enumerate(chunks):
        ico_blob("IslandChunk_%d" % i, s, (x, y, z), M["rock_dark"], subdiv=3,
                 scale=(1.0, 0.9, sz), seed=sd, jitter=0.2)
    # mossy boulders around rim
    rim_rocks = [(-3.25, 1.75, 0.42), (-2.55, 2.45, 0.32), (-0.85, 3.35, 0.36),
                 (0.85, 3.45, 0.30), (2.75, 2.35, 0.38), (3.45, 0.95, 0.30),
                 (3.45, -0.75, 0.34), (2.55, -2.35, 0.28), (-2.95, -0.95, 0.30),
                 (-3.15, 0.35, 0.28), (1.75, 3.15, 0.24), (-1.65, 3.15, 0.24)]
    for i, (x, y, s) in enumerate(rim_rocks):
        ico_blob("RimRock_%d" % i, s, (x, y, 0.06 + s * 0.25),
                 M["rock_dark"] if i % 3 else M["stone"], subdiv=3,
                 scale=(1.25, 0.95, 0.72), seed=30 + i, jitter=0.22,
                 rot=(0, 0, i * 1.3))
        if i % 2 == 0:
            ico_blob("RimMoss_%d" % i, s * 0.82, (x - 0.05, y - 0.04, 0.06 + s * 0.60),
                     M["moss_light"], subdiv=2, scale=(1.15, 0.9, 0.32),
                     seed=50 + i, jitter=0.18)


def build_deck_and_rug():
    deck = lathe("Deck", [(0.0, 0.070), (2.45, 0.070), (2.60, 0.105),
                          (2.62, 0.170), (2.56, 0.235), (2.45, 0.250), (0.0, 0.250)],
                 mat=M["deck"], seg=64, smooth=True)
    # plank seams across deck
    for i, y in enumerate((-2.1, -1.5, -0.9, -0.3, 0.3, 0.9, 1.5, 2.1)):
        half = math.sqrt(max(0.01, 2.45 * 2.45 - y * y)) - 0.12
        if half > 0.2:
            box("DeckSeam_%d" % i, (half * 2.0, 0.026, 0.012), (0.0, y, 0.252),
                M["wood_dark"], bevel=0.003)
    torus("DeckRimBand", 2.575, 0.038, (0, 0, 0.165), M["ochre"], mseg=64, nseg=8)
    for i in range(28):
        a = TAU * i / 28
        sphere("DeckNail_%d" % i, 0.036, (math.cos(a) * 2.44, math.sin(a) * 2.44, 0.252),
               M["brass"], seg=10, rings=6, scale=(1, 1, 0.45))

    # layered painted rug
    lathe("RugBase", [(0, 0.251), (2.15, 0.251), (2.15, 0.262), (0, 0.262)],
          mat=M["rug_teal"], seg=56, smooth=False)
    lathe("RugBandRust", [(0, 0.262), (1.78, 0.262), (1.78, 0.270), (0, 0.270)],
          mat=M["rug_rust"], seg=56, smooth=False)
    lathe("RugFieldOchre", [(0, 0.270), (1.44, 0.270), (1.44, 0.278), (0, 0.278)],
          mat=M["rug_ochre"], seg=56, smooth=False)
    lathe("RugInnerTeal", [(0, 0.278), (0.90, 0.278), (0.90, 0.286), (0, 0.286)],
          mat=M["rug_teal"], seg=48, smooth=False)
    lathe("RugCenterDisc", [(0, 0.286), (0.48, 0.286), (0.48, 0.295), (0, 0.295)],
          mat=M["paper"], seg=40, smooth=False)
    for name, rad, zz, minor, mat in (
            ("RugRingA", 2.13, 0.266, 0.032, "ochre"),
            ("RugRingB", 1.79, 0.274, 0.024, "brass"),
            ("RugRingC", 1.45, 0.282, 0.022, "paper_shade"),
            ("RugRingD", 0.91, 0.290, 0.022, "ochre_light"),
            ("RugRingE", 0.49, 0.298, 0.018, "brass")):
        torus(name, rad, minor, (0, 0, zz), M[mat], mseg=56, nseg=6)
    # 8-point compass star on center medallion
    for i in range(8):
        a = TAU * i / 8
        long_r = 0.44 if i % 2 == 0 else 0.32
        w = 0.075 if i % 2 == 0 else 0.055
        ob = box("RugStar_%d" % i, (long_r, w, 0.020), (0, 0, 0.303), M["rust"] if i % 2 == 0 else M["glow_shade"],
                 bevel=0.005)
        ob.location = (math.cos(a) * long_r * 0.50, math.sin(a) * long_r * 0.50, 0.303)
        ob.rotation_euler = (0, 0, a)
    sphere("RugStarCenter", 0.075, (0, 0, 0.315), M["ochre"], seg=14, rings=8, scale=(1, 1, 0.45))
    # rug fringe tassels
    for i in range(44):
        a = TAU * i / 44 + 0.03
        ob = box("RugTassel_%d" % i, (0.10, 0.036, 0.012),
                 (math.cos(a) * 2.235, math.sin(a) * 2.235, 0.256), M["ochre_light"], bevel=0.002)
        ob.rotation_euler = (0, 0, a)


# ------------------------------------------------------------------ easel + hero book
def build_easel_book():
    root = empty("EaselRoot", (-0.68, 0.64, 0.24), rot=(0, 0, 0.10))
    wd = M["wood_dark"]
    ww = M["wood_warm"]
    # front legs
    for sx in (-1, 1):
        leg = box("EaselLegF%d" % sx, (0.085, 0.095, 2.22), (sx * 0.47, -0.21, 1.16),
                  wd, rot=(0.14, sx * 0.075, 0), bevel=0.026, seg=2)
        attach(leg, root)
        backleg = box("EaselLegB%d" % sx, (0.075, 0.080, 2.42), (sx * 0.40, 0.55, 1.02),
                      ww, rot=(-0.34, sx * 0.06, 0), bevel=0.022, seg=2)
        attach(backleg, root)
        foot = sphere("EaselFoot%d" % sx, 0.095, (sx * 0.47, -0.36, 0.07), M["brass"],
                      seg=14, rings=8, scale=(1, 1, 0.62))
        attach(foot, root)
        bfoot = sphere("EaselBackFoot%d" % sx, 0.078, (sx * 0.40, 0.94, 0.06), M["brass"],
                       seg=12, rings=8, scale=(1, 1, 0.62))
        attach(bfoot, root)
        hinge = torus("EaselHinge%d" % sx, 0.082, 0.024, (sx * 0.58, -0.27, 0.44),
                      M["brass"], rot=(0, PI / 2, 0), mseg=18, nseg=6)
        attach(hinge, root)
    cross = box("EaselCross", (1.16, 0.075, 0.09), (0, -0.26, 0.44), wd, rot=(0.14, 0, 0), bevel=0.022, seg=2)
    attach(cross, root)
    shelf = box("EaselShelf", (1.90, 0.30, 0.095), (0, -0.27, 1.44), ww, rot=(0.15, 0, 0), bevel=0.03, seg=2)
    attach(shelf, root)
    # little brass rail on shelf
    rail = tube("EaselShelfRail", [(-0.86, -0.38, 1.50), (0.86, -0.38, 1.50)], 0.022, M["brass"], radial=6)
    attach(rail, root)

    # slightly crooked book tilt pivot (top leans back toward +Y)
    tilt = empty("EaselBookTilt", (0.0, -0.06, 2.05), rot=(-0.255, 0.015, 0.0), parent=root)
    # leather cover, spine, corner guards
    cv = box("HeroCover", (1.96, 0.075, 1.34), (0, 0.025, 0), M["leather"], bevel=0.032, seg=2)
    attach(cv, tilt)
    sp = box("HeroSpine", (0.105, 0.105, 1.37), (0, 0.045, 0), M["wood_dark"], bevel=0.028, seg=2)
    attach(sp, tilt)
    for sx in (-0.92, 0.92):
        for sz in (-0.60, 0.60):
            cg = box("HeroCorner_%d_%d" % (int(sx * 10), int(sz * 10)), (0.135, 0.098, 0.135),
                     (sx, 0.022, sz), M["ochre"], bevel=0.022, seg=2)
            attach(cg, tilt)
    # page blocks (stepped edges)
    for side, sx in (("L", -1), ("R", 1)):
        for layer in range(3):
            pb = box("HeroPages%s_%d" % (side, layer),
                     (0.82 - layer * 0.012, 0.055, 1.15 - layer * 0.012),
                     (sx * (0.445 + layer * 0.006), -0.035 - layer * 0.010, 0.0),
                     M["paper_shade"] if layer else M["paper"], bevel=0.010)
            attach(pb, tilt)
        # curved top sheet
        nx, nz = 14, 18
        verts, faces, uvs = [], [], []
        for iz in range(nz + 1):
            v = iz / nz
            for ix in range(nx + 1):
                u = ix / nx
                lx = sx * (0.035 + u * 0.82)
                curl = 0.050 * math.sin(u * PI) + 0.024 * (1 - u) ** 2
                ly = -0.088 - curl
                lz = (v - 0.5) * 1.16
                verts.append((lx, ly, lz))
                uvs.append((u * 0.5, v))
        for iz in range(nz):
            for ix in range(nx):
                a = iz * (nx + 1) + ix
                b = a + 1
                c = a + nx + 2
                d = a + nx + 1
                faces.append((a, b, c, d) if side == "R" else (a, d, c, b))
        sheet = mesh_from("HeroPageSheet" + side, verts, faces, M["paper_light"], smooth=True, uvs=uvs)
        attach(sheet, tilt)

        # ink bars following page surface: heading + body lines
        def page_y(u):
            return -0.088 - (0.050 * math.sin(u * PI) + 0.024 * (1 - u) ** 2)
        bars = []
        # heading thick bar + rule
        for (u0, u1, lz, hh, mat) in ((0.14, 0.62, 0.47, 0.050, "ink"),
                                      (0.14, 0.88, 0.405, 0.016, "ochre"),
                                      (0.13, 0.28, 0.345, 0.022, "rust" if side == "L" else "ink")):
            um = (u0 + u1) * 0.5
            b = box("HeroInk%s_%d" % (side, len(bars)), ((u1 - u0) * 0.82, 0.014, hh),
                    (sx * (0.035 + um * 0.82), page_y(um) - 0.010, lz), M[mat], bevel=0.002)
            attach(b, tilt)
            bars.append(b)
        rng = random.Random(700 if side == "L" else 701)
        lines = 10
        for li in range(lines):
            lz = 0.285 - li * 0.075
            if li == 0 and side == "L":
                # short first line after drop cap
                u_start, max_u = 0.29, 0.86
            else:
                u_start, max_u = 0.13, 0.87
            if li >= lines - 2 and side == "R":
                max_u = 0.72  # leave room for wax seal
            u = u_start
            while u < max_u - 0.05:
                wlen = rng.uniform(0.08, 0.20)
                if u + wlen > max_u:
                    wlen = max_u - u
                if wlen < 0.05:
                    break
                um = u + wlen * 0.5
                b = box("HeroInk%s_%d_%d" % (side, li, len(bars)),
                        (wlen * 0.82, 0.013, 0.023),
                        (sx * (0.035 + um * 0.82), page_y(um) - 0.011, lz), M["ink"])
                attach(b, tilt)
                bars.append(b)
                u += wlen + rng.uniform(0.025, 0.055)
        # drop cap / paragraph squiggle / page number
        if side == "L":
            dcap = box("HeroDropCap", (0.10, 0.016, 0.102), (sx * (0.035 + 0.205 * 0.82), page_y(0.205) - 0.012, 0.235),
                       M["rust"], bevel=0.006)
            attach(dcap, tilt)
        else:
            seal = lathe("HeroWaxSeal", [(0, 0), (0.062, 0), (0.070, 0.012), (0.052, 0.028), (0, 0.032)],
                         loc=(0.68, page_y(0.80) - 0.022, -0.455), mat=M["rust"], seg=20,
                         rot=(PI / 2, 0, 0))
            attach(seal, tilt)
            ring = torus("HeroWaxRing", 0.042, 0.009, (0.68, page_y(0.80) - 0.040, -0.455),
                         M["ochre_light"], rot=(PI / 2, 0, 0), mseg=18, nseg=5)
            attach(ring, tilt)
        pnum = box("HeroPageNum" + side, (0.11, 0.012, 0.020),
                   (sx * (0.035 + 0.50 * 0.82), page_y(0.50) - 0.010, -0.525), M["paper_shade"])
        attach(pnum, tilt)
    # ribbon bookmark hanging out of the book
    rib = box("HeroRibbon", (0.075, 0.030, 0.85), (0.10, -0.112, -0.73), M["rust"], rot=(0.12, 0, 0.04), bevel=0.006)
    attach(rib, tilt)
    ribtail = box("HeroRibbonTail", (0.075, 0.17, 0.016), (0.125, -0.205, -1.17), M["rust"], rot=(0.55, 0, 0.06), bevel=0.005)
    attach(ribtail, tilt)


# ------------------------------------------------------------------ bookshelf
def build_bookshelf():
    root = empty("BookshelfRoot", (2.30, 1.72, 0.24), rot=(0.01, 0.035, 0.12))
    root.scale = (1.04, 1.04, 1.04)
    wd, ww = M["wood_dark"], M["wood_warm"]

    def add(ob):
        attach(ob, root)
        return ob

    add(box("ShelfBack", (2.02, 0.10, 2.58), (0, 0.22, 1.34), wd, bevel=0.02, seg=2))
    for sx in (-1, 1):
        add(box("ShelfSide%d" % sx, (0.13, 0.52, 2.64), (sx * 1.0, 0, 1.37), ww, bevel=0.026, seg=2))
        add(cyl("ShelfColumn%d" % sx, 0.058, 2.48, (sx * 1.045, -0.265, 1.44), ww, verts=14, bevel=0.012))
        add(sphere("ShelfColBase%d" % sx, 0.095, (sx * 1.045, -0.265, 0.22), M["brass"], seg=14, rings=8, scale=(1, 1, 0.62)))
        add(sphere("ShelfColCap%d" % sx, 0.10, (sx * 1.045, -0.265, 2.66), M["brass"], seg=14, rings=8, scale=(1, 1, 0.62)))
    shelves = (0.06, 0.63, 1.20, 1.77, 2.34, 2.84)
    for i, sz in enumerate(shelves):
        add(box("ShelfBoard%d" % i, (2.18, 0.56, 0.10), (0, 0.0, sz), ww if i % 2 == 0 else wd, bevel=0.022, seg=2))
    # crooked crown + finials
    crown = add(box("ShelfCrown", (2.26, 0.62, 0.11), (0, 0.01, 2.935), wd, rot=(0, 0.055, 0), bevel=0.03, seg=2))
    add(box("ShelfCrest", (1.10, 0.42, 0.24), (0, 0.04, 3.07), ww, rot=(0, 0.03, 0), bevel=0.04, seg=2))
    add(torus("ShelfCrestRing", 0.13, 0.026, (0, -0.19, 3.07), M["brass"], rot=(PI / 2, 0, 0), mseg=24, nseg=6))
    add(sphere("ShelfCrestGem", 0.065, (0, -0.20, 3.07), M["glow"], seg=12, rings=8))
    for sx in (-1.05, 1.05):
        add(sphere("ShelfFinial%d" % sx, 0.085, (sx, 0.0, 3.02), M["brass"], seg=14, rings=8))

    covers = [M["teal"], M["rust"], M["blue_book"], M["ochre"], M["moss_book"],
              M["mist"], M["leather"], M["ochre_light"], M["teal_dark"]]
    rng = random.Random(20261226)
    book_no = 0
    for i, sz in enumerate(shelves[:-1]):
        top = sz + 0.05
        row_h = shelves[i + 1] - 0.10 - top
        xcur = -0.88
        # leaves gaps for decorations on some shelves
        gap = None
        if i == 0:
            gap = (0.40, 0.92)
        elif i == 2:
            gap = (0.30, 0.92)
        elif i == 3:
            gap = (-0.92, -0.38)
        if gap is not None and gap[0] <= xcur < gap[1]:
            xcur = gap[1]
        while xcur < 0.88:
            if gap is not None and xcur >= gap[0] and xcur < gap[1]:
                xcur = gap[1]
                continue
            w = rng.uniform(0.105, 0.20)
            if xcur + w > (gap[0] if gap is not None and xcur < gap[0] else 0.90):
                if gap is not None and xcur < gap[0]:
                    w = max(0.08, gap[0] - xcur - 0.01)
                else:
                    break
            hh = min(row_h - 0.03, rng.uniform(0.30, 0.46) if i != 2 else rng.uniform(0.26, 0.38))
            dd = rng.uniform(0.28, 0.36)
            yaw = rng.uniform(-0.06, 0.06)
            lean = rng.choice([0.0, 0.0, 0.0, 0.05, -0.06, 0.09])
            make_book("ShelfBook_%d_%02d" % (i, book_no),
                      (xcur + w / 2, -0.04 + rng.uniform(-0.025, 0.025), top + hh / 2),
                      (w, dd, hh), covers[rng.randrange(len(covers))], M["paper_shade"],
                      rot=(0, lean, yaw), bevel=0.013, parent=root,
                      band_mat=M["brass"] if rng.random() < 0.45 else M["ochre_light"])
            xcur += w + rng.uniform(0.012, 0.036)
            book_no += 1
    # decor shelf 0: horizontal stack
    add_book_stack("ShelfFlat", (0.66, -0.04, 0.06 + 0.05), [
        (0.46, 0.34, 0.10, M["teal"], 0.10, 0, 0),
        (0.42, 0.31, 0.09, M["rust"], -0.12, 0.01, 0.01),
    ], page_mat=M["paper_shade"])
    for r in [bpy.data.objects.get("ShelfFlat_%d" % k) for k in range(2)]:
        if r is not None and r.name.startswith("ShelfFlat"):
            attach(r, root)
    # decor shelf 2: globe + stand
    gx, gy, gz = 0.60, -0.05, shelves[2] + 0.05
    add(lathe("ShelfGlobeStand", [(0, 0), (0.13, 0), (0.10, 0.045), (0.04, 0.07), (0.026, 0.20), (0, 0.22)],
              loc=(gx, gy, gz), mat=M["brass"], seg=18))
    add(sphere("ShelfGlobe", 0.155, (gx, gy, gz + 0.34), M["mist"], seg=22, rings=14))
    # painted continents patches on globe
    for k, (ox, oy, oz, sc) in enumerate(((-0.04, -0.13, 0.02, 0.055), (0.06, -0.12, 0.05, 0.045), (-0.01, -0.14, -0.06, 0.05))):
        add(sphere("ShelfGlobeLand%d" % k, sc, (gx + ox, gy + oy, gz + 0.34 + oz), M["ochre"], seg=10, rings=6, scale=(1.1, 0.45, 1.0)))
    add(torus("ShelfGlobeRing", 0.19, 0.018, (gx, gy, gz + 0.34), M["brass"], rot=(0.35, 0.25, 0), mseg=26, nseg=6))
    # decor shelf 3: small lantern
    lx, ly, lz = -0.58, -0.05, shelves[3] + 0.05
    add(cyl("ShelfLanternBase", 0.13, 0.035, (lx, ly, lz + 0.02), M["brass"], verts=16, bevel=0.008))
    add(sphere("ShelfLanternGlass", 0.115, (lx, ly, lz + 0.17), M["glow"], seg=18, rings=10))
    add(lathe("ShelfLanternTop", [(0, 0), (0.14, 0), (0.11, 0.055), (0.035, 0.11), (0, 0.13)],
              loc=(lx, ly, lz + 0.26), mat=M["brass"], seg=16))
    add(torus("ShelfLanternRing", 0.055, 0.014, (lx, ly, lz + 0.42), M["brass"], rot=(PI / 2, 0, 0), mseg=14, nseg=5))
    # shelf top: crock + tiny book stack silhouette
    tz = shelves[-1] + 0.05
    add(lathe("ShelfTopJar", [(0, 0), (0.14, 0), (0.18, 0.10), (0.16, 0.26), (0.09, 0.34), (0.10, 0.38), (0, 0.39)],
              loc=(-0.62, 0.02, tz), mat=M["ochre"], seg=18))
    add(sphere("ShelfTopJarLid", 0.085, (-0.62, 0.02, tz + 0.40), M["wood_dark"], seg=14, rings=8, scale=(1, 1, 0.5)))


# ------------------------------------------------------------------ floor lamp
def build_floor_lamp():
    root = empty("FloorLampRoot", (-2.82, 0.58, 0.24))
    brass, wd = M["brass"], M["wood_dark"]

    def add(ob):
        attach(ob, root)
        return ob

    add(lathe("LampBase", [(0, 0), (0.34, 0), (0.39, 0.04), (0.36, 0.08), (0.22, 0.11), (0.10, 0.14), (0.06, 0.24), (0, 0.24)],
              mat=brass, seg=24))
    for k in range(3):
        a = TAU * k / 3 + 0.5
        add(tube("LampFoot%d" % k, [(math.cos(a) * 0.12, math.sin(a) * 0.12, 0.08),
                                    (math.cos(a) * 0.32, math.sin(a) * 0.32, 0.055),
                                    (math.cos(a) * 0.42, math.sin(a) * 0.42, 0.025)],
                 0.032, brass, radial=6, radii=[1.2, 1.0, 0.8]))
    # crooked stem
    add(tube("LampStem", [(0, 0, 0.20), (0.05, 0.02, 0.95), (-0.035, 0.0, 1.72),
                          (0.0, 0.0, 2.16), (0.16, -0.02, 2.36), (0.48, -0.03, 2.42), (0.62, -0.02, 2.34)],
             0.042, brass, radial=8, radii=[1.05, 1.0, 0.95, 0.9, 0.85, 0.8, 0.75]))
    for k, zz in enumerate((0.55, 1.15, 1.72)):
        ox = 0.025 if k == 0 else (-0.02 if k == 1 else 0.0)
        add(torus("LampKnob%d" % k, 0.065, 0.024, (ox, 0.0, zz), brass, mseg=18, nseg=6))
    # petal shade
    sh_origin = Vector((0.62, -0.02, 2.30))
    prof = [(0.44, 0.0), (0.47, 0.045), (0.37, 0.17), (0.20, 0.285), (0.06, 0.345)]
    shade = lathe("LampShade", prof, loc=tuple(sh_origin), mat=M["glow_shade"], seg=32, smooth=True)
    for v in shade.data.vertices:
        r = math.hypot(v.co.x, v.co.y)
        if r > 0.05:
            a = math.atan2(v.co.y, v.co.x)
            f = 1.0 + 0.055 * math.cos(8 * a) * (1.0 - v.co.z / 0.36)
            v.co.x *= f
            v.co.y *= f
            v.co.z += 0.022 * math.cos(8 * a) * (1.0 - v.co.z / 0.36)
    attach(shade, root)
    # rim + ribs + finial + bulb + chain
    add(torus("LampShadeRim", 0.445, 0.022, tuple(sh_origin + Vector((0, 0, 0.01))), brass, mseg=28, nseg=6))
    for k in range(8):
        a = TAU * k / 8
        pts = [tuple(sh_origin + Vector((math.cos(a) * 0.06, math.sin(a) * 0.06, 0.34))),
               tuple(sh_origin + Vector((math.cos(a) * 0.24, math.sin(a) * 0.24, 0.25))),
               tuple(sh_origin + Vector((math.cos(a) * 0.42, math.sin(a) * 0.42, 0.10))),
               tuple(sh_origin + Vector((math.cos(a) * 0.455, math.sin(a) * 0.455, 0.015)))]
        add(tube("LampShadeRib%d" % k, pts, 0.012, brass, radial=5))
    add(sphere("LampFinial", 0.065, tuple(sh_origin + Vector((0, 0, 0.37))), brass, seg=12, rings=8, scale=(1, 1, 0.8)))
    add(sphere("LampBulb", 0.115, tuple(sh_origin + Vector((0, 0, 0.06))), M["glow"], seg=16, rings=10))
    add(tube("LampChain", [(sh_origin.x - 0.18, sh_origin.y - 0.10, sh_origin.z + 0.10),
                            (sh_origin.x - 0.19, sh_origin.y - 0.11, sh_origin.z - 0.22)], 0.010, brass, radial=4))
    add(sphere("LampChainBead", 0.032, (sh_origin.x - 0.19, sh_origin.y - 0.11, sh_origin.z - 0.26), brass, seg=10, rings=6))


# ------------------------------------------------------------------ scholar cat
def build_scholar_cat():
    cx, cy, cz = 1.55, -0.55, 0.24
    root = empty("CatRoot", (cx, cy, cz), rot=(0, 0, -0.11))
    orange, cream, teal, rust, ochre = M["cat_orange"], M["cat_cream"], M["teal"], M["rust"], M["ochre"]
    dark = M["cat_dark"]

    def add(ob):
        attach(ob, root)
        return ob

    # round deck cushion
    add(lathe("CatCushion", [(0, 0.015), (0.78, 0.015), (0.89, 0.06), (0.88, 0.14),
                             (0.78, 0.20), (0.48, 0.225), (0, 0.23)], mat=rust, seg=28, scale=(1.0, 0.95, 1)))
    add(torus("CatCushionTrim", 0.82, 0.030, (0, 0, 0.17), ochre, mseg=28, nseg=6, scale=(1, 0.95, 1)))
    z0 = 0.18
    # torso (pear shape)
    torso_prof = [(0, z0), (0.36, z0), (0.50, z0 + 0.14), (0.55, z0 + 0.40),
                  (0.50, z0 + 0.68), (0.40, z0 + 0.94), (0.28, z0 + 1.10), (0, z0 + 1.16)]
    add(lathe("CatTorso", torso_prof, mat=orange, seg=36, smooth=True, scale=(1.0, 0.85, 1.0)))
    # cream chest/belly patch
    add(sphere("CatBelly", 0.33, (0, -0.30, z0 + 0.62), cream, seg=28, rings=16, scale=(0.86, 0.42, 1.18)))
    for k in range(3):
        add(sphere("CatRuff%d" % k, 0.22 - k * 0.035, (0, -0.40, z0 + 1.00 - k * 0.085), cream,
                   seg=20, rings=12, scale=(1.12 - k * 0.10, 0.40, 0.55)))
    # teal scholar coat panels + lapels + buttons
    for sx in (-1, 1):
        add(sphere("CatCoat%d" % sx, 0.43, (sx * 0.29, -0.04, z0 + 0.66), teal,
                   seg=24, rings=14, scale=(0.54, 0.86, 1.02)))
        pts = [(sx * 0.26, -0.35, z0 + 1.08), (sx * 0.32, -0.42, z0 + 0.88),
               (sx * 0.34, -0.43, z0 + 0.62), (sx * 0.29, -0.38, z0 + 0.32)]
        add(tube("CatLapel%d" % sx, pts, 0.028, ochre, radial=6, radii=[0.6, 1.0, 1.0, 0.75]))
        for b in range(3):
            add(sphere("CatButton%d_%d" % (sx, b), 0.033, (sx * 0.16, -0.435, z0 + 0.60 - b * 0.155),
                       M["brass"], seg=10, rings=6, scale=(1, 0.45, 1)))
    add(tube("CatWatchChain", [(-0.15, -0.44, z0 + 0.54), (0.0, -0.48, z0 + 0.44), (0.17, -0.43, z0 + 0.38)],
             0.013, M["brass"], radial=5))
    add(torus("CatWatch", 0.065, 0.016, (0.19, -0.435, z0 + 0.33), M["brass"], rot=(PI / 2, 0, 0), mseg=16, nseg=5))
    add(cyl("CatWatchFace", 0.052, 0.014, (0.19, -0.452, z0 + 0.33), M["paper_light"], verts=14, rot=(PI / 2, 0, 0)))
    # arms + paws resting on a small open book in lap
    for sx in (-1, 1):
        pts = [(sx * 0.36, -0.02, z0 + 0.84), (sx * 0.53, -0.20, z0 + 0.68),
               (sx * 0.49, -0.44, z0 + 0.50), (sx * 0.40, -0.54, z0 + 0.44)]
        add(tube("CatArm%d" % sx, pts, 0.145, teal, radial=10, radii=[1.15, 1.0, 0.95, 0.82]))
        add(sphere("CatPaw%d" % sx, 0.15, (sx * 0.36, -0.58, z0 + 0.42), cream,
                   seg=20, rings=12, scale=(1.05, 1.18, 0.84)))
        for t in (-1, 0, 1):
            add(sphere("CatToe%d_%d" % (sx, t), 0.048, (sx * 0.36 + t * 0.072, -0.71, z0 + 0.40), cream,
                       seg=10, rings=6, scale=(1.0, 1.1, 0.9)))
        add(torus("CatCuff%d" % sx, 0.145, 0.035, (sx * 0.42, -0.51, z0 + 0.46), ochre,
                  rot=(1.05, 0, sx * 0.18), mseg=18, nseg=6))
    # mini open book in lap
    mb = empty("CatMiniBook", (0.0, -0.56, z0 + 0.36), rot=(-0.42, 0, 0.02), parent=root)
    c1 = box("CatBookCover", (0.74, 0.50, 0.05), (0, 0, 0), M["leather"], bevel=0.016, seg=1)
    attach(c1, mb)
    for sx in (-1, 1):
        pg = box("CatBookPages%d" % sx, (0.33, 0.44, 0.055), (sx * 0.17, 0, 0.022), M["paper_light"],
                 rot=(0, sx * 0.14, 0), bevel=0.010)
        attach(pg, mb)
        for li in range(4):
            ln = box("CatBookLine%d_%d" % (sx, li), (0.20 - (li % 2) * 0.04, 0.014, 0.012),
                     (sx * 0.17, -0.13 + li * 0.075, 0.058), M["ink"])
            attach(ln, mb)
    # rust scarf with ochre fold + hanging tails
    add(torus("CatScarf", 0.315, 0.095, (0, -0.02, z0 + 1.18), rust, mseg=28, nseg=10, scale=(1.0, 0.92, 0.95)))
    add(torus("CatScarfFold", 0.322, 0.044, (0, -0.02, z0 + 1.26), ochre, mseg=28, nseg=6, scale=(1.0, 0.93, 0.9)))
    add(sphere("CatScarfKnot", 0.12, (-0.08, -0.42, z0 + 1.12), rust, seg=16, rings=10, scale=(1.0, 0.78, 1.0)))
    add(box("CatScarfTailA", (0.17, 0.095, 0.50), (-0.17, -0.43, z0 + 0.84), rust, rot=(0.25, 0.26, -0.14), bevel=0.028, seg=1))
    add(box("CatScarfTailB", (0.15, 0.085, 0.40), (-0.29, -0.40, z0 + 0.92), ochre, rot=(0.35, 0.42, -0.28), bevel=0.024, seg=1))
    for k in range(5):
        fr = box("CatScarfFringe%d" % k, (0.022, 0.030, 0.13), (-0.10 - k * 0.045, -0.50 + k * 0.012, z0 + 0.55), rust,
                 rot=(0.25, 0.26, -0.14))
        attach(fr, root)
    # tail curling low around left side of the cushion (slimmer, painted orange with cream tip)
    tail_pts = [(-0.26, 0.22, z0 + 0.02), (-0.60, 0.31, z0 + 0.00), (-0.89, 0.19, z0 + 0.06),
                (-1.02, -0.03, z0 + 0.20), (-0.96, -0.25, z0 + 0.39), (-0.82, -0.40, z0 + 0.54)]
    add(tube("CatTail", tail_pts, 0.115, orange, radial=12, radii=[1.25, 1.12, 1.02, 0.9, 0.74, 0.5]))
    add(sphere("CatTailTip", 0.078, tail_pts[-1], cream, seg=16, rings=10))

    # ---------------- head pivot
    head = empty("CatHead", (0.0, -0.02, z0 + 1.66), parent=root)

    def H(ob):
        attach(ob, head)
        return ob

    # skull + cheeks
    H(sphere("CatSkull", 0.55, (0, 0, 0), orange, seg=40, rings=22, scale=(1.06, 0.94, 0.92)))
    for sx in (-1, 1):
        for k in range(3):
            H(sphere("CatCheek%d_%d" % (sx, k), 0.13 - k * 0.015,
                     (sx * (0.45 - k * 0.02), -0.20 + k * 0.05, -0.11 - k * 0.075), orange,
                     seg=14, rings=8, scale=(1.0, 0.85, 0.65)))
        # ears
        ear = lathe("CatEar%d" % sx, [(0, 0), (0.25, 0), (0.21, 0.14), (0.12, 0.40), (0, 0.64)],
                    loc=(sx * 0.34, 0.06, 0.30), mat=orange, seg=12, smooth=False, scale=(1, 0.62, 1))
        H(ear)
        H(lathe("CatEarInner%d" % sx, [(0, 0), (0.15, 0), (0.11, 0.14), (0.05, 0.33), (0, 0.46)],
                loc=(sx * 0.34, -0.075, 0.34), mat=M["pink"], seg=10, smooth=False, scale=(1, 0.45, 1)))
        for k in range(2):
            H(tube("CatEarTuft%d_%d" % (sx, k), [(sx * (0.34 + (k - 0.5) * 0.05), 0.02, 0.77),
                                                 (sx * (0.36 + (k - 0.5) * 0.08), 0.0, 0.92 + k * 0.03)],
                   0.018, cream, radial=5, radii=[1.1, 0.15]))
        # cheek stripes
        for k in range(2):
            H(sphere("CatCheekStripe%d_%d" % (sx, k), 0.06, (sx * 0.45, -0.22, -0.0 - k * 0.11), dark,
                     seg=10, rings=6, scale=(0.9, 0.5, 1.35)))
    # muzzle, chin, nose, mouth
    for sx in (-1, 1):
        H(sphere("CatMuzzle%d" % sx, 0.195, (sx * 0.14, -0.41, -0.13), cream, seg=22, rings=12, scale=(1.05, 0.82, 0.86)))
        for k in range(3):
            H(sphere("CatWhiskerDot%d_%d" % (sx, k), 0.018, (sx * (0.16 + k * 0.035), -0.555 + k * 0.012, -0.105 - k * 0.035),
                     M["mouth"], seg=6, rings=4))
    H(sphere("CatChin", 0.15, (0, -0.40, -0.29), cream, seg=20, rings=12, scale=(1.15, 0.78, 0.76)))
    H(sphere("CatNose", 0.062, (0, -0.598, -0.065), M["pink"], seg=16, rings=10, scale=(1.15, 0.72, 0.82)))
    H(tube("CatPhiltrum", [(0, -0.585, -0.10), (0, -0.575, -0.17)], 0.012, M["mouth"], radial=5))
    for sx in (-1, 1):
        H(tube("CatMouth%d" % sx, [(0, -0.575, -0.17), (sx * 0.055, -0.565, -0.205), (sx * 0.115, -0.545, -0.185)],
               0.012, M["mouth"], radial=5))
        for j, wz in enumerate((-0.09, -0.16, -0.23)):
            p0 = (sx * 0.36, -0.47, wz)
            p1 = (sx * 0.66, -0.50, wz + 0.02 + j * 0.02)
            p2 = (sx * 0.94, -0.43, wz + 0.07 + j * 0.05)
            H(tube("CatWhisker%d_%d" % (sx, j), [p0, p1, p2], 0.011, M["whisker"], radial=4, radii=[1.0, 0.65, 0.15]))
        for j in range(2):
            H(tube("CatBrow%d_%d" % (sx, j), [(sx * 0.20, -0.42, 0.31), (sx * 0.28, -0.46, 0.43 + 0.04 * j),
                                               (sx * 0.35, -0.43, 0.51 + 0.05 * j)],
                   0.010, M["whisker"], radial=4, radii=[1.0, 0.6, 0.12]))
    # forehead stripes
    for i, sx in enumerate((-0.16, 0.0, 0.16)):
        H(sphere("CatStripe%d" % i, 0.072, (sx, -0.34, 0.40 - abs(sx) * 0.42), dark,
                 seg=10, rings=6, scale=(0.55 + (i == 1) * 0.1, 0.45, 1.45)))
    # eyes (dark glossy orb + amber iris + pupil + glint)
    for sx in (-1, 1):
        ex = sx * 0.215
        H(sphere("CatEye%d" % sx, 0.105, (ex, -0.44, 0.07), M["eye_dark"], seg=18, rings=10, scale=(1.0, 0.72, 1.05)))
        H(sphere("CatIris%d" % sx, 0.070, (ex, -0.502, 0.067), M["iris"], seg=16, rings=10, scale=(1.0, 0.40, 1.02)))
        H(sphere("CatPupil%d" % sx, 0.038, (ex, -0.522, 0.067), M["pupil"], seg=14, rings=8, scale=(0.72, 0.30, 1.25)))
        H(sphere("CatGlint%d" % sx, 0.018, (ex + 0.026, -0.538, 0.102), M["glint"], seg=8, rings=5))
        H(sphere("CatGlint2%d" % sx, 0.009, (ex - 0.02, -0.539, 0.043), M["glint"], seg=6, rings=4))
        # round glasses
        H(torus("CatGlasses%d" % sx, 0.165, 0.024, (ex, -0.532, 0.072), M["glass_dark"], rot=(PI / 2, 0, 0), mseg=28, nseg=6))
        H(torus("CatGlassesRim%d" % sx, 0.190, 0.011, (ex, -0.525, 0.072), M["ochre"], rot=(PI / 2, 0, 0), mseg=28, nseg=5))
        lens = cyl("CatLens%d" % sx, 0.152, 0.010, (ex, -0.522, 0.072), M["lens"], verts=24, rot=(PI / 2, 0, 0))
        H(lens)
        H(tube("CatTemple%d" % sx, [(sx * 0.37, -0.52, 0.085), (sx * 0.53, -0.25, 0.09), (sx * 0.56, 0.10, 0.06)],
               0.018, M["glass_dark"], radial=5))
        H(sphere("CatGlassesJoint%d" % sx, 0.034, (sx * 0.37, -0.52, 0.085), M["brass"], seg=10, rings=6))
    H(tube("CatBridge", [(-0.062, -0.545, 0.10), (0.0, -0.59, 0.125), (0.062, -0.545, 0.10)],
           0.022, M["glass_dark"], radial=5))
    # scholar tam (soft teal beret + ochre band + tassel)
    H(lathe("CatCap", [(0, 0), (0.34, 0), (0.41, 0.055), (0.39, 0.13), (0.28, 0.20),
                       (0.14, 0.235), (0, 0.24)],
            loc=(0, 0.11, 0.44), mat=teal, seg=26, smooth=True, rot=(-0.12, 0.07, 0)))
    H(torus("CatCapBand", 0.355, 0.028, (0, 0.11, 0.47), ochre, mseg=26, nseg=6, rot=(-0.12, 0.07, 0)))
    H(torus("CatCapBand2", 0.385, 0.014, (0, 0.11, 0.50), M["teal_dark"], mseg=26, nseg=5, rot=(-0.12, 0.07, 0)))
    H(sphere("CatCapButton", 0.042, (0.0, 0.11, 0.675), ochre, seg=10, rings=6))
    H(tube("CatCapTassel", [(0.0, 0.11, 0.675), (0.30, 0.05, 0.67), (0.43, -0.10, 0.55), (0.47, -0.19, 0.44)],
           0.018, ochre, radial=5))
    H(sphere("CatCapTasselBead", 0.048, (0.47, -0.19, 0.42), ochre, seg=10, rings=6))
    H(tube("CatCapTasselFringe", [(0.47, -0.19, 0.40), (0.49, -0.20, 0.27)], 0.042, ochre, radial=6, radii=[0.7, 1.0]))


# ------------------------------------------------------------------ floating quill
def build_quill():
    pivot = empty("QuillPivot", (0.22, -1.10, 2.56), rot=(math.radians(-10), math.radians(20), math.radians(-12)))
    pivot.scale = (0.58, 0.58, 0.58)
    cream, ochre = M["paper_light"], M["ochre_light"]

    def add(ob):
        attach(ob, pivot)
        return ob

    add(tube("QuillShaft", [(0, 0, -1.05), (0, 0, 0.05), (0.03, 0, 1.0), (0.07, 0, 1.90)],
             0.028, M["bone"] if "bone" in M else cream, radial=8, radii=[0.35, 0.78, 0.85, 0.16]))
    # nib + brass ferrule
    add(lathe("QuillNib", [(0, 0), (0.045, 0.05), (0.060, 0.16), (0.050, 0.24), (0, 0.26)],
              loc=(0, 0, -1.30), mat=M["glass_dark"], seg=10, smooth=True))
    add(cyl("QuillBand", 0.060, 0.075, (0, 0, 0.27), M["brass"], verts=14, bevel=0.012))
    add(sphere("QuillInkDrop", 0.052, (0.0, -0.02, -1.42), M["glow"], seg=10, rings=6, scale=(0.85, 0.85, 1.25)))

    # feather vanes (two-tone painted)
    def vane(side, mat):
        nu, nv = 8, 22
        verts, faces, uvs = [], [], []
        for iv in range(nv + 1):
            t = iv / nv
            zc = 0.34 + t * 1.52
            w = (math.sin(min(1.0, t * 1.12) * PI) ** 0.62) * 0.35 * (1.0 - 0.22 * t)
            # feather notches
            w *= (1.0 - 0.38 * math.exp(-((t - 0.40) / 0.028) ** 2)
                  - 0.30 * math.exp(-((t - 0.67) / 0.024) ** 2))
            for iu in range(nu + 1):
                u = iu / nu
                x = side * (0.020 + u * w)
                y = -0.110 * u * u + 0.02 * math.sin(t * PI) - 0.055 * t
                z = zc - u * 0.22 * (1 - 0.40 * t) + 0.018 * math.sin(u * 9.0 + t * 2.0)
                verts.append((x, y, z))
                uvs.append((u, t))
        for iv in range(nv):
            for iu in range(nu):
                a = iv * (nu + 1) + iu
                b = a + 1
                c = a + nu + 2
                d = a + nu + 1
                faces.append((a, b, c, d) if side > 0 else (a, d, c, b))
        return add(mesh_from("QuillVane%d" % side, verts, faces, mat, smooth=True, uvs=uvs))

    vane(1, ochre)
    vane(-1, cream)
    # barb ridges along both vanes
    for side in (-1, 1):
        for k in range(6):
            t = 0.10 + k * 0.13
            zc = 0.34 + t * 1.52
            w = (math.sin(min(1.0, t * 1.12) * PI) ** 0.62) * 0.35 * (1.0 - 0.22 * t)
            w *= (1.0 - 0.38 * math.exp(-((t - 0.40) / 0.028) ** 2)
                  - 0.30 * math.exp(-((t - 0.67) / 0.024) ** 2))
            pts = []
            for s in range(4):
                u = s / 3.0
                pts.append((side * (0.025 + u * w), -0.110 * u * u - 0.055 * t - 0.008,
                            zc - u * 0.22 * (1 - 0.40 * t) + 0.020))
            add(tube("QuillBarb%d_%d" % (side + 1, k), pts, 0.009,
                     ochre if side < 0 else cream, radial=4, radii=[1.0, 0.9, 0.75, 0.3]))


# ------------------------------------------------------------------ desk props
def build_desk_props():
    # --- mug + steam (front center-left)
    mx, my, mz = -0.55, -1.52, 0.25
    lathe("MugBody", [(0, 0), (0.16, 0), (0.185, 0.04), (0.205, 0.22), (0.195, 0.40),
                      (0.175, 0.46), (0.155, 0.46), (0.172, 0.39), (0.180, 0.06), (0, 0.05)],
          loc=(mx, my, mz), mat=M["paper_light"], seg=24, smooth=True)
    torus("MugBandTop", 0.192, 0.022, (mx, my, mz + 0.40), M["ochre"], mseg=24, nseg=6)
    torus("MugBandLow", 0.19, 0.018, (mx, my, mz + 0.17), M["rust"], mseg=24, nseg=6)
    cyl("MugCoffee", 0.165, 0.02, (mx, my, mz + 0.43), M["coffee"], verts=24)
    tube("MugHandle", [(mx + 0.17, my, mz + 0.34), (mx + 0.33, my, mz + 0.32),
                       (mx + 0.36, my, mz + 0.22), (mx + 0.31, my, mz + 0.12), (mx + 0.16, my, mz + 0.13)],
         0.034, M["paper_light"], radial=8)
    # painted steam curls
    for k, (ox, hgt, sway) in enumerate(((-0.05, 0.56, 0.07), (0.04, 0.70, -0.06), (0.00, 0.46, 0.04))):
        pts = [(mx + ox, my, mz + 0.49 + i * hgt / 6.0) for i in range(7)]
        pts = [(p[0] + math.sin(i * 1.2 + k * 1.7) * sway * (i / 6.0), p[1] - 0.02 * math.sin(i * 1.1 + k), p[2])
               for i, p in enumerate(pts)]
        tube("MugSteam%d" % k, pts, 0.022, M["steam"], radial=5, radii=[0.55, 0.9, 1.0, 0.95, 0.82, 0.62, 0.25])

    # --- book stack left-front + scroll
    stack_items = [
        (0.98, 0.70, 0.17, M["teal"], 0.10, 0.0, 0.0),
        (0.90, 0.64, 0.145, M["rust"], -0.16, 0.015, 0.01),
        (0.82, 0.58, 0.135, M["blue_book"], 0.22, -0.01, 0.0),
        (0.74, 0.52, 0.125, M["ochre"], -0.08, 0.02, -0.01),
        (0.66, 0.46, 0.115, M["moss_book"], 0.31, 0.0, 0.01),
    ]
    roots, ztop = add_book_stack("StackBook", (-1.82, -1.18, 0.25), stack_items)
    sc_z = ztop + 0.105
    tube("StackScroll", [(-2.23, -1.16, sc_z), (-2.05, -1.17, sc_z + 0.015), (-1.55, -1.17, sc_z + 0.015),
                          (-1.38, -1.15, sc_z)],
         0.105, M["paper_light"], radial=12)
    for ox in (-2.12, -1.50):
        torus("StackScrollBand_%d" % int(abs(ox) * 100), 0.108, 0.020, (ox, -1.17, sc_z + 0.01), M["rust"],
              rot=(0, PI / 2, 0), mseg=16, nseg=5)
    # scroll end curl
    cyl("StackScrollCap", 0.088, 0.012, (-2.235, -1.16, sc_z), M["paper_shade"], verts=14, rot=(0, PI / 2, 0))

    # --- ink bottle (front center)
    ix, iy, iz = 0.64, -1.30, 0.25
    lathe("InkBottle", [(0, 0), (0.19, 0), (0.235, 0.04), (0.23, 0.19), (0.21, 0.25),
                        (0.12, 0.31), (0.10, 0.38), (0.14, 0.40), (0.14, 0.45), (0, 0.45)],
          loc=(ix, iy, iz), mat=M["glass_dark"], seg=24, smooth=True)
    cyl("InkBottleLiquid", 0.195, 0.10, (ix, iy, iz + 0.12), M["ink_liquid"], verts=20)
    cyl("InkBottleLid", 0.155, 0.075, (ix, iy, iz + 0.485), M["brass"], verts=20, bevel=0.018)
    sphere("InkBottleLidTop", 0.058, (ix, iy, iz + 0.535), M["brass"], seg=14, rings=8, scale=(1, 1, 0.55))
    torus("InkBottleRing", 0.145, 0.018, (ix, iy, iz + 0.415), M["brass"], mseg=22, nseg=6)
    box("InkBottleLabel", (0.24, 0.016, 0.15), (ix, iy - 0.225, iz + 0.18), M["paper"], bevel=0.004)
    box("InkBottleLabelLine", (0.14, 0.012, 0.022), (ix, iy - 0.236, iz + 0.20), M["ink"])
    box("InkBottleLabelLine2", (0.10, 0.012, 0.018), (ix - 0.015, iy - 0.236, iz + 0.155), M["rust"])

    # --- envelope + wax seal (front left of center)
    ex, ey, ez = -1.05, -2.02, 0.262
    env_root = empty("EnvelopeRoot", (ex, ey, ez), rot=(0, 0, 0.16))
    eb = box("Envelope", (0.88, 0.56, 0.024), (0, 0, 0), M["paper"], bevel=0.010, seg=1)
    attach(eb, env_root)
    flap_verts = [(-0.43, 0.27, 0.018), (0.43, 0.27, 0.018), (0.0, 0.02, 0.055)]
    flap = mesh_from("EnvelopeFlap", flap_verts, [(0, 1, 2)], M["paper_shade"], smooth=False)
    attach(flap, env_root)
    seal = lathe("WaxSeal", [(0, 0), (0.085, 0), (0.095, 0.016), (0.078, 0.032), (0, 0.036)],
                 loc=(0.02, 0.015, 0.050), mat=M["rust"], seg=20, smooth=True)
    attach(seal, env_root)
    seal_ring = torus("WaxSealRing", 0.058, 0.010, (0.02, 0.015, 0.090), M["ochre_light"], mseg=18, nseg=5)
    attach(seal_ring, env_root)

    # --- loose parchment sheets with ink dashes
    sheets = [(-1.45, -2.00, 0.38), (-0.20, -2.08, -0.22), (0.15, -1.85, 0.10)]
    for si, (sx, sy, rz) in enumerate(sheets):
        sroot = empty("LooseSheetRoot%d" % si, (sx, sy, 0.266), rot=(0, 0, rz))
        grid = sheet_grid("LooseSheet%d" % si, 0.56, 0.72, 6, 8, M["paper"], curl=0.010, edge_drop=0.0)
        grid.rotation_euler = (PI / 2, 0, 0)
        grid.location = (0, 0, 0.012)
        attach(grid, sroot)
        rng = random.Random(800 + si)
        for li in range(5):
            ln = box("LooseSheetLine%d_%d" % (si, li), (rng.uniform(0.26, 0.40), 0.018, 0.008),
                     (rng.uniform(-0.02, 0.03), 0.20 - li * 0.085, 0.024), M["ink"])
            attach(ln, sroot)
        if si == 0:
            wax = lathe("LooseSheetSeal", [(0, 0), (0.05, 0), (0.058, 0.012), (0.04, 0.024), (0, 0.028)],
                        loc=(0.14, -0.25, 0.022), mat=M["rust"], seg=16)
            attach(wax, sroot)

    # --- magnifying glass (front right)
    mgx, mgy = 1.10, -1.92
    torus("MagnifierFrame", 0.17, 0.028, (mgx, mgy, 0.30), M["brass"], mseg=24, nseg=7)
    cyl("MagnifierLens", 0.16, 0.014, (mgx, mgy, 0.292), M["lens"], verts=24)
    tube("MagnifierHandle", [(mgx + 0.14, mgy - 0.10, 0.30), (mgx + 0.42, mgy - 0.31, 0.30)],
         0.034, M["wood_dark"], radial=8, radii=[0.8, 1.05])
    torus("MagnifierHandleEnd", 0.036, 0.014, (mgx + 0.44, mgy - 0.325, 0.30), M["brass"], mseg=14, nseg=5)

    # --- candle (left deck)
    cx, cy, cz = -2.35, -0.42, 0.25
    lathe("CandleSaucer", [(0, 0), (0.18, 0), (0.20, 0.025), (0.17, 0.05), (0.10, 0.055), (0, 0.05)],
          loc=(cx, cy, cz), mat=M["brass"], seg=20)
    lathe("CandleWax", [(0, 0), (0.095, 0), (0.10, 0.06), (0.085, 0.30), (0.075, 0.35), (0.045, 0.36), (0, 0.345)],
          loc=(cx, cy, cz + 0.05), mat=M["wax"], seg=16, smooth=True)
    for k, (ox, oy, hh) in enumerate(((0.07, -0.03, 0.16), (-0.06, -0.05, 0.10), (0.02, 0.075, 0.12))):
        sphere("CandleDrip%d" % k, 0.028, (cx + ox, cy + oy, cz + 0.05 + 0.32 - hh + 0.08), M["wax"],
               seg=8, rings=5, scale=(0.75, 0.75, 1.8))
    sphere("CandleFlame", 0.052, (cx, cy, cz + 0.05 + 0.43), M["flame"], seg=12, rings=8, scale=(0.85, 0.85, 1.8))
    tube("CandleWick", [(cx, cy, cz + 0.05 + 0.34), (cx, cy, cz + 0.05 + 0.40)], 0.008, M["ink"], radial=4)

    # --- single fallen book near right-front edge
    make_book("LooseBook", (2.05, -1.28, 0.25 + 0.075), (0.72, 0.52, 0.15), M["moss_book"], M["paper_shade"],
              rot=(0, 0, -0.42), bevel=0.026)


# ------------------------------------------------------------------ pines, stones, vines, flowers
def pine(name, x, y, scale=1.0, seed=0, lantern=False):
    rng = random.Random(seed)
    base_z = 0.07
    # trunk
    trunk = tube(name + "_Trunk", [(x, y, base_z), (x + 0.04 * scale, y + 0.02 * scale, base_z + 0.75 * scale),
                                    (x - 0.05 * scale, y, base_z + 1.75 * scale),
                                    (x + 0.03 * scale, y + 0.02 * scale, base_z + 2.45 * scale)],
                 0.15 * scale, M["wood_dark"], radial=8, radii=[1.35, 0.95, 0.65, 0.25])
    tiers = 4
    for k in range(tiers):
        t = k / (tiers - 1)
        rr = (1.10 - 0.75 * t) * scale * rng.uniform(0.94, 1.05)
        zc = base_z + (0.68 + t * 1.62) * scale
        hh = (0.74 - 0.20 * t) * scale
        prof = [(0.0, 0.0), (rr * 0.72, 0.02 * scale), (rr, 0.20 * scale),
                (rr * 0.66, 0.48 * scale), (rr * 0.30, 0.86 * scale), (0.0, hh)]
        ob = lathe("%s_Tier%d" % (name, k), prof, loc=(x + rng.uniform(-0.04, 0.04), y + rng.uniform(-0.04, 0.04), zc),
                   mat=M["pine_light"] if k % 2 == 0 else M["pine"], seg=24, smooth=True)
        for v in ob.data.vertices:
            d = math.hypot(v.co.x, v.co.y)
            if d > 0.04:
                a = math.atan2(v.co.y, v.co.x)
                f = 1.0 + 0.15 * math.sin(a * 7 + k * 1.7 + seed) + 0.07 * math.sin(a * 13 + v.co.z * 6)
                v.co.x *= f
                v.co.y *= f
                v.co.z += 0.04 * math.sin(a * 5 + seed) * (0.5 + 0.5 * math.sin(v.co.z * 6))
    if lantern:
        lx, ly, lz = x + 0.86 * scale, y - 0.45 * scale, base_z + 1.42 * scale
        tube(name + "_LanternCord", [(x + 0.42 * scale, y + 0.05, base_z + 1.75 * scale),
                                      (lx, ly, lz + 0.15)], 0.012, M["brass"], radial=4)
        sphere(name + "_LanternGlass", 0.085 * scale, (lx, ly, lz), M["glow"], seg=14, rings=8)
        torus(name + "_LanternCap", 0.075 * scale, 0.018 * scale, (lx, ly, lz + 0.09), M["brass"], mseg=14, nseg=5)
        torus(name + "_LanternBase", 0.068 * scale, 0.016 * scale, (lx, ly, lz - 0.095), M["brass"], mseg=14, nseg=5)


def build_pines_and_rim():
    pine("PineA", -2.95, 1.72, 1.16, seed=1, lantern=True)
    pine("PineB", -1.86, 2.62, 0.86, seed=2)
    pine("PineC", 0.42, 2.95, 0.94, seed=3)

    # stepping stones floating off front-left
    stones = [(-2.86, -1.62, 0.00, 0.36), (-3.32, -2.00, -0.14, 0.34), (-3.74, -2.38, -0.36, 0.31),
              (-4.14, -2.74, -0.62, 0.29), (-4.52, -3.08, -0.92, 0.27)]
    for i, (x, y, z, s) in enumerate(stones):
        ico_blob("StepStone_%d" % i, s, (x, y, z), M["stone"] if i % 2 == 0 else M["rock_dark"],
                 subdiv=3, scale=(1.25, 1.0, 0.28), seed=60 + i, jitter=0.18, rot=(0, 0, i * 0.7))
        ico_blob("StepMoss_%d" % i, s * 0.78, (x - 0.02, y, z + s * 0.14), M["moss_light"],
                 subdiv=2, scale=(1.15, 0.95, 0.14), seed=70 + i, jitter=0.2, rot=(0, 0, i * 0.7))

    # hanging vines with leaves around island edge
    vines = [(0.40, 2.0), (1.15, 1.75), (2.25, 2.05), (3.25, 1.85), (4.25, 2.0), (5.15, 1.7), (5.75, 1.95)]
    for vi, (ang, drop) in enumerate(vines):
        r0 = 3.58
        x0, y0 = math.cos(ang) * r0, math.sin(ang) * r0
        pts = [(x0, y0, 0.02), (x0 * 1.02, y0 * 1.02, -0.30), (x0 * 1.01, y0 * 1.01, -0.72),
               (x0 * 0.98, y0 * 0.98, -1.10), (x0 * 0.99, y0 * 0.99, -drop)]
        tube("Vine_%d" % vi, pts, 0.032, M["moss"], radial=6, radii=[1.2, 1.0, 0.9, 0.78, 0.35])
        for li in range(3):
            tt = 0.22 + li * 0.26
            zz = 0.02 - drop * tt * 1.05
            lx = x0 * 0.99 + (0.16 if li % 2 == 0 else -0.16)
            ly = y0 * 0.99 + 0.05
            leaf = sphere("VineLeaf_%d_%d" % (vi, li), 0.15, (lx, ly, zz), M["moss_light"] if li % 2 else M["moss"],
                          seg=10, rings=6, scale=(1.1, 0.45, 1.9), rot=(0.2, li * 0.8, 0.5))
            # leaves tilt outward roughly
            leaf.rotation_euler = (0.35, 0.5, ang)

    # mushrooms near pines and rim
    mush = [(-2.55, 2.25, 0.85), (-1.55, 2.88, 0.65), (0.95, 2.90, 0.7), (2.85, 2.22, 0.55),
            (-3.12, 1.10, 0.6), (3.20, 0.15, 0.5), (-0.18, 3.18, 0.6), (2.25, 2.65, 0.5)]
    for i, (x, y, sc) in enumerate(mush):
        lathe("MushStem_%d" % i, [(0, 0), (0.055 * sc, 0), (0.038 * sc, 0.16 * sc), (0.06 * sc, 0.24 * sc), (0, 0.26 * sc)],
              loc=(x, y, 0.07), mat=M["paper_shade"], seg=10)
        lathe("MushCap_%d" % i, [(0, 0), (0.14 * sc, 0), (0.18 * sc, 0.045 * sc), (0.15 * sc, 0.115 * sc),
                                  (0.065 * sc, 0.165 * sc), (0, 0.175 * sc)],
              loc=(x, y, 0.07 + 0.25 * sc), mat=M["glow_shade"] if i % 2 == 0 else M["paper_light"], seg=14)


def build_flowers_and_grass(target_tris=TARGET_TRIS):
    rng = random.Random(20261226)
    # painted flowers around the rim (before grass so grass can fill the budget)
    petal_mats = [M["paper"], M["ochre_light"], M["rust"], M["glow"]]
    for i in range(26):
        a = rng.uniform(0.2, TAU - 0.2)
        if 2.85 < a < 3.75:  # keep the stepping-stone path front-left clear
            a += 0.9
        r = rng.uniform(2.72, 3.64)
        x, y = math.cos(a) * r, math.sin(a) * r
        z = 0.09
        h = rng.uniform(0.16, 0.30)
        tube("FlowerStem_%d" % i, [(x, y, z), (x + rng.uniform(-0.04, 0.04), y + 0.02, z + h * 0.6),
                                    (x + rng.uniform(-0.07, 0.07), y, z + h)], 0.015, M["moss"], radial=4, radii=[1.0, 0.8, 0.5])
        fc = (x + rng.uniform(-0.07, 0.07), y, z + h)
        pm = petal_mats[rng.randrange(len(petal_mats))]
        for p in range(5):
            pa = TAU * p / 5 + i
            sphere("FlowerPetal_%d_%d" % (i, p), 0.052, (fc[0] + math.cos(pa) * 0.055, fc[1] + math.sin(pa) * 0.055, fc[2]),
                   pm, seg=8, rings=5, scale=(1.0, 1.0, 0.42))
        sphere("FlowerCenter_%d" % i, 0.035, fc, M["ochre"], seg=8, rings=5, scale=(1, 1, 0.6))

    cur = model_stats()["tris"]
    need = max(0, target_tris - cur)
    n_blades = int(min(11000, max(0, need // 4)))
    print("[study] base tris=%d -> adding %d grass blades (%d tris) to reach ~%d" % (
        cur, n_blades, n_blades * 4, cur + n_blades * 4))
    if n_blades <= 0:
        return
    half = n_blades // 2
    for mi, (mat, count, seed) in enumerate(((M["moss"], half, 9001), (M["moss_light"], n_blades - half, 9002))):
        rng = random.Random(seed)
        verts, faces, uvs = [], [], []
        for b in range(count):
            a = rng.uniform(0, TAU)
            if -2.7 < a - TAU if False else False:
                pass
            r = 2.66 + (rng.random() ** 0.8) * 1.12
            x, y = math.cos(a) * r, math.sin(a) * r
            # keep stepping stones front-left clearer
            if x < -2.7 and y < -1.2:
                x += 0.75
                y += 0.55
            z = 0.075 + 0.03 * math.sin(a * 4 + r * 2.0) + rng.uniform(-0.015, 0.02)
            h = rng.uniform(0.10, 0.30)
            w = rng.uniform(0.022, 0.040)
            bend = rng.uniform(-0.07, 0.07)
            ang = rng.uniform(0, PI)
            # two crossed tapered quads per blade (4 tris)
            for q in range(2):
                aq = ang + q * PI * 0.5
                dx, dy = math.cos(aq), math.sin(aq)
                px, py = -dy * w, dx * w
                base = len(verts)
                verts.extend([
                    (x - px, y - py, z), (x + px, y + py, z),
                    (x + dx * bend + px * 0.45, y + dy * bend + py * 0.45, z + h * 0.58),
                    (x + dx * bend - px * 0.45, y + dy * bend - py * 0.45, z + h * 0.58),
                    (x + dx * bend * 1.8, y + dy * bend * 1.8, z + h),
                ])
                uvs.extend([(0, 0), (1, 0), (1, 0.58), (0, 0.58), (0.5, 1.0)])
                faces.append((base, base + 1, base + 2, base + 3))
                faces.append((base + 3, base + 2, base + 4))
        mesh_from("RimGrass_%d" % mi, verts, faces, mat, smooth=False, uvs=uvs)


def build_orbs_and_pages():
    # floating ember / mist orbs
    orbs = [(0.6, 3.1, 0.55, 0.060, "glow"), (1.8, 2.6, 1.2, 0.050, "glow_mist"),
            (2.8, 1.3, 0.85, 0.066, "glow"), (-1.0, 2.7, 1.1, 0.050, "glow_mist"),
            (-2.35, 2.0, 1.75, 0.052, "glow"), (-3.2, 0.6, 0.95, 0.070, "glow"),
            (-3.55, -0.55, 0.50, 0.048, "glow_mist"), (-2.4, -1.9, 0.95, 0.060, "glow"),
            (0.1, -2.5, 0.82, 0.045, "glow_mist"), (1.7, -2.35, 1.15, 0.058, "glow"),
            (3.1, -1.2, 1.55, 0.050, "glow_mist"), (0.45, -0.55, 3.25, 0.042, "glow"),
            (2.55, 0.9, 2.95, 0.045, "glow_mist"), (-1.35, 1.15, 2.95, 0.040, "glow")]
    for i, (x, y, z, r, mk) in enumerate(orbs):
        sphere("StudyOrb_%d" % i, r, (x, y, z), M[mk], seg=10, rings=6)
        if i % 2 == 0:
            torus("StudyOrbHalo_%d" % i, r * 1.9, r * 0.18, (x, y, z), M["glow_shade"],
                  rot=(0.4, i * 0.5, 0.2), mseg=12, nseg=4)

    # drifting pages in the air
    pages = [(-1.55, 1.0, 3.25, 0.30, -0.22, 0.42), (1.15, 0.6, 3.55, 0.16, 0.18, -0.35),
             (2.45, 2.05, 2.95, -0.2, 0.35, 0.5)]
    for i, (x, y, z, rx, ry, rz) in enumerate(pages):
        pg = sheet_grid("DriftPage_%d" % i, 0.52, 0.68, 6, 8, M["paper_light"], curl=0.055)
        pg.location = (x, y, z)
        pg.rotation_euler = (rx, ry, rz)
        for li in range(4):
            ln = box("DriftPageLine%d_%d" % (i, li), (0.25 - (li % 2) * 0.06, 0.012, 0.016),
                     (0.0, -0.045, 0.17 - li * 0.09), M["ink"])
            ln.parent = pg
            ln.matrix_parent_inverse.identity()


# ------------------------------------------------------------------ main
def main():
    clean_scene()
    build_materials()
    build_island()
    print("[study] island:", model_stats())
    build_deck_and_rug()
    print("[study] deck:", model_stats())
    build_easel_book()
    print("[study] easel book:", model_stats())
    build_bookshelf()
    print("[study] bookshelf:", model_stats())
    build_floor_lamp()
    build_scholar_cat()
    print("[study] cat+lamp:", model_stats())
    build_quill()
    build_desk_props()
    print("[study] props+quill:", model_stats())
    build_pines_and_rim()
    print("[study] pines+rim:", model_stats())
    build_flowers_and_grass(TARGET_TRIS)
    build_orbs_and_pages()
    st = model_stats()
    print("[study] FINAL MODEL:", st)
    if st["tris"] > MAX_TRIS:
        print("[study] WARNING tris > %d budget!" % MAX_TRIS)

    # export GLB before adding preview-only objects
    info = export_glb("study_island_painted")
    print("[study] exported_bytes=%d tris=%d (budget 120000-220000, <=90MB: %s)" % (
        info["bytes"], info["tris"],
        "OK" if (info["bytes"] <= 90 * 1024 * 1024 and 120000 <= info["tris"] <= 220000) else "CHECK"))

    # preview render (background + camera + lights only, not exported)
    setup_preview_world("#415f55", "#0c1412", "study_backdrop")
    setup_preview_rig(cam_pos=(0.25, -11.6, 3.35), cam_look=(0.10, 0.0, 1.46),
                      lens=34.0, resolution=(1440, 860), samples=48)
    add_area_light("PvKey", (-4.6, -6.2, 8.2), (0.0, 0.0, 1.3), 1180, 6.5, "#bcd9d9")
    add_area_light("PvFill", (5.2, -5.0, 4.6), (0.8, 0.0, 1.1), 420, 5.5, "#ffb45a")
    add_area_light("PvRim", (0.8, 5.2, 6.8), (0.0, 0.0, 1.8), 880, 5.0, "#7fa9a1")
    add_point_light("PvLampLight", (-2.18, 0.50, 2.62), 70, "#ffb45a", 0.3)
    add_point_light("PvCandleLight", (-2.35, -0.42, 0.95), 12, "#ffb45a", 0.12)
    add_point_light("PvCatFill", (1.3, -1.9, 2.5), 22, "#ffd7a0", 0.3)
    render_preview(SHOTS_DIR + "/v4_round-04_study_blender.png")
    print("[study] DONE")


if __name__ == "__main__":
    main()