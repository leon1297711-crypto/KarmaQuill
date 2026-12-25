"""Karma & Quill v4.0 — shared helpers for painted Blender model builders (Blender 5.3 headless).

Provides deterministic procedural painted textures (brush-stroke + 3-tone banding),
a small low-poly geometry toolkit with UV generation, GLB export and a preview
render rig. Used by blender_study_painted.py (R04), and reusable by R05/R06.

Run inside Blender:
    blender --background --factory-startup --python tools/blender_study_painted.py
"""
import bpy
import bmesh
import math
import os
import random
import struct
import zlib

import numpy as np
from mathutils import Vector, Euler

ROOT = "D:/KarmaQuill-godot"
MODELS_DIR = ROOT + "/assets/models"
PAINTED_TEX_DIR = MODELS_DIR + "/painted_tex"
SHOTS_DIR = ROOT + "/docs/screenshots"

PI = math.pi
TAU = math.tau

# --- v4 palette (sRGB hex, see docs/v4/ART_BIBLE.md) -------------------------
PALETTE = {
    "night": "#1d2a26",
    "deep": "#101815",
    "paper": "#e6d8b8",
    "paper_dark": "#cbb892",
    "ochre": "#b78445",
    "ochre_light": "#d6a565",
    "ochre_dark": "#8a5f2c",
    "rust": "#9e3b2f",
    "mist": "#6f8f9a",
    "lamp": "#ffb45a",
    "ink": "#1a1714",
    "bone": "#f2ead8",
}


def srgb_hex(h):
    """Return float sRGB triple (0..1) for #rrggbb."""
    h = h.lstrip("#")
    return np.array([int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)], dtype=np.float32) / 255.0


def lin_rgba(hexstr, alpha=1.0):
    """Convert sRGB hex to linear RGBA for Principled sockets."""
    c = srgb_hex(hexstr)
    lin = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    return (float(lin[0]), float(lin[1]), float(lin[2]), alpha)


# --- pure-python PNG writer ---------------------------------------------------
def save_png(path, arr):
    """arr: uint8 HxWx3. Save as RGB PNG without external deps."""
    h, w, _ = arr.shape
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        raw.extend(arr[y].tobytes())

    def chunk(tag, data):
        return (struct.pack(">I", len(data)) + tag + data +
                struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF))

    png = (b"\x89PNG\r\n\x1a\n" +
           chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) +
           chunk(b"IDAT", zlib.compress(bytes(raw), 6)) +
           chunk(b"IEND", b""))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(png)


def _field(size, rng, freqs=(2, 4, 8, 16, 32), weights=None):
    """Tileable isotropic band-limited noise field on [0,size)^2 in -1..1."""
    if weights is None:
        weights = [1.0 / (i + 1) ** 0.55 for i in range(len(freqs))]
    y, x = np.mgrid[0:size, 0:size].astype(np.float32) / float(size)
    out = np.zeros((size, size), dtype=np.float32)
    for f, w in zip(freqs, weights):
        for _ in range(3):
            ang = rng.uniform(0.0, PI)
            fx = max(1, int(round(math.cos(ang) * f)))
            fy = max(1, int(round(math.sin(ang) * f)))
            out += w * np.sin(TAU * (fx * x + fy * y) + rng.uniform(0.0, TAU))
    out /= (np.std(out) + 1e-6)
    return out


def _smoothstep(edge0, edge1, x):
    t = np.clip((x - edge0) / (edge1 - edge0 + 1e-6), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def painted_array(size, colors, seed=1, style="brush", paint_level=1.0):
    """Generate a 3-tone painterly colour map (uint8 HxWx3).

    colors: (dark_hex, mid_hex, light_hex). Three tonal bands with soft painted
    edges, directional impasto brush streaks, canvas weave and slight warm/cool
    daubs. Deterministic for a given seed.
    """
    rng = np.random.default_rng(seed)
    dark = srgb_hex(colors[0])
    mid = srgb_hex(colors[1])
    light = srgb_hex(colors[2])
    y, x = np.mgrid[0:size, 0:size].astype(np.float32) / float(size)

    base = _field(size, rng, freqs=(1, 2, 4, 8, 16), weights=[0.7, 0.9, 0.8, 0.55, 0.35])
    # dominant diagonal brush direction -> elongated streaks
    ang = rng.uniform(0.35, 1.25)
    ux, uy = math.cos(ang), math.sin(ang)
    along = x * ux + y * uy
    across = -x * uy + y * ux
    streak = np.zeros((size, size), dtype=np.float32)
    for fa, fl, amp in ((10, 1, 0.55), (22, 3, 0.40), (44, 5, 0.26), (80, 9, 0.14)):
        streak += amp * np.sin(TAU * (fa * across + fl * along) + rng.uniform(0, TAU))
    streak /= (np.std(streak) + 1e-6)

    grain = _field(size, rng, freqs=(64, 96), weights=[0.7, 0.6])
    field = 0.62 * base + 0.42 * streak
    if style == "paper":
        field = 0.45 * base + 0.20 * streak + 0.15 * grain + 0.55 * np.sin(TAU * (y * 1.0)) * 0.15
    elif style == "fabric":
        weave = np.sin(TAU * x * 64.0) * np.sin(TAU * y * 64.0)
        field = 0.50 * base + 0.25 * streak + 0.25 * weave * 1.6
    elif style == "flat":
        field *= 0.45
    # normalize into 0..1 via logistic
    field = 1.0 / (1.0 + np.exp(-(field - field.mean()) / (field.std() + 1e-6) * 1.55))

    t0, t1 = 0.40, 0.635
    w_dark = 1.0 - _smoothstep(t0 - 0.055, t0 + 0.055, field)
    w_light = _smoothstep(t1 - 0.06, t1 + 0.06, field)
    w_mid = np.clip(1.0 - w_dark - w_light, 0.0, 1.0)
    col = (w_dark[..., None] * dark + w_mid[..., None] * mid + w_light[..., None] * light)

    # impasto highlight dabs / dark accents (bounded, deterministic)
    dabs = np.sin(TAU * (60 * across + 4 * along) + 1.3) * np.sin(TAU * (17 * across - 2.2 * along))
    col += (dabs[..., None] * 0.030 * paint_level)
    # fine canvas weave + grain
    weave = np.sin(TAU * x * 96.0) * np.sin(TAU * y * 96.0)
    col *= (1.0 + 0.018 * weave[..., None] * paint_level + 0.020 * grain[..., None] * paint_level)
    # slight painterly warm/cool drift
    drift = _field(size, rng, freqs=(3, 6), weights=[0.8, 0.5])
    col[..., 0] += drift * 0.012 * paint_level
    col[..., 2] -= drift * 0.010 * paint_level
    return np.clip(col * 255.0 + 0.5, 0, 255).astype(np.uint8)


def painted_texture(name, colors, seed=1, size=512, style="brush", paint_level=1.0, force=False):
    """Create (or reuse) a painted texture PNG and return its absolute path."""
    path = os.path.join(PAINTED_TEX_DIR, name + ".png")
    if force or not os.path.exists(path):
        arr = painted_array(size, colors, seed=seed, style=style, paint_level=paint_level)
        save_png(path, arr)
    return path


def gradient_texture(name, inner_hex, outer_hex, seed=7, size=512):
    """Radial painted glow texture for backdrops."""
    path = os.path.join(PAINTED_TEX_DIR, name + ".png")
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:size, 0:size].astype(np.float32) / float(size)
    cx, cy = 0.5, 0.44
    d = np.sqrt(((x - cx) * 1.05) ** 2 + ((y - cy) * 1.35) ** 2)
    t = np.clip(1.0 - d / 0.62, 0.0, 1.0)
    t = t * t * (3 - 2 * t)
    inner = srgb_hex(inner_hex)
    outer = srgb_hex(outer_hex)
    col = outer[None, None, :] + (inner - outer)[None, None, :] * t[..., None]
    streak = _field(size, rng, freqs=(2, 5, 11, 24), weights=[0.9, 0.7, 0.5, 0.3])
    col *= (1.0 + 0.085 * streak[..., None])
    # subtle cool/warm split in the glow
    col[..., 0] += 0.018 * streak * t
    col[..., 2] += 0.012 * _field(size, rng, freqs=(3, 7), weights=[1.0, 0.5]) * t
    # canvas grain
    col *= (1.0 + 0.018 * np.sin(TAU * x * 96.0) * np.sin(TAU * y * 96.0))[..., None]
    arr = np.clip(col * 255.0 + 0.5, 0, 255).astype(np.uint8)
    save_png(path, arr)
    return path


# --- materials ----------------------------------------------------------------
def painted_material(name, colors, rough=0.85, metallic=0.0, emission=None,
                     emission_strength=0.0, alpha=1.0, size=512, seed=1,
                     style="brush", paint_level=1.0, force_tex=False):
    """Create a Principled material driven by a generated 3-tone painted texture."""
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    tex_path = painted_texture(name, colors, seed=seed, size=size, style=style,
                               paint_level=paint_level, force=force_tex)
    img = bpy.data.images.load(tex_path, check_existing=True)
    img.colorspace_settings.name = "sRGB"
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    tex.location = (-360, 160)
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metallic
    if emission is not None:
        em = lin_rgba(emission)
        bsdf.inputs["Emission Color"].default_value = em
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    if alpha < 1.0:
        bsdf.inputs["Alpha"].default_value = alpha
        try:
            mat.surface_render_method = "DITHERED" if alpha > 0.5 else "BLENDED"
        except Exception:
            pass
        try:
            mat.blend_method = "BLEND"
        except Exception:
            pass
    mat.diffuse_color = lin_rgba(colors[1], alpha)
    return mat


def plain_material(name, hexcol, rough=0.8, metallic=0.0, emission=None,
                   emission_strength=0.0, alpha=1.0):
    """Flat-colour material for tiny accents (eyes, glints, ink)."""
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = lin_rgba(hexcol)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metallic
    if emission is not None:
        bsdf.inputs["Emission Color"].default_value = lin_rgba(emission)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    if alpha < 1.0:
        bsdf.inputs["Alpha"].default_value = alpha
        try:
            mat.surface_render_method = "BLENDED"
        except Exception:
            pass
        try:
            mat.blend_method = "BLEND"
        except Exception:
            pass
    mat.diffuse_color = lin_rgba(hexcol, alpha)
    return mat


# --- scene basics -------------------------------------------------------------
def clean_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for col in (bpy.data.meshes, bpy.data.materials, bpy.data.images, bpy.data.cameras, bpy.data.lights):
        for blk in list(col):
            if blk.users == 0:
                col.remove(blk)


def empty(name, loc=(0, 0, 0), rot=(0, 0, 0), parent=None):
    e = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(e)
    e.empty_display_type = "PLAIN_AXES"
    e.empty_display_size = 0.35
    e.location = loc
    e.rotation_euler = rot
    if parent is not None:
        e.parent = parent
        e.matrix_parent_inverse.identity()
    return e


def attach(ob, parent):
    ob.parent = parent
    ob.matrix_parent_inverse.identity()
    return ob


def _ensure_uv(me, scale=0.35):
    """Box-project local coordinates into a UV layer when none exists."""
    if me.uv_layers:
        return
    uv = me.uv_layers.new(name="UVMap")
    for poly in me.polygons:
        n = poly.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for li in poly.loop_indices:
            v = me.vertices[me.loops[li].vertex_index].co
            if az >= ax and az >= ay:
                uv.data[li].uv = (v.x * scale + 0.5, v.y * scale + 0.5)
            elif ax >= ay:
                uv.data[li].uv = (v.y * scale + 0.5, v.z * scale + 0.5)
            else:
                uv.data[li].uv = (v.x * scale + 0.5, v.z * scale + 0.5)


def _finish(me, name, mat=None, smooth=False, uv_scale=0.35):
    if mat is not None and len(me.materials) == 0:
        me.materials.append(mat)
    if smooth:
        for p in me.polygons:
            p.use_smooth = True
    _ensure_uv(me, uv_scale)
    me.validate()
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def mesh_from(name, verts, faces, mat=None, smooth=False, uvs=None, uv_scale=0.35):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    if uvs is not None:
        uvl = me.uv_layers.new(name="UVMap")
        for poly in me.polygons:
            for li in poly.loop_indices:
                uvl.data[li].uv = uvs[me.loops[li].vertex_index]
    return _finish(me, name, mat, smooth, uv_scale)


def box(name, size, loc=(0, 0, 0), mat=None, rot=(0, 0, 0), bevel=0.0, seg=1):
    """Beveled box via bmesh (bevel 0 -> 12 tris; bevel>0 adds rounded edges)."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    sx, sy, sz = size
    for v in bm.verts:
        v.co.x *= sx
        v.co.y *= sy
        v.co.z *= sz
    if bevel > 0.0:
        try:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(bevel, min(size) * 0.32),
                            segments=seg, affect="EDGES", clamp_overlap=True, profile=0.55)
        except Exception:
            pass
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    # remove doubles at bevel seams
    ob = _finish(me, name, mat, False, 0.45)
    ob.location = loc
    ob.rotation_euler = rot
    return ob


def lathe(name, profile, loc=(0, 0, 0), mat=None, seg=24, rot=(0, 0, 0),
          smooth=True, scale=(1, 1, 1), arc=TAU):
    """Revolve profile [(r,z), ...] around Z. r<=1e-5 becomes a pole."""
    full = abs(arc - TAU) < 1e-4
    n_ang = seg if full else seg + 1
    verts, rings, uvs = [], [], []
    for k, (r, z) in enumerate(profile):
        if r <= 1e-5:
            rings.append([len(verts)])
            verts.append((0.0, 0.0, z))
            uvs.append((0.5, k / max(1, len(profile) - 1)))
        else:
            idx = []
            for i in range(n_ang):
                a = arc * i / (seg if full else max(1, seg))
                idx.append(len(verts))
                verts.append((r * math.cos(a), r * math.sin(a), z))
                uvs.append((i / float(seg), k / max(1, len(profile) - 1)))
            rings.append(idx)
    faces = []
    for k in range(len(profile) - 1):
        A, B = rings[k], rings[k + 1]
        if len(A) == 1 and len(B) == 1:
            continue
        if len(A) == 1:
            for i in range(seg):
                j = (i + 1) % seg if full else i + 1
                if not full and j >= n_ang:
                    continue
                faces.append((A[0], B[j], B[i]))
        elif len(B) == 1:
            for i in range(seg):
                j = (i + 1) % seg if full else i + 1
                if not full and j >= n_ang:
                    continue
                faces.append((A[i], A[j], B[0]))
        else:
            for i in range(seg):
                j = (i + 1) % seg if full else i + 1
                if not full and j >= n_ang:
                    continue
                faces.append((A[i], A[j], B[j], B[i]))
    ob = mesh_from(name, verts, faces, mat, smooth, uvs=uvs)
    ob.location = loc
    ob.rotation_euler = rot
    ob.scale = scale
    return ob


def cyl(name, r, depth, loc=(0, 0, 0), mat=None, verts=24, rot=(0, 0, 0),
        r2=None, bevel=0.0, smooth=True, scale=(1, 1, 1)):
    """Closed cylinder / frustum along Z, centered at loc (bevel rounds top edges)."""
    r2 = r if r2 is None else r2
    if bevel > 0.0:
        b = min(bevel, r * 0.25, depth * 0.25)
        prof = [(0, -depth / 2), (r - b, -depth / 2), (r, -depth / 2 + b),
                (r, depth / 2 - b), (r - b, depth / 2), (0, depth / 2)]
    else:
        prof = [(0, -depth / 2), (r, -depth / 2), (r2 if r2 is not None else r, depth / 2), (0, depth / 2)]
    return lathe(name, prof, loc=loc, mat=mat, seg=verts, rot=rot, smooth=smooth, scale=scale)


def cone(name, r1, r2, depth, loc=(0, 0, 0), mat=None, verts=20, rot=(0, 0, 0), smooth=True):
    return lathe(name, [(0, -depth / 2), (r1, -depth / 2), (r2, depth / 2), (0, depth / 2)],
                 loc=loc, mat=mat, seg=verts, rot=rot, smooth=smooth)


def sphere(name, r, loc=(0, 0, 0), mat=None, seg=24, rings=14, scale=(1, 1, 1),
           rot=(0, 0, 0), smooth=True):
    prof = []
    for i in range(rings + 1):
        lat = -PI / 2 + PI * i / rings
        prof.append((r * math.cos(lat), r * math.sin(lat)))
    prof[0] = (0.0, -r)
    prof[-1] = (0.0, r)
    return lathe(name, prof, loc=loc, mat=mat, seg=seg, rot=rot, smooth=smooth, scale=scale)


def torus(name, major, minor, loc=(0, 0, 0), mat=None, rot=(0, 0, 0),
          mseg=24, nseg=8, scale=(1, 1, 1), smooth=True):
    verts, faces = [], []
    for i in range(mseg):
        a = TAU * i / mseg
        ca, sa = math.cos(a), math.sin(a)
        for j in range(nseg):
            b = TAU * j / nseg
            rr = major + minor * math.cos(b)
            verts.append((rr * ca, rr * sa, minor * math.sin(b)))
    for i in range(mseg):
        i2 = (i + 1) % mseg
        for j in range(nseg):
            j2 = (j + 1) % nseg
            faces.append((i * nseg + j, i2 * nseg + j, i2 * nseg + j2, i * nseg + j2))
    ob = mesh_from(name, verts, faces, mat, smooth)
    ob.location = loc
    ob.rotation_euler = rot
    ob.scale = scale
    return ob


def ico_blob(name, radius, loc=(0, 0, 0), mat=None, subdiv=2, scale=(1, 1, 1),
             seed=0, jitter=0.16, rot=(0, 0, 0), smooth=True):
    """Irregular rock/foliage blob from an icosphere with deterministic jitter."""
    rng = random.Random(seed)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=radius)
    for v in bm.verts:
        d = 1.0 + rng.uniform(-jitter, jitter)
        v.co.x *= d
        v.co.y *= d * rng.uniform(0.9, 1.1)
        v.co.z *= d * rng.uniform(0.85, 1.08)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = _finish(me, name, mat, smooth, 0.4)
    ob.location = loc
    ob.rotation_euler = rot
    ob.scale = scale
    return ob


def tube(name, pts, radius, mat=None, radial=8, radii=None, caps=True, smooth=True,
         loc=(0, 0, 0), rot=(0, 0, 0)):
    """Sweep a circular cross-section along a polyline (parallel transport frames)."""
    P = [Vector(p) for p in pts]
    n = len(P)
    if n < 2:
        raise ValueError("tube needs >=2 points")
    if radii is None:
        rr = [radius] * n
    else:
        # `radii` entries are multipliers of `radius` (same convention as the
        # old v3 builder): e.g. radius=0.15, radii=[1.2, 1.0, 0.6].
        if len(radii) == n:
            rr = [radius * m for m in radii]
        else:
            rr = []
            for i in range(n):
                tt = i / max(1, n - 1) * (len(radii) - 1)
                i0 = int(math.floor(tt))
                i1 = min(len(radii) - 1, i0 + 1)
                fr = tt - i0
                rr.append(radius * (radii[i0] * (1 - fr) + radii[i1] * fr))
    tangents = []
    for i in range(n):
        if i == 0:
            t = P[1] - P[0]
        elif i == n - 1:
            t = P[-1] - P[-2]
        else:
            t = P[i + 1] - P[i - 1]
        if t.length < 1e-8:
            t = Vector((0, 0, 1))
        tangents.append(t.normalized())
    # initial normal
    t0 = tangents[0]
    ref = Vector((0, 0, 1)) if abs(t0.z) < 0.9 else Vector((1, 0, 0))
    nrm = t0.cross(ref).normalized()
    verts, faces = [], []
    for i in range(n):
        t = tangents[i]
        nrm = (nrm - t * nrm.dot(t))
        if nrm.length < 1e-6:
            ref = Vector((1, 0, 0)) if abs(t.x) < 0.9 else Vector((0, 1, 0))
            nrm = t.cross(ref)
        nrm.normalize()
        bi = t.cross(nrm).normalized()
        r = rr[i]
        for k in range(radial):
            a = TAU * k / radial
            off = nrm * (math.cos(a) * r) + bi * (math.sin(a) * r)
            verts.append(tuple(P[i] + off))
    for i in range(n - 1):
        for k in range(radial):
            k2 = (k + 1) % radial
            a = i * radial + k
            b = i * radial + k2
            c = (i + 1) * radial + k2
            d = (i + 1) * radial + k
            faces.append((a, b, c, d))
    if caps:
        # end caps as triangle fans around new center verts
        c0 = len(verts)
        verts.append(tuple(P[0]))
        c1 = len(verts)
        verts.append(tuple(P[-1]))
        for k in range(radial):
            k2 = (k + 1) % radial
            faces.append((c0, k2, k))
            a = (n - 1) * radial + k
            b = (n - 1) * radial + k2
            faces.append((c1, a, b))
    ob = mesh_from(name, verts, faces, mat, smooth)
    ob.location = loc
    ob.rotation_euler = rot
    return ob


def join_objects(objs, name):
    """Join objects into one (active = first), preserving materials/UVs."""
    objs = [o for o in objs if o is not None]
    if not objs:
        return None
    if len(objs) == 1:
        objs[0].name = name
        return objs[0]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = name
    return ob


def count_tris(obj=None):
    total = 0
    targets = [obj] if obj is not None else [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in targets:
        if o.type != "MESH":
            continue
        total += sum(max(1, len(p.vertices) - 2) for p in o.data.polygons)
    return total


def model_stats():
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH" and not o.get("kq_preview_only")]
    tris = count_tris()
    tris = sum(sum(max(1, len(p.vertices) - 2) for p in o.data.polygons) for o in meshes)
    verts = sum(len(o.data.vertices) for o in meshes)
    return {"objects": len(meshes), "verts": verts, "tris": tris,
            "materials": len({m.name for o in meshes for m in o.data.materials if m})}


# --- GLB export ---------------------------------------------------------------
def export_glb(name, out_dir=MODELS_DIR):
    """Export every non-preview object to <out_dir>/<name>.glb (Y-up)."""
    os.makedirs(out_dir, exist_ok=True)
    path = os.path.join(out_dir, name + ".glb")
    bpy.ops.object.select_all(action="DESELECT")
    n_sel = 0
    for ob in bpy.context.scene.objects:
        if ob.get("kq_preview_only"):
            continue
        ob.select_set(True)
        n_sel += 1
    bpy.ops.export_scene.gltf(
        filepath=path, export_format="GLB", use_selection=True, export_apply=True,
        export_yup=True, export_materials="EXPORT", export_image_format="AUTO",
        export_texcoords=True, export_normals=True, export_tangents=False,
        export_cameras=False, export_lights=False, export_extras=False,
    )
    st = model_stats()
    size = os.path.getsize(path)
    print("[painted-export] %s  selected=%d  objects=%d  verts=%d  tris=%d  materials=%d  bytes=%d (%.2f MB)" % (
        path, n_sel, st["objects"], st["verts"], st["tris"], st["materials"], size, size / 1e6))
    return {"path": path, "bytes": size, **st}


# --- preview render -----------------------------------------------------------
def _look_at(obj, target):
    d = Vector(target) - obj.location
    obj.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()


def _preview_only(ob):
    ob["kq_preview_only"] = True
    return ob


def setup_preview_world(inner_hex="#3c5a51", outer_hex="#0e1714", texture_name="preview_backdrop"):
    """Add an unlit painted backdrop plane far behind the model."""
    tex_path = gradient_texture(texture_name, inner_hex, outer_hex, seed=17, size=512)
    img = bpy.data.images.load(tex_path, check_existing=True)
    img.colorspace_settings.name = "sRGB"
    mat = bpy.data.materials.new("PreviewBackdropMat")
    mat.use_nodes = True
    nt = mat.node_tree
    for nd in list(nt.nodes):
        nt.nodes.remove(nd)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    emit = nt.nodes.new("ShaderNodeEmission")
    emit.inputs["Strength"].default_value = 1.0
    nt.links.new(tex.outputs["Color"], emit.inputs["Color"])
    nt.links.new(emit.outputs["Emission"], out.inputs["Surface"])
    w, h = 30.0, 19.0
    verts = [(-w / 2, 0, -h / 2), (w / 2, 0, -h / 2), (w / 2, 0, h / 2), (-w / 2, 0, h / 2)]
    faces = [(0, 1, 2, 3)]
    uvs = [(0, 0), (1, 0), (1, 1), (0, 1)]
    plane = mesh_from("PreviewBackdrop", verts, faces, mat, smooth=False, uvs=uvs)
    plane.location = (0.0, 7.0, 2.6)
    plane.rotation_euler = (0.0, 0.0, 0.0)
    # plane built in XZ, normal -Y (faces camera at -Y)
    plane.scale = (1, 1, 1)
    _preview_only(plane)
    return plane


def add_area_light(name, loc, target, energy, size, color_hex, preview_only=True):
    data = bpy.data.lights.new(name, "AREA")
    data.energy = energy
    data.shape = "DISK"
    data.size = size
    data.color = lin_rgba(color_hex)[:3]
    ob = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(ob)
    ob.location = loc
    _look_at(ob, target)
    if preview_only:
        _preview_only(ob)
    return ob


def add_point_light(name, loc, energy, color_hex, radius=0.25, preview_only=True):
    data = bpy.data.lights.new(name, "POINT")
    data.energy = energy
    data.color = lin_rgba(color_hex)[:3]
    data.shadow_soft_size = radius
    ob = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(ob)
    ob.location = loc
    if preview_only:
        _preview_only(ob)
    return ob


def setup_preview_rig(cam_pos=(0.25, -11.2, 3.25), cam_look=(0.12, 0.0, 1.58),
                      lens=35.0, resolution=(1440, 860), samples=32):
    scene = bpy.context.scene
    scene.render.resolution_x, scene.render.resolution_y = resolution
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGB"
    scene.render.film_transparent = False

    world = bpy.data.worlds.new("PaintedPreviewWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = (0.018, 0.030, 0.027, 1.0)
    bg.inputs[1].default_value = 0.55

    cam_data = bpy.data.cameras.new("PaintedPreviewCam")
    cam_data.lens = lens
    cam_data.sensor_width = 36.0
    cam_data.dof.use_dof = False
    cam = bpy.data.objects.new("PaintedPreviewCam", cam_data)
    bpy.context.collection.objects.link(cam)
    cam.location = cam_pos
    _look_at(cam, cam_look)
    scene.camera = cam
    _preview_only(cam)

    # determine engine
    eng = ""
    for cand in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
        try:
            scene.render.engine = cand
            eng = cand
            break
        except Exception:
            continue
    if not eng:
        scene.render.engine = "CYCLES"
        eng = "CYCLES"
        scene.cycles.samples = min(samples, 24)
        scene.cycles.use_denoising = True
        scene.cycles.device = "CPU"
    else:
        ee = scene.eevee
        for attr, val in (("taa_render_samples", samples), ("use_gtao", True),
                          ("use_shadows", True), ("use_raytracing", True),
                          ("use_bloom", True)):
            if hasattr(ee, attr):
                try:
                    setattr(ee, attr, val)
                except Exception:
                    pass
    # colour management
    vs = scene.view_settings
    for tr in ("AgX", "Filmic", "Standard"):
        try:
            vs.view_transform = tr
            break
        except Exception:
            continue
    for look in ("AgX - Medium High Contrast", "Medium High Contrast", "AgX - Punchy", "Punchy"):
        try:
            vs.look = look
            break
        except Exception:
            continue
    vs.exposure = 0.35
    vs.gamma = 1.0
    print("[painted-preview] engine=%s samples=%d res=%s" % (eng, samples, resolution))
    return cam


def render_preview(path, rig=None):
    scene = bpy.context.scene
    os.makedirs(os.path.dirname(path), exist_ok=True)
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    print("[painted-preview] wrote %s (%d bytes)" % (path, os.path.getsize(path)))
    return path