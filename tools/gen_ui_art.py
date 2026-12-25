# -*- coding: utf-8 -*-
"""Generate bespoke UI art for Karma & Quill -> assets/ui/.
All art is procedural (seeded) so it can be regenerated deterministically."""
import math
import os
import random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "ui")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(20261225)


def save(img, name):
    p = os.path.join(OUT, name)
    img.save(p, optimize=True)
    print("saved", p, img.size, os.path.getsize(p))


# ---------------------------------------------------------------- seamless parchment tile
def make_paper():
    """Single large parchment sheet (1600x1100) stretched by StyleBoxTexture — no tiling seams."""
    w, h = 1600, 1100
    # low-frequency cloudy mottling from upscaled smooth noise
    small = rng.normal(0.0, 1.0, (h // 10, w // 10)).astype(np.float32)
    mott = Image.fromarray(np.clip(128 + small * 34, 0, 255).astype(np.uint8), "L").resize((w, h), Image.BICUBIC)
    mott = np.asarray(mott, dtype=np.float32) - 128.0
    mott = mott / (np.abs(mott).max() + 1e-6)
    # fine grain via gaussian-ish blur of white noise
    g = rng.normal(0.0, 1.0, (h, w)).astype(np.float32)
    gimg = Image.fromarray(np.clip(128 + g * 40, 0, 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(0.7))
    g = (np.asarray(gimg, dtype=np.float32) - 128.0) / 40.0
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u = xx / (w - 1)
    v = yy / (h - 1)
    # gentle warm shading toward the edges, brighter centre
    edge = np.clip(np.maximum(np.abs(u - 0.5) * 2, np.abs(v - 0.5) * 2) - 0.55, 0, 1) / 0.45
    lum = 1.0 + mott * 0.026 + g * 0.012 - edge * 0.045
    rgb = np.zeros((h, w, 3), dtype=np.float32)
    rgb[..., 0] = 243 * lum
    rgb[..., 1] = 232 * lum
    rgb[..., 2] = 211 * lum - mott * 3.0 - edge * 5.0
    img = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB")
    # soft fibres & tiny age specks
    layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    dr = ImageDraw.Draw(layer)
    for _ in range(260):
        x0, y0 = rng.uniform(0, w), rng.uniform(0, h)
        ang = rng.uniform(0, math.tau)
        ln = rng.uniform(24, 120)
        x1, y1 = x0 + math.cos(ang) * ln, y0 + math.sin(ang) * ln
        dr.line([(x0, y0), (x1, y1)], fill=(146, 116, 78, int(rng.uniform(7, 18))), width=1)
    for _ in range(240):
        x0, y0 = rng.uniform(0, w), rng.uniform(0, h)
        r = rng.uniform(0.6, 1.8)
        dr.ellipse([x0 - r, y0 - r, x0 + r, y0 + r], fill=(128, 98, 64, int(rng.uniform(10, 26))))
    layer = layer.filter(ImageFilter.GaussianBlur(0.35))
    img = Image.alpha_composite(img.convert("RGBA"), layer).convert("RGB")
    save(img, "paper_editor.png")


# ---------------------------------------------------------------- quick-start hero banner
def rounded_mask(w, h, r):
    m = Image.new("L", (w, h), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, w - 1, h - 1], radius=r, fill=255)
    return m


def make_banner():
    w, h = 1600, 360
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u = xx / w
    v = yy / h
    # orange -> amber -> honey gold diagonal gradient
    c0 = np.array([238, 92, 34], dtype=np.float32)
    c1 = np.array([255, 138, 56], dtype=np.float32)
    c2 = np.array([255, 190, 96], dtype=np.float32)
    t = np.clip(u * 0.82 + v * 0.18, 0, 1)
    rgb = np.zeros((h, w, 3), dtype=np.float32)
    for c in range(3):
        rgb[..., c] = np.where(t < 0.55, c0[c] + (c1[c] - c0[c]) * (t / 0.55), c1[c] + (c2[c] - c1[c]) * ((t - 0.55) / 0.45))
    # soft top-left highlight
    hi = np.exp(-(((u - 0.12) / 0.38) ** 2 + ((v + 0.15) / 0.75) ** 2))
    rgb += hi[..., None] * np.array([26, 30, 26], dtype=np.float32)
    # bottom right warm shadow
    lo = np.exp(-(((u - 0.95) / 0.35) ** 2 + ((v - 1.05) / 0.6) ** 2))
    rgb -= lo[..., None] * np.array([18, 42, 52], dtype=np.float32)
    # subtle grain
    grain = rng.normal(0, 1, (h, w)).astype(np.float32)
    for _ in range(2):
        grain = (grain + np.roll(grain, 1, 0) + np.roll(grain, -1, 0) + np.roll(grain, 1, 1) + np.roll(grain, -1, 1)) / 5.0
    rgb += grain[..., None] * 2.2
    img = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB").convert("RGBA")

    # decorative line-art layer (cream, low alpha)
    deco = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    dr = ImageDraw.Draw(deco)
    # big concentric arcs on the right (compass / orbit motif)
    cx, cy = 1290, 205
    for r, a, wd in [(300, 44, 2), (252, 36, 2), (204, 30, 3), (158, 24, 1)]:
        dr.arc([cx - r, cy - r, cx + r, cy + r], 196, 344, fill=(255, 245, 226, a), width=wd)
    for k in range(28):
        ang = math.radians(200 + k * 5.2)
        r0, r1 = 204, 214 if k % 4 else 224
        dr.line([(cx + math.cos(ang) * r0, cy + math.sin(ang) * r0), (cx + math.cos(ang) * r1, cy + math.sin(ang) * r1)], fill=(255, 246, 228, 46), width=2)
    # dotted orbit
    for k in range(46):
        ang = math.radians(196 + k * 3.25)
        r = 272
        dr.ellipse([cx + math.cos(ang) * r - 2, cy + math.sin(ang) * r - 2, cx + math.cos(ang) * r + 2, cy + math.sin(ang) * r + 2], fill=(255, 246, 228, 60))
    # faint ruled text lines silhouette on the left bottom
    for i in range(4):
        y = 292 + i * 13
        dr.line([(42, y), (42 + 620 - i * 90, y)], fill=(255, 240, 215, 22), width=2)
    # sparkles
    rr = random.Random(7)
    for _ in range(22):
        x, y = rr.uniform(560, 1560), rr.uniform(20, 340)
        s = rr.choice([3, 4, 5, 7])
        a = rr.randint(45, 120)
        dr.line([(x - s, y), (x + s, y)], fill=(255, 250, 235, a), width=1)
        dr.line([(x, y - s), (x, y + s)], fill=(255, 250, 235, a), width=1)
        dr.ellipse([x - 1.4, y - 1.4, x + 1.4, y + 1.4], fill=(255, 255, 245, min(255, a + 50)))
    deco = deco.filter(ImageFilter.GaussianBlur(0.35))
    img = Image.alpha_composite(img, deco)

    # inner hairline frame + rounded corners
    frame = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    fd = ImageDraw.Draw(frame)
    fd.rounded_rectangle([3, 3, w - 4, h - 4], radius=32, outline=(255, 236, 202, 96), width=2)
    fd.rounded_rectangle([12, 12, w - 13, h - 13], radius=25, outline=(255, 240, 215, 30), width=1)
    img = Image.alpha_composite(img, frame)
    mask = rounded_mask(w, h, 34)
    img.putalpha(mask)
    save(img, "banner_quickstart.png")


# ---------------------------------------------------------------- gold gradient rule
def make_rule():
    w, h = 900, 12
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u = xx / (w - 1)
    alpha = np.exp(-((yy - (h - 1) / 2.0) / 1.2) ** 2)
    fade = np.clip(np.minimum(u / 0.18, (1 - u) / 0.18), 0, 1) ** 1.5
    rgb = np.zeros((h, w, 4), dtype=np.float32)
    rgb[..., 0] = 255
    rgb[..., 1] = 205 - 30 * u
    rgb[..., 2] = 140 - 50 * u
    rgb[..., 3] = alpha * fade * 210
    img = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGBA")
    save(img, "gold_rule.png")


# ---------------------------------------------------------------- soft vignette + grain overlay (full screen)
def make_vignette():
    w, h = 1440, 860
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    u = (xx / w - 0.5) * 2
    v = (yy / h - 0.5) * 2
    d = np.sqrt(u * u * 0.82 + v * v * 0.95)
    a = np.clip((d - 0.55) / 0.85, 0, 1) ** 1.7
    rgb = np.zeros((h, w, 4), dtype=np.float32)
    rgb[..., 0] = 3
    rgb[..., 1] = 5
    rgb[..., 2] = 10
    rgb[..., 3] = a * 150
    img = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGBA")
    save(img, "vignette.png")


# ---------------------------------------------------------------- small quill ornament for cards
def make_card_corner():
    s = 160
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    # corner flourish: two arcs + small diamond, gold fading
    for off, a in [(0, 130), (16, 70)]:
        dr.arc([-s + 30 - off, -s + 30 - off, s - 10 - off, s - 10 - off], 0, 90, fill=(255, 205, 130, a), width=2)
    dr.polygon([(24, 10), (34, 24), (24, 38), (14, 24)], fill=(255, 215, 145, 160))
    img = img.filter(ImageFilter.GaussianBlur(0.3))
    save(img, "corner_flourish.png")


if __name__ == "__main__":
    make_paper()
    make_banner()
    make_rule()
    make_vignette()
    make_card_corner()