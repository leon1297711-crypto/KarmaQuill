"""Karma & Quill v4.0 — R06 painted scholars + writer cast (Blender 5.3 headless).

Builds six original low-poly painterly cats in the v4 palette:
  - writer_root            : orange cat writer (teal coat, rust scarf, scholar tam, journal + pen)
  - scholar_historian_root : 艾达 / AskHistorians (#ff8a3d) — mortarboard, long rust coat, giant tome
  - scholar_mod_root       : 尼科 / NeutralPolitics (#5a8dff) — mist-blue coat, beret + scales pin, gavel + scroll
  - scholar_clerk_root     : 墨墨 / AmITheAsshole (#42d9a5) — teal clerk coat, visor cap, giant quill + scroll + ink
  - scholar_teacher_root   : 苏苏 / ExplainLikeImFive (#ffc63d) — ochre coat, mortarboard, ABC blocks + giant pencil
  - scholar_meme_root      : 皮皮 / HistoryMemes (#ff5a5f) — plum coat, feathered slouch cap, game controller

Everyone wears round glasses; each has a `<prefix>_head` and `<prefix>_portrait_anchor`
empty for R08 dialogue portraits (PortraitRig.gd). 8k–15k tris per character,
total <= 120k tris / <= 40 MB.

Exports assets/models/scholars_painted.glb (old GLBs untouched) and renders
docs/screenshots/v4_round-06_scholars_preview.png.

Run:
  blender --background --factory-startup --python tools/blender_scholars_painted.py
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
FUR = {}
MIN_PER_CAT = 8000
MAX_PER_CAT = 15000
MAX_TOTAL_TRIS = 120000


# ------------------------------------------------------------------ materials
def build_materials():
    m = {}
    m["paper"] = painted_material("sc_paper", ("#8f7c5d", "#c9b58d", "#efe2c4"), seed=401, rough=0.94, style="paper")
    m["paper_light"] = painted_material("sc_paper_light", ("#ad9a77", "#dcccaa", "#f4e9d0"), seed=402, rough=0.94, style="paper")
    m["paper_shade"] = painted_material("sc_paper_shade", ("#6f5d44", "#a08a66", "#c8b58d"), seed=403, rough=0.95, style="paper")
    m["leather"] = painted_material("sc_leather", ("#2f1d15", "#513324", "#744a31"), seed=404, rough=0.78)
    m["leather_red"] = painted_material("sc_leather_red", ("#4a1d1a", "#7c2f28", "#a34a3c"), seed=405, rough=0.76)
    m["ochre"] = painted_material("sc_ochre", ("#664520", "#a6763b", "#d1a25a"), seed=406, rough=0.62, metallic=0.12)
    m["brass"] = painted_material("sc_brass", ("#5d421c", "#9b7132", "#cfa35c"), seed=407, rough=0.42, metallic=0.5)
    m["teal"] = painted_material("sc_teal", ("#12302e", "#214f4a", "#367468"), seed=408, rough=0.85, size=512)
    m["teal_dark"] = painted_material("sc_teal_dark", ("#0e2120", "#1a3a36", "#2c554d"), seed=409, rough=0.86, size=512)
    m["rust"] = painted_material("sc_rust", ("#4b1f1a", "#7e3027", "#a84a36"), seed=410, rough=0.82, size=512)
    m["mist"] = painted_material("sc_mist", ("#35494f", "#566f78", "#7f9aa0"), seed=411, rough=0.85)
    m["slate"] = painted_material("sc_slate", ("#1b2428", "#2c3b42", "#44575f"), seed=412, rough=0.85)
    m["coat_mist"] = painted_material("sc_coat_mist", ("#253f4d", "#41687a", "#6b96a6"), seed=413, rough=0.85, size=512)
    m["coat_rust"] = painted_material("sc_coat_rust", ("#4f2019", "#833428", "#b3543c"), seed=414, rough=0.84, size=512)
    m["coat_ochre"] = painted_material("sc_coat_ochre", ("#7c511d", "#bd8a34", "#e8bf62"), seed=415, rough=0.82, size=512)
    m["coat_plum"] = painted_material("sc_coat_plum", ("#2f1d2c", "#51324b", "#76506c"), seed=416, rough=0.84, size=512)
    m["coat_cream"] = painted_material("sc_coat_cream", ("#7d6c52", "#b7a482", "#e0d1b1"), seed=417, rough=0.9, style="fabric", size=512)
    m["cream"] = painted_material("sc_fur_cream", ("#b9a889", "#ddcfb2", "#f4ead4"), seed=418, rough=0.92, size=512)
    m["pink"] = painted_material("sc_pink", ("#7b3f43", "#b0656a", "#d99898"), seed=419, rough=0.75, size=256)
    m["feather"] = painted_material("sc_feather", ("#b7a17c", "#e3d3b2", "#fff2d6"), seed=420, rough=0.9, style="brush", size=256)
    m["feather_red"] = painted_material("sc_feather_red", ("#6d241f", "#ab3c30", "#db6a4d"), seed=421, rough=0.88, style="brush", size=256)
    m["red"] = painted_material("sc_red", ("#6f1f1c", "#a8342c", "#d35b45"), seed=422, rough=0.8, size=256)
    m["blue"] = painted_material("sc_blue", ("#1c3044", "#2e4c6b", "#476f92"), seed=423, rough=0.8, size=256)
    m["green"] = painted_material("sc_green", ("#1b372e", "#2e5a47", "#4b7c60"), seed=424, rough=0.82, size=256)
    m["yellow"] = painted_material("sc_yellow", ("#99661f", "#dcab3e", "#f5d375"), seed=425, rough=0.78, size=256)
    m["wood_dark"] = painted_material("sc_wood_dark", ("#211711", "#3e2b1e", "#624630"), seed=426, rough=0.84)
    m["wood_warm"] = painted_material("sc_wood_warm", ("#3a2719", "#694528", "#966b42"), seed=427, rough=0.82)
    m["stone_light"] = painted_material("sc_stone_light", ("#68665a", "#98927d", "#c4b89b"), seed=442, rough=0.88)
    m["ink"] = plain_material("sc_ink", "#17130f", rough=0.8)
    m["ink_liquid"] = plain_material("sc_ink_liquid", "#0d1a24", rough=0.15, metallic=0.1, emission="#12323e", emission_strength=0.4)
    m["lens"] = plain_material("sc_lens", "#bcd8d8", rough=0.08, emission="#9fc8c8", emission_strength=0.15, alpha=0.22)
    m["glass_dark"] = plain_material("sc_glass_dark", "#142126", rough=0.2, metallic=0.2)
    m["eye_dark"] = plain_material("sc_eye_dark", "#100d0f", rough=0.12)
    m["pupil"] = plain_material("sc_pupil", "#070608", rough=0.08)
    m["glint"] = plain_material("sc_glint", "#fff6e2", rough=0.1, emission="#fff6e2", emission_strength=2.0)
    m["mouth"] = plain_material("sc_mouth", "#3a2420", rough=0.7)
    m["whisker"] = plain_material("sc_whisker", "#f4ead4", rough=0.85)
    m["iris_amber"] = plain_material("sc_iris_amber", "#f0a13a", rough=0.2, emission="#c46a1a", emission_strength=0.55)
    m["iris_green"] = plain_material("sc_iris_green", "#6fc98a", rough=0.2, emission="#2f8f57", emission_strength=0.55)
    m["iris_blue"] = plain_material("sc_iris_blue", "#6ba8e0", rough=0.2, emission="#2f62a8", emission_strength=0.55)
    m["glow"] = plain_material("sc_glow", "#ffb45a", rough=0.35, emission="#ffb45a", emission_strength=2.2)
    # fur sets
    FUR["writer"] = {
        "base": painted_material("sc_fur_orange", ("#9c4f20", "#cf7c35", "#eaab5d"), seed=430, rough=0.92, size=512),
        "dark": painted_material("sc_fur_odark", ("#6b3417", "#9d5224", "#c47938"), seed=431, rough=0.92, size=256),
        "cream": m["cream"], "iris": m["iris_amber"]}
    FUR["historian"] = {
        "base": painted_material("sc_fur_ginger", ("#88441f", "#bd6c32", "#e19954"), seed=432, rough=0.92, size=512),
        "dark": painted_material("sc_fur_gdark", ("#5c2d15", "#8a4a24", "#b26c38"), seed=433, rough=0.92, size=256),
        "cream": m["cream"], "iris": m["iris_amber"]}
    FUR["mod"] = {
        "base": painted_material("sc_fur_grey", ("#444d54", "#6b767d", "#98a2a6"), seed=434, rough=0.92, size=512),
        "dark": painted_material("sc_fur_gdark", ("#2a3237", "#454f56", "#636e75"), seed=435, rough=0.92, size=256),
        "cream": m["cream"], "iris": m["iris_blue"]}
    FUR["clerk"] = {
        "base": painted_material("sc_fur_charcoal", ("#15171b", "#282c32", "#434950"), seed=436, rough=0.92, size=512),
        "dark": painted_material("sc_fur_cdark", ("#0c0e11", "#1a1c21", "#2b3036"), seed=437, rough=0.92, size=256),
        "cream": m["cream"], "iris": m["iris_green"]}
    FUR["teacher"] = {
        "base": painted_material("sc_fur_ivory", ("#9a8c76", "#c8bba2", "#ebe0c9"), seed=438, rough=0.92, size=512),
        "dark": painted_material("sc_fur_idark", ("#786a54", "#a1917a", "#c2b49c"), seed=439, rough=0.92, size=256),
        "cream": m["paper_light"], "iris": m["iris_amber"]}
    FUR["meme"] = {
        "base": painted_material("sc_fur_black", ("#171212", "#2b2421", "#463c36"), seed=440, rough=0.92, size=512),
        "dark": painted_material("sc_fur_bdark", ("#0d0a0a", "#191514", "#2a2320"), seed=441, rough=0.92, size=256),
        "cream": m["cream"], "iris": m["iris_amber"]}
    M.update(m)
    return m


# ------------------------------------------------------------------ character configs
CFG = {
    "writer": {
        "fur": "writer", "display": "写手", "prop": "journal",
        "coat": "teal", "trim": "ochre", "scarf": "rust", "scarf_fold": "ochre", "shirt": "cream",
        "belt": "leather", "hat": "tam", "hat_mat": "teal", "hat_band": "ochre", "hat_tassel": "ochre",
        "glasses_rim": "ochre", "tail_side": -1,
        "pos": (-0.70, 0.10, 0.0), "yaw": 0.02, "stage": "teal",
        "arms": {"L": [(-0.36, 0.0, 1.16), (-0.52, -0.24, 1.02), (-0.32, -0.50, 1.00)],
                 "R": [(0.36, 0.0, 1.16), (0.58, -0.18, 1.28), (0.44, -0.42, 1.42)]},
    },
    "historian": {
        "fur": "historian", "display": "艾达", "prop": "book",
        "coat": "coat_rust", "trim": "ochre", "scarf": "cream", "scarf_fold": "ochre", "shirt": "paper",
        "belt": "leather", "hat": "mortarboard", "hat_mat": "leather", "hat_band": "ochre", "hat_tassel": "ochre",
        "glasses_rim": "brass", "tail_side": 1,
        "pos": (-3.50, 0.30, 0.0), "yaw": -0.08, "stage": "rust",
        "arms": {"L": [(-0.36, 0.0, 1.16), (-0.54, -0.24, 1.02), (-0.34, -0.49, 1.00)],
                 "R": [(0.36, 0.0, 1.16), (0.54, -0.24, 1.02), (0.34, -0.49, 1.00)]},
    },
    "mod": {
        "fur": "mod", "display": "尼科", "prop": "gavel",
        "coat": "coat_mist", "trim": "ochre", "scarf": "rust", "scarf_fold": "ochre", "shirt": "paper",
        "belt": "leather", "hat": "beret", "hat_mat": "coat_mist", "hat_band": "ochre", "hat_tassel": "ochre",
        "glasses_rim": "brass", "tail_side": -1,
        "pos": (-2.10, -0.12, 0.0), "yaw": -0.04, "stage": "mist",
        "arms": {"L": [(-0.36, 0.0, 1.16), (-0.52, -0.22, 1.00), (-0.38, -0.46, 1.02)],
                 "R": [(0.36, 0.0, 1.16), (0.56, -0.16, 1.38), (0.52, -0.38, 1.62)]},
    },
    "clerk": {
        "fur": "clerk", "display": "墨墨", "prop": "quill",
        "coat": "teal_dark", "trim": "brass", "scarf": "cream", "scarf_fold": "ochre", "shirt": "paper_light",
        "belt": "leather", "hat": "visor", "hat_mat": "teal_dark", "hat_band": "brass", "hat_tassel": "ochre",
        "glasses_rim": "brass", "tail_side": 1,
        "pos": (0.70, -0.12, 0.0), "yaw": 0.0, "stage": "teal",
        "arms": {"L": [(-0.36, 0.0, 1.16), (-0.52, -0.22, 1.00), (-0.38, -0.46, 1.02)],
                 "R": [(0.36, 0.0, 1.16), (0.56, -0.16, 1.34), (0.44, -0.40, 1.58)]},
    },
    "teacher": {
        "fur": "teacher", "display": "苏苏", "prop": "blocks",
        "coat": "coat_ochre", "trim": "teal", "scarf": "teal", "scarf_fold": "ochre", "shirt": "cream",
        "belt": "leather", "hat": "mortarboard", "hat_mat": "ochre", "hat_band": "rust", "hat_tassel": "rust",
        "glasses_rim": "ochre", "tail_side": -1,
        "pos": (2.10, 0.28, 0.0), "yaw": 0.05, "stage": "ochre",
        "arms": {"L": [(-0.36, 0.0, 1.16), (-0.52, -0.24, 1.00), (-0.34, -0.52, 0.98)],
                 "R": [(0.36, 0.0, 1.16), (0.52, -0.24, 1.00), (0.34, -0.52, 0.98)]},
    },
    "meme": {
        "fur": "meme", "display": "皮皮", "prop": "controller",
        "coat": "coat_plum", "trim": "rust", "scarf": "ochre", "scarf_fold": "rust", "shirt": "paper_shade",
        "belt": "leather", "hat": "slouch", "hat_mat": "coat_plum", "hat_band": "rust", "hat_tassel": "rust",
        "glasses_rim": "ochre", "tail_side": 1,
        "pos": (3.50, -0.10, 0.0), "yaw": 0.08, "stage": "coat_plum",
        "arms": {"L": [(-0.36, 0.0, 1.16), (-0.52, -0.24, 1.02), (-0.34, -0.50, 1.02)],
                 "R": [(0.36, 0.0, 1.16), (0.52, -0.24, 1.02), (0.34, -0.50, 1.02)]},
    },
}


def subtree_stats(root):
    objs = [root] + list(root.children_recursive)
    meshes = [o for o in objs if o.type == "MESH"]
    tris = 0
    verts = 0
    for o in meshes:
        verts += len(o.data.vertices)
        tris += sum(max(1, len(p.vertices) - 2) for p in o.data.polygons)
    return len(meshes), verts, tris


# ------------------------------------------------------------------ cat builder
def build_cat(key):
    cfg = CFG[key]
    fur = FUR[cfg["fur"]]
    base_m, dark_m, cream_m, pink_m = fur["base"], fur["dark"], fur["cream"], M["pink"]
    iris_m = fur["iris"]
    coat_m = M[cfg["coat"]]
    trim_m = M[cfg["trim"]]
    scarf_m = M[cfg["scarf"]]
    scarf_fold_m = M[cfg["scarf_fold"]]
    shirt_m = M[cfg["shirt"]]
    belt_m = M[cfg["belt"]]
    glasses_rim_m = M[cfg["glasses_rim"]]

    px, py, pz = cfg["pos"]
    root = empty(key + "_root", (px, py, pz), rot=(0, 0, cfg["yaw"]))
    root["kq_role"] = key
    tag = key

    def B(nm, size, loc, mat, rot=(0, 0, 0), bevel=0.0, parent=None, seg=1):
        ob = box("%s_%s" % (tag, nm), size, loc, mat, rot=rot, bevel=bevel, seg=seg)
        attach(ob, parent or root)
        return ob

    def S(nm, r, loc, mat, seg=14, rings=8, scale=(1, 1, 1), rot=(0, 0, 0), parent=None):
        ob = sphere("%s_%s" % (tag, nm), r, loc, mat, seg=seg, rings=rings, scale=scale, rot=rot)
        attach(ob, parent or root)
        return ob

    def C(nm, r, depth, loc, mat, verts=14, r2=None, rot=(0, 0, 0), bevel=0.0, scale=(1, 1, 1), parent=None):
        ob = cyl("%s_%s" % (tag, nm), r, depth, loc, mat, verts=verts, r2=r2, rot=rot, bevel=bevel, scale=scale)
        attach(ob, parent or root)
        return ob

    def L(nm, profile, loc, mat, seg=20, rot=(0, 0, 0), scale=(1, 1, 1), smooth=True, parent=None):
        ob = lathe("%s_%s" % (tag, nm), profile, loc=loc, mat=mat, seg=seg, rot=rot, scale=scale, smooth=smooth)
        attach(ob, parent or root)
        return ob

    def T(nm, major, minor, loc, mat, rot=(0, 0, 0), mseg=20, nseg=5, scale=(1, 1, 1), parent=None):
        ob = torus("%s_%s" % (tag, nm), major, minor, loc, mat, rot=rot, mseg=mseg, nseg=nseg, scale=scale)
        attach(ob, parent or root)
        return ob

    def TU(nm, pts, radius, mat, radial=6, radii=None, parent=None):
        ob = tube("%s_%s" % (tag, nm), pts, radius, mat, radial=radial, radii=radii)
        attach(ob, parent or root)
        return ob

    def CONE(nm, r1, r2, depth, loc, mat, verts=10, rot=(0, 0, 0), parent=None):
        ob = cone("%s_%s" % (tag, nm), r1, r2, depth, loc, mat, verts=verts, rot=rot)
        attach(ob, parent or root)
        return ob

    z0 = 0.0
    # ---------------- feet / body
    for sx in (-1, 1):
        S("Foot%d" % sx, 0.17, (sx * 0.20, -0.10, 0.15), base_m, seg=14, rings=8, scale=(1.05, 1.55, 0.74))
        S("FootPaw%d" % sx, 0.125, (sx * 0.20, -0.32, 0.13), cream_m, seg=12, rings=7, scale=(1.10, 1.0, 0.78))
        for t in (-1, 0, 1):
            S("FootToe%d_%d" % (sx, t), 0.045, (sx * 0.20 + t * 0.062, -0.42, 0.115), cream_m, seg=8, rings=5, scale=(1, 1.1, 0.8))
    torso_prof = [(0, 0.16), (0.34, 0.16), (0.50, 0.30), (0.55, 0.60), (0.49, 0.90), (0.40, 1.12), (0.28, 1.28), (0, 1.34)]
    L("Torso", torso_prof, (0, 0, 0), coat_m, seg=26, scale=(1.0, 0.86, 1.0))
    # coat hem flare + trim
    L("CoatHem", [(0.44, 0.14), (0.58, 0.20), (0.60, 0.40), (0.54, 0.60)], (0, 0, 0), coat_m, seg=24, scale=(1.0, 0.86, 1.0))
    T("CoatHemTrim", 0.585, 0.035, (0, 0, 0.215), trim_m, mseg=24, nseg=5, scale=(1.0, 0.86, 1.0))
    # cream shirt front + lapels + buttons
    S("ShirtFront", 0.30, (0, -0.42, 0.97), shirt_m, seg=18, rings=10, scale=(0.62, 0.36, 1.08))
    for sx in (-1, 1):
        TU("Lapel%d" % sx, [(sx * 0.25, -0.36, 1.27), (sx * 0.31, -0.47, 1.06), (sx * 0.23, -0.48, 0.86),
                             (sx * 0.16, -0.46, 0.56)], 0.028, trim_m, radial=5, radii=[0.65, 1.0, 1.0, 0.72])
        S("Button%d" % sx, 0.036, (sx * 0.10, -0.50, 0.60), M["brass"], seg=8, rings=5, scale=(1, 0.5, 1))
    # belt + buckle
    T("Belt", 0.525, 0.045, (0, 0, 0.61), belt_m, mseg=22, nseg=5, scale=(1.0, 0.86, 1.0))
    B("Buckle", (0.14, 0.06, 0.12), (0, -0.47, 0.61), M["brass"], bevel=0.022)
    # coat back split tails
    for sx in (-1, 1):
        B("CoatTail%d" % sx, (0.26, 0.07, 0.46), (sx * 0.16, 0.43, 0.40), coat_m, rot=(0.13, sx * 0.10, 0), bevel=0.03)
    # ---------------- scarf
    T("Scarf", 0.325, 0.098, (0, -0.02, 1.335), scarf_m, mseg=22, nseg=8, scale=(1.0, 0.92, 0.95))
    T("ScarfFold", 0.332, 0.044, (0, -0.02, 1.415), scarf_fold_m, mseg=22, nseg=5, scale=(1.0, 0.93, 0.9))
    S("ScarfKnot", 0.125, (-0.08, -0.41, 1.27), scarf_m, seg=13, rings=8, scale=(1.0, 0.78, 1.0))
    B("ScarfTailA", (0.17, 0.095, 0.50), (-0.17, -0.42, 1.00), scarf_m, rot=(0.25, 0.26, -0.14), bevel=0.028)
    B("ScarfTailB", (0.15, 0.085, 0.40), (-0.29, -0.39, 1.08), scarf_fold_m, rot=(0.35, 0.42, -0.28), bevel=0.024)
    for k in range(4):
        B("ScarfFringe%d" % k, (0.022, 0.030, 0.12), (-0.10 - k * 0.045, -0.49 + k * 0.012, 0.70), scarf_m, rot=(0.25, 0.26, -0.14))
    # ---------------- tail
    ts = cfg["tail_side"]
    tail_pts = [(0.26 * ts, 0.28, 0.36), (0.54 * ts, 0.40, 0.27), (0.78 * ts, 0.32, 0.38),
                (0.86 * ts, 0.12, 0.66), (0.78 * ts, -0.08, 0.94)]
    TU("Tail", tail_pts, 0.105, base_m, radial=8, radii=[1.2, 1.1, 1.0, 0.88, 0.72])
    S("TailTip", 0.095, tail_pts[-1], cream_m, seg=12, rings=7)
    # ---------------- arms
    for side in ("L", "R"):
        pts = cfg["arms"][side]
        sx = -1 if side == "L" else 1
        TU("Arm%s" % side, pts, 0.14, coat_m, radial=8, radii=[1.16, 1.0, 0.86])
        # cuff at 84% toward wrist
        p0, p1 = Vector(pts[-2]), Vector(pts[-1])
        cp = p0.lerp(p1, 0.86)
        cuff = T("Cuff%s" % side, 0.142, 0.036, tuple(cp), trim_m, rot=(1.05, 0, sx * 0.2), mseg=14, nseg=5)
        wrist = Vector(pts[-1])
        S("Paw%s" % side, 0.148, (wrist.x, wrist.y - 0.06, wrist.z), cream_m, seg=14, rings=8, scale=(1.05, 1.14, 0.88))
        for t in (-1, 0, 1):
            S("PawToe%s_%d" % (side, t), 0.048, (wrist.x + t * 0.070, wrist.y - 0.175, wrist.z - 0.02), cream_m, seg=8, rings=5,
              scale=(1.0, 1.1, 0.9))

    # ---------------- head
    head = empty(key + "_head", (0.0, -0.02, 1.80), parent=root)
    anchor = empty(key + "_portrait_anchor", (0.0, -0.10, 1.86), parent=root)
    head["kq_head"] = 1
    anchor["kq_anchor"] = 1

    def H(nm, *args, **kw):
        kw["parent"] = head
        # dispatch by helper initial
        return None

    def HS(nm, r, loc, mat, seg=12, rings=7, scale=(1, 1, 1), rot=(0, 0, 0)):
        return S(nm, r, loc, mat, seg=seg, rings=rings, scale=scale, rot=rot, parent=head)

    def HB(nm, size, loc, mat, rot=(0, 0, 0), bevel=0.0, seg=1):
        return B(nm, size, loc, mat, rot=rot, bevel=bevel, parent=head, seg=seg)

    def HT(nm, major, minor, loc, mat, rot=(0, 0, 0), mseg=20, nseg=5, scale=(1, 1, 1)):
        return T(nm, major, minor, loc, mat, rot=rot, mseg=mseg, nseg=nseg, scale=scale, parent=head)

    def HTU(nm, pts, radius, mat, radial=5, radii=None):
        return TU(nm, pts, radius, mat, radial=radial, radii=radii, parent=head)

    def HL(nm, profile, loc, mat, seg=20, rot=(0, 0, 0), scale=(1, 1, 1), smooth=True):
        return L(nm, profile, loc, mat, seg=seg, rot=rot, scale=scale, smooth=smooth, parent=head)

    def HC(nm, r, depth, loc, mat, verts=16, r2=None, rot=(0, 0, 0), scale=(1, 1, 1), bevel=0.0):
        return C(nm, r, depth, loc, mat, verts=verts, r2=r2, rot=rot, scale=scale, parent=head, bevel=bevel)

    HS("Skull", 0.54, (0, 0, 0), base_m, seg=26, rings=15, scale=(1.06, 0.94, 0.92))
    for sx in (-1, 1):
        for k in range(3):
            HS("Cheek%d_%d" % (sx, k), 0.13 - k * 0.015, (sx * (0.44 - k * 0.02), -0.20 + k * 0.05, -0.11 - k * 0.075), base_m,
               seg=8, rings=5, scale=(1.0, 0.85, 0.65))
        ear = HL("Ear%d" % sx, [(0, 0), (0.25, 0), (0.21, 0.14), (0.12, 0.40), (0, 0.64)],
                 (sx * 0.34, 0.06, 0.30), base_m, seg=10, smooth=False, scale=(1, 0.62, 1))
        HL("EarInner%d" % sx, [(0, 0), (0.15, 0), (0.11, 0.14), (0.05, 0.33), (0, 0.46)],
           (sx * 0.34, -0.075, 0.34), pink_m, seg=8, smooth=False, scale=(1, 0.45, 1))
        for k in range(2):
            HTU("EarTuft%d_%d" % (sx, k), [(sx * (0.34 + (k - 0.5) * 0.05), 0.02, 0.77),
                                            (sx * (0.36 + (k - 0.5) * 0.08), 0.0, 0.92 + k * 0.03)], 0.018, cream_m, radial=4, radii=[1.1, 0.15])
        for k in range(2):
            HS("CheekStripe%d_%d" % (sx, k), 0.06, (sx * 0.45, -0.22, -0.0 - k * 0.11), dark_m, seg=8, rings=5, scale=(0.9, 0.5, 1.35))
        HS("Muzzle%d" % sx, 0.195, (sx * 0.14, -0.41, -0.13), cream_m, seg=16, rings=9, scale=(1.05, 0.82, 0.86))
        for k in range(3):
            HS("WhiskerDot%d_%d" % (sx, k), 0.018, (sx * (0.16 + k * 0.035), -0.555 + k * 0.012, -0.105 - k * 0.035), M["mouth"], seg=6, rings=4)
        HTU("Mouth%d" % sx, [(0, -0.575, -0.17), (sx * 0.055, -0.565, -0.205), (sx * 0.115, -0.545, -0.185)], 0.012, M["mouth"], radial=4)
        for j, wz in enumerate((-0.09, -0.16, -0.23)):
            p0 = (sx * 0.36, -0.47, wz)
            p1 = (sx * 0.66, -0.50, wz + 0.02 + j * 0.02)
            p2 = (sx * 0.94, -0.43, wz + 0.07 + j * 0.05)
            HTU("Whisker%d_%d" % (sx, j), [p0, p1, p2], 0.011, M["whisker"], radial=4, radii=[1.0, 0.65, 0.15])
        for j in range(2):
            HTU("Brow%d_%d" % (sx, j), [(sx * 0.20, -0.42, 0.31), (sx * 0.28, -0.46, 0.43 + 0.04 * j),
                                         (sx * 0.35, -0.43, 0.51 + 0.05 * j)], 0.010, M["whisker"], radial=4, radii=[1.0, 0.6, 0.12])
    HS("Chin", 0.15, (0, -0.40, -0.29), cream_m, seg=14, rings=8, scale=(1.15, 0.78, 0.76))
    HS("Nose", 0.062, (0, -0.598, -0.065), pink_m, seg=12, rings=8, scale=(1.15, 0.72, 0.82))
    HTU("Philtrum", [(0, -0.585, -0.10), (0, -0.575, -0.17)], 0.012, M["mouth"], radial=4)
    for i, sx in enumerate((-0.16, 0.0, 0.16)):
        HS("Stripe%d" % i, 0.072, (sx, -0.34, 0.40 - abs(sx) * 0.42), dark_m, seg=8, rings=5, scale=(0.55 + (i == 1) * 0.1, 0.45, 1.45))
    # eyes + round glasses
    for sx in (-1, 1):
        ex = sx * 0.215
        HS("Eye%d" % sx, 0.105, (ex, -0.44, 0.07), M["eye_dark"], seg=14, rings=8, scale=(1.0, 0.72, 1.05))
        HS("Iris%d" % sx, 0.070, (ex, -0.502, 0.067), iris_m, seg=12, rings=7, scale=(1.0, 0.40, 1.02))
        HS("Pupil%d" % sx, 0.038, (ex, -0.522, 0.067), M["pupil"], seg=10, rings=6, scale=(0.72, 0.30, 1.25))
        HS("Glint%d" % sx, 0.019, (ex + 0.026, -0.538, 0.102), M["glint"], seg=7, rings=4)
        HS("Glint2%d" % sx, 0.010, (ex - 0.02, -0.539, 0.043), M["glint"], seg=6, rings=4)
        HT("Glasses%d" % sx, 0.165, 0.024, (ex, -0.532, 0.072), M["glass_dark"], rot=(PI / 2, 0, 0), mseg=20, nseg=5)
        HT("GlassesRim%d" % sx, 0.190, 0.012, (ex, -0.525, 0.072), glasses_rim_m, rot=(PI / 2, 0, 0), mseg=20, nseg=4)
        HC("Lens%d" % sx, 0.152, 0.010, (ex, -0.522, 0.072), M["lens"], verts=16, rot=(PI / 2, 0, 0))
        HTU("Temple%d" % sx, [(sx * 0.37, -0.52, 0.085), (sx * 0.53, -0.25, 0.09), (sx * 0.56, 0.10, 0.06)], 0.018, M["glass_dark"], radial=5)
        HS("GlassesJoint%d" % sx, 0.034, (sx * 0.37, -0.52, 0.085), M["brass"], seg=8, rings=5)
    HTU("Bridge", [(-0.062, -0.545, 0.10), (0.0, -0.59, 0.125), (0.062, -0.545, 0.10)], 0.022, M["glass_dark"], radial=5)

    # ---------------- hats
    hat = cfg["hat"]
    hat_m = M[cfg["hat_mat"]]
    hat_band_m = M[cfg["hat_band"]]
    tassel_m = M[cfg["hat_tassel"]]
    if hat == "tam":
        HL("Cap", [(0, 0), (0.34, 0), (0.41, 0.055), (0.39, 0.13), (0.28, 0.20), (0.14, 0.235), (0, 0.24)],
           (0, 0.11, 0.44), hat_m, seg=22, rot=(-0.12, 0.07, 0))
        HT("CapBand", 0.355, 0.028, (0, 0.11, 0.47), hat_band_m, rot=(-0.12, 0.07, 0), mseg=22, nseg=5)
        HT("CapBand2", 0.385, 0.014, (0, 0.11, 0.50), M["teal_dark"], rot=(-0.12, 0.07, 0), mseg=22, nseg=4)
        HS("CapButton", 0.042, (0.0, 0.11, 0.675), hat_band_m, seg=8, rings=5)
        HTU("CapTassel", [(0.0, 0.11, 0.675), (0.30, 0.05, 0.67), (0.43, -0.10, 0.55), (0.47, -0.19, 0.44)], 0.018, tassel_m, radial=5)
        HS("CapTasselBead", 0.048, (0.47, -0.19, 0.42), tassel_m, seg=8, rings=5)
        HTU("CapTasselFringe", [(0.47, -0.19, 0.40), (0.49, -0.20, 0.27)], 0.042, tassel_m, radial=6, radii=[0.7, 1.0])
    elif hat == "mortarboard":
        HC("CapSkull", 0.37, 0.18, (0, 0.08, 0.62), hat_m, verts=18, r2=0.33, bevel=0.03)
        HT("CapBand", 0.38, 0.036, (0, 0.08, 0.53), hat_band_m, mseg=20, nseg=5)
        HB("Board", (0.86, 0.86, 0.065), (0, 0.08, 0.79), hat_m, rot=(0, 0, PI / 4), bevel=0.02)
        HB("BoardTrim", (0.88, 0.10, 0.075), (0, 0.08, 0.79), hat_band_m, rot=(0, 0, PI / 4))
        HS("BoardButton", 0.045, (0, 0.08, 0.845), hat_band_m, seg=8, rings=5)
        HTU("TasselCord", [(0.0, 0.08, 0.845), (0.34, 0.05, 0.83), (0.50, -0.10, 0.66), (0.53, -0.18, 0.42)], 0.018, tassel_m, radial=5)
        HS("TasselBead", 0.05, (0.53, -0.18, 0.40), tassel_m, seg=8, rings=5)
        HTU("TasselFringe", [(0.53, -0.18, 0.38), (0.55, -0.19, 0.23)], 0.045, tassel_m, radial=6, radii=[0.7, 1.0])
        # small brass button pin on cap front
        HS("CapPin", 0.045, (0, -0.30, 0.62), M["brass"], seg=8, rings=5)
    elif hat == "beret":
        HL("Beret", [(0, 0), (0.36, 0), (0.45, 0.07), (0.44, 0.15), (0.32, 0.22), (0.16, 0.25), (0, 0.255)],
           (0.03, 0.10, 0.56), hat_m, seg=22, rot=(0.12, -0.14, 0.0))
        HT("BeretBand", 0.36, 0.036, (0.03, 0.10, 0.57), hat_band_m, rot=(0.12, -0.14, 0.0), mseg=22, nseg=5)
        HS("BeretStem", 0.035, (0.07, 0.10, 0.84), hat_band_m, seg=7, rings=5)
        # little balance-scale pin on the front
        HB("ScaleBeam", (0.24, 0.035, 0.035), (0.02, -0.34, 0.70), M["brass"], rot=(0, 0, 0.08))
        HB("ScalePost", (0.035, 0.035, 0.13), (0.02, -0.34, 0.64), M["brass"])
        for sx in (-1, 1):
            HTU("ScaleChain%d" % sx, [(0.02 + sx * 0.11, -0.34, 0.70), (0.02 + sx * 0.11, -0.34, 0.58)], 0.010, M["brass"], radial=4)
            HS("ScalePan%d" % sx, 0.045, (0.02 + sx * 0.11, -0.34, 0.57), M["brass"], seg=8, rings=5, scale=(1.2, 0.55, 0.45))
    elif hat == "visor":
        HL("Crown", [(0, 0), (0.36, 0), (0.43, 0.08), (0.42, 0.17), (0.30, 0.24), (0.14, 0.28), (0, 0.285)],
           (0, 0.12, 0.56), hat_m, seg=22, rot=(0.06, 0, 0))
        HT("CrownBand", 0.375, 0.038, (0, 0.11, 0.58), hat_band_m, mseg=22, nseg=5)
        HB("Visor", (0.58, 0.30, 0.045), (0, -0.34, 0.60), M["leather"], rot=(-0.26, 0, 0), bevel=0.03)
        HS("VisorButton", 0.042, (0, 0.08, 0.845), hat_band_m, seg=8, rings=5)
        HB("VisorBadge", (0.12, 0.035, 0.10), (0, -0.35, 0.74), M["brass"], bevel=0.02)
        # small white quill tucked behind the ear on the left
        HTU("EarQuillShaft", [(-0.46, 0.02, 0.42), (-0.64, 0.12, 0.86), (-0.74, 0.18, 1.22)], 0.018, M["paper_light"], radial=5)
        HTU("EarQuillVane", [(-0.58, 0.09, 0.70), (-0.74, 0.17, 1.18)], 0.075, M["feather"], radial=6, radii=[0.35, 1.0])
    elif hat == "slouch":
        HL("SlouchCap", [(0, 0), (0.35, 0), (0.45, 0.08), (0.48, 0.18), (0.36, 0.26), (0.18, 0.30), (0, 0.31)],
           (0.04, 0.12, 0.54), hat_m, seg=22, rot=(0.22, -0.18, 0.24))
        HT("SlouchBand", 0.365, 0.04, (0.04, 0.10, 0.56), hat_band_m, rot=(0.22, -0.18, 0.24), mseg=22, nseg=5)
        HS("SlouchTassel", 0.065, (0.45, 0.24, 0.42), hat_band_m, seg=9, rings=5)
        # long red feather
        HTU("FeatherShaft", [(0.36, -0.02, 0.66), (0.56, 0.04, 0.94), (0.72, 0.10, 1.26), (0.82, 0.14, 1.46)], 0.024, M["paper_light"], radial=5)
        fob = ico_blob("FeatherVane", 0.30, (0.64, 0.08, 1.12), M["feather_red"], subdiv=1, scale=(0.34, 0.52, 1.0), seed=71, jitter=0.14)
        fob.rotation_euler = (0.0, 0.28, 0.14)
        attach(fob, head)
        fob2 = ico_blob("FeatherVane2", 0.22, (0.78, 0.13, 1.35), M["feather_red"], subdiv=1, scale=(0.32, 0.48, 0.9), seed=72, jitter=0.14)
        fob2.rotation_euler = (0.0, 0.42, 0.18)
        attach(fob2, head)

    # ---------------- props (root space)
    pr = empty(key + "_prop", (0, 0, 0), parent=root)
    def PB(nm, size, loc, mat, rot=(0, 0, 0), bevel=0.0):
        ob = box("%s_%s" % (tag, nm), size, loc, mat, rot=rot, bevel=bevel)
        attach(ob, pr)
        return ob

    def PS(nm, r, loc, mat, seg=12, rings=7, scale=(1, 1, 1), rot=(0, 0, 0)):
        ob = sphere("%s_%s" % (tag, nm), r, loc, mat, seg=seg, rings=rings, scale=scale, rot=rot)
        attach(ob, pr)
        return ob

    def PT(nm, major, minor, loc, mat, rot=(0, 0, 0), mseg=18, nseg=5, scale=(1, 1, 1)):
        ob = torus("%s_%s" % (tag, nm), major, minor, loc, mat, rot=rot, mseg=mseg, nseg=nseg, scale=scale)
        attach(ob, pr)
        return ob

    def PTU(nm, pts, radius, mat, radial=6, radii=None):
        ob = tube("%s_%s" % (tag, nm), pts, radius, mat, radial=radial, radii=radii)
        attach(ob, pr)
        return ob

    def PC(nm, r, depth, loc, mat, verts=12, r2=None, rot=(0, 0, 0), scale=(1, 1, 1), bevel=0.0):
        ob = cyl("%s_%s" % (tag, nm), r, depth, loc, mat, verts=verts, r2=r2, rot=rot, scale=scale, bevel=bevel)
        attach(ob, pr)
        return ob

    def PCONE(nm, r1, r2, depth, loc, mat, verts=8, rot=(0, 0, 0)):
        ob = cone("%s_%s" % (tag, nm), r1, r2, depth, loc, mat, verts=verts, rot=rot)
        attach(ob, pr)
        return ob

    prop = cfg["prop"]
    if prop == "journal":
        # open writer journal in left paw
        jr = empty(tag + "_journal", (0.0, -0.58, 1.02), rot=(-0.62, 0.0, 0.06), parent=pr)
        def JB(nm, size, loc, mat, rot=(0, 0, 0), bevel=0.0):
            ob = box("%s_%s" % (tag, nm), size, loc, mat, rot=rot, bevel=bevel)
            attach(ob, jr)
            return ob
        JB("JournalCover", (0.62, 0.46, 0.055), (0, 0, 0), M["leather_red"], bevel=0.018)
        for sx in (-1, 1):
            JB("JournalPage%d" % sx, (0.28, 0.40, 0.05), (sx * 0.145, 0, 0.034), M["paper_light"], rot=(0, sx * 0.10, 0), bevel=0.01)
            for li in range(3):
                JB("JournalLine%d_%d" % (sx, li), (0.19, 0.016, 0.012), (sx * 0.15, -0.11 + li * 0.085, 0.064), M["ink"], rot=(0, sx * 0.10, 0))
        JB("JournalRibbon", (0.045, 0.30, 0.02), (0.05, 0.24, 0.0), M["ochre"], rot=(-0.3, 0, 0))
        # pen in raised right paw
        PS("PenPaw", 0.10, (0.44, -0.52, 1.48), cream_m, seg=12, rings=7, scale=(1.0, 1.05, 0.9))
        PTU("PenShaft", [(0.40, -0.50, 1.34), (0.48, -0.55, 1.72)], 0.038, M["teal_dark"], radial=6, radii=[1.0, 0.85])
        PCONE("PenNib", 0.045, 0.008, 0.14, (0.40, -0.50, 1.28), M["brass"], verts=6, rot=(PI, 0, 0))
        PT("PenBand", 0.044, 0.015, (0.45, -0.53, 1.58), M["brass"], mseg=10, nseg=4)
    elif prop == "book":
        bk = empty(tag + "_tome", (0.0, -0.60, 1.04), rot=(-0.12, 0.0, 0.05), parent=pr)
        def BB(nm, size, loc, mat, rot=(0, 0, 0), bevel=0.0):
            ob = box("%s_%s" % (tag, nm), size, loc, mat, rot=rot, bevel=bevel)
            attach(ob, bk)
            return ob
        BB("TomePages", (0.50, 0.14, 0.74), (0.035, 0.0, 0.0), M["paper_light"], bevel=0.02)
        BB("TomeFront", (0.56, 0.055, 0.82), (-0.01, -0.095, 0.0), M["leather_red"], bevel=0.022)
        BB("TomeBack", (0.56, 0.05, 0.82), (-0.01, 0.085, 0.0), M["leather_red"], bevel=0.02)
        BB("TomeSpine", (0.12, 0.20, 0.82), (-0.285, 0.0, 0.0), M["leather_red"], bevel=0.03)
        for j, zz in enumerate((-0.30, 0.0, 0.30)):
            BB("TomeBand%d" % j, (0.085, 0.215, 0.055), (-0.30, 0.0, zz), M["brass"])
        for sx in (-1, 1):
            for sz in (-1, 1):
                BB("TomeCorner%d_%d" % (sx, sz), (0.10, 0.07, 0.10), (0.255, -0.10, sz * 0.365), M["brass"], bevel=0.015)
        # cover emblem: open book + ring
        ob_em = torus("%s_TomeEmblemRing" % tag, 0.14, 0.022, (0.13, -0.135, 0.16), M["ochre"], rot=(PI / 2, 0, 0), mseg=16, nseg=4)
        attach(ob_em, bk)
        BB("TomeEmblemL", (0.085, 0.04, 0.15), (0.085, -0.14, 0.16), M["ochre"], rot=(0, -0.18, 0))
        BB("TomeEmblemR", (0.085, 0.04, 0.15), (0.175, -0.14, 0.16), M["ochre"], rot=(0, 0.18, 0))
        BB("TomeBookmark", (0.075, 0.025, 0.44), (0.07, -0.06, -0.55), M["ochre"], rot=(0.08, 0, 0))
        PS("TomeClasp", 0.038, (0.30, -0.07, 0.0), M["brass"], seg=8, rings=5, scale=(0.7, 0.5, 1.5))
    elif prop == "gavel":
        # rolled scroll in left paw
        PC("ScrollL", 0.085, 0.56, (-0.36, -0.53, 1.02), M["paper_light"], verts=12, rot=(0, PI / 2, 0.10), bevel=0.02)
        PT("ScrollRibbonL", 0.090, 0.024, (-0.36, -0.53, 1.02), M["rust"], rot=(0, PI / 2, 0.10), mseg=14, nseg=4)
        PS("ScrollEndL", 0.07, (-0.66, -0.50, 1.05), M["paper_shade"], seg=10, rings=6, scale=(0.5, 1, 1))
        # gavel in raised right paw
        PS("PawGripR", 0.10, (0.50, -0.46, 1.64), cream_m, seg=12, rings=7, scale=(1.0, 1.05, 0.9))
        PTU("GavelHandle", [(0.47, -0.45, 1.40), (0.56, -0.45, 1.82), (0.60, -0.44, 2.02)], 0.052, M["wood_warm"], radial=7, radii=[1.0, 0.85, 0.95])
        PB("GavelHead", (0.20, 0.30, 0.20), (0.62, -0.44, 2.04), M["wood_dark"], rot=(0.0, 0.25, PI / 2), bevel=0.035)
        for sx in (-1, 1):
            PB("GavelBand%d" % sx, (0.065, 0.085, 0.225), (0.62 + sx * 0.06, -0.44, 2.04), M["brass"], rot=(0.0, 0.25, PI / 2), bevel=0.02)
        # tiny balance scales tucked at the belt
        PTU("BeltScalePost", [(0.48, -0.22, 0.68), (0.50, -0.24, 0.90)], 0.018, M["brass"], radial=5)
        PB("BeltScaleBeam", (0.20, 0.035, 0.035), (0.50, -0.24, 0.90), M["brass"], rot=(0, 0.05, 0.0))
        for sx in (-1, 1):
            PS("BeltScalePan%d" % sx, 0.048, (0.50 + sx * 0.09, -0.24, 0.82), M["brass"], seg=8, rings=5, scale=(1.15, 0.5, 0.42))
            PTU("BeltScaleChain%d" % sx, [(0.50 + sx * 0.09, -0.24, 0.90), (0.50 + sx * 0.09, -0.24, 0.83)], 0.010, M["brass"], radial=4)
    elif prop == "quill":
        # scroll held horizontally in left paw
        PC("Scroll", 0.095, 0.62, (-0.30, -0.54, 1.02), M["paper_light"], verts=12, rot=(0, PI / 2, 0.10), bevel=0.025)
        PT("ScrollRibbon", 0.100, 0.027, (-0.30, -0.54, 1.02), M["scarf"] if False else M["rust"], rot=(0, PI / 2, 0.10), mseg=14, nseg=4)
        PS("ScrollEndL", 0.078, (-0.62, -0.51, 1.05), M["paper_shade"], seg=10, rings=6, scale=(0.5, 1, 1))
        PS("ScrollEndR", 0.078, (0.02, -0.57, 1.0), M["paper_shade"], seg=10, rings=6, scale=(0.5, 1, 1))
        # ink bottle on belt right
        PC("InkBottle", 0.095, 0.17, (0.48, -0.22, 0.78), M["teal_dark"], verts=10, bevel=0.025)
        PC("InkBottleCap", 0.06, 0.07, (0.48, -0.22, 0.90), M["brass"], verts=10)
        PT("InkBottleCord", 0.10, 0.022, (0.48, -0.22, 0.82), M["leather"], rot=(PI / 2, 0, 0), mseg=12, nseg=4)
        # giant quill in raised right paw
        PS("PawGripR", 0.10, (0.44, -0.48, 1.60), cream_m, seg=12, rings=7, scale=(1.0, 1.05, 0.9))
        PTU("QuillShaft", [(0.42, -0.46, 1.16), (0.48, -0.46, 1.50), (0.56, -0.44, 1.86), (0.66, -0.42, 2.16)], 0.024, M["paper_light"], radial=6, radii=[1.0, 0.95, 0.9, 0.6])
        PCONE("QuillNib", 0.042, 0.008, 0.14, (0.42, -0.46, 1.08), M["brass"], verts=6, rot=(PI, 0, 0))
        vane1 = ico_blob(tag + "_QuillVane", 0.30, (0.60, -0.43, 1.92), M["feather"], subdiv=1, scale=(0.27, 0.52, 0.95), seed=73, jitter=0.12)
        vane1.rotation_euler = (0.0, 0.32, 0.1)
        attach(vane1, pr)
        vane2 = ico_blob(tag + "_QuillVane2", 0.23, (0.68, -0.42, 2.14), M["feather"], subdiv=1, scale=(0.26, 0.46, 0.8), seed=74, jitter=0.12)
        vane2.rotation_euler = (0.0, 0.42, 0.1)
        attach(vane2, pr)
    elif prop == "blocks":
        # alphabet blocks A, B + big yellow pencil on the back
        A1 = empty(tag + "_blockA", (-0.17, -0.57, 0.95), rot=(0.12, 0.05, 0.22), parent=pr)
        B1 = empty(tag + "_blockB", (0.21, -0.57, 0.91), rot=(-0.08, -0.06, -0.2), parent=pr)
        for nm, par, mat in (("BlockA", A1, M["red"]), ("BlockB", B1, M["blue"])):
            ob = box("%s_%s" % (tag, nm), (0.34, 0.34, 0.34), (0, 0, 0), mat, bevel=0.035)
            attach(ob, par)
        def letter_bars(par, nm, mat, kind):
            # bars on the front face (y = -0.176)
            if kind == "A":
                specs = [((0.045, 0.022, 0.22), (-0.055, -0.178, 0.0), (0, 0.30, 0)),
                         ((0.045, 0.022, 0.22), (0.055, -0.178, 0.0), (0, -0.30, 0)),
                         ((0.145, 0.022, 0.046), (0, -0.186, -0.014), (0, 0, 0))]
            else:
                specs = [((0.045, 0.022, 0.22), (-0.06, -0.178, 0.0), (0, 0, 0)),
                         ((0.115, 0.022, 0.042), (0.0, -0.178, 0.092), (0, 0, 0)),
                         ((0.115, 0.022, 0.042), (0.0, -0.178, 0.0), (0, 0, 0)),
                         ((0.115, 0.022, 0.042), (0.0, -0.178, -0.092), (0, 0, 0)),
                         ((0.045, 0.022, 0.20), (0.06, -0.178, 0.0), (0, 0, 0))]
            for k, (size, loc, rot) in enumerate(specs):
                ob = box("%s_%s_%d" % (tag, nm, k), size, loc, mat, rot=rot)
                attach(ob, par)
        letter_bars(A1, "LetterA", M["paper_light"], "A")
        letter_bars(B1, "LetterB", M["yellow"], "B")
        # extra small block C at the left paw
        C1 = empty(tag + "_blockC", (-0.44, -0.56, 0.86), rot=(0.1, 0.1, 0.3), parent=pr)
        ob = box(tag + "_BlockC", (0.24, 0.24, 0.24), (0, 0, 0), M["green"], bevel=0.03)
        attach(ob, C1)
        for k, (size, loc) in enumerate((((0.03, 0.02, 0.14), (-0.035, -0.126, 0)), ((0.03, 0.02, 0.14), (0.035, -0.126, 0)))):
            ob = box("%s_LetterC%d" % (tag, k), size, loc, M["paper_light"])
            attach(ob, C1)
        # giant yellow pencil strapped diagonally on the back
        pc = empty(tag + "_BigPencil", (0.16, 0.40, 1.16), rot=(0.28, 0.55, 0.25), parent=pr)
        def pencil_part(nm, ob):
            attach(ob, pc)
            return ob
        pencil_part("PencilShaft", cyl("%s_PencilShaft" % tag, 0.062, 1.15, (0, 0, 0.1), M["yellow"], verts=6, bevel=0.01))
        pencil_part("PencilFerrule", cyl("%s_PencilFerrule" % tag, 0.068, 0.14, (0, 0, -0.52), M["brass"], verts=8))
        pencil_part("PencilEraser", cyl("%s_PencilEraser" % tag, 0.064, 0.16, (0, 0, -0.66), M["pink"], verts=8, bevel=0.025))
        pencil_part("PencilWood", cone("%s_PencilWood" % tag, 0.062, 0.022, 0.20, (0, 0, 0.77), M["paper_shade"], verts=6))
        pencil_part("PencilLead", cone("%s_PencilLead" % tag, 0.022, 0.002, 0.09, (0, 0, 0.91), M["ink"], verts=6))
        for k, zz in enumerate((-0.16, 0.12, 0.40)):
            pencil_part("PencilStripe%d" % k, cyl("%s_PencilStripe%d" % (tag, k), 0.065, 0.05, (0, 0, zz), M["ochre"], verts=6))
        # little chalk behind the ear
        PTU("ChalkStick", [(-0.42, -0.05, 0.52), (-0.52, -0.02, 0.78)], 0.026, M["paper_light"], radial=5)
    elif prop == "controller":
        ct = empty(tag + "_controller", (0.0, -0.60, 1.03), rot=(-0.38, 0.0, 0.05), parent=pr)
        def CB(nm, size, loc, mat, rot=(0, 0, 0), bevel=0.0):
            ob = box("%s_%s" % (tag, nm), size, loc, mat, rot=rot, bevel=bevel)
            attach(ob, ct)
            return ob
        def CS(nm, r, loc, mat, seg=10, rings=6, scale=(1, 1, 1), rot=(0, 0, 0)):
            ob = sphere("%s_%s" % (tag, nm), r, loc, mat, seg=seg, rings=rings, scale=scale, rot=rot)
            attach(ob, ct)
            return ob
        CB("PadBody", (0.56, 0.15, 0.24), (0, 0, 0), M["slate"], bevel=0.055, rot=(0, 0, 0))
        for sx in (-1, 1):
            CS("PadGrip%d" % sx, 0.13, (sx * 0.27, -0.02, -0.13), M["slate"], seg=12, rings=7, scale=(0.74, 0.62, 1.25), rot=(0.0, sx * 0.5, 0))
            CB("PadShoulder%d" % sx, (0.14, 0.09, 0.07), (sx * 0.19, 0.03, 0.13), M["wood_dark"], bevel=0.02)
            CS("PadStick%d" % sx, 0.048, (sx * 0.10, -0.085, -0.035), M["ink"], seg=10, rings=6, scale=(1.0, 0.6, 1.0))
        # d-pad (left)
        CB("PadDpadH", (0.15, 0.035, 0.048), (-0.17, -0.085, 0.045), M["ink"])
        CB("PadDpadV", (0.048, 0.035, 0.15), (-0.17, -0.085, 0.045), M["ink"])
        # face buttons (right): 4 colors
        buttons = [(0.14, 0.092, M["red"]), (0.20, 0.045, M["yellow"]), (0.14, -0.002, M["blue"]), (0.08, 0.045, M["green"])]
        for k, (bx, bz, bm) in enumerate(buttons):
            CS("PadBtn%d" % k, 0.035, (bx, -0.09, bz), bm, seg=8, rings=5, scale=(1.0, 0.6, 1.0))
        # tiny indicator lights + cable curl
        CS("PadLedA", 0.02, (-0.02, -0.085, 0.075), M["glow"], seg=6, rings=4)
        CS("PadLedB", 0.02, (0.04, -0.085, 0.075), M["glow"], seg=6, rings=4)
        # laughing theatre mask badge on chest
        mb = empty(tag + "_maskBadge", (0.22, -0.48, 1.22), rot=(-0.1, 0.0, 0.18), parent=pr)
        m1 = cyl("%s_MaskBase" % tag, 0.115, 0.035, (0, 0, 0), M["paper_light"], verts=14, rot=(PI / 2, 0, 0))
        attach(m1, mb)
        for sx in (-1, 1):
            m2 = box("%s_MaskEye%d" % (tag, sx), (0.045, 0.03, 0.025), (sx * 0.042, -0.03, 0.028), M["ink"], rot=(0, 0, sx * 0.35))
            attach(m2, mb)
        m3 = torus("%s_MaskSmile" % tag, 0.050, 0.014, (0, -0.032, -0.010), M["ink"], rot=(PI / 2, 0, 0), mseg=12, nseg=4, scale=(1.0, 0.65, 1.0))
        attach(m3, mb)

    return root, head


# ------------------------------------------------------------------ preview stage (not exported)
def build_preview_stage():
    stage = empty("PreviewStageRoot", (0, 0, 0))
    stage["kq_preview_only"] = True
    def P(ob):
        ob["kq_preview_only"] = True
        attach(ob, stage)
        return ob
    P(cyl("StageDisc", 1.0, 0.12, (0, 0.0, -0.07), M["slate"], verts=48, scale=(5.6, 2.6, 1.0), bevel=0.04))
    P(torus("StageRim", 1.0, 0.035, (0, 0.0, 0.0), M["brass"], mseg=48, nseg=5, scale=(5.6, 2.6, 1.0)))
    # circular plinths for each character (preview only)
    for key, cfg in CFG.items():
        px, py, pz = cfg["pos"]
        acc = M[cfg["stage"]]
        P(cyl("%s_Plinth" % key, 0.66, 0.16, (px, py, 0.08), M["stone_light"], verts=24, bevel=0.04))
        P(torus("%s_PlinthRim" % key, 0.64, 0.035, (px, py, 0.16), acc, mseg=24, nseg=5))
        P(torus("%s_PlinthBand" % key, 0.665, 0.022, (px, py, 0.06), M["ochre"], mseg=24, nseg=4))
    # a small brass name plate-ish accent wedge on each plinth front (no text, avoids font dependency)
    for key, cfg in CFG.items():
        px, py, pz = cfg["pos"]
        P(box("%s_Plaque" % key, (0.40, 0.05, 0.10), (px, py - 0.64, 0.075), M["ochre"], bevel=0.02))
    return stage


# ------------------------------------------------------------------ main
def main():
    clean_scene()
    build_materials()
    roots = {}
    for key in ("historian", "mod", "writer", "clerk", "teacher", "meme"):
        root, head = build_cat(key)
        roots[key] = root
        n_mesh, n_vert, n_tris = subtree_stats(root)
        print("[scholars] %-10s objects=%d verts=%d tris=%d (per-cat budget %d-%d: %s)" % (
            key, n_mesh, n_vert, n_tris, MIN_PER_CAT, MAX_PER_CAT,
            "OK" if MIN_PER_CAT <= n_tris <= MAX_PER_CAT else "CHECK"))
    st = model_stats()
    print("[scholars] FINAL MODEL:", st)
    info = export_glb("scholars_painted")
    print("[scholars] exported_bytes=%d tris=%d (budget <=120000 tris, <=40MB: %s)" % (
        info["bytes"], info["tris"],
        "OK" if (info["bytes"] <= 40 * 1024 * 1024 and info["tris"] <= MAX_TOTAL_TRIS) else "CHECK"))

    # preview render (background, stage, plinths, lights not exported)
    bd = setup_preview_world("#4a6860", "#0a1210", "scholars_backdrop")
    bd.location = (0.0, 8.0, 1.7)
    bd.scale = (2.6, 1.0, 2.6)
    setup_preview_rig(cam_pos=(0.0, -11.3, 3.52), cam_look=(0.0, 0.02, 1.38), lens=40.0,
                      resolution=(1440, 860), samples=48)
    build_preview_stage()
    add_area_light("PvKey", (-5.5, -7.5, 8.6), (0.0, 0.0, 1.4), 1450, 7.0, "#c2dcdc")
    add_area_light("PvFill", (6.0, -6.5, 5.0), (1.2, 0.0, 1.3), 520, 6.0, "#ffb45a")
    add_area_light("PvFrontSoft", (0.0, -9.5, 2.6), (0.0, 0.0, 1.3), 420, 8.5, "#ffe2c2")
    add_area_light("PvRim", (0.5, 6.0, 6.8), (0.0, 0.2, 1.7), 1050, 6.5, "#82aca2")
    add_point_light("PvRimL", (-2.8, 1.6, 2.6), 22, "#ffb45a", 0.3)
    add_point_light("PvRimR", (2.8, 1.6, 2.6), 22, "#ffb45a", 0.3)
    render_preview(SHOTS_DIR + "/v4_round-06_scholars_preview.png")
    print("[scholars] DONE")


if __name__ == "__main__":
    main()