# -*- coding: utf-8 -*-
"""Generate v4 "Oil-paint Five-Gates Town" UI art -> assets/ui_v4/.

Palette (ART_BIBLE §2):
  ink-green night #1d2a26 / deep ink #101815 / old paper #e6d8b8 / paper dark #cbb892
  ochre #b78445 / rust red #9e3b2f / mist blue #6f8f9a / lamp warm #ffb45a
  ink black #1a1714 / bone white #f2ead8

All art is procedural and seeded (deterministic). Outputs 9-slice PNGs for
UiKitV4.gd (paper panels, dark panels, ink buttons, stamps, vignette, frame,
XP bar, dice face, dividers, tileable grain).
"""
import json
import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "ui_v4")
os.makedirs(OUT, exist_ok=True)

SEED = 20261226
SS = 3

# ---------------------------------------------------------------- palette
INK = (26, 23, 20)
PAPER = (230, 216, 184)
PAPER_LIGHT = (238, 226, 200)
PAPER_DARK = (203, 184, 146)
NIGHT = (29, 42, 38)
DEEP = (16, 24, 21)
OCHRE = (183, 132, 69)
OCHRE_LIGHT = (206, 158, 96)
OCHRE_DARK = (134, 94, 46)
RUST = (158, 59, 47)
RUST_LIGHT = (180, 78, 62)
RUST_DARK = (124, 44, 35)
MIST = (111, 143, 154)
LAMP = (255, 180, 90)
BONE = (242, 234, 216)

MANIFEST = []

FONT_DIRS = [
    "C:/Windows/Fonts",
    os.path.join(os.environ.get("WINDIR", "C:/Windows"), "Fonts"),
]


def load_font(candidates, px):
    for d in FONT_DIRS:
        for name in candidates:
            p = os.path.join(d, name)
            if os.path.exists(p):
                try:
                    return ImageFont.truetype(p, px)
                except Exception:
                    pass
    return ImageFont.load_default()


def save(img, name, slice_box=None, note=""):
    p = os.path.join(OUT, name)
    img.save(p, optimize=True)
    entry = {"name": name, "w": img.width, "h": img.height, "bytes": os.path.getsize(p), "note": note}
    if slice_box:
        entry["slice"] = {"left": slice_box[0], "top": slice_box[1], "right": slice_box[2], "bottom": slice_box[3]}
    MANIFEST.append(entry)
    print("saved %-28s %4dx%-4d %7d B" % (name, img.width, img.height, os.path.getsize(p)))


# ---------------------------------------------------------------- noise helpers
def smooth_noise(w, h, seed, scale=8, amp=1.0):
    rs = np.random.default_rng(seed)
    sw = max(3, int(math.ceil(w / max(1, scale))) + 1)
    sh = max(3, int(math.ceil(h / max(1, scale))) + 1)
    small = rs.normal(0.0, 1.0, (sh, sw)).astype(np.float32)
    im = Image.fromarray(np.clip(128 + small * 38, 0, 255).astype(np.uint8), "L").resize((w, h), Image.BICUBIC)
    return (np.asarray(im, dtype=np.float32) - 128.0) / 38.0 * amp


def fine_noise(w, h, seed, blur=0.6, amp=1.0):
    rs = np.random.default_rng(seed)
    g = rs.normal(0.0, 1.0, (h, w)).astype(np.float32)
    im = Image.fromarray(np.clip(128 + g * 36, 0, 255).astype(np.uint8), "L")
    if blur > 0:
        im = im.filter(ImageFilter.GaussianBlur(blur))
    return (np.asarray(im, dtype=np.float32) - 128.0) / 36.0 * amp


def rrect_mask(w, h, inset, radius):
    m = Image.new("L", (w, h), 0)
    ImageDraw.Draw(m).rounded_rectangle([inset, inset, w - 1 - inset, h - 1 - inset], radius=radius, fill=255)
    return m


def rrect_layer(w, h, ss=SS):
    return Image.new("RGBA", (w * ss, h * ss), (0, 0, 0, 0))


def down(layer, w, h):
    return layer.resize((w, h), Image.LANCZOS)


def dry_erode(layer, seed, strength=0.30, scale=5, grain=0.0):
    """Break up an RGBA ink/brush layer with dry-brush holes (alpha erosion)."""
    arr = np.asarray(layer, dtype=np.float32).copy()
    n = smooth_noise(layer.width, layer.height, seed, scale=scale)
    keep = np.clip(1.0 - strength * (0.55 + 0.45 * n), 0.0, 1.0)
    if grain > 0:
        fg = fine_noise(layer.width, layer.height, seed + 7, blur=0.4)
        keep *= np.clip(1.0 - grain * (0.5 + 0.5 * fg), 0.0, 1.0)
    arr[..., 3] *= keep
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")


def paper_array(w, h, base, seed, mott=1.0, grain=1.0, edge_burn=0.0, light_center=0.0):
    rs = np.random.default_rng(seed)
    m = smooth_noise(w, h, seed + 1, scale=16)
    g = fine_noise(w, h, seed + 2, blur=0.6)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u = xx / max(1, w - 1)
    v = yy / max(1, h - 1)
    edge = np.clip(np.maximum(np.abs(u - 0.5) * 2.0, np.abs(v - 0.5) * 2.0), 0.0, 1.0)
    burn = np.clip((edge - 0.68) / 0.32, 0.0, 1.0) ** 1.6 * edge_burn
    glow = 0.0
    if light_center > 0:
        r = np.sqrt(((u - 0.5) * 1.05) ** 2 + ((v - 0.52) * 1.1) ** 2)
        glow = np.clip(1.0 - r / 0.62, 0.0, 1.0) ** 1.4 * light_center
    lum = 1.0 + m * 0.030 * mott + g * 0.013 * grain - burn * 0.24 + glow
    arr = np.zeros((h, w, 4), dtype=np.float32)
    arr[..., 0] = base[0] * lum - burn * 8 - m * 3.0
    arr[..., 1] = base[1] * lum - burn * 12 - m * 2.0
    arr[..., 2] = base[2] * lum - burn * 20 - m * 6.0
    arr[..., 3] = 255
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    n_fib = max(12, (w * h) // 240)
    for _ in range(n_fib):
        x0, y0 = rs.uniform(0, w), rs.uniform(0, h)
        ang = rs.uniform(0, math.tau)
        ln = rs.uniform(5, 30)
        d.line([(x0, y0), (x0 + math.cos(ang) * ln, y0 + math.sin(ang) * ln)],
               fill=(92, 68, 42, int(rs.uniform(8, 22))), width=1)
    for _ in range(n_fib // 3):
        x0, y0 = rs.uniform(0, w), rs.uniform(0, h)
        r = rs.uniform(0.4, 1.3)
        d.ellipse([x0 - r, y0 - r, x0 + r, y0 + r], fill=(108, 80, 48, int(rs.uniform(12, 30))))
    layer = layer.filter(ImageFilter.GaussianBlur(0.3))
    return Image.alpha_composite(img, layer)


def apply_mask_soft(img, mask, seed, edge_noise=0.10, scale=3):
    """Multiply image alpha by mask, with a slightly dry/torn outer edge."""
    arr = np.asarray(img.convert("RGBA"), dtype=np.float32).copy()
    m = np.asarray(mask, dtype=np.float32) / 255.0
    if edge_noise > 0:
        n = smooth_noise(img.width, img.height, seed, scale=scale)
        m = np.clip(m * (1.0 - edge_noise * (0.5 - 0.5 * n)), 0.0, 1.0)
    arr[..., 3] *= m
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")


def lighten(c, amount, target=(242, 234, 216)):
    return tuple(int(round(c[i] + (target[i] - c[i]) * amount)) for i in range(3))


def darken(c, amount):
    return tuple(int(round(max(0, c[i] * (1.0 - amount)))) for i in range(3))


def mix(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


# ---------------------------------------------------------------- paper panels
def make_paper_panel():
    w = h = 192
    img = paper_array(w, h, (232, 218, 188), SEED + 10, mott=1.0, grain=1.0, edge_burn=1.0)
    mask = rrect_mask(w, h, 0, 8)
    img = apply_mask_soft(img, mask, SEED + 11, edge_noise=0.12, scale=2)

    S = SS
    layer = rrect_layer(w, h, S)
    d = ImageDraw.Draw(layer)
    # ink contour + inner hairline (dry brush)
    d.rounded_rectangle([2 * S, 2 * S, (w - 3) * S, (h - 3) * S], radius=6 * S, outline=INK + (236,), width=int(1.9 * S))
    d.rounded_rectangle([7 * S, 7 * S, (w - 8) * S, (h - 8) * S], radius=4 * S, outline=INK + (92,), width=int(0.8 * S))
    # sketchy corner brackets (stay inside the 36px 9-slice margin)
    for sx, sy in [(1, 1), (-1, 1), (1, -1), (-1, -1)]:
        x0 = 13 if sx > 0 else w - 14
        y0 = 13 if sy > 0 else h - 14
        x1 = 25 if sx > 0 else w - 26
        y1 = 25 if sy > 0 else h - 26
        d.line([(x0 * S, y0 * S), (x1 * S, y0 * S)], fill=INK + (150,), width=int(1.2 * S))
        d.line([(x0 * S, y0 * S), (x0 * S, y1 * S)], fill=INK + (150,), width=int(1.2 * S))
        dx = 28 if sx > 0 else w - 29
        dy = 16 if sy > 0 else h - 17
        r = 1.6 * S
        d.ellipse([dx * S - r, dy * S - r, dx * S + r, dy * S + r], fill=OCHRE_DARK + (200,))
    layer = dry_erode(down(layer, w, h), SEED + 12, strength=0.22, scale=4)
    img = Image.alpha_composite(img, layer)
    save(img, "paper_panel.png", (36, 36, 36, 36), "old-paper dossier panel (9-slice 36px)")


def make_paper_sheet():
    w = h = 256
    img = paper_array(w, h, (237, 225, 199), SEED + 20, mott=0.9, grain=0.9, edge_burn=0.55, light_center=0.04)
    S = SS
    # deckle edge: irregular rounded rectangle at 3x with wobble
    edge = rrect_layer(w, h, S)
    de = ImageDraw.Draw(edge)
    de.rounded_rectangle([1 * S, 1 * S, (w - 2) * S, (h - 2) * S], radius=5 * S, fill=(255, 255, 255, 255))
    edge = down(edge, w, h)
    arr = np.asarray(img, dtype=np.float32).copy()
    ea = np.asarray(edge, dtype=np.float32)[..., 3] / 255.0
    n = smooth_noise(w, h, SEED + 21, scale=3)
    arr[..., 3] = np.clip(ea * (0.86 + 0.14 * np.clip(0.5 + 0.5 * n, 0, 1)), 0, 1) * 255.0
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    layer = rrect_layer(w, h, S)
    d = ImageDraw.Draw(layer)
    d.rounded_rectangle([6 * S, 6 * S, (w - 7) * S, (h - 7) * S], radius=4 * S, outline=INK + (74,), width=int(0.8 * S))
    layer = dry_erode(down(layer, w, h), SEED + 22, strength=0.35, scale=4)
    img = Image.alpha_composite(img, layer)
    save(img, "paper_sheet.png", (28, 28, 28, 28), "light manuscript/card paper sheet (9-slice 28px, deckle edge)")


def make_dark_panel():
    w = h = 192
    arr = np.zeros((h, w, 4), dtype=np.float32)
    g = fine_noise(w, h, SEED + 30, blur=0.8)
    m = smooth_noise(w, h, SEED + 31, scale=14)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    v = yy / (h - 1)
    lum = 1.0 + g * 0.07 + m * 0.035 - v * 0.10
    arr[..., 0] = NIGHT[0] * lum
    arr[..., 1] = NIGHT[1] * lum
    arr[..., 2] = NIGHT[2] * lum
    arr[..., 3] = 238.0
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    mask = rrect_mask(w, h, 0, 9)
    img = apply_mask_soft(img, mask, SEED + 32, edge_noise=0.10, scale=2)
    S = SS
    layer = rrect_layer(w, h, S)
    d = ImageDraw.Draw(layer)
    d.rounded_rectangle([2 * S, 2 * S, (w - 3) * S, (h - 3) * S], radius=7 * S, outline=DEEP + (255,), width=int(2.6 * S))
    d.rounded_rectangle([6 * S, 6 * S, (w - 7) * S, (h - 7) * S], radius=5 * S, outline=BONE + (96,), width=int(0.9 * S))
    for sx, sy in [(1, 1), (-1, 1), (1, -1), (-1, -1)]:
        x0 = 11 if sx > 0 else w - 12
        y0 = 11 if sy > 0 else h - 12
        x1 = 22 if sx > 0 else w - 23
        y1 = 22 if sy > 0 else h - 23
        d.line([(x0 * S, y0 * S), (x1 * S, y0 * S)], fill=OCHRE + (200,), width=int(1.5 * S))
        d.line([(x0 * S, y0 * S), (x0 * S, y1 * S)], fill=OCHRE + (200,), width=int(1.5 * S))
    layer = dry_erode(down(layer, w, h), SEED + 33, strength=0.22, scale=4)
    img = Image.alpha_composite(img, layer)
    save(img, "paper_dark.png", (36, 36, 36, 36), "ink-green translucent dark panel (9-slice 36px)")


# ---------------------------------------------------------------- dividers
def make_divider(name, color, seed, w=512, h=12):
    S = 2
    layer = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    rs = np.random.default_rng(seed)
    pts_top, pts_bot = [], []
    phase = rs.uniform(0, math.tau)
    for i in range(w * S + 1):
        u = i / (w * S)
        taper = math.sin(math.pi * u) ** 0.55
        wob = math.sin(u * 13.0 + phase) * 0.9 + math.sin(u * 31.0 + phase * 1.7) * 0.35
        half = (1.9 * taper) * (0.82 + 0.18 * math.sin(u * 47.0 + phase))
        cy = (h * 0.5 + wob) * S
        pts_top.append((i, cy - half * S))
        pts_bot.append((i, cy + half * S))
    d.polygon(pts_top + pts_bot[::-1], fill=color + (225,))
    # dry-brush gaps along the stroke
    for _ in range(26):
        u = rs.uniform(0.03, 0.97)
        ln = rs.uniform(0.02, 0.10)
        x0 = int(u * w * S)
        x1 = int(min(w, (u + ln) * w) * S)
        y = int((h * 0.5 + rs.uniform(-1.0, 1.0)) * S)
        d.line([(x0, y), (x1, y)], fill=(0, 0, 0, 0), width=int(rs.uniform(1, 2.2) * S))
    layer = down(layer, w, h).filter(ImageFilter.GaussianBlur(0.25))
    layer = dry_erode(layer, seed + 3, strength=0.16, scale=3, grain=0.12)
    save(layer, name, None, "hand-inked divider (stretch horizontally)")


def make_tab_underline():
    w, h = 256, 12
    S = 3
    layer = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    rs = np.random.default_rng(SEED + 50)
    top, bot = [], []
    for i in range(0, w * S + 1, 1):
        u = i / (w * S)
        taper = math.sin(math.pi * u) ** 0.7
        wob = math.sin(u * 9.0 + 0.5) * 0.7
        half = (2.9 * taper) * (0.86 + 0.14 * math.sin(u * 37.0))
        cy = (h * 0.5 + 0.8 + wob) * S
        top.append((i, cy - half * S))
        bot.append((i, cy + half * S))
    d.polygon(top + bot[::-1], fill=OCHRE_LIGHT + (245,))
    # bright bristle streaks
    for k in range(5):
        y = (h * 0.5 + rs.uniform(-2.0, 2.0)) * S
        x0 = int(rs.uniform(0.10, 0.25) * w * S)
        x1 = int(rs.uniform(0.72, 0.92) * w * S)
        d.line([(x0, y), (x1, y)], fill=LAMP + (120,), width=int(1.0 * S))
    layer = down(layer, w, h)
    layer = dry_erode(layer, SEED + 51, strength=0.26, scale=3, grain=0.16)
    save(layer, "tab_underline.png", None, "active-tab hand-painted ochre underline")


# ---------------------------------------------------------------- buttons
def make_button(name, w, h, fill, fill_alpha, border, border_alpha, border_w, seed,
                state="normal", outline_ink=False, top_band=0.0, bottom_shade=0.10,
                inner_shadow=0.0, streak=0.05):
    """Painterly 9-slice button (128x56). Center stays calm so stretching is clean."""
    S = SS
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    v = yy / (h - 1)
    rs = np.random.default_rng(seed)
    # horizontal brush streaks: vary per row, low amplitude along x
    row = rs.normal(0.0, 1.0, (h, 1)).astype(np.float32)
    row = np.repeat(row, w, axis=1)
    streak_img = Image.fromarray(np.clip(128 + row * 34, 0, 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(0.8))
    st = (np.asarray(streak_img, np.float32) - 128.0) / 34.0
    g = fine_noise(w, h, seed + 2, blur=0.5)
    lum = 1.0 + (0.5 - v) * 0.14 - bottom_shade * v + st * streak + g * 0.022
    arr = np.zeros((h, w, 4), dtype=np.float32)
    arr[..., 0] = fill[0] * lum
    arr[..., 1] = fill[1] * lum
    arr[..., 2] = fill[2] * lum
    arr[..., 3] = fill_alpha
    if top_band > 0:
        band = np.clip(1.0 - v / 0.36, 0.0, 1.0) ** 1.6
        hi = lighten(fill, 0.42, target=BONE)
        for c in range(3):
            arr[..., c] = arr[..., c] * (1 - band * top_band) + hi[c] * band * top_band
    if inner_shadow > 0:
        sh = np.clip(1.0 - v / 0.42, 0.0, 1.0) ** 1.3
        for c in range(3):
            arr[..., c] *= (1.0 - sh * inner_shadow)
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    mask = rrect_mask(w, h, 2, 7)
    img = apply_mask_soft(img, mask, seed + 3, edge_noise=0.0)

    layer = rrect_layer(w, h, S)
    d = ImageDraw.Draw(layer)
    d.rounded_rectangle([2 * S, 2 * S, (w - 3) * S, (h - 3) * S], radius=6 * S,
                        outline=border + (border_alpha,), width=int(border_w * S))
    # inner bevel hairline
    inner_col = BONE if outline_ink else lighten(border, 0.25, BONE)
    d.rounded_rectangle([5 * S, 5 * S, (w - 6) * S, (h - 6) * S], radius=4 * S,
                        outline=inner_col + (int(border_alpha * 0.34),), width=int(0.8 * S))
    # small sketchy end caps (inside 20px slice margins)
    for sx in (1, -1):
        x = 10 if sx > 0 else w - 11
        d.line([(x * S, 12 * S), (x * S, (h - 13) * S)], fill=border + (int(border_alpha * 0.55),), width=int(1.0 * S))
    layer = dry_erode(down(layer, w, h), seed + 4, strength=0.24, scale=4, grain=0.10)
    img = Image.alpha_composite(img, layer)
    save(img, name, (20, 18, 20, 18), "hand-painted button (9-slice 20/18)")


def make_buttons():
    w, h = 128, 56
    # primary — ochre
    make_button("btn_primary_normal.png", w, h, OCHRE, 255, INK, 236, 2.1, SEED + 100,
                top_band=0.22, bottom_shade=0.12, streak=0.055)
    make_button("btn_primary_hover.png", w, h, lighten(OCHRE, 0.16, OCHRE_LIGHT), 255, INK, 250, 2.3, SEED + 101,
                top_band=0.30, bottom_shade=0.06, streak=0.055)
    make_button("btn_primary_pressed.png", w, h, darken(OCHRE, 0.15), 255, INK, 250, 2.3, SEED + 102,
                inner_shadow=0.30, bottom_shade=0.02, streak=0.05)
    # danger — rust red
    make_button("btn_danger_normal.png", w, h, RUST, 255, INK, 236, 2.1, SEED + 110,
                top_band=0.20, bottom_shade=0.12, streak=0.055)
    make_button("btn_danger_hover.png", w, h, lighten(RUST, 0.16, RUST_LIGHT), 255, INK, 250, 2.3, SEED + 111,
                top_band=0.28, bottom_shade=0.06, streak=0.055)
    make_button("btn_danger_pressed.png", w, h, darken(RUST, 0.16), 255, INK, 250, 2.3, SEED + 112,
                inner_shadow=0.30, bottom_shade=0.02, streak=0.05)
    # secondary — dark ink-green with bone / ochre edge
    make_button("btn_secondary_normal.png", w, h, NIGHT, 230, BONE, 148, 1.5, SEED + 120,
                top_band=0.06, bottom_shade=0.10, streak=0.05)
    make_button("btn_secondary_hover.png", w, h, lighten(NIGHT, 0.10, MIST), 244, OCHRE_LIGHT, 238, 2.1, SEED + 121,
                top_band=0.10, bottom_shade=0.05, streak=0.05)
    make_button("btn_secondary_pressed.png", w, h, darken(NIGHT, 0.22), 250, OCHRE, 250, 2.1, SEED + 122,
                inner_shadow=0.26, bottom_shade=0.0, streak=0.045)
    # ghost — for paper sheets: mostly transparent with ink edge, ochre on hover
    make_button("btn_ghost_normal.png", w, h, OCHRE, 20, INK, 158, 1.5, SEED + 130,
                top_band=0.0, bottom_shade=0.0, streak=0.03)
    make_button("btn_ghost_hover.png", w, h, OCHRE, 54, OCHRE_DARK, 236, 2.0, SEED + 131,
                top_band=0.04, bottom_shade=0.0, streak=0.03)
    make_button("btn_ghost_pressed.png", w, h, OCHRE, 82, OCHRE_DARK, 250, 2.0, SEED + 132,
                inner_shadow=0.14, bottom_shade=0.0, streak=0.03)


# ---------------------------------------------------------------- stamps
def make_stamp_seal():
    w = h = 160
    S = 3
    layer = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    c = (w * S) / 2.0
    R = 66 * S
    col = RUST
    d.ellipse([c - R, c - R, c + R, c + R], outline=col + (255,), width=int(5.2 * S))
    R2 = 55 * S
    d.ellipse([c - R2, c - R2, c + R2, c + R2], outline=col + (238,), width=int(1.8 * S))
    for k in range(28):
        ang = k * math.tau / 28.0
        r0, r1 = 58.2 * S, (62.4 if k % 7 else 63.6) * S
        d.line([(c + math.cos(ang) * r0, c + math.sin(ang) * r0), (c + math.cos(ang) * r1, c + math.sin(ang) * r1)],
               fill=col + (200,), width=int(1.1 * S))
    txt = "KQ"
    px = int(54 * S)
    font = load_font(["georgiab.ttf", "timesbd.ttf", "arialbd.ttf"], px)
    bb = d.textbbox((0, 0), txt, font=font)
    tw, th = bb[2] - bb[0], bb[3] - bb[1]
    while tw > 84 * S and px > 12 * S:
        px -= 2 * S
        font = load_font(["georgiab.ttf", "timesbd.ttf", "arialbd.ttf"], px)
        bb = d.textbbox((0, 0), txt, font=font)
        tw, th = bb[2] - bb[0], bb[3] - bb[1]
    d.text((c - tw / 2 - bb[0], c - th / 2 - bb[1] - 1 * S), txt, font=font, fill=col + (248,))
    # side diamonds
    for sx in (-1, 1):
        dx = c + sx * 41 * S
        r = 3.4 * S
        d.polygon([(dx, c - r), (dx + r, c), (dx, c + r), (dx - r, c)], fill=col + (215,))
    layer = layer.rotate(-7, resample=Image.BICUBIC, center=(c, c))
    layer = down(layer, w, h)
    # ink erosion: blotchy seal + speck holes
    arr = np.asarray(layer, dtype=np.float32).copy()
    n1 = smooth_noise(w, h, SEED + 60, scale=5)
    n2 = smooth_noise(w, h, SEED + 61, scale=9)
    keep = np.clip(0.72 + 0.34 * n1, 0.35, 1.0)
    keep *= np.where(n2 > 0.86, 0.30, 1.0)
    fg = fine_noise(w, h, SEED + 62, blur=0.35)
    keep *= np.clip(1.0 - 0.18 * (0.5 + 0.5 * fg), 0.6, 1.0)
    arr[..., 3] *= np.clip(keep, 0.0, 1.0)
    layer = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA").filter(ImageFilter.GaussianBlur(0.2))
    save(layer, "stamp_seal.png", None, "rust-red round seal \"KQ\"")


def make_stamp_rect(name, text, color, seed, note):
    w, h = 220, 84
    S = 3
    layer = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    col = color
    d.rounded_rectangle([8 * S, 8 * S, (w - 9) * S, (h - 9) * S], radius=3 * S, outline=col + (250,), width=int(2.6 * S))
    d.rounded_rectangle([14 * S, 14 * S, (w - 15) * S, (h - 15) * S], radius=2 * S, outline=col + (190,), width=int(0.9 * S))
    px = int(38 * S)
    font = load_font(["georgiab.ttf", "timesbd.ttf", "arialbd.ttf"], px)
    bb = d.textbbox((0, 0), text, font=font)
    tw, th = bb[2] - bb[0], bb[3] - bb[1]
    while tw > (w - 48) * S and px > 10 * S:
        px -= 2 * S
        font = load_font(["georgiab.ttf", "timesbd.ttf", "arialbd.ttf"], px)
        bb = d.textbbox((0, 0), text, font=font)
        tw, th = bb[2] - bb[0], bb[3] - bb[1]
    d.text(((w * S - tw) / 2 - bb[0], (h * S - th) / 2 - bb[1] - 1 * S), text, font=font, fill=col + (248,))
    # end stars / tick marks
    for sx in (-1, 1):
        cx = (w * S) / 2 + sx * (tw / 2 + 13 * S)
        cy = (h * S) / 2
        r = 2.8 * S
        d.polygon([(cx, cy - r * 1.7), (cx + r, cy), (cx, cy + r * 1.7), (cx - r, cy)], fill=col + (200,))
    layer = layer.rotate(-3.5, resample=Image.BICUBIC, center=(w * S / 2, h * S / 2))
    layer = down(layer, w, h)
    arr = np.asarray(layer, dtype=np.float32).copy()
    n1 = smooth_noise(w, h, seed, scale=5)
    n2 = smooth_noise(w, h, seed + 1, scale=10)
    keep = np.clip(0.76 + 0.30 * n1, 0.42, 1.0)
    keep *= np.where(n2 > 0.88, 0.32, 1.0)
    fg = fine_noise(w, h, seed + 2, blur=0.35)
    keep *= np.clip(1.0 - 0.16 * (0.5 + 0.5 * fg), 0.65, 1.0)
    arr[..., 3] *= np.clip(keep, 0.0, 1.0)
    layer = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA").filter(ImageFilter.GaussianBlur(0.2))
    save(layer, name, None, note)


def make_stamps():
    make_stamp_seal()
    make_stamp_rect("stamp_closed.png", "CLOSED", RUST, SEED + 70, "rust-red rectangular stamp \"CLOSED\"")
    make_stamp_rect("stamp_mastered.png", "MASTERED", (154, 104, 48), SEED + 75, "ochre rectangular stamp \"MASTERED\"")


# ---------------------------------------------------------------- vignette / grain
def make_vignette():
    w = h = 512
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u = (xx / (w - 1) - 0.5) * 2.0
    v = (yy / (h - 1) - 0.5) * 2.0
    d = np.sqrt(u * u * 0.88 + v * v * 0.90)
    a = np.clip((d - 0.50) / 0.74, 0.0, 1.0) ** 1.75
    arr = np.zeros((h, w, 4), dtype=np.float32)
    arr[..., 0] = DEEP[0]
    arr[..., 1] = DEEP[1]
    arr[..., 2] = DEEP[2]
    arr[..., 3] = a * 208.0
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    save(img, "vignette.png", None, "full-screen ink-green vignette overlay (stretch to fill)")


def make_paper_grain():
    n = 256
    rs = np.random.default_rng(SEED + 80)
    white = rs.normal(0.0, 1.0, (n, n)).astype(np.float32)
    f = np.fft.fft2(white)
    fx = np.fft.fftfreq(n)[:, None].astype(np.float32)
    fy = np.fft.fftfreq(n)[None, :].astype(np.float32)
    sig = 0.085
    filt = np.exp(-(fx * fx + fy * fy) / (2 * sig * sig))
    cloud = np.real(np.fft.ifft2(f * filt)).astype(np.float32)
    cloud = (cloud - cloud.mean()) / (cloud.std() + 1e-6)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    weave = np.sin(xx / n * math.tau * 40.0) * np.sin(yy / n * math.tau * 40.0) * 0.65
    fine = rs.normal(0.0, 0.5, (n, n)).astype(np.float32)
    field = cloud * 0.55 + weave + fine * 0.55
    field = np.clip(field, -1.5, 1.5)
    arr = np.zeros((n, n, 4), dtype=np.float32)
    pos = np.clip(field, 0, 1)
    neg = np.clip(-field, 0, 1)
    for c in range(3):
        arr[..., c] = np.where(field > 0, BONE[c], INK[c])
    arr[..., 3] = np.clip((pos + neg) * 30.0, 0, 36)
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    save(img, "paper_grain.png", None, "tileable canvas-fibre grain overlay (tile)")


# ---------------------------------------------------------------- portrait frame & backdrop
def make_portrait_frame():
    w = h = 320
    S = SS
    paper = paper_array(w, h, (232, 219, 191), SEED + 90, mott=1.0, grain=1.0, edge_burn=0.8)
    # ring mask: outer rounded rect minus inner hole (inset 20, r=4)
    outer = np.asarray(rrect_mask(w, h, 0, 10), dtype=np.float32) / 255.0
    hole_im = Image.new("L", (w, h), 0)
    ImageDraw.Draw(hole_im).rounded_rectangle([20, 20, w - 21, h - 21], radius=5, fill=255)
    hole_soft = np.asarray(hole_im.filter(ImageFilter.GaussianBlur(0.8)), dtype=np.float32) / 255.0
    hole = np.asarray(hole_im, dtype=np.float32) / 255.0
    ring = np.clip(outer - hole, 0.0, 1.0)
    # inner shadow cast on the paper ring by the recessed portrait
    shadow = np.asarray(hole_im.filter(ImageFilter.GaussianBlur(5.0)), dtype=np.float32) / 255.0
    shadow = np.roll(shadow, 2, axis=0)
    shade = np.clip(shadow * ring * 1.9, 0.0, 1.0)
    arr = np.asarray(paper, dtype=np.float32).copy()
    for c in range(3):
        arr[..., c] *= (1.0 - shade * 0.42)
    n = smooth_noise(w, h, SEED + 91, scale=2)
    arr[..., 3] = ring * (0.90 + 0.10 * np.clip(0.5 + 0.5 * n, 0, 1)) * 255.0
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")

    layer = rrect_layer(w, h, S)
    d = ImageDraw.Draw(layer)
    d.rounded_rectangle([2 * S, 2 * S, (w - 3) * S, (h - 3) * S], radius=9 * S, outline=INK + (238,), width=int(2.2 * S))
    d.rounded_rectangle([6 * S, 6 * S, (w - 7) * S, (h - 7) * S], radius=7 * S, outline=INK + (96,), width=int(0.8 * S))
    d.rounded_rectangle([19 * S, 19 * S, (w - 20) * S, (h - 20) * S], radius=5 * S, outline=INK + (230,), width=int(1.9 * S))
    # brass corner pins
    for cx, cy in [(10, 10), (w - 11, 10), (10, h - 11), (w - 11, h - 11)]:
        r = 3.4 * S
        d.polygon([(cx * S, cy * S - r), (cx * S + r, cy * S), (cx * S, cy * S + r), (cx * S - r, cy * S)],
                  fill=OCHRE + (245,))
        d.ellipse([(cx - 1.0) * S, (cy - 1.0) * S, (cx + 1.0) * S, (cy + 1.0) * S], fill=BONE + (180,))
    # sketchy double ticks on each edge mid (within 20px ring)
    for k in range(3):
        off = -5 + k * 5
        d.line([((w / 2 + off - 1.5) * S, 9 * S), ((w / 2 + off + 1.5) * S, 13 * S)], fill=INK + (150,), width=int(1.1 * S))
        d.line([((w / 2 + off - 1.5) * S, (h - 10) * S), ((w / 2 + off + 1.5) * S, (h - 14) * S)], fill=INK + (150,), width=int(1.1 * S))
    layer = dry_erode(down(layer, w, h), SEED + 92, strength=0.20, scale=4)
    # keep the hole clean: only composite ink onto ring
    la = np.asarray(layer, dtype=np.float32).copy()
    la[..., 3] *= ring
    layer = Image.fromarray(np.clip(la, 0, 255).astype(np.uint8), "RGBA")
    img = Image.alpha_composite(img, layer)
    save(img, "portrait_frame.png", None, "portrait frame overlay (transparent 20px paper ring centre, 320x320)")


def make_portrait_bg():
    w = h = 512
    img = paper_array(w, h, (229, 214, 184), SEED + 95, mott=1.1, grain=1.0, edge_burn=1.2, light_center=0.07)
    # faint charcoal hatching in corners
    layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    rs = np.random.default_rng(SEED + 96)
    for corner in [(0, 0), (w, 0), (0, h), (w, h)]:
        cx, cy = corner
        sx = 1 if cx == 0 else -1
        sy = 1 if cy == 0 else -1
        for k in range(9):
            x0 = cx + sx * (10 + k * 11)
            y0 = cy + sy * 16
            x1 = cx + sx * 16
            y1 = cy + sy * (10 + k * 11) + rs.uniform(-2, 2)
            d.line([(x0, y0), (x1, y1)], fill=INK + (26,), width=2)
    layer = layer.filter(ImageFilter.GaussianBlur(0.8))
    img = Image.alpha_composite(img, layer)
    save(img, "portrait_bg.png", None, "portrait backdrop paper (warm old paper + corner hatching, 512x512)")


# ---------------------------------------------------------------- XP bar & die face
def make_xp_art():
    w, h = 128, 24
    S = SS
    # track
    arr = np.zeros((h, w, 4), dtype=np.float32)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    v = yy / (h - 1)
    g = fine_noise(w, h, SEED + 110, blur=0.5)
    sh = np.clip(1.0 - v / 0.55, 0.0, 1.0) ** 1.5
    arr[..., 0] = DEEP[0] * (1.25 - sh * 0.5) + g * 3
    arr[..., 1] = DEEP[1] * (1.25 - sh * 0.5) + g * 3
    arr[..., 2] = DEEP[2] * (1.25 - sh * 0.5) + g * 3
    arr[..., 3] = 240
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    img = apply_mask_soft(img, rrect_mask(w, h, 1, 6), SEED + 111, 0.0)
    layer = rrect_layer(w, h, S)
    d = ImageDraw.Draw(layer)
    d.rounded_rectangle([1.5 * S, 1.5 * S, (w - 2.5) * S, (h - 2.5) * S], radius=5.5 * S, outline=BONE + (118,), width=int(1.5 * S))
    d.rounded_rectangle([4 * S, 4 * S, (w - 5) * S, (h - 5) * S], radius=4 * S, outline=INK + (170,), width=int(0.8 * S))
    layer = dry_erode(down(layer, w, h), SEED + 112, strength=0.22, scale=4)
    img = Image.alpha_composite(img, layer)
    save(img, "xp_track.png", (8, 8, 8, 8), "XP bar ink track (9-slice 8px)")

    # fill
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    v = yy / (h - 1)
    rs = np.random.default_rng(SEED + 115)
    row = rs.normal(0.0, 1.0, (h, 1)).astype(np.float32)
    row = np.repeat(row, w, axis=1)
    st = (np.asarray(Image.fromarray(np.clip(128 + row * 34, 0, 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(0.8)), np.float32) - 128.0) / 34.0
    g2 = fine_noise(w, h, SEED + 116, blur=0.5)
    lum = 1.0 + (0.5 - v) * 0.20 + st * 0.05 + g2 * 0.025
    arr = np.zeros((h, w, 4), dtype=np.float32)
    arr[..., 0] = OCHRE[0] * lum
    arr[..., 1] = OCHRE[1] * lum
    arr[..., 2] = OCHRE[2] * lum
    band = np.clip(1.0 - v / 0.40, 0.0, 1.0) ** 1.5
    hi = lighten(OCHRE, 0.42, BONE)
    for c in range(3):
        arr[..., c] = arr[..., c] * (1 - band * 0.34) + hi[c] * band * 0.34
    arr[..., 3] = 255
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    img = apply_mask_soft(img, rrect_mask(w, h, 2, 5), SEED + 117, 0.0)
    layer = rrect_layer(w, h, S)
    d = ImageDraw.Draw(layer)
    d.rounded_rectangle([2 * S, 2 * S, (w - 3) * S, (h - 3) * S], radius=5 * S, outline=OCHRE_DARK + (200,), width=int(1.1 * S))
    layer = dry_erode(down(layer, w, h), SEED + 118, strength=0.18, scale=4)
    img = Image.alpha_composite(img, layer)
    save(img, "xp_fill.png", (8, 8, 8, 8), "XP bar ochre brush fill (9-slice 8px)")


def make_die_face():
    w = h = 96
    S = SS
    img = paper_array(w, h, (234, 221, 193), SEED + 120, mott=0.9, grain=0.9, edge_burn=0.5, light_center=0.04)
    img = apply_mask_soft(img, rrect_mask(w, h, 1, 13), SEED + 121, edge_noise=0.0)
    layer = rrect_layer(w, h, S)
    d = ImageDraw.Draw(layer)
    d.rounded_rectangle([3 * S, 3 * S, (w - 4) * S, (h - 4) * S], radius=11 * S, outline=INK + (240,), width=int(2.5 * S))
    d.rounded_rectangle([7 * S, 7 * S, (w - 8) * S, (h - 8) * S], radius=8 * S, outline=INK + (80,), width=int(0.9 * S))
    layer = dry_erode(down(layer, w, h), SEED + 122, strength=0.20, scale=4)
    img = Image.alpha_composite(img, layer)
    save(img, "die_face.png", (14, 14, 14, 14), "die old-paper face (96x96, pips drawn by DieRoll)")


# ---------------------------------------------------------------- main
def write_manifest():
    manifest = {
        "version": 4,
        "generator": "tools/gen_ui_art_v4.py",
        "seed": SEED,
        "palette": {
            "night": "#1d2a26", "deep": "#101815", "paper": "#e6d8b8", "paper_dark": "#cbb892",
            "ochre": "#b78445", "rust": "#9e3b2f", "mist": "#6f8f9a", "lamp": "#ffb45a",
            "ink": "#1a1714", "bone": "#f2ead8",
        },
        "files": MANIFEST,
    }
    p = os.path.join(OUT, "manifest.json")
    with open(p, "w", encoding="utf-8") as f:
        json.dump(manifest, f, ensure_ascii=False, indent=2)
    print("manifest:", p, len(MANIFEST), "files")


if __name__ == "__main__":
    make_paper_panel()
    make_paper_sheet()
    make_dark_panel()
    make_divider("divider_ink.png", INK, SEED + 40)
    make_divider("divider_ochre.png", OCHRE, SEED + 45)
    make_tab_underline()
    make_buttons()
    make_stamps()
    make_vignette()
    make_paper_grain()
    make_portrait_frame()
    make_portrait_bg()
    make_xp_art()
    make_die_face()
    write_manifest()
    print("done:", OUT)