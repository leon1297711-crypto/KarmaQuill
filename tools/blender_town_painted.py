"""Karma & Quill v4.0 — R05 painted Five Gates town (Blender 5.3 headless).

Builds an original painterly, rainy-harbour scholar town diorama in the v4 palette:
  - floating mossy town disc (radius ~8 m) with cliff skirt + hanging rocks
  - cobbled central plaza, compass-rose mosaic, central compass lamp monument
  - 5 gate landmarks facing the plaza:
      GateAskHistorians   (clock/bell tower + archive turret + dovecote)
      GateNeutralPolitics (assembly hall + steps + debate podium + two flagpoles)
      GateAmITheAsshole   (courthouse portico + scales relief + witness stand)
      GateExplainLikeImFive (schoolhouse + bell cote + chalkboard + giant pencil sign)
      GateHistoryMemes    (old theatre + crooked poster wall + masks sign)
  - 6 crooked timber/plaster houses with lit windows, signs, chimneys, book stacks
  - 6 plaza gas lamps + pier/bookstall lanterns (warm painted glass)
  - harbour: painted water basin, plank pier, crane, moored boat, crates, fog lamp
  - bookstall cart, noticeboard, benches, puddles, pines, bushes, flowers, grass
  - floating ember/mist orbs & drifting handbills
  - grass auto-filled into the 200k–400k triangles / <=140 MB art-bible budget

Exports assets/models/five_gates_town.glb (old GLBs untouched) and renders
docs/screenshots/v4_round-05_town_blender.png.

Run:
  blender --background --factory-startup --python tools/blender_town_painted.py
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
TARGET_TRIS = 265000
MAX_TRIS = 398000

# world polar angles (deg) of the five gates & harbour lane
GATE_ANGLES_DEG = {
    "history": 116.8,
    "politics": 51.0,
    "court": 2.8,
    "school": 224.3,
    "memes": 314.3,
}


# ------------------------------------------------------------------ materials
def build_materials():
    m = {}
    # wood & iron
    m["wood_dark"] = painted_material("tw_wood_dark", ("#1f1611", "#3d2a1e", "#614531"), seed=301, rough=0.86)
    m["wood_warm"] = painted_material("tw_wood_warm", ("#3a2618", "#684327", "#8f6640"), seed=302, rough=0.82)
    m["wood_red"] = painted_material("tw_wood_red", ("#3b1d18", "#663227", "#8f4d3a"), seed=303, rough=0.84)
    m["timber"] = painted_material("tw_timber", ("#17110d", "#2c2119", "#46352a"), seed=304, rough=0.9)
    m["iron"] = painted_material("tw_iron", ("#161918", "#2e332f", "#4d5248"), seed=305, rough=0.58, metallic=0.32)
    # stone & ground
    m["stone_dark"] = painted_material("tw_stone_dark", ("#151d1d", "#2b3836", "#495a52"), seed=306, rough=0.93)
    m["stone"] = painted_material("tw_stone", ("#222c2b", "#3d4c48", "#5f7067"), seed=307, rough=0.88)
    m["stone_light"] = painted_material("tw_stone_light", ("#3c4641", "#606c62", "#8b9485"), seed=308, rough=0.86)
    m["plaza"] = painted_material("tw_plaza", ("#283331", "#44534e", "#67766d"), seed=309, rough=0.6)
    m["cobble_a"] = painted_material("tw_cobble_a", ("#2a3331", "#485651", "#6f7c72"), seed=310, rough=0.52, size=256)
    m["cobble_b"] = painted_material("tw_cobble_b", ("#2b2a28", "#4a4843", "#716d63"), seed=311, rough=0.55, size=256)
    m["cobble_warm"] = painted_material("tw_cobble_warm", ("#4c3f2e", "#74624a", "#9a8363"), seed=312, rough=0.56, size=256)
    m["earth"] = painted_material("tw_earth", ("#16261f", "#294235", "#46614a"), seed=313, rough=0.95)
    m["moss"] = painted_material("tw_moss", ("#182b24", "#2e4a39", "#4b6d4c"), seed=314, rough=0.95)
    m["moss_light"] = painted_material("tw_moss_light", ("#27412e", "#45683f", "#6b8f50"), seed=315, rough=0.95)
    m["pine"] = painted_material("tw_pine", ("#10201e", "#1f3a34", "#335b4c"), seed=316, rough=0.92)
    m["pine_light"] = painted_material("tw_pine_light", ("#1a322b", "#2f513e", "#4e754f"), seed=317, rough=0.92)
    # walls / roofs
    m["plaster_paper"] = painted_material("tw_plaster_paper", ("#8d7c62", "#c2af8b", "#e3d5b7"), seed=318, rough=0.9)
    m["plaster_ochre"] = painted_material("tw_plaster_ochre", ("#7a5d3a", "#b28a57", "#d9b47c"), seed=319, rough=0.9)
    m["plaster_mist"] = painted_material("tw_plaster_mist", ("#44585e", "#6e8890", "#9bb2b5"), seed=320, rough=0.88)
    m["plaster_moss"] = painted_material("tw_plaster_moss", ("#3d5044", "#647a66", "#93a58d"), seed=321, rough=0.9)
    m["plaster_rust"] = painted_material("tw_plaster_rust", ("#593129", "#8a5443", "#b67d65"), seed=322, rough=0.9)
    m["slate"] = painted_material("tw_slate", ("#182529", "#2f4449", "#516b6f"), seed=323, rough=0.55)
    m["slate_dark"] = painted_material("tw_slate_dark", ("#111c1f", "#24363a", "#40575a"), seed=324, rough=0.52)
    m["roof_rust"] = painted_material("tw_roof_rust", ("#301a17", "#542d25", "#7a4638"), seed=325, rough=0.6, style="brush")
    # paper / cloth / books
    m["paper"] = painted_material("tw_paper", ("#8f7c5d", "#c9b58d", "#efe2c4"), seed=326, rough=0.94, style="paper")
    m["paper_light"] = painted_material("tw_paper_light", ("#ad9a77", "#dcccaa", "#f4e9d0"), seed=327, rough=0.94, style="paper")
    m["paper_shade"] = painted_material("tw_paper_shade", ("#6f5d44", "#a08a66", "#c8b58d"), seed=328, rough=0.95, style="paper")
    m["canvas"] = painted_material("tw_canvas", ("#6d6a58", "#a09a7f", "#cdc5a6"), seed=329, rough=0.95, style="fabric")
    m["canvas_rust"] = painted_material("tw_canvas_rust", ("#56271f", "#8d4738", "#b86d55"), seed=330, rough=0.94, style="fabric")
    m["teal"] = painted_material("tw_teal", ("#12302e", "#214f4a", "#367468"), seed=331, rough=0.85)
    m["teal_dark"] = painted_material("tw_teal_dark", ("#0e2120", "#1a3a36", "#2c554d"), seed=332, rough=0.86)
    m["rust"] = painted_material("tw_rust", ("#4b1f1a", "#7e3027", "#a84a36"), seed=333, rough=0.82)
    m["ochre"] = painted_material("tw_ochre", ("#664520", "#a6763b", "#d1a25a"), seed=334, rough=0.62, metallic=0.15)
    m["ochre_light"] = painted_material("tw_ochre_light", ("#8a5f2c", "#c69355", "#e3bc7c"), seed=335, rough=0.68, metallic=0.1)
    m["brass"] = painted_material("tw_brass", ("#5d421c", "#9b7132", "#cfa35c"), seed=336, rough=0.42, metallic=0.55)
    m["blue_book"] = painted_material("tw_blue_book", ("#1c3044", "#2e4c6b", "#476f92"), seed=337, rough=0.78)
    m["moss_book"] = painted_material("tw_moss_book", ("#1b372e", "#2e5a47", "#4b7c60"), seed=338, rough=0.82)
    m["leather"] = painted_material("tw_leather", ("#2f1d15", "#513324", "#744a31"), seed=339, rough=0.78)
    m["ink"] = painted_material("tw_ink", ("#11161a", "#1c2527", "#2e3838"), seed=340, rough=0.85)
    m["mist"] = painted_material("tw_mist", ("#35494f", "#566f78", "#7f9aa0"), seed=341, rough=0.85)
    m["flag_blue"] = painted_material("tw_flag_blue", ("#223a5c", "#3d5f8d", "#6f8fb8"), seed=342, rough=0.9, style="fabric")
    m["flag_ochre"] = painted_material("tw_flag_ochre", ("#6d4c22", "#a87a3d", "#d6ac6a"), seed=343, rough=0.9, style="fabric")
    # glows / water / extras
    m["glow"] = painted_material("tw_glow", ("#c47427", "#ffb45a", "#ffe2ac"), seed=344, rough=0.4,
                                 emission="#ffb45a", emission_strength=2.2)
    m["glow_soft"] = painted_material("tw_glow_soft", ("#a45f25", "#e39146", "#ffd08a"), seed=345, rough=0.5,
                                      emission="#ffac55", emission_strength=1.35)
    m["pencil_yellow"] = painted_material("tw_pencil_yellow", ("#96681e", "#d0a03e", "#efca74"), seed=355,
                                          rough=0.55)
    m["glow_mist"] = painted_material("tw_glow_mist", ("#3c6d78", "#6fb6c1", "#c9f1ee"), seed=346, rough=0.3,
                                      emission="#7fcbd2", emission_strength=2.2)
    m["water"] = painted_material("tw_water", ("#142a2d", "#27484e", "#426e74"), seed=347, rough=0.14,
                                  metallic=0.05, emission="#1a3a40", emission_strength=0.25, alpha=0.93)
    m["lens"] = plain_material("tw_lens", "#bcd8d8", rough=0.08, emission="#9fc8c8", emission_strength=0.15, alpha=0.24)
    m["steam"] = plain_material("tw_steam", "#e9dfca", rough=0.9, emission="#e9dfca", emission_strength=0.22, alpha=0.38)
    m["foam"] = plain_material("tw_foam", "#cdd8cf", rough=0.7, emission="#b8cbc4", emission_strength=0.25, alpha=0.55)
    m["wax"] = painted_material("tw_wax", ("#8b7350", "#c9b38c", "#e8dcc0"), seed=348, rough=0.6)
    m["flame"] = plain_material("tw_flame", "#ffd98a", rough=0.2, emission="#ffb347", emission_strength=5.0)
    m["coffee"] = plain_material("tw_coffee", "#2c1a10", rough=0.25)
    m["ink_liquid"] = plain_material("tw_ink_liquid", "#0d1a24", rough=0.15, emission="#12323e", emission_strength=0.4)
    m["pigeon"] = painted_material("tw_pigeon", ("#8e8a7c", "#c4c0b0", "#ebe6d8"), seed=349, rough=0.9, size=128)
    m["pigeon_dark"] = plain_material("tw_pigeon_dark", "#575a5c", rough=0.8)
    m["eye_dark"] = plain_material("tw_eye_dark", "#100d0f", rough=0.12)
    # gate accents (small desaturated emission accents matching community themes)
    m["acc_history"] = painted_material("tw_acc_history", ("#8a3e18", "#cf6a2c", "#ff9b56"), seed=350,
                                        emission="#ff8a3d", emission_strength=1.1)
    m["acc_politics"] = painted_material("tw_acc_politics", ("#27416e", "#4167a8", "#7e9fd8"), seed=351,
                                         emission="#5a8dff", emission_strength=0.9)
    m["acc_court"] = painted_material("tw_acc_court", ("#1b5446", "#2c846d", "#60c2a3"), seed=352,
                                      emission="#42d9a5", emission_strength=0.95)
    m["acc_school"] = painted_material("tw_acc_school", ("#86651f", "#cba03a", "#f7d474"), seed=353,
                                       emission="#ffc63d", emission_strength=1.05)
    m["acc_memes"] = painted_material("tw_acc_memes", ("#742a2a", "#b04141", "#e17a7a"), seed=354,
                                      emission="#ff5a5f", emission_strength=0.9)
    m["smoke"] = plain_material("tw_smoke", "#b9b6a8", rough=0.95, alpha=0.28)
    M.update(m)
    return m


# ------------------------------------------------------------------ general helpers
def face_center_yaw(x, y):
    """Yaw so local -Y points toward world origin."""
    return math.atan2(-x, y)


def tri_pediment(name, w, h, thick, mat, loc=(0, 0, 0), rot=(0, 0, 0), parent=None):
    W, t = w / 2.0, thick / 2.0
    verts = [(-W, -t, 0), (W, -t, 0), (0, -t, h), (W, t, 0), (-W, t, 0), (0, t, h)]
    faces = [(0, 1, 2), (3, 4, 5), (0, 4, 3, 1), (0, 2, 5, 4), (1, 3, 5, 2)]
    ob = mesh_from(name, verts, faces, mat, smooth=False)
    ob.location = loc
    ob.rotation_euler = rot
    if parent is not None:
        attach(ob, parent)
    return ob


def _box_corners(c, u, v, n, sx, sy, sz):
    """8 corners of a box centred at c in orthonormal basis (u, v, n)."""
    out = []
    for a in (-1, 1):
        for b in (-1, 1):
            for d in (-1, 1):
                out.append((c[0] + u[0] * a * sx + v[0] * b * sy + n[0] * d * sz,
                            c[1] + u[1] * a * sx + v[1] * b * sy + n[1] * d * sz,
                            c[2] + u[2] * a * sx + v[2] * b * sy + n[2] * d * sz))
    return out


def _append_box(verts, faces, base, c, u, v, n, sx, sy, sz):
    cs = _box_corners(c, u, v, n, sx, sy, sz)
    verts.extend(cs)
    b = base
    # corner index: idx = 4*ia + 2*ib + id, ia/ib/id in {0(neg),1(pos)}
    quads = [
        (0, 1, 3, 2), (4, 6, 7, 5),      # -u / +u
        (0, 4, 5, 1), (2, 3, 7, 6),      # -v / +v
        (0, 2, 6, 4), (1, 5, 7, 3),      # -n / +n
    ]
    for q in quads:
        faces.append(tuple(b + i for i in q))


def gable_roof(name, w, d, h, mat, trim_mat, loc=(0, 0, 0), rot=(0, 0, 0),
               overhang=0.18, parent=None, battens=4, tile_mat=None, finials=True):
    """Solid gabled roof prism (ridge along local X) + raised batten strips + ridge cap."""
    W, D, H = w / 2.0 + overhang, d / 2.0 + overhang, h
    verts = [(-W, -D, 0), (W, -D, 0), (W, D, 0), (-W, D, 0), (-W, 0, H), (W, 0, H)]
    faces = [(0, 1, 5, 4), (2, 3, 4, 5), (3, 0, 4), (1, 2, 5), (0, 3, 2, 1)]
    roof = mesh_from(name, verts, faces, mat, smooth=False)
    roof.location = loc
    roof.rotation_euler = rot
    if parent is not None:
        attach(roof, parent)
    if battens > 0:
        L = math.hypot(D, H)
        u = (1.0, 0.0, 0.0)
        bv, bf = [], []
        for side in (-1, 1):
            tang = (0.0, -side * D / L, H / L)
            nrm = (0.0, side * H / L, D / L)
            for k in range(battens):
                s = (k + 0.8) / (battens + 0.4)
                c = (0.0, side * D * (1.0 - s) + nrm[1] * 0.012,
                     H * s + nrm[2] * 0.012)
                _append_box(bv, bf, len(bv), c, u, tang, nrm, W - 0.02, 0.035, 0.022)
        bm = mesh_from(name + "_Battens", bv, bf, tile_mat or M["wood_dark"], smooth=False)
        attach(bm, roof)
    if trim_mat is not None:
        ridge = tube(name + "_Ridge", [(-W - 0.03, 0, H + 0.015), (0, 0, H + 0.035), (W + 0.03, 0, H + 0.015)],
                     0.060, trim_mat, radial=6, radii=[0.85, 1.05, 0.85])
        attach(ridge, roof)
        if finials:
            for sx in (-1, 1):
                f = sphere(name + "_Finial%d" % sx, 0.085, (sx * (W + 0.04), 0.0, H + 0.05),
                           trim_mat, seg=10, rings=6, scale=(1, 1, 0.9))
                attach(f, roof)
    return roof


def simple_book(name, center, size, cover, page=None, rot=(0, 0, 0), parent=None, band=False):
    """Lightweight painted book: cover box + page block (+ optional band)."""
    w, d, h = size
    page = page or M["paper_shade"]
    root = empty(name, center, rot)
    if parent is not None:
        attach(root, parent)
    c = box(name + "_cover", (w, d, h), (0, 0, 0), cover, bevel=min(0.014, h * 0.2))
    attach(c, root)
    pg = box(name + "_pages", (w * 0.84, d * 0.94, h * 0.86), (0.0, 0.015 * d, 0.0), page, bevel=0.004)
    attach(pg, root)
    if band and h > 0.14:
        b = box(name + "_band", (w * 0.92, max(0.012, d * 0.07), h * 0.10),
                (0.0, -d * 0.5 - 0.006, h * 0.20), M["brass"])
        attach(b, root)
    return root


def book_stack(name, parent, loc, seed=0, n=4, scale=1.0, yaw=0.0):
    rng = random.Random(seed)
    covers = [M["teal"], M["rust"], M["blue_book"], M["ochre"], M["moss_book"],
              M["mist"], M["leather"], M["ochre_light"], M["teal_dark"]]
    x, y, z = loc
    h = 0.09
    for i in range(n):
        w = rng.uniform(0.38, 0.52) * scale
        d = rng.uniform(0.28, 0.38) * scale
        t = rng.uniform(0.075, 0.125) * scale
        z += t * 0.5
        simple_book("%s_%d" % (name, i), (x + rng.uniform(-0.025, 0.025) * scale,
                                         y + rng.uniform(-0.025, 0.025) * scale, z),
                    (w, d, t), covers[rng.randrange(len(covers))], rot=(0, 0, yaw + rng.uniform(-0.22, 0.22)),
                    parent=parent, band=(i == n - 1))
        z += t * 0.5
        h = z
    return z


def add_window(name, root, x, y, z, w=0.42, h=0.55, glow_mat=None, frame_mat=None,
               yaw_local=0.0, flower=False, hood=False):
    """Warm lit window on a front (-Y) wall. `y` is the wall face coordinate."""
    glow_mat = glow_mat or M["glow_soft"]
    frame_mat = frame_mat or M["wood_dark"]
    face = -1.0
    F = frame_mat
    add = lambda o: attach(o, root)  # noqa: E731
    add(box(name + "_pane", (w, 0.07, h), (x, y - 0.015, z), glow_mat, bevel=0.006))
    add(box(name + "_top", (w + 0.18, 0.15, 0.095), (x, y - 0.05, z + h / 2 + 0.045), F, bevel=0.012))
    add(box(name + "_bot", (w + 0.22, 0.19, 0.10), (x, y - 0.075, z - h / 2 - 0.05), F, bevel=0.012))
    add(box(name + "_l", (0.095, 0.15, h + 0.10), (x - w / 2 - 0.045, y - 0.05, z), F, bevel=0.010))
    add(box(name + "_r", (0.095, 0.15, h + 0.10), (x + w / 2 + 0.045, y - 0.05, z), F, bevel=0.010))
    add(box(name + "_mv", (0.042, 0.095, h), (x, y - 0.065, z), M["timber"]))
    add(box(name + "_mh", (w, 0.095, 0.042), (x, y - 0.065, z + h * 0.08), M["timber"]))
    if hood:
        add(box(name + "_hood", (w + 0.34, 0.28, 0.075), (x, y - 0.11, z + h / 2 + 0.13),
                M["roof_rust"], rot=(0.2, 0, 0), bevel=0.012))
    if flower:
        add(box(name + "_fbox", (w + 0.12, 0.19, 0.14), (x, y - 0.19, z - h / 2 - 0.15), M["wood_warm"], bevel=0.015))
        rng = random.Random(int((x + 7.3) * 100 + z * 31))
        for k in range(4):
            fx = x + (k - 1.5) * (w * 0.26)
            add(sphere(name + "_leaf%d" % k, 0.085, (fx, y - 0.20, z - h / 2 - 0.06), M["moss_light"],
                       seg=8, rings=5, scale=(1.1, 0.85, 0.8)))
            pm = [M["paper"], M["ochre_light"], M["rust"], M["glow_soft"]][rng.randrange(4)]
            add(sphere(name + "_fl%d" % k, 0.055, (fx + rng.uniform(-0.05, 0.05), y - 0.23, z - h / 2 - 0.00 + rng.uniform(0, 0.05)),
                       pm, seg=8, rings=5, scale=(1, 0.7, 0.6)))


def street_sign(name, parent, x, y, z, kind="book", accent=None):
    """Hanging iron bracket + little painted shop sign."""
    accent = accent or M["ochre"]
    br = tube(name + "_Bracket", [(x - 0.14, y, z + 0.22), (x - 0.14, y - 0.42, z + 0.24),
                                   (x - 0.10, y - 0.46, z + 0.16)], 0.026, M["iron"], radial=5)
    attach(br, parent)
    board = box(name + "_Board", (0.46, 0.055, 0.38), (x - 0.06, y - 0.44, z - 0.02),
                M["paper"], rot=(0, 0.06, 0.05), bevel=0.015)
    attach(board, parent)
    ring = torus(name + "_Ring", 0.055, 0.014, (x - 0.06, y - 0.42, z + 0.21), M["brass"],
                 rot=(PI / 2, 0, 0), mseg=14, nseg=5)
    attach(ring, parent)
    yb = y - 0.475
    if kind == "book":
        for sx in (-1, 1):
            pg = box(name + "_Icon%d" % sx, (0.16, 0.035, 0.20), (x - 0.06 + sx * 0.085, yb, z - 0.02),
                     accent, rot=(0, sx * 0.16, 0))
            attach(pg, parent)
        sp = box(name + "_Spine", (0.035, 0.045, 0.22), (x - 0.06, yb - 0.005, z - 0.02), M["ink"])
        attach(sp, parent)
    elif kind == "quill":
        q = tube(name + "_Icon", [(x - 0.16, yb, z - 0.13), (x - 0.05, yb, z - 0.04),
                                  (x + 0.08, yb, z + 0.06), (x + 0.15, yb, z + 0.14)],
                 0.045, accent, radial=5, radii=[0.4, 0.85, 1.0, 0.25])
        attach(q, parent)
        d = sphere(name + "_InkDrop", 0.045, (x - 0.16, yb - 0.01, z - 0.15), M["ink"], seg=8, rings=5, scale=(1, 0.5, 1.3))
        attach(d, parent)
    elif kind == "mug":
        cup = box(name + "_IconCup", (0.20, 0.04, 0.20), (x - 0.08, yb, z - 0.02), accent, bevel=0.04)
        attach(cup, parent)
        hd = torus(name + "_IconHandle", 0.065, 0.024, (x + 0.04, yb, z - 0.02), accent, rot=(PI / 2, 0, 0), mseg=14, nseg=5)
        attach(hd, parent)
    else:  # key / scroll
        rg = torus(name + "_IconRing", 0.075, 0.024, (x - 0.11, yb, z + 0.02), accent, rot=(PI / 2, 0, 0), mseg=14, nseg=5)
        attach(rg, parent)
        key = box(name + "_IconStem", (0.24, 0.035, 0.045), (x - 0.0, yb, z - 0.03), accent, rot=(0, 0.55, 0))
        attach(key, parent)
        kt = box(name + "_IconTooth", (0.06, 0.035, 0.09), (x + 0.09, yb, z - 0.12), accent, rot=(0, 0.55, 0))
        attach(kt, parent)


def gate_beacon(name, parent, x, y, base_z, mat, h=3.6, scale=1.0):
    """Brass pole + glowing accent orb that marks each community gate."""
    tube(name + "_Pole", [(x, y, base_z), (x, y, base_z + h)], 0.045 * scale, M["brass"], radial=6, radii=[1.25, 0.75])
    attach(bpy.context.scene.objects[name + "_Pole"], parent)
    base = lathe(name + "_Base", [(0, 0), (0.18 * scale, 0), (0.20 * scale, 0.06 * scale),
                                  (0.12 * scale, 0.13 * scale), (0.06 * scale, 0.20 * scale), (0, 0.20 * scale)],
                 loc=(x, y, base_z), mat=M["brass"], seg=12)
    attach(base, parent)
    orb = sphere(name + "_Orb", 0.19 * scale, (x, y, base_z + h + 0.12 * scale), mat, seg=18, rings=10)
    attach(orb, parent)
    halo = torus(name + "_Halo", 0.30 * scale, 0.030 * scale, (x, y, base_z + h + 0.12 * scale), M["brass"],
                 rot=(0.55, 0.35, 0.2), mseg=22, nseg=5)
    attach(halo, parent)
    cap = lathe(name + "_Cap", [(0, 0), (0.14 * scale, 0), (0.08 * scale, 0.08 * scale), (0, 0.12 * scale)],
                loc=(x, y, base_z + h + 0.30 * scale), mat=M["brass"], seg=10)
    attach(cap, parent)


# ------------------------------------------------------------------ gas lamp
def gas_lamp(name, loc, yaw=0.0, height=2.85, scale=1.0, cool=False, root_parent=None):
    root = empty(name, loc, rot=(0, 0, yaw))
    if root_parent is not None:
        attach(root, root_parent)
    root.scale = (scale, scale, scale)
    iron = M["iron"]

    def A(o):
        attach(o, root)
        return o

    A(lathe(name + "_Base", [(0, 0), (0.28, 0), (0.31, 0.07), (0.25, 0.14), (0.17, 0.19),
                             (0.13, 0.36), (0.095, 0.45), (0, 0.46)], mat=M["stone"], seg=14))
    A(lathe(name + "_Shaft", [(0, 0.42), (0.085, 0.42), (0.060, 0.80), (0.052, 1.55), (0.060, 2.05),
                              (0.090, 2.18), (0.115, 2.26), (0, 2.28)], mat=iron, seg=12))
    for k, zz in enumerate((0.70, 1.48, 2.08)):
        A(torus(name + "_Collar%d" % k, 0.088 if k != 2 else 0.105, 0.026, (0, 0, zz), M["brass"], mseg=16, nseg=5))
    # cross arm with two little scrolls
    A(tube(name + "_Arm", [(-0.42, 0, height - 0.72), (-0.22, 0, height - 0.70), (0, 0, height - 0.60),
                           (0.22, 0, height - 0.70), (0.42, 0, height - 0.72)], 0.030, iron, radial=5,
           radii=[0.6, 1.0, 1.1, 1.0, 0.6]))
    # lantern glass + ribs + base plate + cap
    lz = height - 0.42
    glass = M["glow_mist"] if cool else M["glow"]
    A(lathe(name + "_Glass", [(0, 0), (0.19, 0.0), (0.25, 0.10), (0.24, 0.42), (0.18, 0.52),
                              (0.10, 0.56), (0, 0.56)], loc=(0, 0, lz), mat=glass, seg=8, smooth=False))
    for k in range(4):
        a = TAU * k / 4 + PI / 4
        pts = [(math.cos(a) * 0.20, math.sin(a) * 0.20, lz + 0.02),
               (math.cos(a) * 0.255, math.sin(a) * 0.255, lz + 0.12),
               (math.cos(a) * 0.245, math.sin(a) * 0.245, lz + 0.42),
               (math.cos(a) * 0.19, math.sin(a) * 0.19, lz + 0.52)]
        A(tube(name + "_Rib%d" % k, pts, 0.018, M["brass"], radial=4))
    A(lathe(name + "_Plate", [(0, 0), (0.135, 0), (0.185, 0.05), (0.19, 0.09), (0, 0.09)], loc=(0, 0, lz - 0.09), mat=iron, seg=8))
    A(lathe(name + "_Cap", [(0, 0), (0.345, 0.0), (0.245, 0.13), (0.075, 0.24), (0, 0.25)], loc=(0, 0, lz + 0.55), mat=iron, seg=8, smooth=False))
    A(torus(name + "_CapRim", 0.34, 0.028, (0, 0, lz + 0.55), M["brass"], mseg=18, nseg=5))
    A(sphere(name + "_Finial", 0.070, (0, 0, lz + 0.86), M["brass"], seg=10, rings=6, scale=(1, 1, 1.1)))
    A(tube(name + "_FinialStem", [(0, 0, lz + 0.80), (0, 0, lz + 0.96)], 0.022, M["brass"], radial=5))
    return root


def build_plaza_lamps():
    # six lamps just outside the plaza rim, between the gate paths
    angles = (78.0, 155.0, 252.0, 288.0, 340.0, 20.0)
    for i, deg in enumerate(angles):
        a = math.radians(deg)
        r = 4.16
        gas_lamp("PlazaGasLamp_%d" % i, (math.cos(a) * r, math.sin(a) * r, 0.035),
                 yaw=-a + 0.4, height=2.85, scale=0.84)


# ------------------------------------------------------------------ ground: terrain + cliff + water + cobbles
def build_ground():
    # mossy town disc
    top = lathe("TownTerrain", [(0.0, 0.02), (5.8, 0.025), (6.6, 0.03), (7.2, 0.012),
                                (7.7, -0.02), (8.05, -0.06)], mat=M["earth"], seg=96, smooth=True)
    for v in top.data.vertices:
        r = math.hypot(v.co.x, v.co.y)
        if r > 6.4:
            a = math.atan2(v.co.y, v.co.x)
            wob = 1.0 + 0.028 * math.sin(5 * a + 0.6) + 0.018 * math.sin(9 * a + 1.7)
            v.co.x *= wob
            v.co.y *= wob
            v.co.z += 0.025 * math.sin(6 * a + r * 1.7)
    cliff = lathe("TownCliff", [(0.0, -2.25), (1.8, -2.05), (3.7, -1.72), (5.4, -1.30),
                                (6.7, -0.86), (7.6, -0.42), (8.12, -0.12), (8.18, -0.02),
                                (7.6, 0.0)], mat=M["stone_dark"], seg=96, smooth=True)
    for v in cliff.data.vertices:
        r = math.hypot(v.co.x, v.co.y)
        if r > 0.6:
            a = math.atan2(v.co.y, v.co.x)
            wob = 1.0 + 0.028 * math.sin(5 * a + 0.6) + 0.020 * math.sin(9 * a + 1.7)
            if v.co.z < -0.2:
                wob += 0.025 * math.sin(7 * a + v.co.z * 2.2)
            v.co.x *= wob
            v.co.y *= wob
            v.co.z += 0.075 * math.sin(6 * a + v.co.z * 2.8) * min(1.0, -v.co.z + 0.2)
    # hanging rock chunks under the platform rim
    rng = random.Random(55)
    for i in range(11):
        a = TAU * i / 11 + rng.uniform(-0.2, 0.2)
        r = rng.uniform(2.4, 6.2)
        x, y = math.cos(a) * r, math.sin(a) * r
        z = -2.05 + 0.45 * (r / 6.2)
        s = rng.uniform(0.5, 0.95)
        ico_blob("TownHangRock_%d" % i, s, (x, y, z), M["stone_dark"] if i % 3 else M["stone"],
                 subdiv=3, scale=(1.15, 0.95, rng.uniform(1.0, 1.65)), seed=80 + i, jitter=0.22,
                 rot=(0, 0, i * 0.9))
    # mossy boulders around the rim
    rocks = [(-7.35, 1.1, 0.45), (-7.15, -2.3, 0.40), (-5.55, 4.75, 0.42), (-2.2, 7.25, 0.38),
             (2.9, 6.95, 0.42), (5.9, 4.95, 0.36), (7.65, -2.05, 0.38), (-3.6, -6.85, 0.42),
             (0.45, -7.35, 0.34), (2.55, -6.95, 0.32), (6.45, 5.4, 0.30), (-6.65, 3.35, 0.30)]
    for i, (x, y, s) in enumerate(rocks):
        ico_blob("TownRimRock_%d" % i, s, (x, y, 0.02 + s * 0.22),
                 M["stone_dark"] if i % 3 else M["stone"], subdiv=3, scale=(1.3, 0.95, 0.66),
                 seed=110 + i, jitter=0.22, rot=(0, 0, i * 1.1))
        if i % 2 == 0:
            ico_blob("TownRimMoss_%d" % i, s * 0.78, (x - 0.04, y - 0.03, 0.02 + s * 0.52),
                     M["moss_light"], subdiv=2, scale=(1.2, 0.9, 0.28), seed=130 + i, jitter=0.2)


def build_plaza():
    # raised stone plaza with rim
    lathe("PlazaBase", [(0, 0.035), (3.46, 0.035), (3.60, 0.075), (3.58, 0.122),
                        (3.44, 0.125), (0, 0.125)], mat=M["plaza"], seg=88, smooth=False)
    torus("PlazaRimRing", 3.575, 0.042, (0, 0, 0.112), M["ochre"], mseg=88, nseg=6)
    # corner curb posts? four little brass studs on cardinal points
    for k in range(8):
        a = TAU * k / 8 + 0.15
        sphere("PlazaRimStud_%d" % k, 0.07, (math.cos(a) * 3.56, math.sin(a) * 3.56, 0.145),
               M["brass"], seg=10, rings=6, scale=(1, 1, 0.55))

    # compass mosaic disc in the centre
    lathe("MosaicBase", [(0, 0.124), (1.39, 0.124), (1.39, 0.172), (0, 0.172)], mat=M["paper_shade"], seg=64, smooth=False)
    torus("MosaicRustRing", 1.275, 0.075, (0, 0, 0.180), M["rust"], mseg=64, nseg=6, scale=(1, 1, 0.20))
    torus("MosaicOchreRing", 1.05, 0.050, (0, 0, 0.182), M["ochre"], mseg=64, nseg=6, scale=(1, 1, 0.20))
    lathe("MosaicInnerDisc", [(0, 0.168), (0.92, 0.168), (0.92, 0.184), (0, 0.184)], mat=M["teal_dark"], seg=56, smooth=False)
    torus("MosaicInnerRing", 0.62, 0.030, (0, 0, 0.188), M["ochre_light"], mseg=48, nseg=5, scale=(1, 1, 0.25))
    # compass star inlays (four long, four diagonal, eight short)
    def star_mesh(name, count, r_long, r_short, width, offset, mat, z=0.192):
        verts, faces = [], []
        for k in range(count):
            a = offset + TAU * k / count
            ca, sa = math.cos(a), math.sin(a)
            px, py = -sa, ca
            r0 = 0.30
            rw = r_long * 0.58
            rmid = r_long if k % 2 == 0 else r_short
            if count == 16:
                rmid = r_long if k % 2 == 0 else r_short
            b = len(verts)
            verts.extend([
                (ca * rw + px * width, sa * rw + py * width, z),
                (ca * rw - px * width, sa * rw - py * width, z),
                (ca * rmid, sa * rmid, z),
                (ca * r0, sa * r0, z),
            ])
            faces.append((b, b + 1, b + 2))
            faces.append((b, b + 2, b + 3))
        return mesh_from(name, verts, faces, mat, smooth=False)

    star_mesh("CompassStarLong", 4, 1.17, 1.17, 0.085, 0.0, M["paper"])
    star_mesh("CompassStarDiag", 4, 0.88, 0.88, 0.070, PI / 4, M["ochre_light"])
    star_mesh("CompassStarShort", 8, 0.80, 0.80, 0.050, PI / 8, M["rust"])
    lathe("CompassCenterDisc", [(0, 0.186), (0.31, 0.186), (0.31, 0.205), (0.26, 0.215), (0, 0.218)],
          mat=M["brass"], seg=28, smooth=True)
    torus("CompassCenterRing", 0.20, 0.022, (0, 0, 0.222), M["ochre"], mseg=24, nseg=5)

    # cobble rings + radial paths (merged meshes for low node count)
    pa, pb, pw = [], [], []
    fs_a, fs_b, fs_w = [], [], []

    def add_stone(verts, faces, cx, cy, z0, sx, sy, h, ang):
        ca, sa = math.cos(ang), math.sin(ang)
        tape = 0.86
        loc = []
        for zz, tp in ((0.0, 1.0), (h, tape)):
            for lx, ly in ((-sx / 2, -sy / 2), (sx / 2, -sy / 2), (sx / 2, sy / 2), (-sx / 2, sy / 2)):
                x = lx * tp
                y = ly * tp
                loc.append((cx + x * ca - y * sa, cy + x * sa + y * ca, z0 + zz))
        b = len(verts)
        verts.extend(loc)
        faces.append((b + 4, b + 5, b + 6, b + 7))
        for i in range(4):
            j = (i + 1) % 4
            faces.append((b + i, b + j, b + j + 4, b + i + 4))

    rng = random.Random(20261226)
    for ring_i, (r0, r1, nrows) in enumerate(((1.42, 2.36, 3), (2.44, 3.38, 3))):
        rr = (r1 - r0) / nrows
        for row in range(nrows):
            rm = r0 + (row + 0.5) * rr
            cnt = int(TAU * rm / 0.46)
            for k in range(cnt):
                a = TAU * (k + (0.5 if row % 2 else 0.0)) / cnt + rng.uniform(-0.035, 0.035)
                tang = TAU * rm / cnt - 0.055
                rad = rr - 0.055
                cx, cy = math.cos(a) * (rm + rng.uniform(-0.025, 0.025)), math.sin(a) * (rm + rng.uniform(-0.025, 0.025))
                if (row + ring_i) % 2 == 0:
                    add_stone(pa, fs_a, cx, cy, 0.124, rad, tang, rng.uniform(0.030, 0.048), a + rng.uniform(-0.07, 0.07))
                else:
                    add_stone(pb, fs_b, cx, cy, 0.124, rad, tang, rng.uniform(0.030, 0.048), a + rng.uniform(-0.07, 0.07))

    # radial cobble lanes from plaza rim to the gates + harbour lane
    lanes = []
    for key, deg in GATE_ANGLES_DEG.items():
        a = math.radians(deg)
        lanes.append((math.cos(a) * 3.66, math.sin(a) * 3.66, math.cos(a) * 5.05, math.sin(a) * 5.05, 1.15))
    lanes.append((2.62, -3.76, 4.52, -5.38, 1.20))       # lane to harbour pier
    lanes.append((3.58, -3.72, 2.72, -5.66, 0.95))       # branch to bookstall
    for lane_i, (x0, y0, x1, y1, width) in enumerate(lanes):
        dx, dy = x1 - x0, y1 - y0
        L = math.hypot(dx, dy)
        ux, uy = dx / L, dy / L
        px, py = -uy, ux
        ang = math.atan2(uy, ux)
        cols = max(2, int(width / 0.42))
        rows = int(L / 0.42)
        for r_ in range(rows):
            s = (r_ + 0.5) / rows * L
            for c_ in range(cols):
                t = (c_ - (cols - 1) / 2.0) * 0.42 + rng.uniform(-0.025, 0.025)
                cx, cy = x0 + ux * s + px * t, y0 + uy * s + py * t
                if (r_ + c_ + lane_i) % 3 == 0:
                    add_stone(pw, fs_w, cx, cy, 0.030, 0.34, 0.35, rng.uniform(0.030, 0.044), ang + rng.uniform(-0.08, 0.08))
                elif (r_ + c_) % 2 == 0:
                    add_stone(pa, fs_a, cx, cy, 0.030, 0.33, 0.35, rng.uniform(0.030, 0.044), ang + rng.uniform(-0.08, 0.08))
                else:
                    add_stone(pb, fs_b, cx, cy, 0.030, 0.33, 0.35, rng.uniform(0.030, 0.044), ang + rng.uniform(-0.08, 0.08))
    mesh_from("PlazaCobblesA", pa, fs_a, M["cobble_a"], smooth=False)
    mesh_from("PlazaCobblesB", pb, fs_b, M["cobble_b"], smooth=False)
    mesh_from("PathCobblesWarm", pw, fs_w, M["cobble_warm"], smooth=False)

    # wet puddles on plaza & lanes
    puddles = [(1.75, -1.35, 0.55, 0.42, 0.2, 0.176), (-1.55, -2.15, 0.48, 0.30, -0.4, 0.176),
               (-1.85, 1.45, 0.60, 0.34, 0.7, 0.176), (2.25, 1.35, 0.40, 0.26, -0.2, 0.176)]
    for i, (x, y, rx, ry, rz, zz) in enumerate(puddles):
        lathe("PlazaPuddle_%d" % i, [(0, 0), (rx * 0.72, 0.004), (rx, 0.010), (rx * 0.55, 0.014), (0, 0.015)],
              loc=(x, y, zz), mat=M["water"], seg=22, smooth=True, scale=(1.0, ry / rx, 1.0), rot=(0, 0, rz))

    build_central_monument()
    build_noticeboard()
    build_benches()


def build_central_monument():
    root = empty("PlazaCompassRoot", (0, 0, 0.17))
    stone = M["stone"]
    # two-tier octagonal base
    ob = lathe("MonumentBaseA", [(0, 0), (0.98, 0), (0.98, 0.13), (0.86, 0.17), (0, 0.17)],
               mat=stone, seg=8, smooth=False)
    attach(ob, root)
    ob2 = lathe("MonumentBaseB", [(0, 0.15), (0.78, 0.15), (0.72, 0.28), (0.60, 0.34), (0.56, 0.44), (0, 0.44)],
                mat=M["stone_light"], seg=8, smooth=False)
    attach(ob2, root)
    for k in range(8):
        a = TAU * k / 8 + PI / 8
        b = box("MonumentBaseStud_%d" % k, (0.10, 0.10, 0.08),
                (math.cos(a) * 0.80, math.sin(a) * 0.80, 0.32), M["ochre"], rot=(0, 0, a))
        attach(b, root)
    # bronze column
    col = lathe("MonumentColumn", [(0, 0.42), (0.34, 0.42), (0.34, 0.58), (0.22, 0.70), (0.16, 1.20),
                                   (0.145, 1.82), (0.20, 1.90), (0.15, 2.02), (0, 2.05)],
                mat=M["brass"], seg=14, smooth=True)
    attach(col, root)
    for k, zz in enumerate((0.82, 1.35)):
        attach(torus("MonumentRing%d" % k, 0.19 - k * 0.02, 0.032, (0, 0, zz), M["ochre"], mseg=20, nseg=6), root)
    # five directional sign arms pointing to the gates (painted boards, no text)
    board_mats = ["paper", "ochre_light", "paper", "ochre", "paper"]
    for i, key in enumerate(("history", "politics", "court", "school", "memes")):
        a = math.radians(GATE_ANGLES_DEG[key])
        arm = empty("MonumentArm_%s" % key, (0, 0, 1.64 + (i % 2) * 0.14), rot=(0, 0, a), parent=root)
        brd = box("MonumentBoard_%s" % key, (0.66, 0.075, 0.215), (0.62, 0, 0), M[board_mats[i]], bevel=0.022)
        attach(brd, arm)
        tip = mesh_from("MonumentTip_%s" % key, [(0.95, 0.0, 0.0), (1.13, 0.0, 0.125), (1.13, 0.0, -0.125)],
                        [(0, 1, 2)], M["rust"], smooth=False)
        attach(tip, arm)
        # little icon bars + brass pin
        ic = box("MonumentIcon_%s" % key, (0.32, 0.020, 0.045), (0.56, 0.045, 0.006), M["ink"])
        attach(ic, arm)
        ic2 = box("MonumentIcon2_%s" % key, (0.16, 0.020, 0.045), (0.48, 0.045, -0.055), M["ink"])
        attach(ic2, arm)
        pin = sphere("MonumentPin_%s" % key, 0.052, (0.32, 0, 0), M["brass"], seg=10, rings=6)
        attach(pin, arm)
    # top lantern
    attach(lathe("MonumentLanternCollar", [(0, 0), (0.36, 0), (0.36, 0.08), (0.30, 0.14), (0, 0.14)],
                 loc=(0, 0, 2.58), mat=M["brass"], seg=12), root)
    attach(lathe("MonumentLanternGlass", [(0, 0), (0.28, 0), (0.38, 0.10), (0.37, 0.46), (0.28, 0.60), (0.12, 0.66), (0, 0.66)],
                 loc=(0, 0, 2.70), mat=M["glow"], seg=8, smooth=False), root)
    for k in range(6):
        a = TAU * k / 6
        attach(tube("MonumentLanternRib%d" % k,
                    [(math.cos(a) * 0.285, math.sin(a) * 0.285, 2.72),
                     (math.cos(a) * 0.385, math.sin(a) * 0.385, 2.82),
                     (math.cos(a) * 0.375, math.sin(a) * 0.375, 3.15),
                     (math.cos(a) * 0.285, math.sin(a) * 0.285, 3.29)], 0.024, M["brass"], radial=5), root)
    attach(lathe("MonumentRoof", [(0, 0), (0.52, 0), (0.38, 0.16), (0.14, 0.34), (0.05, 0.38), (0, 0.40)],
                 loc=(0, 0, 3.34), mat=M["iron"], seg=8, smooth=False), root)
    attach(torus("MonumentRoofRim", 0.515, 0.035, (0, 0, 3.35), M["brass"], mseg=22, nseg=6), root)
    attach(sphere("MonumentFinial", 0.095, (0, 0, 3.80), M["brass"], seg=12, rings=8, scale=(1, 1, 1.15)), root)
    attach(tube("MonumentFinialPin", [(0, 0, 3.86), (0, 0, 4.10)], 0.026, M["brass"], radial=5,
                radii=[1.1, 0.3]), root)
    # book stacks at base + a crate
    book_stack("MonumentBookStackA", root, (0.92, -0.72, 0.08), seed=21, n=3, scale=0.82)
    book_stack("MonumentBookStackB", root, (-0.92, 0.52, 0.08), seed=22, n=2, scale=0.76)
    attach(box("MonumentCrate", (0.46, 0.42, 0.40), (-0.86, -0.68, 0.28), M["wood_warm"],
               rot=(0, 0, 0.25), bevel=0.020), root)


def build_noticeboard():
    root = empty("NoticeboardRoot", (-2.15, -1.75, 0.04), rot=(0, 0, 0.55))
    for sx in (-1, 1):
        attach(box("NoticePost%d" % sx, (0.10, 0.10, 1.95), (sx * 0.72, 0.0, 0.975), M["wood_dark"],
                   rot=(0, sx * 0.035, 0), bevel=0.018), root)
        attach(sphere("NoticePostCap%d" % sx, 0.075, (sx * 0.72, 0.0, 1.96), M["brass"], seg=10, rings=6), root)
    attach(box("NoticeBoard", (1.48, 0.10, 0.98), (0, -0.02, 1.36), M["wood_warm"], rot=(0.04, 0, 0), bevel=0.022), root)
    attach(box("NoticeBoardInner", (1.25, 0.045, 0.76), (0, -0.09, 1.36), M["canvas"], rot=(0.04, 0, 0)), root)
    papers = [(-0.38, 1.55, 0.34, 0.42, 0.04, "paper"), (0.05, 1.60, 0.30, 0.36, -0.06, "paper_light"),
              (0.40, 1.50, 0.28, 0.38, 0.08, "ochre_light"), (-0.12, 1.26, 0.36, 0.26, -0.03, "paper"),
              (-0.43, 1.22, 0.24, 0.30, 0.06, "paper_shade"), (0.33, 1.20, 0.34, 0.30, -0.05, "paper")]
    for i, (px, pz, pw, ph, rz, mk) in enumerate(papers):
        ob = box("NoticePaper_%d" % i, (pw, 0.025, ph), (px, -0.135, pz), M[mk], rot=(0.04, rz, 0), bevel=0.008)
        attach(ob, root)
        pin = sphere("NoticePin_%d" % i, 0.030, (px, -0.165, pz + ph * 0.38), M["rust"] if i % 2 else M["brass"],
                     seg=8, rings=5, scale=(1, 0.6, 1))
        attach(pin, root)
        for ln in range(2):
            attach(box("NoticeLine_%d_%d" % (i, ln), (pw * 0.62, 0.018, 0.022),
                       (px - pw * 0.05, -0.155, pz + 0.06 - ln * 0.075), M["ink"], rot=(0, rz, 0)), root)
    # little roof strip over the board
    attach(box("NoticeRoof", (1.72, 0.34, 0.08), (0, -0.03, 1.91), M["slate"], rot=(0.16, 0.02, 0), bevel=0.018), root)


def build_benches():
    spots = [(2.62, 0.88, 0.0, -1.86), (-2.76, 0.52, 0.0, 2.96), (-1.20, -2.58, 0.0, -1.14)]
    for i, (x, y, _, yaw) in enumerate(spots):
        root = empty("PlazaBench_%d" % i, (x, y, 0.035), rot=(0, 0, yaw))
        ww, wd = M["wood_warm"], M["wood_dark"]
        attach(box("BenchSeat%d" % i, (1.42, 0.44, 0.085), (0, 0, 0.48), ww, bevel=0.022), root)
        for sx in (-1, 1):
            attach(box("BenchBackPost%d_%d" % (i, sx), (0.085, 0.09, 0.55), (sx * 0.62, 0.18, 0.70),
                       wd, rot=(-0.16, 0, 0), bevel=0.016), root)
            attach(box("BenchLeg%d_%d" % (i, sx), (0.10, 0.42, 0.46), (sx * 0.56, 0.0, 0.24), wd, bevel=0.016), root)
        attach(box("BenchBackSlat%d" % i, (1.36, 0.075, 0.22), (0, 0.225, 0.84), ww, rot=(-0.16, 0, 0), bevel=0.022), root)
        attach(box("BenchBackSlat2%d" % i, (1.36, 0.075, 0.16), (0, 0.20, 0.63), ww, rot=(-0.16, 0, 0), bevel=0.02), root)
        for sx in (-1, 1):
            attach(tube("BenchArm%d_%d" % (i, sx), [(sx * 0.68, 0.16, 0.80), (sx * 0.72, 0.0, 0.72),
                                                    (sx * 0.68, -0.18, 0.56), (sx * 0.68, -0.18, 0.46)],
                        0.040, M["brass"], radial=6), root)


# ------------------------------------------------------------------ houses
def crooked_house(name, loc, yaw, scale, body_mat, roof_mat, accent, seed=0, sign="book", h1=1.15, h2=1.0):
    rng = random.Random(seed)
    root = empty(name, loc, rot=(0, 0, yaw))
    root.scale = (scale, scale, scale)
    w, d = 1.62, 1.32
    wd, ww, tb = M["wood_dark"], M["wood_warm"], M["timber"]

    def A(o):
        attach(o, root)
        return o

    # foundation + lower story
    A(box(name + "_Plinth", (w + 0.14, d + 0.14, 0.22), (0, 0, 0.11), M["stone"], bevel=0.04))
    A(box(name + "_Lower", (w, d, h1), (0, 0, 0.22 + h1 / 2), body_mat, bevel=0.045))
    for sx in (-1, 1):
        for sy in (-1, 1):
            A(box("%s_TimberLow_%d_%d" % (name, sx, sy), (0.105, 0.105, h1 + 0.06),
                  (sx * (w / 2 - 0.035), sy * (d / 2 - 0.035), 0.22 + h1 / 2), tb, bevel=0.018))
    A(box(name + "_BeamMid", (w + 0.14, d + 0.14, 0.105), (0, 0, 0.22 + h1), tb, bevel=0.02))
    # X-brace on front lower storey
    yf = -d / 2 - 0.045
    A(tube(name + "_BraceL", [(-w * 0.36, yf, 0.30), (w * 0.24, yf, 0.22 + h1 - 0.08)], 0.032, tb, radial=5))
    A(tube(name + "_BraceR", [(w * 0.36, yf, 0.30), (-w * 0.24, yf, 0.22 + h1 - 0.08)], 0.032, tb, radial=5))

    # jettied upper story, slightly skewed
    shift_x = rng.uniform(-0.10, 0.10)
    z_up = 0.22 + h1 + 0.06
    up_rot = rng.uniform(-0.035, 0.035)
    up_w, up_d = w + 0.20, d + 0.12
    A(box(name + "_Upper", (up_w, up_d, h2), (shift_x, 0.03, z_up + h2 / 2), body_mat, rot=(0, 0, up_rot), bevel=0.045))
    for sx in (-1, 1):
        for sy in (-1, 1):
            A(box("%s_TimberUp_%d_%d" % (name, sx, sy), (0.10, 0.10, h2 + 0.05),
                  (shift_x + sx * (up_w / 2 - 0.035), 0.03 + sy * (up_d / 2 - 0.035), z_up + h2 / 2),
                  tb, rot=(0, 0, up_rot), bevel=0.016))
    z_top = z_up + h2
    A(box(name + "_BeamTop", (up_w + 0.12, up_d + 0.12, 0.095), (shift_x, 0.03, z_top), tb, rot=(0, 0, up_rot), bevel=0.018))

    # crooked gable roof (ridge along X)
    roof_h = rng.uniform(0.82, 1.02)
    yaw_roof = rng.uniform(-0.055, 0.055)
    gable_roof(name + "_Roof", up_w + 0.16, up_d + 0.10, roof_h, roof_mat, M["brass"],
               loc=(shift_x + rng.uniform(-0.07, 0.07), 0.03, z_top + 0.01),
               rot=(rng.uniform(-0.025, 0.025), 0.0, yaw_roof), overhang=0.20, parent=root,
               battens=4, tile_mat=M["wood_dark"])
    # front gable wall triangle + attic round window
    front_y = 0.03 - up_d / 2 - 0.015
    tri_pediment(name + "_GableWall", up_w + 0.16, roof_h * 0.92, 0.11, body_mat,
                 loc=(shift_x + 0.02, front_y, z_top + 0.02), rot=(0, 0, yaw_roof * 0.6), parent=root)
    # trim beams along gable slopes
    A(tube(name + "_GableBeamL", [(shift_x - (up_w / 2 + 0.04), front_y - 0.06, z_top + 0.04),
                                  (shift_x, front_y - 0.06, z_top + roof_h * 0.94)], 0.040, tb, radial=5))
    A(tube(name + "_GableBeamR", [(shift_x + (up_w / 2 + 0.04), front_y - 0.06, z_top + 0.04),
                                  (shift_x, front_y - 0.06, z_top + roof_h * 0.94)], 0.040, tb, radial=5))
    at_z = z_top + roof_h * 0.42
    A(cyl(name + "_AtticPane", 0.135, 0.045, (shift_x, front_y - 0.065, at_z), M["glow_soft"], verts=18, rot=(PI / 2, 0, 0)))
    A(torus(name + "_AtticFrame", 0.155, 0.030, (shift_x, front_y - 0.075, at_z), tb, rot=(PI / 2, 0, 0), mseg=20, nseg=5))
    A(box(name + "_AtticBarV", (0.030, 0.05, 0.27), (shift_x, front_y - 0.095, at_z), tb))
    A(box(name + "_AtticBarH", (0.27, 0.05, 0.030), (shift_x, front_y - 0.095, at_z), tb))

    # chimney (offset, crooked) with smoke puffs
    cx = shift_x + up_w * 0.25
    cy = 0.03 + up_d * 0.14
    cz = z_top + roof_h * 0.52
    ch_mat = M["roof_rust"] if seed % 2 else M["stone"]
    A(box(name + "_Chimney", (0.34, 0.34, 1.38), (cx, cy, cz + 0.52), ch_mat, rot=(0.05, 0.06, 0.04), bevel=0.035))
    A(box(name + "_ChimneyCap", (0.44, 0.44, 0.10), (cx + 0.03, cy + 0.04, cz + 1.20), M["stone_light"],
          rot=(0.05, 0.06, 0.04), bevel=0.025))
    for k in (-1, 1):
        A(cyl(name + "_ChimneyPot%d" % k, 0.075, 0.22, (cx + 0.03 + k * 0.11, cy + 0.04, cz + 1.34),
              M["roof_rust"], verts=10, bevel=0.015))
    for k in range(3):
        A(sphere(name + "_Smoke%d" % k, 0.12 + k * 0.055, (cx + 0.22 + k * 0.16, cy + 0.10 - k * 0.03, cz + 1.55 + k * 0.28),
                 M["smoke"], seg=10, rings=6, scale=(1.0, 0.9, 0.8)))

    # door + step + little awning
    fx = shift_x * 0.5 - 0.22
    wall_y = -d / 2 - 0.02
    A(box(name + "_DoorFrame", (0.64, 0.14, 1.08), (fx, wall_y - 0.02, 0.22 + 0.55), M["timber"], bevel=0.03))
    A(box(name + "_Door", (0.48, 0.10, 0.94), (fx, wall_y - 0.08, 0.22 + 0.49), M["wood_warm"], bevel=0.025))
    A(sphere(name + "_Knob", 0.046, (fx + 0.15, wall_y - 0.145, 0.22 + 0.50), M["brass"], seg=10, rings=6))
    A(box(name + "_Transom", (0.42, 0.06, 0.14), (fx, wall_y - 0.07, 0.22 + 1.09), M["glow_soft"], bevel=0.01))
    A(box(name + "_Step", (0.86, 0.36, 0.14), (fx, wall_y - 0.22, 0.07), M["stone"], bevel=0.025))
    if seed % 2 == 0:
        A(box(name + "_DoorAwning", (0.92, 0.42, 0.065), (fx, wall_y - 0.25, 1.42), accent,
              rot=(0.24, 0, 0.02), bevel=0.016))

    # lit windows
    add_window(name + "_WinLow", root, fx + 0.55, -d / 2, 0.22 + 0.74, w=0.42, h=0.50, glow_mat=M["glow_soft"],
               frame_mat=tb, flower=(seed % 3 != 0), hood=(seed % 2 == 0))
    up_front_y = 0.03 - up_d / 2
    add_window(name + "_WinUp", root, shift_x - 0.28, up_front_y, z_up + h2 * 0.52, w=0.40, h=0.44,
               glow_mat=M["glow_soft"] if seed % 4 else M["glow"], frame_mat=tb, flower=(seed % 2 == 1))
    add_window(name + "_WinUp2", root, shift_x + 0.36, up_front_y, z_up + h2 * 0.52, w=0.30, h=0.45,
               glow_mat=M["glow_soft"], frame_mat=tb)
    # side window facing +X (visible on some houses)
    side_x = 0.03 + up_w / 2 + 0.01
    sidep = box(name + "_SidePane", (0.06, 0.36, 0.42), (side_x, -0.10, z_up + h2 * 0.52), M["glow_soft"], bevel=0.01)
    A(sidep)
    for sy in (-1, 1):
        A(box(name + "_SideFrame%d" % sy, (0.11, 0.075, 0.54), (side_x, -0.10 + sy * 0.22, z_up + h2 * 0.52), tb, bevel=0.012))
    A(box(name + "_SideSill", (0.16, 0.50, 0.08), (side_x + 0.02, -0.10, z_up + h2 * 0.52 - 0.25), tb, bevel=0.012))

    # hanging sign
    street_sign(name + "_Sign", root, 0.78, wall_y - 0.02, 1.36, kind=sign, accent=accent)
    # barrel + crate + little book pile by the door
    A(lathe(name + "_Barrel", [(0, 0), (0.17, 0), (0.21, 0.10), (0.22, 0.30), (0.19, 0.48),
                               (0.17, 0.52), (0, 0.52)], loc=(-0.86, wall_y - 0.28, 0.0), mat=M["wood_warm"], seg=14))
    for zz in (0.15, 0.36):
        A(torus("%s_BarrelBand_%d" % (name, int(zz * 100)), 0.212, 0.020, (-0.86, wall_y - 0.28, zz), M["iron"], mseg=14, nseg=5))
    book_stack(name + "_DoorBooks", root, (0.84, wall_y - 0.26, 0.0), seed=seed * 7 + 3, n=3, scale=0.62)
    # a canvas patch / torn banner on one side
    A(box(name + "_PatchBanner", (0.36, 0.035, 0.62), (-w / 2 - 0.035, -0.15, 0.22 + h1 * 0.54), accent,
          rot=(0, 0.06, 0.04), bevel=0.012))
    return root


def build_houses():
    specs = [
        ("HouseQuill", (-6.55, 1.95, 0.045), 1.26, 1.0, "plaster_paper", "slate", "teal", 11, "quill"),
        ("HouseInk", (-6.25, -1.35, 0.045), 1.80, 1.0, "plaster_ochre", "roof_rust", "rust", 12, "book"),
        ("HouseMug", (-0.30, 6.42, 0.045), 0.12, 0.88, "plaster_mist", "slate_dark", "ochre_light", 13, "mug"),
        ("HouseKey", (1.65, 6.28, 0.045), -0.20, 0.86, "plaster_moss", "roof_rust", "paper", 14, "key"),
        ("HouseScroll", (6.70, 2.95, 0.045), -1.16, 0.94, "plaster_paper", "slate", "rust", 15, "book"),
        ("HouseLamp", (2.28, -5.82, 0.045), -0.26, 0.70, "plaster_ochre", "slate_dark", "teal", 16, "mug"),
    ]
    for nm, loc, yaw, sc, bm, rm, acc, seed, sign in specs:
        crooked_house(nm, loc, yaw, sc, M[bm], M[rm], M[acc], seed=seed, sign=sign)
        # storey heights follow scale a bit
    # a tiny crooked shed by the harbour lane
    root = empty("HarbourShed", (5.15, 3.95, 0.045), rot=(0, 0, -1.08))
    A = lambda o: attach(o, root)  # noqa: E731
    A(box("HarbourShedBody", (1.35, 1.05, 1.45), (0, 0, 0.78), M["plaster_mist"], bevel=0.04))
    gable_roof("HarbourShedRoof", 1.55, 1.25, 0.62, M["roof_rust"], M["brass"], loc=(0, 0, 1.50),
               rot=(0.02, 0, -0.06), overhang=0.14, parent=root, battens=3, tile_mat=M["wood_dark"])
    A(box("HarbourShedDoor", (0.58, 0.08, 0.95), (0.0, -0.56, 0.58), M["wood_red"], bevel=0.022))
    A(box("HarbourShedBar", (0.65, 0.05, 0.08), (0, -0.61, 0.82), M["iron"]))
    A(sphere("HarbourShedLamp", 0.085, (0.48, -0.58, 1.22), M["glow"], seg=12, rings=8))
    A(lathe("HarbourShedLampCap", [(0, 0), (0.14, 0), (0.10, 0.07), (0, 0.10)], loc=(0.48, -0.58, 1.30), mat=M["brass"], seg=10))


# ------------------------------------------------------------------ landmark 1: AskHistorians
def build_history_gate():
    x, y = -2.65, 5.15
    root = empty("GateAskHistorians", (x, y, 0.05), rot=(0, 0, face_center_yaw(x, y)))
    A = lambda o: attach(o, root)  # noqa: E731
    stone, light, tb = M["stone"], M["stone_light"], M["timber"]
    wall = M["plaster_paper"]
    # steps
    A(box("HistStepLow", (2.72, 1.10, 0.16), (0, -1.02, 0.08), stone, bevel=0.03))
    A(box("HistStepHigh", (2.42, 0.86, 0.16), (0, -0.82, 0.24), light, bevel=0.028))
    # archive hall body (floor at 0.32)
    body_front = -0.62
    A(box("HistBody", (2.12, 1.62, 2.58), (0, 0.18, 0.32 + 1.29), wall, bevel=0.045))
    for sx in (-1, 1):
        for sy in (-1, 1):
            A(box("HistCorner_%d_%d" % (sx, sy), (0.30, 0.30, 2.66),
                  (sx * 0.98, 0.18 + sy * 0.74, 0.32 + 1.32), stone, bevel=0.035))
    A(box("HistBeamLow", (2.24, 1.74, 0.14), (0, 0.18, 0.77), tb, bevel=0.025))
    A(box("HistBeamHigh", (2.24, 1.74, 0.13), (0, 0.18, 2.82), tb, bevel=0.025))
    A(box("HistSideBeamL", (0.12, 1.70, 0.11), (-0.70, 0.18, 1.70), tb, bevel=0.02))
    A(box("HistSideBeamR", (0.12, 1.70, 0.11), (0.70, 0.18, 1.70), tb, bevel=0.02))
    # arched stone portal + wooden door
    door_y = body_front - 0.05
    A(box("HistDoor", (0.82, 0.10, 1.42), (0, door_y, 0.32 + 0.72), M["wood_dark"], bevel=0.03))
    for sx in (-1, 1):
        A(box("HistDoorPost%d" % sx, (0.20, 0.22, 1.55), (sx * 0.52, door_y - 0.02, 0.32 + 0.78), light, bevel=0.03))
        A(box("HistDoorHinge%d" % sx, (0.10, 0.05, 0.24), (sx * 0.30, door_y - 0.065, 0.32 + 0.55), M["brass"], bevel=0.015))
    for k in range(9):
        a = PI * k / 8
        blk = box("HistArch_%d" % k, (0.24, 0.22, 0.24), (math.cos(a) * 0.52, door_y - 0.02, 0.32 + 1.42 + math.sin(a) * 0.52),
                  light, rot=(0, PI / 2 - a, 0), bevel=0.03)
        A(blk)
    A(cyl("HistDoorFan", 0.34, 0.06, (0, door_y - 0.06, 0.32 + 1.44), M["glow_soft"], verts=18, rot=(PI / 2, 0, 0)))
    A(sphere("HistDoorKnob", 0.060, (0.24, door_y - 0.10, 0.32 + 0.68), M["brass"], seg=10, rings=6))
    # lit windows on the front facade
    add_window("HistWinLowL", root, -0.70, body_front, 1.26, w=0.34, h=0.72, frame_mat=tb, hood=True)
    add_window("HistWinLowR", root, 0.70, body_front, 1.26, w=0.34, h=0.72, frame_mat=tb, hood=True)
    add_window("HistWinHighL", root, -0.70, body_front, 2.34, w=0.30, h=0.42, frame_mat=tb)
    add_window("HistWinHighR", root, 0.70, body_front, 2.34, w=0.30, h=0.42, frame_mat=tb)
    # clock tower rising from the hall
    tx, ty = 0.14, 0.32
    A(box("HistTower", (1.42, 1.42, 2.95), (tx, ty, 2.78 + 1.475), wall, bevel=0.04))
    for sx in (-1, 1):
        for sy in (-1, 1):
            A(box("HistTowerQuoin_%d_%d" % (sx, sy), (0.24, 0.24, 2.98),
                  (tx + sx * 0.64, ty + sy * 0.64, 2.78 + 1.48), stone, bevel=0.028))
    for zz in (2.80, 3.86, 5.55):
        A(box("HistTowerBand_%d" % int(zz * 100), (1.56, 1.56, 0.13), (tx, ty, zz), tb, bevel=0.024))
    A(box("HistTowerCornice", (1.70, 1.70, 0.16), (tx, ty, 5.72), light, bevel=0.03))
    # clock face (facing front -Y)
    cz = 4.66
    cyy = ty - 0.71 - 0.04
    A(cyl("HistClockFace", 0.47, 0.08, (tx, cyy, cz), M["paper_light"], verts=32, rot=(PI / 2, 0, 0)))
    A(torus("HistClockRing", 0.48, 0.045, (tx, cyy - 0.02, cz), M["ochre"], rot=(PI / 2, 0, 0), mseg=30, nseg=6))
    A(torus("HistClockRingIn", 0.39, 0.020, (tx, cyy - 0.055, cz), M["rust"], rot=(PI / 2, 0, 0), mseg=26, nseg=5))
    for k in range(12):
        a = TAU * k / 12
        tick = box("HistTick_%d" % k, (0.045, 0.035, 0.11 if k % 3 == 0 else 0.065),
                   (tx + math.sin(a) * 0.35, cyy - 0.065, cz + math.cos(a) * 0.35), M["ink"],
                   rot=(0, a, 0))
        A(tick)
    # clock hands (~10:10)
    for hname, ang, hlen, hwid in (("Hour", -1.05, 0.25, 0.065), ("Minute", 0.72, 0.35, 0.048)):
        dx, dz = math.sin(ang), math.cos(ang)
        h = box("HistHand" + hname, (hwid, 0.035, hlen), (tx + dx * hlen * 0.5, cyy - 0.085, cz + dz * hlen * 0.5),
                M["ink"], rot=(0, ang, 0), bevel=0.01)
        A(h)
    A(sphere("HistClockHub", 0.075, (tx, cyy - 0.095, cz), M["brass"], seg=12, rings=8, scale=(1, 0.6, 1)))
    # belfry (open columns + bronze bell) above clock stage
    bz = 5.84
    for sx in (-1, 1):
        for sy in (-1, 1):
            A(box("HistBelfryCol_%d_%d" % (sx, sy), (0.20, 0.20, 1.02),
                  (tx + sx * 0.54, ty + sy * 0.54, bz + 0.51), tb, bevel=0.028))
    A(box("HistBelfryBeam", (1.36, 1.36, 0.15), (tx, ty, bz + 1.00), tb, bevel=0.025))
    A(box("HistBelfryArchL", (0.14, 0.16, 0.72), (tx - 0.50, ty - 0.56, bz + 0.55), light, bevel=0.02))
    A(box("HistBelfryArchR", (0.14, 0.16, 0.72), (tx + 0.50, ty - 0.56, bz + 0.55), light, bevel=0.02))
    A(box("HistBelfryHang", (0.82, 0.14, 0.11), (tx, ty, bz + 0.85), M["wood_dark"], bevel=0.02))
    A(sphere("HistBell", 0.27, (tx, ty, bz + 0.55), M["brass"], seg=18, rings=10, scale=(1, 1, 0.95)))
    A(cone("HistBellSkirt", 0.24, 0.36, 0.26, (tx, ty, bz + 0.34), M["brass"], verts=18))
    A(sphere("HistBellClapper", 0.075, (tx, ty, bz + 0.18), M["iron"], seg=10, rings=6))
    A(tube("HistBellRope", [(tx + 0.18, ty - 0.05, bz + 0.50), (tx + 0.22, ty - 0.08, bz - 0.50)], 0.020, M["paper_shade"], radial=5))
    # crooked slate spire + weathervane
    sp = lathe("HistSpire", [(0, 0), (1.16, 0), (0.72, 0.70), (0.16, 1.58), (0, 1.68)],
               loc=(tx, ty, bz + 1.08), mat=M["slate"], seg=4, smooth=False, rot=(0, 0.035, PI / 4))
    A(sp)
    for sx in (-1, 1):
        for sy in (-1, 1):
            A(tube("HistSpireRib_%d_%d" % (sx, sy),
                   [(tx + sx * 0.80, ty + sy * 0.80, bz + 1.10), (tx + sx * 0.40, ty + sy * 0.40, bz + 1.72),
                    (tx, ty, bz + 2.74)], 0.035, M["iron"], radial=5))
    A(sphere("HistSpireFinial", 0.10, (tx, ty, bz + 2.78), M["brass"], seg=12, rings=8))
    A(tube("HistWeatherRod", [(tx, ty, bz + 2.84), (tx, ty, bz + 3.38)], 0.032, M["brass"], radial=6))
    A(box("HistWeatherArrow", (0.62, 0.05, 0.07), (tx + 0.05, ty, bz + 3.24), M["ochre"], bevel=0.012))
    A(mesh_from("HistWeatherTip", [(tx + 0.36, ty, bz + 3.24 - 0.13), (tx + 0.36, ty, bz + 3.24 + 0.13),
                                    (tx + 0.62, ty, bz + 3.24)], [(0, 1, 2)], M["ochre"], smooth=False)) if False else None
    tip = mesh_from("HistWeatherTip", [(0, -0.12, 0), (0, 0.12, 0), (0.26, 0, 0)], [(0, 1, 2)], M["ochre"], smooth=False)
    tip.location = (tx + 0.36, ty, bz + 3.24)
    A(tip)
    # small orange pennant on the weather rod
    pen = mesh_from("HistPennant", [(0, 0, 0), (0, 0, -0.42), (0.72, 0, -0.19), (0.12, 0, -0.14)],
                    [(0, 1, 2), (0, 2, 3)], M["acc_history"], smooth=False)
    pen.location = (tx, ty, bz + 3.16)
    A(pen)
    pen2 = mesh_from("HistPennant2", [(0, 0.02, 0), (0, 0.02, -0.42), (0.72, 0.02, -0.19), (0.12, 0.02, -0.14)],
                     [(0, 2, 1), (0, 3, 2)], M["acc_history"], smooth=False)
    pen2.location = (tx, ty, bz + 3.16)
    A(pen2)

    # octagonal archive turret on the left
    ax, ay = -1.30, 0.28
    A(lathe("HistTurret", [(0, 0), (0.62, 0), (0.62, 3.55), (0.70, 3.68), (0.70, 3.84), (0.54, 3.92), (0, 3.92)],
            loc=(ax, ay, 0.30), mat=M["plaster_ochre"], seg=8, smooth=False))
    for zz in (0.34, 1.45, 2.65, 3.96):
        A(torus("HistTurretBand_%d" % int(zz * 100), 0.65, 0.040, (ax, ay, zz), tb, mseg=16, nseg=5))
    A(lathe("HistTurretRoof", [(0, 0), (0.84, 0), (0.60, 0.55), (0.10, 1.30), (0, 1.42)],
            loc=(ax, ay, 4.24), mat=M["slate_dark"], seg=8, smooth=False))
    A(sphere("HistTurretFinial", 0.085, (ax, ay, 5.69), M["brass"], seg=10, rings=6))
    A(tube("HistTurretPin", [(ax, ay, 5.72), (ax, ay, 6.05)], 0.024, M["brass"], radial=5))
    # tiny warm turret windows + book ledges
    for k, zz in enumerate((1.45, 2.45, 3.20)):
        add_window("HistTurretWin_%d" % k, root, ax - 0.08, ay - 0.58, zz, w=0.23, h=0.38,
                   glow_mat=M["glow_soft"] if k != 1 else M["glow"], frame_mat=tb)
    for k, (zz, yaw_s) in enumerate(((1.15, -0.9), (2.12, -1.1))):
        ledge = box("HistTurretLedge_%d" % k, (0.70, 0.24, 0.07), (ax - 0.28, ay - 0.55, zz), tb,
                    rot=(0, 0, yaw_s), bevel=0.02)
        A(ledge)
        for b in range(3):
            bk = box("HistTurretBook_%d_%d" % (k, b), (0.12, 0.20, 0.27 + (b % 2) * 0.06),
                     (ax - 0.46 + b * 0.16, ay - 0.57, zz + 0.19), [M["teal"], M["rust"], M["blue_book"]][b],
                     rot=(0, 0.08, yaw_s), bevel=0.012)
            A(bk)

    # dovecote on a post at the left front corner with three little pigeons
    dx, dy, dz = -0.92, -0.48, 3.22
    A(tube("HistDovePost", [(dx, dy, 2.10), (dx, dy, dz)], 0.06, tb, radial=6))
    A(box("HistDoveBox", (0.58, 0.46, 0.54), (dx, dy, dz + 0.27), M["paper"], bevel=0.025))
    A(lathe("HistDoveRoof", [(0, 0), (0.48, 0), (0.24, 0.28), (0, 0.33)], loc=(dx, dy, dz + 0.54), mat=M["roof_rust"], seg=4,
            smooth=False, rot=(0, 0, PI / 4), scale=(1.0, 0.85, 1.0)))
    for k in range(3):
        hx = dx - 0.16 + k * 0.16
        A(box("HistDoveHole_%d" % k, (0.085, 0.04, 0.11), (hx, dy - 0.235, dz + 0.32), M["ink"]))
        if k != 1:
            A(sphere("HistPigeon_%d" % k, 0.065, (hx, dy - 0.33, dz + 0.26), M["pigeon"], seg=10, rings=6,
                     scale=(0.9, 1.35, 0.9), rot=(0.25, 0, 0.3 * (k - 1))))
            A(sphere("HistPigeonHead_%d" % k, 0.040, (hx + 0.05 * (k - 0.5), dy - 0.40, dz + 0.34), M["pigeon_dark"],
                     seg=8, rings=5))
            A(sphere("HistPigeonBeak_%d" % k, 0.020, (hx + 0.07 * (k - 0.5), dy - 0.445, dz + 0.33), M["ochre_light"],
                     seg=6, rings=4, scale=(0.6, 1.2, 0.6)))
    # orange banner + gate beacon
    A(box("HistBanner", (0.34, 0.045, 0.86), (0.94, door_y - 0.02, 1.92), M["acc_history"], bevel=0.015))
    A(box("HistBannerTrim", (0.38, 0.06, 0.09), (0.94, door_y - 0.025, 2.38), M["ochre"], bevel=0.012))
    A(mesh_from("HistBannerTail", [(-0.17, 0, 0), (0.17, 0, 0), (0, 0, -0.28)], [(0, 1, 2)], M["acc_history"], smooth=False))
    A(bpy.context.scene.objects["HistBannerTail"]) if False else None
    tail = mesh_from("HistBannerTail", [(-0.17, 0, 0), (0.17, 0, 0), (0, 0, -0.28)], [(0, 1, 2)], M["acc_history"], smooth=False)
    tail.location = (0.94, door_y - 0.02, 1.49)
    A(tail)
    # banner front/back visible both sides: use thin box already double-volume (box has both sides)
    gate_beacon("HistBeacon", root, 1.62, -0.55, 0.0, M["acc_history"], h=4.8, scale=1.15)
    # book piles at the foot of the steps
    book_stack("HistBookStack", root, (-1.55, -0.95, 0.02), seed=101, n=4, scale=0.8)
    return root


# ------------------------------------------------------------------ landmark 2: NeutralPolitics
def flag_cloth(name, parent, pole_x, pole_y, z_top, width, height, mat, stripe_mat=None, direction=1):
    """Wavy flag mesh in XZ plane with painted stripe."""
    nu, nv = 8, 3
    verts, faces, uvs = [], [], []
    for iv in range(nv + 1):
        v = iv / nv
        for iu in range(nu + 1):
            u = iu / nu
            x = pole_x + direction * (0.06 + u * width)
            y = pole_y + 0.12 * math.sin(u * 7.5 + v * 1.2) * u
            z = z_top - v * height - 0.05 * (1 - u) * u
            verts.append((x, y, z))
            uvs.append((u, v))
    for iv in range(nv):
        for iu in range(nu):
            a = iv * (nu + 1) + iu
            b = a + 1
            c = a + nu + 2
            d = a + nu + 1
            faces.append((a, b, c, d) if direction > 0 else (a, d, c, b))
    ob = mesh_from(name, verts, faces, mat, smooth=True, uvs=uvs)
    attach(ob, parent)
    # back side copy (thin offset, reversed faces) so it is visible from all angles
    verts2 = [(p[0], p[1] + 0.02, p[2]) for p in verts]
    faces2 = [tuple(reversed(f)) for f in faces]
    ob2 = mesh_from(name + "_Back", verts2, faces2, mat, smooth=True, uvs=uvs)
    attach(ob2, parent)
    if stripe_mat is not None:
        for su0, su1 in ((0.30, 0.52),):
            for side, off in ((1, 0.0), (-1, 0.022)):
                vs, fs2 = [], []
                for iv in range(nv + 1):
                    v = iv / nv
                    for iu in range(2):
                        u = su0 + (su1 - su0) * iu
                        x = pole_x + direction * (0.06 + u * width)
                        y = pole_y + 0.12 * math.sin(u * 7.5 + v * 1.2) * u + off
                        z = z_top - v * height - 0.05 * (1 - u) * u
                        vs.append((x, y, z))
                for iv in range(nv):
                    a = iv * 2
                    b = a + 1
                    c = a + 3
                    d = a + 2
                    fs2.append((a, b, c, d) if (-side * direction) > 0 else (a, d, c, b))
                so = mesh_from("%s_Stripe%s" % (name, "F" if side > 0 else "B"), vs, fs2, stripe_mat, smooth=True)
                attach(so, parent)


def build_politics_gate():
    x, y = 3.85, 4.72
    root = empty("GateNeutralPolitics", (x, y, 0.05), rot=(0, 0, face_center_yaw(x, y)))
    A = lambda o: attach(o, root)  # noqa: E731
    stone, light, tb = M["stone"], M["stone_light"], M["timber"]
    # five broad steps
    for i in range(5):
        w = 3.06 - i * 0.13
        A(box("PolStep%d" % i, (w, 0.38, 0.145), (0, -1.12 + i * 0.28, 0.075 + i * 0.145),
              stone if i % 2 == 0 else M["cobble_a"], bevel=0.028))
    A(box("PolPodium", (2.68, 1.72, 0.36), (0, 0.18, 0.53), light, bevel=0.035))
    # hall body
    A(box("PolHall", (2.22, 1.55, 2.56), (0, 0.40, 0.70 + 1.28), M["plaster_paper"], bevel=0.045))
    for sx in (-1, 1):
        for sy in (-1, 1):
            A(box("PolHallQuoin_%d_%d" % (sx, sy), (0.24, 0.24, 2.62),
                  (sx * 1.03, 0.40 + sy * 0.70, 0.70 + 1.30), stone, bevel=0.03))
    # rusticated pilasters on the sides
    for sx in (-1, 1):
        for k in range(4):
            A(box("PolSideBlock_%d_%d" % (sx, k), (0.28, 0.32, 0.36),
                  (sx * 1.13, 0.05 + (k % 2) * 0.62, 1.02 + k * 0.52), stone if k % 2 else light, bevel=0.032))
    # double door (between the middle columns)
    dy = 0.40 - 0.775 - 0.04
    A(box("PolDoorFrame", (1.18, 0.16, 1.92), (0, dy - 0.01, 0.70 + 0.96), light, bevel=0.035))
    for sx in (-1, 1):
        A(box("PolDoor%d" % sx, (0.48, 0.10, 1.62), (sx * 0.25, dy - 0.09, 0.70 + 0.84), M["wood_red"], bevel=0.028))
        A(box("PolDoorPanel%d" % sx, (0.30, 0.04, 0.64), (sx * 0.25, dy - 0.15, 0.70 + 1.12), M["wood_dark"], bevel=0.015))
        A(box("PolDoorPanelLow%d" % sx, (0.30, 0.04, 0.50), (sx * 0.25, dy - 0.15, 0.70 + 0.48), M["wood_dark"], bevel=0.015))
        A(torus("PolDoorHandle%d" % sx, 0.075, 0.020, (sx * 0.09, dy - 0.17, 0.70 + 0.86), M["brass"],
                rot=(PI / 2, 0, 0), mseg=16, nseg=5))
    A(box("PolTransom", (0.88, 0.06, 0.20), (0, dy - 0.09, 0.70 + 1.84), M["glow_soft"], bevel=0.012))
    # portico columns
    col_y = 0.40 - 0.94
    for i, cx in enumerate((-1.02, -0.34, 0.34, 1.02)):
        col = lathe("PolColumn%d" % i, [(0, 0), (0.20, 0), (0.20, 0.08), (0.145, 0.16), (0.115, 0.34),
                                        (0.10, 1.92), (0.14, 2.05), (0.21, 2.10), (0.21, 2.22), (0, 2.22)],
                    loc=(cx, col_y, 0.70), mat=light if i % 2 == 0 else M["plaster_paper"], seg=14)
        A(col)
        A(torus("PolColBand%d" % i, 0.135, 0.030, (cx, col_y, 0.70 + 2.04), M["brass"], mseg=16, nseg=5))
    # entablature + frieze + rosettes
    A(box("PolEntablature", (2.58, 0.46, 0.28), (0, col_y, 3.04), M["plaster_paper"], bevel=0.03))
    A(box("PolFrieze", (2.42, 0.12, 0.16), (0, col_y - 0.24, 3.03), M["teal"], bevel=0.02))
    for k in range(5):
        A(sphere("PolRosette%d" % k, 0.055, (-0.84 + k * 0.42, col_y - 0.30, 3.03), M["brass"],
                 seg=10, rings=6, scale=(1, 0.5, 1)))
    # pediment + blue disc emblem
    A(tri_pediment("PolPediment", 2.72, 0.64, 0.42, M["plaster_paper"], loc=(0, col_y, 3.18)))
    A(tube("PolPedTrimL", [(-1.38, col_y - 0.23, 3.18), (0, col_y - 0.23, 3.84)], 0.050, M["ochre"], radial=5))
    A(tube("PolPedTrimR", [(0, col_y - 0.23, 3.84), (1.38, col_y - 0.23, 3.18)], 0.050, M["ochre"], radial=5))
    A(cyl("PolEmblemDisc", 0.245, 0.06, (0, col_y - 0.25, 3.48), M["acc_politics"], verts=26, rot=(PI / 2, 0, 0)))
    A(torus("PolEmblemRing", 0.265, 0.036, (0, col_y - 0.27, 3.48), M["brass"], rot=(PI / 2, 0, 0), mseg=24, nseg=5))
    A(box("PolEmblemBar", (0.12, 0.05, 0.34), (0, col_y - 0.295, 3.48), M["paper"], bevel=0.014))
    # roof behind the portico
    gable_roof("PolRoof", 2.55, 1.75, 0.92, M["slate"], M["brass"], loc=(0, 0.40, 3.20),
               rot=(0.0, 0.015, 0.03), overhang=0.20, parent=root, battens=5, tile_mat=M["wood_dark"])
    tri_pediment("PolGableRear", 2.40, 0.82, 0.12, M["plaster_paper"], loc=(0, 0.40 + 0.78, 3.22))
    attach(bpy.context.scene.objects["PolGableRear"], root)
    # warm windows on the hall beside the portico
    for sx in (-0.90, 0.90):
        add_window("PolWin%d" % int(sx * 100), root, sx, 0.40 - 0.775, 1.98, w=0.34, h=0.68,
                   glow_mat=M["glow_soft"], frame_mat=tb)
    # two flagpoles with wavy blue/ochre flags
    for k, sx in enumerate((-1.62, 1.62)):
        px, py = sx, -1.24
        A(lathe("PolFlagBase%d" % k, [(0, 0), (0.26, 0), (0.28, 0.08), (0.18, 0.16), (0.10, 0.22), (0, 0.24)],
                loc=(px, py, 0.0), mat=stone, seg=14))
        A(tube("PolFlagPole%d" % k, [(px, py, 0.20), (px, py, 2.7), (px, py, 4.75)], 0.070,
               M["wood_warm"], radial=8, radii=[1.15, 0.9, 0.65]))
        A(sphere("PolFlagTip%d" % k, 0.11, (px, py, 4.86), M["brass"], seg=12, rings=8))
        A(torus("PolFlagRing%d" % k, 0.085, 0.026, (px, py, 4.66), M["brass"], mseg=16, nseg=5))
        if k == 0:
            flag_cloth("PolFlagBlue", root, px, py, 4.58, 1.22, 0.70, M["flag_blue"], stripe_mat=M["ochre_light"], direction=-1)
        else:
            flag_cloth("PolFlagOchre", root, px, py, 4.58, 1.22, 0.70, M["flag_ochre"], stripe_mat=M["flag_blue"], direction=1)
    # debate podium in front-left
    pod = empty("DebatePodium", (-0.66, -1.64, 0.05), rot=(0, 0, 0.18), parent=root)
    Pa = lambda o: attach(o, pod)  # noqa: E731
    Pa(box("PodiumBase", (0.58, 0.46, 0.14), (0, 0, 0.07), stone, bevel=0.025))
    Pa(box("PodiumBody", (0.46, 0.38, 0.90), (0, 0, 0.58), M["wood_warm"], bevel=0.025))
    Pa(box("PodiumPanel", (0.32, 0.045, 0.58), (0, -0.215, 0.58), M["teal"], bevel=0.018))
    Pa(box("PodiumTop", (0.60, 0.48, 0.085), (0, -0.03, 1.06), M["wood_dark"], rot=(-0.24, 0, 0), bevel=0.022))
    Pa(box("PodiumPaper", (0.34, 0.26, 0.018), (0.02, -0.05, 1.115), M["paper_light"], rot=(-0.24, 0, 0.05)))
    Pa(tube("PodiumMic", [(0.18, -0.16, 1.09), (0.19, -0.18, 1.30), (0.11, -0.25, 1.40)], 0.020, M["brass"], radial=5))
    Pa(sphere("PodiumMicHead", 0.050, (0.10, -0.26, 1.42), M["iron"], seg=10, rings=6, scale=(1, 1, 0.8)))
    Pa(torus("PodiumSeal", 0.105, 0.026, (0, -0.245, 0.62), M["brass"], rot=(PI / 2, 0, 0), mseg=18, nseg=5))
    # scroll + books on the podium
    Pa(box("PodiumScroll", (0.22, 0.08, 0.07), (-0.20, 0.15, 1.10), M["paper_shade"], bevel=0.015))
    # gate beacon + hanging blue banners
    gate_beacon("PolBeacon", root, 1.66, -0.42, 0.0, M["acc_politics"], h=4.25, scale=1.05)
    for sx in (-0.60, 0.60):
        A(box("PolBanner%d" % int(sx * 10), (0.30, 0.04, 0.92), (sx, col_y - 0.23, 2.31), M["acc_politics"], bevel=0.012))
        A(mesh_from("PolBannerTail%d" % int(sx * 10), [(-0.15, 0, 0), (0.15, 0, 0), (0, 0, -0.24)],
                    [(0, 1, 2)], M["acc_politics"], smooth=False))
        tail = bpy.context.scene.objects["PolBannerTail%d" % int(sx * 10)]
        tail.location = (sx, col_y - 0.23, 1.85)
        A(tail)
    # book stacks + crates at the foot
    book_stack("PolBookStackA", root, (-1.50, -1.25, 0.02), seed=201, n=4, scale=0.75)
    book_stack("PolBookStackB", root, (1.36, -1.52, 0.02), seed=202, n=3, scale=0.70)
    return root


# ------------------------------------------------------------------ landmark 3: AmITheAsshole court
def scales_relief(name, parent, x, y, z):
    """Brass scales of justice relief on the courthouse frieze."""
    # backing panel
    p = box(name + "_Panel", (1.32, 0.09, 0.46), (x, y + 0.02, z), M["stone_dark"], bevel=0.025)
    attach(p, parent)
    yb = y - 0.055
    post = tube(name + "_Post", [(x, yb, z - 0.16), (x, yb, z + 0.04), (x, yb, z + 0.16)], 0.032, M["ochre_light"], radial=6)
    attach(post, parent)
    beam = tube(name + "_Beam", [(x - 0.44, yb, z + 0.11), (x, yb, z + 0.14), (x + 0.44, yb, z + 0.11)],
                0.028, M["ochre_light"], radial=6, radii=[0.7, 1.0, 0.7])
    attach(beam, parent)
    attach(sphere(name + "_Pivot", 0.055, (x, yb - 0.01, z + 0.14), M["brass"], seg=10, rings=6), parent)
    for sx in (-1, 1):
        px = x + sx * 0.40
        for k in (-1, 1):
            ch = tube("%s_Chain%d_%d" % (name, sx, k), [(px + k * 0.02, yb, z + 0.11),
                                                        (px + k * 0.10, yb - 0.01, z - 0.02)], 0.011,
                      M["brass"], radial=4)
            attach(ch, parent)
        bowl = lathe("%s_Pan%d" % (name, sx), [(0, 0), (0.085, 0.015), (0.13, 0.065), (0.145, 0.085),
                                               (0.135, 0.095), (0.0, 0.04)], loc=(px, yb - 0.01, z - 0.12),
                     mat=M["ochre_light"], seg=16)
        attach(bowl, parent)
    return


def build_court_gate():
    x, y = 6.02, 0.30
    root = empty("GateAmITheAsshole", (x, y, 0.05), rot=(0, 0, face_center_yaw(x, y)))
    A = lambda o: attach(o, root)  # noqa: E731
    stone, light, tb = M["stone"], M["stone_light"], M["timber"]
    # steps + podium
    for i in range(4):
        w = 3.20 - i * 0.16
        A(box("CourtStep%d" % i, (w, 0.38, 0.145), (0, -1.12 + i * 0.29, 0.075 + i * 0.145),
              stone if i % 2 else M["cobble_b"], bevel=0.028))
    A(box("CourtPodium", (2.82, 1.84, 0.34), (0, 0.16, 0.51), light, bevel=0.035))
    # courthouse facade
    front = 0.58 - 0.80 - 0.02
    A(box("CourtBody", (2.46, 1.58, 2.86), (0, 0.58, 0.68 + 1.43), M["plaster_mist"], bevel=0.045))
    for sx in (-1, 1):
        for sy in (-1, 1):
            A(box("CourtCorner_%d_%d" % (sx, sy), (0.30, 0.30, 2.92),
                  (sx * 1.13, 0.58 + sy * 0.72, 0.68 + 1.44), light, bevel=0.035))
    # horizontal stone courses on the body
    for zz in (1.10, 2.02, 2.90):
        A(box("CourtCourse_%d" % int(zz * 100), (2.58, 1.70, 0.11), (0, 0.58, zz), light, bevel=0.022))
    # side windows with warm glow
    for sx in (-0.92, 0.92):
        add_window("CourtWin%d" % int(sx * 100), root, sx, front, 1.86, w=0.38, h=0.82, glow_mat=M["glow_soft"],
                   frame_mat=tb, hood=True)
        add_window("CourtWinHi%d" % int(sx * 100), root, sx, front, 2.62, w=0.32, h=0.38, glow_mat=M["glow_soft"],
                   frame_mat=tb)
    # grand doors
    A(box("CourtDoorFrame", (1.40, 0.20, 2.12), (0, front - 0.03, 0.68 + 1.06), light, bevel=0.04))
    A(box("CourtDoorArch", (1.56, 0.25, 0.22), (0, front - 0.04, 0.68 + 2.16), M["ochre"], bevel=0.035))
    for sx in (-1, 1):
        A(box("CourtDoor%d" % sx, (0.58, 0.12, 1.88), (sx * 0.30, front - 0.14, 0.68 + 0.94), M["wood_red"], bevel=0.03))
        A(box("CourtDoorPanel%d" % sx, (0.38, 0.04, 0.62), (sx * 0.30, front - 0.205, 0.68 + 1.36), M["wood_dark"], bevel=0.018))
        A(box("CourtDoorPanelLow%d" % sx, (0.38, 0.04, 0.52), (sx * 0.30, front - 0.205, 0.68 + 0.52), M["wood_dark"], bevel=0.018))
        for k in range(3):
            A(sphere("CourtStud%d_%d" % (sx, k), 0.036, (sx * 0.30, front - 0.235, 1.02 + k * 0.35), M["brass"],
                     seg=8, rings=5, scale=(1, 0.6, 1)))
        A(torus("CourtDoorRing%d" % sx, 0.085, 0.022, (sx * 0.11, front - 0.24, 0.68 + 1.02), M["brass"],
                rot=(PI / 2, 0, 0), mseg=16, nseg=5))
    A(box("CourtPortalBase", (1.62, 0.28, 0.18), (0, front - 0.04, 0.68 + 0.02), stone, bevel=0.028))
    # four heavy portico columns
    col_y = 0.58 - 0.96
    for i, cx in enumerate((-1.00, -0.34, 0.34, 1.00)):
        A(lathe("CourtColumn%d" % i, [(0, 0), (0.21, 0), (0.21, 0.10), (0.155, 0.17), (0.135, 0.36),
                                      (0.125, 1.95), (0.16, 2.08), (0.22, 2.13), (0.22, 2.24), (0, 2.24)],
                loc=(cx, col_y, 0.68), mat=light if i % 2 else M["plaster_paper"], seg=14))
        # square capital block + base block
        A(box("CourtColCap%d" % i, (0.40, 0.40, 0.14), (cx, col_y, 0.68 + 2.18), stone, bevel=0.028))
        A(box("CourtColBase%d" % i, (0.42, 0.42, 0.12), (cx, col_y, 0.68 + 0.06), stone, bevel=0.026))
    # entablature, dentils, scales relief (on frieze)
    A(box("CourtEntablature", (2.76, 0.52, 0.30), (0, col_y, 3.08), M["plaster_paper"], bevel=0.03))
    for k in range(9):
        A(box("CourtDentil%d" % k, (0.14, 0.12, 0.10), (-1.08 + k * 0.27, col_y - 0.29, 2.93), light, bevel=0.014))
    scales_relief("CourtScales", root, 0.0, col_y - 0.30, 3.09)
    # pediment + teal emblem
    A(tri_pediment("CourtPediment", 2.88, 0.62, 0.44, M["plaster_paper"], loc=(0, col_y, 3.24)))
    A(tube("CourtPedTrimL", [(-1.46, col_y - 0.24, 3.24), (0, col_y - 0.24, 3.88)], 0.055, M["ochre"], radial=5))
    A(tube("CourtPedTrimR", [(0, col_y - 0.24, 3.88), (1.46, col_y - 0.24, 3.24)], 0.055, M["ochre"], radial=5))
    A(cyl("CourtEmblem", 0.20, 0.055, (0, col_y - 0.26, 3.49), M["acc_court"], verts=22, rot=(PI / 2, 0, 0)))
    A(torus("CourtEmblemRing", 0.225, 0.034, (0, col_y - 0.28, 3.49), M["brass"], rot=(PI / 2, 0, 0), mseg=22, nseg=5))
    # flat roof slab + balustrade + small dome cupola
    A(box("CourtRoofSlab", (2.68, 1.78, 0.16), (0, 0.58, 3.78), stone, bevel=0.03))
    A(box("CourtBalustradeRail", (2.56, 0.13, 0.10), (0, 0.58 - 0.76, 4.28), light, bevel=0.02))
    for k in range(6):
        A(lathe("CourtBaluster%d" % k, [(0, 0), (0.07, 0), (0.09, 0.08), (0.055, 0.18), (0.085, 0.26),
                                        (0.06, 0.34), (0, 0.36)], loc=(-1.05 + k * 0.42, 0.58 - 0.76, 3.86),
                mat=light, seg=10))
    for sx in (-1, 1):
        A(box("CourtBalCorner%d" % sx, (0.22, 0.22, 0.56), (sx * 1.16, 0.58 - 0.74, 4.12), light, bevel=0.035))
        A(sphere("CourtBalBall%d" % sx, 0.12, (sx * 1.16, 0.58 - 0.74, 4.48), M["brass"], seg=12, rings=8))
    # cupola dome set back on the roof
    dx, dy = 0.0, 0.88
    A(lathe("CourtDrum", [(0, 0), (0.56, 0), (0.52, 0.28), (0.46, 0.40), (0, 0.42)], loc=(dx, dy, 3.84), mat=M["plaster_paper"], seg=8, smooth=False))
    for k in range(4):
        a = TAU * k / 4 + PI / 4
        A(cyl("CourtDrumWin%d" % k, 0.07, 0.04, (dx + math.cos(a) * 0.50, dy + math.sin(a) * 0.50, 4.06),
              M["glow_soft"], verts=12, rot=(PI / 2, 0, a + PI / 2)))
    A(lathe("CourtDome", [(0, 0), (0.58, 0), (0.50, 0.24), (0.30, 0.48), (0.10, 0.60), (0, 0.64)],
            loc=(dx, dy, 4.24), mat=M["teal"], seg=16, smooth=True))
    A(torus("CourtDomeBand", 0.575, 0.030, (dx, dy, 4.26), M["brass"], mseg=22, nseg=5))
    A(sphere("CourtDomeFinial", 0.10, (dx, dy, 4.96), M["brass"], seg=10, rings=6))
    A(tube("CourtDomePin", [(dx, dy, 5.00), (dx, dy, 5.34)], 0.028, M["brass"], radial=5, radii=[1.0, 0.25]))
    # witness stand in front-left with paper + gavel
    ws = empty("WitnessStand", (-1.72, -1.50, 0.05), rot=(0, 0, 0.25), parent=root)
    W = lambda o: attach(o, ws)  # noqa: E731
    W(box("WitnessBase", (0.74, 0.56, 0.12), (0, 0, 0.06), stone, bevel=0.022))
    W(box("WitnessBody", (0.60, 0.46, 0.84), (0, 0, 0.54), M["wood_warm"], bevel=0.026))
    W(box("WitnessPanel", (0.42, 0.05, 0.52), (0, -0.235, 0.54), M["teal"], bevel=0.016))
    W(box("WitnessTop", (0.72, 0.56, 0.09), (0, 0, 1.00), M["wood_dark"], bevel=0.022))
    W(tube("WitnessRail", [(-0.32, -0.26, 1.24), (-0.32, -0.26, 1.08), (0.32, -0.26, 1.08), (0.32, -0.26, 1.24)],
           0.030, M["ochre"], radial=6))
    W(box("WitnessPaper", (0.34, 0.25, 0.018), (-0.12, 0.02, 1.055), M["paper_light"], rot=(0, 0, 0.12)))
    for li in range(2):
        W(box("WitnessLine%d" % li, (0.22, 0.020, 0.018), (-0.12, 0.02 - 0.035 + li * 0.07, 1.068), M["ink"], rot=(0, 0, 0.12)))
    # gavel
    W(box("WitnessGavelHead", (0.20, 0.10, 0.10), (0.18, -0.06, 1.10), M["wood_dark"], rot=(0, 0.2, 0.4), bevel=0.025))
    W(tube("WitnessGavelHandle", [(0.24, -0.02, 1.10), (0.40, 0.12, 1.12)], 0.025, M["wood_warm"], radial=6))
    W(cyl("WitnessGavelBlock", 0.12, 0.045, (0.19, -0.11, 1.065), M["iron"], verts=16))
    # teal banner + beacon + book stack
    A(box("CourtBanner", (0.32, 0.04, 0.88), (1.16, front - 0.03, 1.95), M["acc_court"], bevel=0.012))
    gate_beacon("CourtBeacon", root, 1.64, -0.50, 0.0, M["acc_court"], h=4.55, scale=1.1)
    book_stack("CourtBookStack", root, (1.32, -1.42, 0.02), seed=301, n=4, scale=0.78)
    return root


# ------------------------------------------------------------------ landmark 4: ExplainLikeImFive school
def build_school_gate():
    x, y = -4.15, -4.05
    root = empty("GateExplainLikeImFive", (x, y, 0.05), rot=(0, 0, face_center_yaw(x, y)))
    A = lambda o: attach(o, root)  # noqa: E731
    stone, light, tb = M["stone"], M["stone_light"], M["timber"]
    wall = M["plaster_paper"]
    # low steps
    A(box("SchStepLow", (2.50, 0.86, 0.14), (0, -1.04, 0.07), stone, bevel=0.028))
    A(box("SchStepHigh", (2.26, 0.64, 0.14), (0, -0.92, 0.21), light, bevel=0.026))
    # schoolhouse body
    front = -0.58
    A(box("SchBody", (2.22, 1.62, 2.10), (0, 0.22, 0.27 + 1.05), wall, bevel=0.045))
    for sx in (-1, 1):
        for sy in (-1, 1):
            A(box("SchCorner_%d_%d" % (sx, sy), (0.16, 0.16, 2.14),
                  (sx * 1.04, 0.22 + sy * 0.74, 0.27 + 1.07), tb, bevel=0.026))
    A(box("SchBeamMid", (2.34, 1.72, 0.12), (0, 0.22, 1.10), tb, bevel=0.022))
    A(box("SchBeamTop", (2.34, 1.72, 0.13), (0, 0.22, 2.34), tb, bevel=0.022))
    # door + round gable window + big warm classroom windows
    A(box("SchDoor", (0.64, 0.10, 1.18), (-0.52, front - 0.04, 0.27 + 0.60), M["wood_warm"], bevel=0.03))
    A(box("SchDoorTop", (0.82, 0.15, 0.14), (-0.52, front - 0.04, 0.27 + 1.24), tb, bevel=0.022))
    A(cyl("SchDoorRound", 0.17, 0.06, (-0.52, front - 0.06, 0.27 + 1.44), M["glow_soft"], verts=18, rot=(PI / 2, 0, 0)))
    A(torus("SchDoorRoundFrame", 0.19, 0.034, (-0.52, front - 0.075, 0.27 + 1.44), tb, rot=(PI / 2, 0, 0), mseg=20, nseg=5))
    A(sphere("SchDoorKnob", 0.05, (-0.28, front - 0.105, 0.27 + 0.58), M["brass"], seg=10, rings=6))
    add_window("SchWinBig", root, 0.52, front, 1.22, w=0.78, h=0.76, glow_mat=M["glow_soft"], frame_mat=tb, flower=True)
    add_window("SchWinSide", root, 0.0, 0.0, 0.0, w=0.0, h=0.0) if False else None
    # gable roof with ridge along local Y (rotate 90 deg): front gable triangle
    gable_roof("SchRoof", 1.78, 2.56, 0.98, M["slate"], M["brass"], loc=(0, 0.22, 2.38),
               rot=(0.015, 0.02, PI / 2 + 0.035), overhang=0.22, parent=root, battens=5, tile_mat=M["wood_dark"])
    # front gable wall triangle (world local facing -Y)
    tri_pediment("SchGableWall", 2.30, 0.92, 0.14, wall, loc=(-0.02, 0.22 - 0.76, 2.40))
    attach(bpy.context.scene.objects["SchGableWall"], root)
    A(tube("SchGableBeamL", [(-1.12, front - 0.11, 2.44), (0.0, front - 0.11, 3.28)], 0.050, tb, radial=5))
    A(tube("SchGableBeamR", [(0.0, front - 0.11, 3.28), (1.12, front - 0.11, 2.44)], 0.050, tb, radial=5))
    A(tube("SchGableBeamMid", [(0.0, front - 0.11, 2.44), (0.0, front - 0.11, 3.28)], 0.045, tb, radial=5))
    add_window("SchGableWin", root, 0.0, front - 0.07, 2.78, w=0.36, h=0.40, glow_mat=M["glow"], frame_mat=tb)
    # little open bell cote near the front of the ridge
    bc_y = -0.17
    bc_z = 3.42
    for sx in (-1, 1):
        A(tube("SchBellPost%d" % sx, [(sx * 0.32, bc_y, bc_z - 0.20), (sx * 0.32, bc_y, bc_z + 0.55)], 0.055, tb, radial=6))
    A(box("SchBellBeam", (0.86, 0.22, 0.11), (0, bc_y, bc_z + 0.58), tb, bevel=0.022))
    A(box("SchBellCross", (0.90, 0.11, 0.10), (0, bc_y, bc_z + 0.12), tb, bevel=0.02))
    gable_roof("SchBellRoof", 1.15, 0.66, 0.48, M["roof_rust"], M["brass"], loc=(0, bc_y, bc_z + 0.64),
               rot=(0, 0, PI / 2), overhang=0.10, parent=root, battens=2, tile_mat=M["wood_dark"], finials=False)
    A(sphere("SchBell", 0.20, (0, bc_y, bc_z + 0.28), M["brass"], seg=16, rings=10, scale=(1, 1, 0.95)))
    A(cone("SchBellSkirt", 0.19, 0.28, 0.21, (0, bc_y, bc_z + 0.10), M["brass"], verts=16))
    A(sphere("SchBellClapper", 0.055, (0, bc_y, bc_z - 0.04), M["iron"], seg=8, rings=5))
    A(tube("SchBellRope", [(0.10, bc_y - 0.04, bc_z + 0.15), (0.12, bc_y - 0.04, bc_z - 0.55)], 0.018,
           M["paper_shade"], radial=4))
    # chalkboard A-frame stand in front
    cb = empty("ChalkboardStand", (0.62, -1.34, 0.04), rot=(0, 0, 0.10), parent=root)
    C = lambda o: attach(o, cb)  # noqa: E731
    for sx in (-1, 1):
        C(box("ChalkLeg%d" % sx, (0.08, 0.09, 1.30), (sx * 0.54, 0.12, 0.64), tb, rot=(-0.20, sx * 0.06, 0), bevel=0.018))
        C(box("ChalkLegFront%d" % sx, (0.075, 0.085, 1.28), (sx * 0.54, -0.22, 0.62), tb, rot=(0.20, sx * 0.06, 0), bevel=0.018))
    C(box("ChalkBoard", (1.04, 0.07, 0.76), (0, -0.10, 0.84), M["teal_dark"], rot=(-0.18, 0, 0), bevel=0.014))
    C(box("ChalkBoardBack", (0.98, 0.055, 0.70), (0, 0.035, 0.84), M["teal_dark"], rot=(0.18, 0, 0), bevel=0.014))
    C(box("ChalkTray", (1.12, 0.20, 0.07), (0, -0.26, 0.38), M["wood_warm"], rot=(-0.10, 0, 0), bevel=0.018))
    # chalk drawings: sun, 1+1, wave lines
    yb = -0.185
    C(torus("ChalkSun", 0.11, 0.022, (-0.28, yb, 0.94), M["paper_light"], rot=(PI / 2 - 0.18, 0, 0), mseg=18, nseg=5))
    for k in range(6):
        a = TAU * k / 6
        C(box("ChalkSunRay%d" % k, (0.018, 0.022, 0.10), (-0.28 + math.cos(a) * 0.19, yb - 0.025, 0.94 + math.sin(a) * 0.19),
              M["paper_light"], rot=(0, -a, 0)))
    for k in range(3):
        C(box("ChalkLine%d" % k, (0.34 - k * 0.04, 0.020, 0.035), (0.22, yb, 1.04 - k * 0.15), M["paper_light"], rot=(0, 0.05 * k, 0)))
    C(box("ChalkPlusH", (0.16, 0.020, 0.035), (0.12, yb, 0.62), M["ochre_light"]))
    C(box("ChalkPlusV", (0.035, 0.020, 0.16), (0.12, yb, 0.62), M["ochre_light"]))
    C(box("ChalkNumber", (0.18, 0.020, 0.035), (0.32, yb, 0.62), M["rust"]))
    for k in range(2):
        C(box("ChalkStick%d" % k, (0.16, 0.045, 0.045), (-0.30 + k * 0.25, -0.28, 0.435), M["paper_light"], rot=(0, 0, 0.15 * k)))
    # giant pencil sign (oversized, leans over the schoolhouse)
    px, py = -1.58, -0.70
    pen_root = empty("GiantPencil", (px, py, 0.02), rot=(0.10, 0.155, 0.22), parent=root)
    P = lambda o: attach(o, pen_root)  # noqa: E731
    P(lathe("PencilEraser", [(0, 0), (0.20, 0), (0.225, 0.05), (0.215, 0.24), (0, 0.24)],
            loc=(0, 0, 0.06), mat=M["canvas_rust"], seg=12, smooth=True))
    P(cyl("PencilFerrule", 0.232, 0.22, (0, 0, 0.40), M["brass"], verts=12, bevel=0.02))
    P(torus("PencilFerruleBand", 0.238, 0.022, (0, 0, 0.40), M["ochre"], mseg=18, nseg=5))
    P(lathe("PencilBody", [(0, 0.50), (0.235, 0.50), (0.235, 3.20), (0, 3.20)], mat=M["pencil_yellow"], seg=6, smooth=False))
    # painted facets: two narrow dark stripes on body faces
    for k in range(2):
        P(box("PencilFacetStripe%d" % k, (0.075, 0.032, 2.62), ((k - 0.5) * 0.17, -0.205, 1.85),
              M["ochre"], rot=(0, 0, 0.0)))
    P(torus("PencilBodyBandLo", 0.238, 0.025, (0, 0, 0.62), M["rust"], mseg=18, nseg=5))
    P(torus("PencilBodyBandHi", 0.238, 0.025, (0, 0, 3.10), M["rust"], mseg=18, nseg=5))
    P(lathe("PencilWoodCone", [(0, 3.20), (0.235, 3.20), (0.17, 3.44), (0.055, 3.70), (0, 3.74)],
            mat=M["paper_shade"], seg=12, smooth=False))
    P(lathe("PencilLead", [(0, 3.62), (0.070, 3.63), (0.035, 3.80), (0, 3.86)], mat=M["ink"], seg=12, smooth=False))
    # paper tag hanging from the pencil
    P(tube("PencilTagString", [(0.20, -0.10, 3.15), (0.40, -0.24, 2.90), (0.42, -0.28, 2.78)], 0.014, M["paper_shade"], radial=4))
    P(box("PencilTag", (0.46, 0.045, 0.34), (0.43, -0.28, 2.60), M["paper"], rot=(0.10, 0.06, 0.16), bevel=0.016))
    for li in range(2):
        P(box("PencilTagLine%d" % li, (0.28, 0.02, 0.045), (0.43, -0.305, 2.66 - li * 0.10), M["ink"], rot=(0.10, 0.06, 0.16)))
    # wooden A-frame prop holding the pencil
    A(tube("PencilPropStake", [(px + 0.22, py + 0.06, 0.04), (px + 0.10, py + 0.02, 0.92), (px + 0.02, py, 1.42)], 0.065,
           M["wood_warm"], radial=6, radii=[1.15, 1.0, 0.8]))
    A(torus("PencilPropBand", 0.28, 0.042, (px + 0.015, py, 1.37), M["iron"], mseg=18, nseg=5, rot=(0.10, 0.155, 0.22)))
    # ABC blocks near the door
    for i, (bx, by, bz, mat) in enumerate(((-1.12, -0.54, 0.20, M["paper"]), (-0.86, -1.02, 0.18, M["teal"]), (-0.98, -0.78, 0.52, M["ochre_light"]))):
        A(box("SchBlock%d" % i, (0.34, 0.34, 0.34), (bx, by, bz), mat, rot=(0, 0, 0.18 * i), bevel=0.035))
        A(box("SchBlockMark%d" % i, (0.14, 0.022, 0.16), (bx, by - 0.172, bz), M["ink"], rot=(0, 0, 0.18 * i)))
    # yellow banner + beacon + books
    A(box("SchBanner", (0.32, 0.04, 0.82), (0.98, front - 0.03, 2.02), M["acc_school"], bevel=0.012))
    A(mesh_from("SchBannerTail", [(-0.16, 0, 0), (0.16, 0, 0), (0, 0, -0.24)], [(0, 1, 2)], M["acc_school"], smooth=False))
    st = bpy.context.scene.objects["SchBannerTail"]
    st.location = (0.98, front - 0.03, 1.61)
    A(st)
    gate_beacon("SchBeacon", root, 1.60, -0.42, 0.0, M["acc_school"], h=4.35, scale=1.08)
    # outward-facing blackboard sign above the back gable so the school reads as a
    # landmark from the harbour-side hero angle as well
    sb = empty("SchBackBlackboard", (-0.02, 1.04, 3.36), rot=(0.10, 0.0, PI), parent=root)
    S = lambda o: attach(o, sb)  # noqa: E731
    for sx in (-1, 1):
        A(tube("SchBackPost%d" % sx, [(sx * 0.60, 0.72, 3.05), (sx * 0.60, 1.06, 3.86)], 0.050, tb, radial=6))
    S(box("SchBackFrame", (1.62, 0.11, 0.98), (0, 0.0, 0.20), M["wood_warm"], rot=(0.06, 0.0, 0.02), bevel=0.032))
    S(box("SchBackSlate", (1.42, 0.055, 0.78), (0, -0.072, 0.20), M["teal_dark"], rot=(0.06, 0.0, 0.02), bevel=0.012))
    S(box("SchBackCap", (1.78, 0.16, 0.10), (0.02, -0.02, 0.73), M["ochre"], rot=(0.06, 0.0, 0.02), bevel=0.025))
    # chalk drawings: sun, 1+1, tally lines, star
    yb = -0.112
    S(torus("SchBackRing", 0.135, 0.026, (-0.42, yb, 0.34), M["paper_light"], rot=(PI / 2, 0, 0), mseg=18, nseg=5))
    for k in range(6):
        a = TAU * k / 6.0
        S(box("SchBackRay%d" % k, (0.022, 0.024, 0.10), (-0.42 + math.cos(a) * 0.22, yb, 0.34 + math.sin(a) * 0.22),
             M["paper_light"], rot=(0, -a, 0)))
    S(box("SchBackPlusH", (0.20, 0.022, 0.042), (-0.02, yb, 0.22), M["ochre_light"]))
    S(box("SchBackPlusV", (0.042, 0.022, 0.20), (-0.02, yb, 0.22), M["ochre_light"]))
    S(box("SchBackNumA", (0.05, 0.022, 0.20), (0.28, yb, 0.24), M["paper_light"], rot=(0, 0.12, 0)))
    for k in range(3):
        S(box("SchBackTally%d" % k, (0.032, 0.022, 0.22), (0.48 + k * 0.065, yb, 0.24), M["paper_light"]))
    S(box("SchBackTallySlash", (0.24, 0.024, 0.036), (0.54, yb, 0.24), M["rust"], rot=(0, 0.55, 0)))
    # yellow pennant on the back ridge
    A(tube("SchBackPole", [(0.0, 0.42, 3.30), (0.02, 0.46, 4.42)], 0.038, M["wood_dark"], radial=6))
    A(sphere("SchBackPoleCap", 0.070, (0.02, 0.46, 4.46), M["brass"], seg=10, rings=6))
    A(mesh_from("SchBackPennant", [(0.0, 0, 0), (0.70, 0, -0.18), (0.0, 0, -0.36)], [(0, 1, 2)], M["acc_school"], smooth=False))
    spenn = bpy.context.scene.objects["SchBackPennant"]
    spenn.location = (0.03, 0.46, 4.40)
    A(spenn)
    book_stack("SchBookStack", root, (1.38, -1.22, 0.02), seed=401, n=3, scale=0.78)
    return root


# ------------------------------------------------------------------ landmark 5: HistoryMemes theatre
def theatre_mask(name, parent, x, y, z, happy=True, mat=None, tilt=0.0):
    mat = mat or M["paper_light"]
    face = sphere(name + "_Face", 0.255, (x, y, z), mat, seg=20, rings=12, scale=(0.92, 0.36, 1.16),
                  rot=(0, tilt, 0))
    attach(face, parent)
    # eyes + brows
    for sx in (-1, 1):
        ey = y - 0.085
        ex = x + sx * 0.09 * math.cos(tilt)
        ez = z + 0.075 + sx * 0.09 * math.sin(tilt)
        attach(sphere("%s_Eye%d" % (name, sx), 0.042, (ex, ey, ez + 0.02), M["ink"], seg=10, rings=6,
                      scale=(1.0, 0.45, 0.75)), parent)
        brow = tube("%s_Brow%d" % (name, sx),
                    [(ex - sx * 0.055, ey - 0.005, ez + 0.125 - (0.035 if not happy else -0.02)),
                     (ex + sx * 0.045, ey - 0.005, ez + 0.11 + (0.045 if not happy else 0.02))],
                    0.020, M["ink"], radial=4)
        attach(brow, parent)
    # mouth
    yb = y - 0.098
    if happy:
        pts = [(x - 0.125, yb, z - 0.055), (x - 0.06, yb, z - 0.125), (x, yb, z - 0.145),
               (x + 0.06, yb, z - 0.125), (x + 0.125, yb, z - 0.055)]
    else:
        pts = [(x - 0.12, yb, z - 0.135), (x - 0.055, yb, z - 0.065), (x, yb, z - 0.05),
               (x + 0.055, yb, z - 0.065), (x + 0.12, yb, z - 0.135)]
    mth = tube(name + "_Mouth", pts, 0.024, M["ink"], radial=5)
    attach(mth, parent)


def build_memes_gate():
    x, y = 4.15, -4.18
    root = empty("GateHistoryMemes", (x, y, 0.05), rot=(0, 0, face_center_yaw(x, y)))
    A = lambda o: attach(o, root)  # noqa: E731
    stone, light, tb = M["stone"], M["stone_light"], M["timber"]
    wall = M["plaster_rust"]
    # steps + red carpet strip
    A(box("MemStepLow", (2.62, 0.78, 0.14), (0, -1.08, 0.07), stone, bevel=0.028))
    A(box("MemStepHigh", (2.38, 0.56, 0.14), (0, -0.96, 0.21), light, bevel=0.026))
    A(box("MemCarpet", (0.92, 1.34, 0.035), (0, -1.42, 0.155), M["rust"], rot=(0.0, 0, 0.015), bevel=0.006))
    for sx in (-1, 1):
        A(box("MemCarpetEdge%d" % sx, (0.055, 1.36, 0.040), (sx * 0.45, -1.42, 0.158), M["ochre"], bevel=0.006))
    # theatre shell
    front = 0.12 - 0.80 - 0.02
    A(box("MemBody", (2.46, 1.70, 2.96), (0, 0.28, 0.27 + 1.48), wall, bevel=0.05))
    # slightly crooked facade slab
    A(box("MemFacade", (2.62, 0.26, 3.18), (0.03, 0.28 - 0.86, 0.27 + 1.56), M["plaster_ochre"],
          rot=(0.035, 0.012, 0.018), bevel=0.04))
    for sx in (-1, 1):
        A(box("MemFacadePilaster%d" % sx, (0.28, 0.34, 3.26), (sx * 1.20, 0.28 - 0.86, 0.27 + 1.58), stone,
              bevel=0.032))
        A(box("MemFacadePilCap%d" % sx, (0.38, 0.42, 0.16), (sx * 1.20, 0.28 - 0.86, 0.27 + 3.22), M["ochre"], bevel=0.03))
    # entrance doors (dark wood + brass star studs)
    dfy = front - 0.12
    A(box("MemDoorArch", (1.26, 0.16, 2.12), (0, dfy, 0.27 + 1.02), tb, bevel=0.035))
    for sx in (-1, 1):
        A(box("MemDoor%d" % sx, (0.50, 0.10, 1.74), (sx * 0.265, dfy - 0.08, 0.27 + 0.87), M["wood_red"], bevel=0.028))
        A(box("MemDoorPanel%d" % sx, (0.30, 0.04, 0.56), (sx * 0.265, dfy - 0.14, 0.27 + 1.28), M["wood_dark"], bevel=0.016))
        A(torus("MemDoorStar%d" % sx, 0.085, 0.022, (sx * 0.12, dfy - 0.16, 0.27 + 0.92), M["brass"],
                rot=(PI / 2, 0, 0), mseg=16, nseg=5))
    # poster wall above the marquee: big board + overlapping playbills
    py = dfy - 0.005
    A(box("MemPosterBoard", (2.00, 0.08, 1.14), (0.0, py - 0.01, 2.66), M["wood_dark"], rot=(0.02, 0, 0), bevel=0.02))
    posters = [(-0.58, 2.72, 0.76, 0.86, 0.03, "paper_light", "acc_memes"),
               (0.14, 2.60, 0.58, 0.78, -0.06, "ochre_light", "teal"),
               (0.62, 2.76, 0.46, 0.72, 0.09, "canvas", "rust"),
               (-0.12, 2.94, 0.46, 0.38, -0.03, "paper", "ochre")]
    for i, (px, pz, pw, ph, rz, mk, accent) in enumerate(posters):
        A(box("MemPoster%d" % i, (pw, 0.035, ph), (px, py - 0.055 - i * 0.004, pz), M[mk], rot=(0, rz, 0), bevel=0.012))
        # poster graphics: bold blocks + face disc
        if i == 0:
            A(cyl("MemPosterSun0", 0.20, 0.030, (px + 0.08, py - 0.085, pz + 0.17), M[accent], verts=20, rot=(PI / 2, 0, 0)))
            for k in range(3):
                A(box("MemPosterBar0_%d" % k, (0.42 - k * 0.06, 0.025, 0.05), (px - 0.10, py - 0.09, pz - 0.04 - k * 0.12),
                      M["ink"], rot=(0, 0.05, 0)))
        elif i == 1:
            A(sphere("MemPosterFace1", 0.17, (px - 0.05, py - 0.085, pz + 0.13), M[accent], seg=16, rings=10, scale=(1, 0.3, 1.15)))
            A(box("MemPosterLine1", (0.28, 0.025, 0.055), (px + 0.05, py - 0.09, pz - 0.18), M["ink"], rot=(0, -0.06, 0)))
        elif i == 2:
            for k in range(3):
                A(box("MemPosterBand2_%d" % k, (0.32, 0.025, 0.075), (px, py - 0.085, pz + 0.18 - k * 0.16),
                      M["acc_memes"] if k == 1 else M["ink"], rot=(0, 0.08, 0)))
        else:
            A(box("MemPosterLabel3", (0.28, 0.025, 0.075), (px, py - 0.085, pz + 0.03), M[accent]))
            A(box("MemPosterLabel3b", (0.20, 0.025, 0.045), (px, py - 0.085, pz - 0.08), M["ink"]))
    # marquee canopy with glowing bulbs
    A(box("MemMarquee", (2.70, 0.82, 0.16), (0, 0.28 - 1.00, 3.42), M["roof_rust"], rot=(0.16, 0.0, 0.018), bevel=0.03))
    A(box("MemMarqueeFascia", (2.74, 0.12, 0.26), (0, 0.28 - 1.40, 3.30), M["wood_dark"], bevel=0.025))
    for k in range(9):
        bx = -1.16 + k * 0.29
        A(sphere("MemBulb%d" % k, 0.075, (bx, 0.28 - 1.475, 3.42), M["glow"], seg=10, rings=6))
    for sx in (-1, 1):
        A(tube("MemMarqueeRod%d" % sx, [(sx * 1.22, 0.28 - 1.36, 3.22), (sx * 1.18, 0.28 - 0.96, 2.56)], 0.040, M["brass"], radial=5))
    # roof behind (ridge along X) with red-iron tiles + crooked chimney
    gable_roof("MemRoof", 2.58, 1.88, 1.04, M["slate_dark"], M["brass"], loc=(0.03, 0.28, 3.24),
               rot=(0.0, 0.045, 0.035), overhang=0.22, parent=root, battens=5, tile_mat=M["wood_dark"])
    A(box("MemRoofChimney", (0.40, 0.36, 1.12), (0.74, 0.72, 4.06), M["stone"], rot=(0.05, 0.08, 0.06), bevel=0.035))
    A(box("MemRoofChimneyCap", (0.50, 0.46, 0.10), (0.78, 0.76, 4.64), M["stone_light"], rot=(0.05, 0.08, 0.06), bevel=0.025))
    # roof signboard with two theatre masks (comedy + tragedy)
    sy = 0.28 - 0.84
    sz = 4.28
    for sx in (-1, 1):
        A(tube("MemSignPost%d" % sx, [(sx * 0.78, 0.28 - 0.28, 3.36), (sx * 0.78, sy, sz + 0.12)], 0.055, tb, radial=6))
    A(box("MemSignBoard", (1.86, 0.12, 0.82), (0.03, sy, sz), M["wood_dark"], rot=(0.0, 0.03, 0.035), bevel=0.03))
    A(box("MemSignPanel", (1.62, 0.05, 0.60), (0.03, sy - 0.085, sz), M["paper_shade"], rot=(0.0, 0.03, 0.035), bevel=0.015))
    theatre_mask("MemMaskHappy", root, -0.37, sy - 0.17, sz + 0.00, happy=True, mat=M["paper_light"], tilt=-0.18)
    theatre_mask("MemMaskSad", root, 0.43, sy - 0.17, sz + 0.00, happy=False, mat=M["acc_mist"] if "acc_mist" in M else M["plaster_mist"], tilt=0.18)
    for sx in (-1, 1):
        for k in (-1, 1):
            A(sphere("MemSignBulb%d_%d" % (sx, k), 0.055, (0.03 + sx * 0.93, sy - 0.08, sz + k * 0.40), M["glow"], seg=8, rings=5))
    # crooked poster wing wall on the left, covered in overlapping playbills
    wing = empty("MemPosterWall", (-1.78, -0.58, 0.04), rot=(0, 0, -0.22), parent=root)
    W = lambda o: attach(o, wing)  # noqa: E731
    A(bpy.context.scene.objects["MemPosterWall"]) if False else None
    W(box("PosterWallBody", (0.96, 0.28, 2.20), (0, 0, 1.10), M["plaster_mist"], rot=(0.03, -0.05, -0.03), bevel=0.035))
    W(box("PosterWallCap", (1.08, 0.38, 0.12), (0.02, 0, 2.26), M["roof_rust"], rot=(0.03, 0.12, -0.03), bevel=0.026))
    wposters = [(-0.16, 1.78, 0.52, 0.58, 0.06, "paper"), (0.20, 1.52, 0.46, 0.54, -0.08, "ochre_light"),
                (-0.14, 1.22, 0.50, 0.46, -0.03, "paper_light"), (0.13, 0.84, 0.52, 0.48, 0.07, "rust"),
                (-0.12, 0.48, 0.50, 0.42, -0.05, "canvas"), (0.20, 1.98, 0.34, 0.30, 0.11, "acc_memes")]
    for i, (px, pz, pw, ph, rz, mk) in enumerate(wposters):
        W(box("PosterW%d" % i, (pw, 0.035, ph), (px, -0.165 - i * 0.003, pz), M[mk], rot=(0, rz, 0), bevel=0.012))
        if i % 2 == 0:
            W(box("PosterWBar%d" % i, (pw * 0.58, 0.025, 0.06), (px, -0.19, pz + ph * 0.12), M["ink"], rot=(0, rz, 0)))
            W(box("PosterWBar2%d" % i, (pw * 0.42, 0.025, 0.05), (px + 0.02, -0.19, pz - 0.04), M["ink"], rot=(0, rz, 0)))
        else:
            W(cyl("PosterWDisc%d" % i, 0.105, 0.028, (px + 0.02, -0.19, pz + 0.06), M["teal_dark"], verts=16, rot=(PI / 2, 0, 0)))
            W(box("PosterWBar%d" % i, (pw * 0.50, 0.025, 0.05), (px, -0.19, pz - 0.12), M["ink"], rot=(0, rz, 0)))
    # playbill easel on the right front
    pl = empty("PlaybillEasel", (1.66, -1.32, 0.05), rot=(0, 0, -0.18), parent=root)
    E = lambda o: attach(o, pl)  # noqa: E731
    for sx in (-1, 1):
        E(box("PlaybillLeg%d" % sx, (0.075, 0.075, 1.16), (sx * 0.30, 0.08, 0.58), tb, rot=(-0.18, 0, 0), bevel=0.016))
    E(box("PlaybillBoard", (0.72, 0.075, 0.86), (0, -0.01, 0.74), M["wood_warm"], rot=(-0.18, 0, 0.03), bevel=0.022))
    E(box("PlaybillSheet", (0.58, 0.035, 0.70), (0, -0.075, 0.76), M["paper"], rot=(-0.18, 0, 0.03), bevel=0.012))
    E(cyl("PlaybillDisc", 0.13, 0.025, (0.0, -0.125, 0.88), M["rust"], verts=18, rot=(PI / 2 - 0.18, 0, 0)))
    for k in range(2):
        E(box("PlaybillLine%d" % k, (0.38 - k * 0.10, 0.025, 0.05), (0, -0.15, 0.64 - k * 0.13), M["ink"], rot=(-0.18, 0, 0.03)))
    # red banner + beacon + book stack
    A(box("MemBanner", (0.30, 0.04, 0.82), (1.12, front - 0.14, 1.72), M["acc_memes"], bevel=0.012))
    gate_beacon("MemBeacon", root, 1.68, -0.50, 0.0, M["acc_memes"], h=4.35, scale=1.05)
    # rooftop comedy/tragedy sign on the back slope, facing the harbour-side hero camera
    bs = empty("MemBackRoofSign", (0.02, 1.06, 4.78), rot=(0.0, 0.02, PI), parent=root)
    BS = lambda o: attach(o, bs)  # noqa: E731
    for sx in (-1, 1):
        A(tube("MemBackSignPost%d" % sx, [(sx * 0.66, 0.66, 3.58), (sx * 0.66, 1.08, 4.80)], 0.050, tb, radial=6))
    BS(box("MemBackSignBoard", (1.74, 0.12, 0.86), (0.0, 0.0, 0.0), M["wood_dark"], rot=(0.0, 0.0, 0.03), bevel=0.03))
    BS(box("MemBackSignPanel", (1.52, 0.05, 0.64), (0.0, -0.079, 0.0), M["paper_shade"], rot=(0.0, 0.0, 0.03), bevel=0.014))
    BS(box("MemBackSignCap", (1.90, 0.16, 0.10), (0.0, 0.0, 0.52), M["roof_rust"], rot=(0.0, 0.0, 0.03), bevel=0.024))
    theatre_mask("MemBackMaskHappy", bs, -0.36, -0.165, 0.02, happy=True, mat=M["paper_light"], tilt=-0.20)
    theatre_mask("MemBackMaskSad", bs, 0.39, -0.165, 0.02, happy=False, mat=M["acc_mist"] if "acc_mist" in M else M["plaster_mist"], tilt=0.20)
    for sx in (-1, 1):
        for k in (-1, 1):
            BS(sphere("MemBackBulb%d_%d" % (sx, k), 0.055, (sx * 0.88, -0.075, k * 0.43), M["glow"], seg=8, rings=5))
    for k, px in enumerate((-0.62, 0.68)):
        BS(box("MemBackPennant%d" % k, (0.16, 0.035, 0.34), (px, -0.07, -0.78 - k * 0.05), M["acc_memes"],
               rot=(0.0, 0.16 * (k * 2 - 1), 0.0), bevel=0.01))
    book_stack("MemBookStack", root, (-1.02, -1.24, 0.02), seed=501, n=4, scale=0.78)
    return root


# ------------------------------------------------------------------ landmark 6: harbour + pier
def build_harbor():
    # painted water basin in the front-right corner, overlapping the town edge
    cx, cy, yaw = 6.45, -5.95, -0.58
    nu, nv = 30, 20
    verts, faces, uvs = [], [], []
    for iv in range(nv + 1):
        for iu in range(nu + 1):
            u = iu / nu - 0.5
            v = iv / nv - 0.5
            # rounded rectangle warp
            x = u * 6.9 * (1.0 - 0.16 * (2 * v) ** 4)
            y = v * 4.1 * (1.0 - 0.14 * (2 * u) ** 4)
            # rotate locally
            xr = x * math.cos(yaw) - y * math.sin(yaw)
            yr = x * math.sin(yaw) + y * math.cos(yaw)
            z = 0.105 + 0.016 * math.sin(u * 17 + v * 9) * math.cos(v * 11 - u * 5)
            verts.append((cx + xr, cy + yr, z))
            uvs.append((u * 3 + 0.5, v * 2 + 0.5))
    for iv in range(nv):
        for iu in range(nu):
            a = iv * (nu + 1) + iu
            b = a + 1
            c = a + nu + 2
            d = a + nu + 1
            faces.append((a, b, c, d))
    mesh_from("HarbourWater", verts, faces, M["water"], smooth=True, uvs=uvs)

    # muddy shore ring (thin dark border) just below water
    lathe("HarbourBasinRim", [(0, 0), (1.0, 0), (1.03, 0.055), (0.96, 0.075), (0, 0.075)],
          loc=(cx, cy, 0.035), mat=M["stone_dark"], seg=32, smooth=False, scale=(3.55, 2.12, 1.0), rot=(0, 0, yaw))

    # pier root: local X runs from shore out into the basin
    px, py = 4.52, -5.16
    pier_yaw = math.atan2(-2.30, 4.05)
    root = empty("HarbourPierRoot", (px, py, 0.04), rot=(0, 0, pier_yaw))
    A = lambda o: attach(o, root)  # noqa: E731
    # stone quay sill at shore end
    A(box("QuaySill", (0.72, 1.72, 0.34), (-0.08, 0.0, 0.20), M["stone"], bevel=0.04))
    for k in range(2):
        A(box("QuayStep%d" % k, (0.44, 1.36, 0.13), (-0.30 - k * 0.20, 0.0, 0.08 + (1 - k) * 0.12),
              M["stone_light"], bevel=0.028))
    # two stringers + planks
    for sy in (-0.46, 0.46):
        A(box("PierStringer%d" % int(sy * 10), (5.55, 0.14, 0.17), (2.66, sy, 0.25), M["wood_dark"], bevel=0.03))
    rng = random.Random(77)
    for i in range(14):
        pl = box("PierPlank_%d" % i, (0.355, 1.42, 0.095), (0.28 + i * 0.385, rng.uniform(-0.02, 0.02), 0.36 + rng.uniform(-0.012, 0.012)),
                 M["wood_warm"] if i % 3 else M["wood_dark"], rot=(0, 0, rng.uniform(-0.012, 0.012)), bevel=0.022)
        A(pl)
    A(box("PierEdgeA", (5.40, 0.11, 0.15), (2.66, -0.71, 0.35), M["wood_dark"], bevel=0.024))
    A(box("PierEdgeB", (5.40, 0.11, 0.15), (2.66, 0.71, 0.35), M["wood_dark"], bevel=0.024))
    # posts + rope rails
    post_xs = (0.55, 2.05, 3.55, 5.05)
    for sy in (-0.74, 0.74):
        for k, xx in enumerate(post_xs):
            A(cyl("PierPost%d_%d" % (k, int(sy * 10)), 0.105, 1.24, (xx, sy, 0.56), M["wood_dark"], verts=12, bevel=0.02))
            A(lathe("PierPostCap%d_%d" % (k, int(sy * 10)), [(0, 0), (0.13, 0), (0.14, 0.05), (0.07, 0.11), (0, 0.13)],
                    loc=(xx, sy, 1.14), mat=M["brass"], seg=10))
            if k < len(post_xs) - 1:
                x2 = post_xs[k + 1]
                A(tube("PierRope%d_%d" % (k, int(sy * 10)),
                       [(xx, sy, 0.94), ((xx + x2) / 2, sy, 0.80), (x2, sy, 0.94)], 0.028, M["paper_shade"], radial=6,
                       radii=[1.0, 0.85, 1.0]))
    # mooring bollards at shore end
    for sy in (-0.48, 0.48):
        A(lathe("PierBollard%d" % int(sy * 10), [(0, 0), (0.17, 0), (0.17, 0.08), (0.10, 0.14), (0.11, 0.42),
                                                 (0.17, 0.48), (0.15, 0.56), (0, 0.57)],
                loc=(0.14, sy, 0.36), mat=M["brass"], seg=12))
    # pier lanterns
    gas_lamp("PierLampA", (2.25, -0.78, 0.40), height=1.95, scale=0.78, root_parent=root)
    gas_lamp("PierLampB", (4.98, 0.76, 0.40), height=1.95, scale=0.78, root_parent=root)
    # fog/cool lamp at the pier end (mist-coloured beacon)
    gas_lamp("PierFogLamp", (5.15, -0.72, 0.40), height=2.35, scale=0.95, cool=True, root_parent=root)
    # crates + barrels + net coil at shore end
    crate_specs = ((0.95, 0.34, 0.36), (1.32, 0.36, 0.30), (1.14, 0.34, 0.66))
    for i, (cxx, cyy, czz) in enumerate(crate_specs):
        A(box("PierCrate%d" % i, (0.46, 0.44, 0.40), (cxx, cyy, czz), M["wood_warm"], rot=(0, 0, 0.12 * (i - 1)), bevel=0.026))
        for e in (-1, 1):
            A(box("PierCrateBand%d_%d" % (i, e), (0.48, 0.06, 0.42), (cxx, cyy + e * 0.16, czz),
                  M["iron"] if i == 2 else M["wood_dark"], rot=(0, 0, 0.12 * (i - 1))))
    A(lathe("PierBarrel", [(0, 0), (0.20, 0), (0.25, 0.12), (0.26, 0.32), (0.22, 0.52), (0.20, 0.58), (0, 0.58)],
            loc=(1.64, 0.30, 0.39), mat=M["wood_red"], seg=14))
    A(torus("PierBarrelHoopA", 0.252, 0.024, (1.64, 0.30, 0.51), M["iron"], mseg=16, nseg=5))
    A(torus("PierBarrelHoopB", 0.262, 0.024, (1.64, 0.30, 0.68), M["iron"], mseg=16, nseg=5))
    # coiled rope + fish net pile
    for k in range(3):
        A(torus("PierNetCoil%d" % k, 0.27 - k * 0.04, 0.045, (1.66, -0.28, 0.45 + k * 0.085), M["canvas"],
                rot=(0.08 * k, 0.05 * k, 0.3 * k), mseg=20, nseg=5))
    # crane: A-frame mast + angled boom + pulley + rope + hanging crate
    bcx, bcy = 1.72, 0.34
    A(box("CraneBase", (0.70, 0.64, 0.16), (bcx, bcy, 0.49), M["wood_dark"], bevel=0.028))
    A(tube("CraneMast", [(bcx, bcy, 0.52), (bcx + 0.06, bcy, 1.92), (bcx + 0.02, bcy, 3.06)], 0.115, M["wood_warm"], radial=8,
           radii=[1.15, 0.95, 0.72]))
    for sy in (-1, 1):
        A(tube("CraneBrace%d" % sy, [(bcx - 0.30, bcy + sy * 0.26, 0.54), (bcx + 0.02, bcy + sy * 0.12, 1.65),
                                     (bcx + 0.03, bcy + sy * 0.07, 2.62)], 0.060, M["wood_dark"], radial=6,
               radii=[1.1, 0.9, 0.7]))
    A(tube("CraneBoom", [(bcx + 0.02, bcy, 2.86), (bcx + 1.12, bcy, 3.32), (bcx + 2.22, bcy, 3.70)], 0.085,
           M["wood_warm"], radial=7, radii=[1.15, 0.95, 0.65]))
    A(torus("CranePulley", 0.17, 0.048, (bcx + 2.24, bcy, 3.63), M["brass"], rot=(PI / 2, 0, 0), mseg=22, nseg=6))
    A(tube("CraneRope", [(bcx + 2.28, bcy, 3.56), (bcx + 2.30, bcy, 2.60), (bcx + 2.28, bcy, 1.66)], 0.025,
           M["paper_shade"], radial=5))
    A(torus("CraneHook", 0.085, 0.030, (bcx + 2.28, bcy, 1.60), M["iron"], rot=(PI / 2, 0.2, 0), mseg=16, nseg=5))
    A(box("CraneCrate", (0.56, 0.52, 0.50), (bcx + 2.28, bcy, 1.24), M["wood_warm"], rot=(0.03, 0.05, 0.16), bevel=0.03))
    for e in (-1, 1):
        A(box("CraneCrateBand%d" % e, (0.60, 0.07, 0.12), (bcx + 2.28, bcy + e * 0.17, 1.24), M["iron"], rot=(0.03, 0.05, 0.16)))
    A(tube("CraneTieRod", [(bcx + 0.06, bcy, 2.32), (bcx + 1.36, bcy, 3.28)], 0.026, M["iron"], radial=5))
    # signalling pennant on mast top
    pen = mesh_from("CranePennant", [(0, 0, 0), (0, 0, -0.36), (0.62, 0, -0.17), (0.10, 0, -0.12)],
                    [(0, 1, 2), (0, 2, 3)], M["acc_memes"], smooth=False)
    pen.location = (bcx + 0.02, bcy, 3.12)
    A(pen)
    pen_b = mesh_from("CranePennantBack", [(0, 0.015, 0), (0, 0.015, -0.36), (0.62, 0.015, -0.17), (0.10, 0.015, -0.12)],
                      [(0, 2, 1), (0, 3, 2)], M["acc_memes"], smooth=False)
    pen_b.location = (bcx + 0.02, bcy, 3.12)
    A(pen_b)

    # moored rowboat + mast + small lantern + oar + mooring rope
    bx, by, bz = 3.45, 1.42, 0.04
    boat = empty("HarbourBoatRoot", (bx, by, bz), rot=(0, 0, 0.16), parent=root)
    B = lambda o: attach(o, boat)  # noqa: E731
    # hull as elliptical open bowl (scale x long, y narrow)
    hull = lathe("BoatHull", [(0, 0.0), (0.34, 0.02), (0.46, 0.18), (0.50, 0.36), (0.48, 0.40),
                              (0.44, 0.40), (0.42, 0.24), (0.30, 0.09), (0, 0.08)],
                 loc=(0, 0, 0.04), mat=M["wood_warm"], seg=24, smooth=True, scale=(2.05, 0.82, 1.0))
    B(hull)
    # painted stripe + rim along the gunwale
    B(torus("BoatGunwale", 0.485, 0.045, (0, 0, 0.44), M["ochre"], mseg=28, nseg=6, scale=(2.05, 0.82, 1.0)))
    B(torus("BoatStripe", 0.465, 0.030, (0, 0, 0.30), M["rust"], mseg=28, nseg=6, scale=(2.05, 0.82, 1.0)))
    # thwarts + mast + boom + furled canvas + little mast lantern
    for xx in (-0.45, 0.36):
        B(box("BoatThwart%d" % int(xx * 100), (0.22, 0.72, 0.065), (xx, 0, 0.36), M["wood_dark"], bevel=0.018))
    B(tube("BoatMast", [(0.0, 0.0, 0.25), (0.03, 0.0, 1.35), (0.05, 0.0, 2.28)], 0.065, M["wood_dark"], radial=8,
           radii=[1.1, 0.85, 0.55]))
    B(tube("BoatBoom", [(0.04, 0.0, 1.72), (-0.72, 0.0, 1.82)], 0.045, M["wood_warm"], radial=6))
    B(box("BoatFurledSail", (0.78, 0.20, 0.22), (-0.34, 0.0, 1.94), M["canvas"], rot=(0, 0.10, 0), bevel=0.07))
    for k in range(3):
        B(torus("BoatSailTie%d" % k, 0.14, 0.022, (-0.56 + k * 0.22, 0, 1.94 + k * 0.015), M["paper_shade"],
                rot=(PI / 2, 0.10, 0), mseg=14, nseg=4, scale=(1.1, 1.0, 0.55)))
    B(sphere("BoatMastLamp", 0.105, (0.05, -0.09, 2.34), M["glow"], seg=14, rings=8))
    B(lathe("BoatMastLampCap", [(0, 0), (0.16, 0), (0.10, 0.10), (0, 0.14)], loc=(0.05, -0.09, 2.42), mat=M["brass"], seg=10))
    B(torus("BoatMastLampRing", 0.13, 0.020, (0.05, -0.09, 2.31), M["brass"], mseg=14, nseg=5))
    B(tube("BoatOar", [(0.10, 0.12, 0.46), (-0.95, -0.46, 0.50), (-1.30, -0.62, 0.51)], 0.035, M["wood_warm"],
           radial=6, radii=[0.9, 0.82, 1.35]))
    B(tube("BoatMooringRope", [(0.78, -0.08, 0.44), (1.24, -0.26, 0.52), (1.42, -0.42, 0.88), (1.40, -0.56, 1.02)],
           0.028, M["paper_shade"], radial=5, radii=[0.9, 0.95, 1.0, 0.8]))

    # extra floating props: buoy + 2 foam arcs + a second tiny skiff silhouette? buoys near pier
    A(tube("HarbourFoamA", [(1.4, -1.0, 0.02), (2.4, -1.18, 0.0), (3.6, -1.2, 0.02)], 0.030, M["foam"], radial=4, radii=[0.5, 1.0, 0.4]))
    A(tube("HarbourFoamB", [(2.9, 1.95, 0.02), (3.9, 1.86, 0.0), (4.9, 1.60, 0.02)], 0.028, M["foam"], radial=4, radii=[0.4, 1.0, 0.5]))
    # buoy
    buoy = empty("HarbourBuoy", (4.70, -1.92, 0.03), rot=(0, 0, 0.3), parent=root)
    Bb = lambda o: attach(o, buoy)  # noqa: E731
    Bb(lathe("BuoyBody", [(0, 0), (0.24, 0), (0.30, 0.16), (0.24, 0.42), (0.10, 0.56), (0, 0.58)],
             mat=M["rust"], seg=14))
    Bb(torus("BuoyBand", 0.285, 0.035, (0, 0, 0.22), M["paper"], mseg=18, nseg=5))
    Bb(tube("BuoyMast", [(0, 0, 0.55), (0, 0, 1.12)], 0.035, M["wood_dark"], radial=5))
    Bb(sphere("BuoyLamp", 0.095, (0, 0, 1.16), M["glow_mist"], seg=10, rings=6))
    return root


# ------------------------------------------------------------------ bookstall cart
def build_bookstall():
    root = empty("BookstallRoot", (-1.55, -5.82, 0.05), rot=(0, 0, 0.22))
    A = lambda o: attach(o, root)  # noqa: E731
    ww, wd, tb, och = M["wood_warm"], M["wood_dark"], M["timber"], M["ochre"]
    # cart body
    A(box("StallChassis", (1.98, 0.86, 0.22), (0, 0, 0.48), wd, bevel=0.035))
    A(box("StallCounter", (1.92, 0.82, 0.54), (0, 0, 0.82), ww, bevel=0.035))
    A(box("StallFrontPanel", (1.56, 0.06, 0.38), (0, -0.43, 0.80), M["teal"], bevel=0.02))
    A(box("StallCounterTop", (2.10, 0.98, 0.09), (0, 0, 1.13), M["wood_dark"], bevel=0.025))
    # wheels
    for sx in (-1, 1):
        A(torus("StallWheelRim%d" % sx, 0.37, 0.060, (sx * 1.06, 0.05, 0.42), wd, rot=(0, PI / 2, 0), mseg=24, nseg=6))
        A(torus("StallWheelBand%d" % sx, 0.37, 0.022, (sx * 1.06, 0.05, 0.42), M["ochre"], rot=(0, PI / 2, 0), mseg=24, nseg=5))
        A(cyl("StallWheelHub%d" % sx, 0.10, 0.16, (sx * 1.06, 0.05, 0.42), M["brass"], verts=12, rot=(0, PI / 2, 0)))
        for k in range(6):
            a = TAU * k / 6
            A(tube("StallSpoke%d_%d" % (sx, k), [(sx * 1.06, 0.05, 0.42),
                                                 (sx * 1.06, 0.05 + math.cos(a) * 0.32, 0.42 + math.sin(a) * 0.32)],
                   0.024, ww, radial=4))
    # corner posts + roof canopy slats (striped canvas)
    for sx in (-1, 1):
        for sy in (-1, 1):
            A(box("StallPost%d_%d" % (sx, sy), (0.085, 0.085, 1.50), (sx * 0.96, sy * 0.42, 1.88), tb,
                  rot=(0, sx * 0.03, 0), bevel=0.018))
    # awning: 8 alternating canvas strips, slanted toward front
    for i in range(8):
        mk = M["canvas_rust"] if i % 2 == 0 else M["canvas"]
        A(box("StallAwningStrip%d" % i, (0.27, 1.26, 0.055), (-0.945 + i * 0.27, -0.10, 2.66),
              mk, rot=(0.19, 0, 0.0), bevel=0.016))
        # scalloped valance tab
        A(sphere("StallScallop%d" % i, 0.135, (-0.945 + i * 0.27, -0.71, 2.50), mk, seg=12, rings=6,
                 scale=(1.0, 0.22, 0.85)))
    A(tube("StallAwningRail", [(-1.12, -0.73, 2.60), (0.0, -0.75, 2.60), (1.12, -0.73, 2.60)], 0.032, M["brass"], radial=5))
    for sx in (-1, 1):
        A(tube("StallAwningStay%d" % sx, [(sx * 1.04, -0.52, 2.48), (sx * 1.02, -0.68, 2.58)], 0.028, tb, radial=5))
    # hanging sign with open-book icon
    A(tube("StallSignBracket", [(-0.98, -0.46, 2.32), (-1.10, -0.80, 2.32)], 0.028, M["iron"], radial=5))
    A(box("StallSign", (0.86, 0.06, 0.36), (-0.82, -0.82, 2.02), M["paper"], rot=(0, 0, 0.03), bevel=0.02))
    for sx in (-1, 1):
        A(box("StallSignPage%d" % sx, (0.28, 0.035, 0.22), (-0.82 + sx * 0.15, -0.865, 2.02), M["ochre_light"],
              rot=(0, sx * 0.15, 0), bevel=0.012))
    A(box("StallSignSpine", (0.05, 0.045, 0.24), (-0.82, -0.875, 2.02), M["ink"]))
    A(torus("StallSignRing", 0.045, 0.012, (-1.00, -0.82, 2.22), M["brass"], rot=(PI / 2, 0, 0), mseg=12, nseg=4))
    # shelves + standing books on the counter and in two rows under the awning
    rng = random.Random(612)
    covers = [M["teal"], M["rust"], M["blue_book"], M["ochre"], M["moss_book"], M["mist"], M["leather"], M["ochre_light"]]
    # front row on the counter
    xcur = -0.86
    while xcur < 0.82:
        w = rng.uniform(0.085, 0.15)
        h = rng.uniform(0.28, 0.42)
        simple_book("StallBookFront_%d" % int((xcur + 1) * 100), (xcur + w / 2, -0.24 + rng.uniform(-0.05, 0.05), 1.18 + h / 2),
                    (w, 0.24, h), covers[rng.randrange(len(covers))], page=M["paper_shade"],
                    rot=(0.10, rng.uniform(-0.07, 0.07), rng.uniform(-0.08, 0.08)), parent=root)
        xcur += w + rng.uniform(0.015, 0.04)
    book_stack("StallStackA", root, (-0.60, 0.15, 1.18), seed=611, n=3, scale=0.68)
    book_stack("StallStackB", root, (0.50, 0.16, 1.18), seed=612, n=4, scale=0.66)
    # hanging lantern on right post
    A(tube("StallLanternArm", [(0.98, -0.42, 2.28), (1.16, -0.62, 2.28)], 0.030, M["iron"], radial=5))
    A(sphere("StallLanternGlass", 0.12, (1.17, -0.64, 2.04), M["glow"], seg=14, rings=8))
    A(lathe("StallLanternCap", [(0, 0), (0.18, 0), (0.11, 0.10), (0, 0.13)], loc=(1.17, -0.64, 2.13), mat=M["brass"], seg=10))
    A(torus("StallLanternRing", 0.12, 0.02, (1.17, -0.64, 2.29), M["brass"], mseg=14, nseg=5))
    # side crates + loose books
    A(box("StallCrate", (0.56, 0.50, 0.46), (-1.34, 0.34, 0.27), ww, rot=(0, 0, 0.18), bevel=0.026))
    A(box("StallCrateBand", (0.60, 0.06, 0.48), (-1.34, 0.34, 0.27), tb, rot=(0, 0, 0.18)))
    book_stack("StallStackGround", root, (-1.38, -0.34, 0.04), seed=613, n=4, scale=0.72)
    # price slate on a small stick at the front
    A(tube("StallSlatePost", [(0.98, -0.64, 0.04), (0.98, -0.64, 0.80)], 0.030, tb, radial=5))
    A(box("StallSlate", (0.42, 0.05, 0.34), (0.98, -0.66, 0.90), M["teal_dark"], rot=(0.06, 0, 0.04), bevel=0.016))
    for k in range(2):
        A(box("StallSlateMark%d" % k, (0.24, 0.02, 0.045), (0.97, -0.69, 0.95 - k * 0.09), M["paper_light"]))
    return root


# ------------------------------------------------------------------ pines, bushes, flowers, grass
def town_pine(name, x, y, scale=1.0, seed=0, lantern=False):
    rng = random.Random(seed)
    base_z = 0.02
    tube(name + "_Trunk", [(x, y, base_z), (x + 0.05 * scale, y + 0.03 * scale, base_z + 0.75 * scale),
                           (x - 0.05 * scale, y, base_z + 1.65 * scale),
                           (x + 0.04 * scale, y + 0.02 * scale, base_z + 2.38 * scale)],
         0.145 * scale, M["wood_dark"], radial=8, radii=[1.3, 0.95, 0.62, 0.25])
    tiers = 4
    for k in range(tiers):
        t = k / (tiers - 1)
        rr = (1.08 - 0.74 * t) * scale * rng.uniform(0.93, 1.06)
        zc = base_z + (0.66 + t * 1.52) * scale
        hh = (0.74 - 0.20 * t) * scale
        prof = [(0.0, 0.0), (rr * 0.72, 0.02 * scale), (rr, 0.20 * scale),
                (rr * 0.66, 0.48 * scale), (rr * 0.30, 0.86 * scale), (0.0, hh)]
        ob = lathe("%s_Tier%d" % (name, k), prof,
                   loc=(x + rng.uniform(-0.04, 0.04), y + rng.uniform(-0.04, 0.04), zc),
                   mat=M["pine_light"] if k % 2 == 0 else M["pine"], seg=22, smooth=True)
        for v in ob.data.vertices:
            d = math.hypot(v.co.x, v.co.y)
            if d > 0.04:
                a = math.atan2(v.co.y, v.co.x)
                f = 1.0 + 0.15 * math.sin(a * 7 + k * 1.7 + seed) + 0.07 * math.sin(a * 13 + v.co.z * 6)
                v.co.x *= f
                v.co.y *= f
                v.co.z += 0.04 * math.sin(a * 5 + seed) * (0.5 + 0.5 * math.sin(v.co.z * 6))
    if lantern:
        lx, ly, lz = x + 0.82 * scale, y - 0.42 * scale, base_z + 1.32 * scale
        tube(name + "_LanternCord", [(x + 0.40 * scale, y + 0.05, base_z + 1.68 * scale),
                                      (lx, ly, lz + 0.14)], 0.012, M["brass"], radial=4)
        sphere(name + "_LanternGlass", 0.085 * scale, (lx, ly, lz), M["glow"], seg=14, rings=8)
        torus(name + "_LanternCap", 0.075 * scale, 0.018 * scale, (lx, ly, lz + 0.09), M["brass"], mseg=14, nseg=5)
        torus(name + "_LanternBase", 0.068 * scale, 0.016 * scale, (lx, ly, lz - 0.095), M["brass"], mseg=14, nseg=5)


def build_greenery():
    pines = [("PineWest", -7.45, 0.35, 0.88, 1, True), ("PineWestMid", -4.95, 3.65, 0.85, 2, False),
             ("PineBackRight", 5.65, 6.25, 0.92, 3, True), ("PineSouthWest", -3.35, -7.05, 0.82, 4, False),
             ("PineSouthEast", 3.30, -6.85, 0.76, 5, True), ("PineEast", 7.55, -1.15, 0.78, 6, False),
             ("PineNorth", 0.35, 7.25, 0.70, 7, False)]
    for nm, x, y, sc, sd, ln in pines:
        town_pine(nm, x, y, sc, seed=sd, lantern=ln)
    # bushes along the rim & at landmark corners
    bushes = [(-6.65, 3.25, 0.62, 1), (-7.15, -3.15, 0.56, 2), (-2.30, 6.85, 0.55, 3), (2.60, 6.75, 0.56, 4),
              (4.55, 6.05, 0.50, 5), (7.25, 4.55, 0.54, 6), (7.80, -3.35, 0.44, 7), (-0.55, -7.35, 0.50, 8),
              (-5.15, -5.55, 0.48, 9), (0.65, 4.20, 0.46, 10), (2.55, -3.65, 0.42, 11), (-2.55, -3.35, 0.44, 12)]
    for i, (x, y, s, sd) in enumerate(bushes):
        ico_blob("TownBush_%d" % i, s, (x, y, 0.05 + s * 0.48), M["moss"] if i % 2 else M["pine"],
                 subdiv=3, scale=(1.25, 1.0, 0.80), seed=200 + i, jitter=0.22)
        ico_blob("TownBushLight_%d" % i, s * 0.72, (x + 0.10, y - 0.10, 0.05 + s * 0.88),
                 M["moss_light"] if i % 2 else M["pine_light"], subdiv=2, scale=(1.15, 0.95, 0.72), seed=230 + i, jitter=0.22)
    # flower clusters around bushes and planters (merged-ish small objects)
    rng = random.Random(808)
    petal_mats = [M["paper"], M["paper_light"], M["ochre_light"], M["rust"], M["glow"], M["acc_politics"]]
    for i in range(34):
        a = rng.uniform(0, TAU)
        r = rng.uniform(5.45, 7.65)
        x, y = math.cos(a) * r, math.sin(a) * r
        if x > 3.7 and y < -4.2:
            continue  # keep harbour water clear
        # avoid house/gate footprints: skip if too close to listed centres
        if min((x - hx) ** 2 + (y - hy) ** 2 for hx, hy in ((-6.55, 1.95), (-6.25, -1.35), (-0.30, 6.42), (1.65, 6.28),
                                                            (6.70, 2.95), (1.92, -6.05), (-1.55, -5.82),
                                                            (-2.65, 5.15), (3.85, 4.72), (6.02, 0.30),
                                                            (-4.15, -4.05), (4.15, -4.18))) < 2.1 ** 2:
            continue
        h = rng.uniform(0.18, 0.34)
        z0 = 0.04
        tube("TownFlowerStem_%d" % i, [(x, y, z0), (x + rng.uniform(-0.04, 0.04), y + 0.02, z0 + h * 0.6),
                                        (x + rng.uniform(-0.08, 0.08), y, z0 + h)], 0.016, M["moss"], radial=4,
             radii=[1.0, 0.8, 0.5])
        fx, fy, fz = x + rng.uniform(-0.07, 0.07), y, z0 + h
        pm = petal_mats[rng.randrange(len(petal_mats))]
        for p in range(5):
            pa = TAU * p / 5 + i
            sphere("TownPetal_%d_%d" % (i, p), 0.058, (fx + math.cos(pa) * 0.062, fy + math.sin(pa) * 0.062, fz),
                   pm, seg=8, rings=5, scale=(1.0, 1.0, 0.42))
        sphere("TownFlowerCenter_%d" % i, 0.036, (fx, fy, fz + 0.012), M["ochre"], seg=8, rings=5, scale=(1, 1, 0.6))
    # four terracotta-ish planters at plaza rim gaps
    planter_angles = (64.0, 128.0, 268.0, 304.0)
    for i, deg in enumerate(planter_angles):
        a = math.radians(deg)
        px, py = math.cos(a) * 3.95, math.sin(a) * 3.95
        lathe("PlazaPlanter_%d" % i, [(0, 0), (0.28, 0), (0.34, 0.10), (0.38, 0.44), (0.33, 0.48), (0.29, 0.44), (0, 0.42)],
              loc=(px, py, 0.04), mat=M["roof_rust"], seg=14)
        torus("PlazaPlanterRim_%d" % i, 0.365, 0.035, (px, py, 0.50), M["ochre"], mseg=18, nseg=5)
        ico_blob("PlazaPlanterBush_%d" % i, 0.28, (px, py, 0.68), M["moss"], subdiv=2, scale=(1.15, 1.05, 0.7), seed=260 + i, jitter=0.22)
        for k in range(4):
            fa = TAU * k / 4 + i
            sphere("PlazaPlanterFlower_%d_%d" % (i, k), 0.075, (px + math.cos(fa) * 0.26, py + math.sin(fa) * 0.26, 0.86),
                   [M["paper_light"], M["ochre_light"], M["rust"], M["glow"]][k], seg=8, rings=5, scale=(1, 1, 0.55))
        sphere("PlazaPlanterCenter_%d" % i, 0.05, (px, py, 0.92), M["ochre"], seg=8, rings=5)


def build_grass_and_atmosphere(target_tris=TARGET_TRIS):
    rng = random.Random(20261226)
    cur = model_stats()["tris"]
    need = max(0, target_tris - cur)
    n_blades = int(min(30000, max(0, need // 4)))
    print("[town] base tris=%d -> adding %d grass blades (%d tris) to reach ~%d" % (
        cur, n_blades, n_blades * 4, cur + n_blades * 4))
    if n_blades > 0:
        half = n_blades // 2
        for mi, (mat, count, seed) in enumerate(((M["moss"], half, 9101), (M["moss_light"], n_blades - half, 9102))):
            r = random.Random(seed)
            verts, faces, uvs = [], [], []
            made = 0
            guard = 0
            while made < count and guard < count * 6:
                guard += 1
                a = r.uniform(0, TAU)
                rr = 6.15 + (r.random() ** 0.72) * 1.78
                x, y = math.cos(a) * rr, math.sin(a) * rr
                # keep harbour water & main south-east basin clear
                if x > 3.7 and y < -4.25:
                    continue
                # skip steep plaza / path corridor edges lightly
                z = 0.04 + 0.025 * math.sin(a * 5 + rr * 1.7) + r.uniform(-0.015, 0.018)
                h = r.uniform(0.12, 0.34)
                w = r.uniform(0.024, 0.044)
                bend = r.uniform(-0.08, 0.08)
                ang = r.uniform(0, PI)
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
                made += 1
            if verts:
                mesh_from("TownRimGrass_%d" % mi, verts, faces, mat, smooth=False, uvs=uvs)
    # rain / mist orbs and drifting handbills
    orbs = [(-1.2, 3.0, 6.2, 0.060, "glow"), (3.9, 1.6, 5.6, 0.055, "glow_mist"),
            (-5.2, 0.4, 3.4, 0.050, "glow_mist"), (0.4, -2.8, 4.8, 0.052, "glow"),
            (5.6, -5.0, 4.6, 0.055, "glow_mist"), (-3.4, -3.2, 3.1, 0.048, "glow"),
            (2.0, 5.4, 4.7, 0.050, "glow_mist"), (6.5, 3.6, 4.2, 0.046, "glow"),
            (-6.2, -1.6, 3.6, 0.048, "glow_mist"), (1.5, -6.6, 3.3, 0.050, "glow"),
            (-0.4, 8.2, 5.6, 0.042, "glow_mist"), (8.0, -4.0, 5.4, 0.044, "glow_mist")]
    for i, (x, y, z, r, mk) in enumerate(orbs):
        sphere("TownOrb_%d" % i, r, (x, y, z), M[mk], seg=10, rings=6)
        if i % 3 == 0:
            torus("TownOrbHalo_%d" % i, r * 1.9, r * 0.18, (x, y, z), M["glow_soft"], rot=(0.4, i * 0.5, 0.2),
                  mseg=12, nseg=4)
    # drifting handbills (flat sheets)
    pages = [(-3.2, -2.2, 4.2, 0.28, -0.25, 0.46), (2.9, -3.0, 5.0, 0.18, 0.22, -0.35),
             (0.2, 4.8, 5.5, -0.2, 0.35, 0.5), (5.0, -2.0, 4.3, 0.1, 0.4, -0.2)]
    for i, (x, y, z, rx, ry, rz) in enumerate(pages):
        pg = box("TownDriftPage_%d" % i, (0.38, 0.03, 0.50), (x, y, z), M["paper_light"], rot=(rx, ry, rz), bevel=0.006)
        ln = box("TownDriftPageLine_%d" % i, (0.22, 0.03, 0.06), (x + 0.02, y - 0.02, z), M["ink"], rot=(rx, ry, rz))
        # leave lines as tiny floating boards


# ------------------------------------------------------------------ main
def main():
    clean_scene()
    build_materials()
    build_ground()
    print("[town] ground:", model_stats())
    build_plaza()
    print("[town] plaza:", model_stats())
    build_plaza_lamps()
    build_history_gate()
    print("[town] history gate:", model_stats())
    build_politics_gate()
    print("[town] politics gate:", model_stats())
    build_court_gate()
    print("[town] court gate:", model_stats())
    build_school_gate()
    print("[town] school gate:", model_stats())
    build_memes_gate()
    print("[town] memes gate:", model_stats())
    build_harbor()
    print("[town] harbour:", model_stats())
    build_houses()
    print("[town] houses:", model_stats())
    build_bookstall()
    build_greenery()
    print("[town] stall+greenery:", model_stats())
    build_grass_and_atmosphere(TARGET_TRIS)
    st = model_stats()
    print("[town] FINAL MODEL:", st)
    if st["tris"] > MAX_TRIS:
        print("[town] WARNING tris > %d budget!" % MAX_TRIS)

    # export before adding preview-only objects
    info = export_glb("five_gates_town")
    ok = info["bytes"] <= 140 * 1024 * 1024 and 200000 <= info["tris"] <= 400000
    print("[town] exported_bytes=%d tris=%d (budget 200000-400000, <=140MB: %s)" % (
        info["bytes"], info["tris"], "OK" if ok else "CHECK"))

    # preview render
    bd = setup_preview_world("#4a6a63", "#0b1311", "town_backdrop")
    bd.location = (1.0, 17.0, -1.6)
    bd.scale = (2.2, 1.0, 2.7)
    setup_preview_rig(cam_pos=(1.7, -22.7, 12.35), cam_look=(0.85, -0.50, 1.95),
                      lens=35.0, resolution=(1440, 860), samples=48)
    add_area_light("PvKey", (-8.0, -11.5, 16.5), (0.6, 0.0, 1.5), 2950, 11.0, "#b8d6d8")
    add_area_light("PvFill", (11.5, -7.5, 7.5), (2.0, -1.0, 1.6), 760, 9.0, "#ffb45a")
    add_area_light("PvFrontSoft", (0.0, -19.0, 8.5), (0.8, 0.0, 2.0), 950, 15.0, "#cfe2da")
    add_area_light("PvRim", (1.5, 11.0, 12.0), (0.5, 1.0, 2.5), 1750, 10.0, "#7fa9a1")
    add_point_light("PvPlazaLamp", (0.0, 0.0, 3.45), 95, "#ffb45a", 0.35)
    add_point_light("PvHarbourWarmA", (4.2, -5.2, 1.9), 55, "#ffb45a", 0.3)
    add_point_light("PvHarbourCool", (8.0, -6.8, 1.8), 46, "#8fd4db", 0.3)
    add_point_light("PvCourtWarm", (5.0, 0.2, 2.6), 36, "#ffb45a", 0.3)
    render_preview(SHOTS_DIR + "/v4_round-05_town_blender.png")
    print("[town] DONE")


if __name__ == "__main__":
    main()