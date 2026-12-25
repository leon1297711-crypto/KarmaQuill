#!/usr/bin/env python3
"""Procedural PBR texture library for Karma & Quill v3 (Godot 4 edition).

Generates tileable 2K albedo / normal / roughness maps into assets/textures/.
Pure numpy + PIL; no external downloads. Deterministic seeds so rebuilds match.
"""
import os
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = r"D:\KarmaQuill-godot\assets\textures"
S = 2048
os.makedirs(OUT, exist_ok=True)


# ---------------------------------------------------------------- helpers
def norm01(a, lo=1.0, hi=99.0):
    a = np.asarray(a, dtype=np.float32)
    l, h = np.percentile(a, lo), np.percentile(a, hi)
    return np.clip((a - l) / max(1e-6, h - l), 0.0, 1.0)


def fft_noise(n, beta=1.8, seed=0, fmax=0.5):
    """Periodic low-pass filtered noise, zero mean / unit std."""
    rng = np.random.default_rng(seed)
    w = rng.standard_normal((n, n)).astype(np.float32)
    F = np.fft.fft2(w)
    fy = np.fft.fftfreq(n)[:, None].astype(np.float32)
    fx = np.fft.fftfreq(n)[None, :].astype(np.float32)
    f = np.sqrt(fx * fx + fy * fy)
    f[0, 0] = 1.0
    filt = 1.0 / np.power(f, beta)
    filt[0, 0] = 0.0
    filt *= np.exp(-(f / fmax) ** 2)
    out = np.real(np.fft.ifft2(F * filt)).astype(np.float32)
    out -= out.mean()
    out /= (out.std() + 1e-6)
    return out


def grain(n, seed=0, sigma=0.018):
    rng = np.random.default_rng(seed)
    return rng.normal(0.0, sigma, (n, n)).astype(np.float32)


def mix(c1, c2, t):
    c1 = np.asarray(c1, dtype=np.float32)
    c2 = np.asarray(c2, dtype=np.float32)
    t = np.clip(t, 0.0, 1.0)[..., None] if t.ndim == 2 else np.clip(t, 0.0, 1.0)
    return c1 * (1.0 - t) + c2 * t


def hex_rgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)], dtype=np.float32)


def save_rgb(name, arr, quality_png=True):
    arr = np.clip(arr, 0.0, 1.0)
    img = Image.fromarray((arr * 255.0 + 0.5).astype(np.uint8), "RGB")
    img.save(os.path.join(OUT, name), optimize=False, compress_level=3)


def save_gray(name, arr):
    arr = np.clip(arr, 0.0, 1.0)
    img = Image.fromarray((arr * 255.0 + 0.5).astype(np.uint8), "L").convert("RGB")
    img.save(os.path.join(OUT, name), optimize=False, compress_level=3)


def normal_map(name, height, strength=6.0):
    h = np.asarray(height, dtype=np.float32)
    # periodic central differences
    dx = (np.roll(h, -1, axis=1) - np.roll(h, 1, axis=1)) * 0.5
    dy = (np.roll(h, -1, axis=0) - np.roll(h, 1, axis=0)) * 0.5
    nx = -dx * strength * h.shape[1] / 64.0
    ny = dy * strength * h.shape[0] / 64.0
    nz = np.ones_like(h)
    inv = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz)
    nx *= inv
    ny *= inv
    nz *= inv
    rgb = np.stack([nx * 0.5 + 0.5, ny * 0.5 + 0.5, nz * 0.5 + 0.5], axis=-1)
    save_rgb(name, rgb)


def grid(n=S):
    u = np.linspace(0.0, 1.0, n, endpoint=False, dtype=np.float32)[None, :]
    v = np.linspace(0.0, 1.0, n, endpoint=False, dtype=np.float32)[:, None]
    return u, v


# ---------------------------------------------------------------- materials
def gen_deck_wood():
    n = S
    u, v = grid(n)
    planks = 8
    pv = v * planks
    row = np.floor(pv).astype(np.int32)
    fy = pv - row
    gap = np.minimum(fy, 1.0 - fy)
    gap_mask = np.clip(1.0 - gap / 0.045, 0.0, 1.0) ** 1.5
    # stagger joints per plank
    shift = (row * 0.37) % 1.0
    pu = (u + shift) % 1.0
    joint = np.minimum(pu, 1.0 - pu)
    joint_mask = np.clip(1.0 - joint / 0.006, 0.0, 1.0)
    gap_mask = np.maximum(gap_mask, joint_mask * 0.8)

    low = fft_noise(n, 2.1, 11, 0.12)
    mid = fft_noise(n, 1.35, 12, 0.3)
    fine = fft_noise(n, 0.5, 13, 0.5)
    # elongated grain along U
    wave = np.sin(2 * np.pi * (v * 22.0 + low * 1.3 + np.sin(u * 2 * np.pi * 2 + row) * 0.22))
    grain_lines = np.exp(-((wave * 0.5 + 0.5) ** 5) * 4.5)
    streaks = np.sin(2 * np.pi * (v * 70.0 + mid * 0.6)) * 0.5 + 0.5
    knots = np.zeros((n, n), dtype=np.float32)
    rng = np.random.default_rng(21)
    for i in range(14):
        kx, ky = rng.random(), rng.random()
        dx = np.minimum(np.abs(u - kx), 1.0 - np.abs(u - kx)) * 4.2
        dy = np.minimum(np.abs(v - ky), 1.0 - np.abs(v - ky)) * 1.3
        knots += np.exp(-(dx * dx + dy * dy) * 160.0) * rng.uniform(0.5, 1.0)

    row_tone = rng.uniform(0.84, 1.12, planks).astype(np.float32)[row]
    t = np.clip(0.45 + low * 0.14 + grain_lines * 0.25 + mid * 0.10 - knots * 0.5, 0, 1)
    col = mix(hex_rgb("#7a4424"), hex_rgb("#c98a4e"), t)
    col = mix(col, hex_rgb("#3a1e0f"), np.clip(grain_lines * 0.55 + knots * 0.6, 0, 0.85) * 0.65)
    col = mix(col, hex_rgb("#e2ad6e"), np.clip(streaks * mid * 0.12, 0, 0.25))
    col *= row_tone[..., None] * (1.0 - gap_mask[..., None] * 0.72)
    # warm color grade + speckle
    col = np.clip(col * (1.0 + (fine * 0.025 + grain(n, 22, 0.012))[..., None]), 0, 1)
    save_rgb("deck_wood_base.png", col)

    height = 0.55 + grain_lines * 0.10 + mid * 0.07 + fine * 0.035 - gap_mask * 0.55 - knots * 0.18
    normal_map("deck_wood_nrm.png", height, 3.4)
    rough = 0.58 + mid * 0.08 + grain_lines * 0.10 + knots * 0.12 + gap_mask * 0.25 + grain(n, 23, 0.02)
    save_gray("deck_wood_rgh.png", rough)


def gen_dark_wood():
    n = S
    u, v = grid(n)
    low = fft_noise(n, 2.2, 31, 0.12)
    mid = fft_noise(n, 1.4, 32, 0.3)
    fine = fft_noise(n, 0.55, 33, 0.5)
    warp = np.sin(2 * np.pi * (u * 2.0 + v * 1.0) + low * 1.2) * 0.55
    wave = np.sin(2 * np.pi * (v * 13.0 + warp + low * 0.8))
    rings = np.exp(-((wave * 0.5 + 0.5) ** 4) * 3.5)
    pores = np.exp(-((np.sin(2 * np.pi * (v * 95.0 + mid * 0.9)) * 0.5 + 0.5) ** 6) * 5.0)
    t = np.clip(0.45 + low * 0.18 + mid * 0.10 - rings * 0.25, 0, 1)
    col = mix(hex_rgb("#2a140c"), hex_rgb("#6f3c22"), t)
    col = mix(col, hex_rgb("#1b0c07"), np.clip(rings * 0.55 + pores * 0.35, 0, 0.9) * 0.55)
    col = mix(col, hex_rgb("#9a5a33"), np.clip(fft_noise(n, 1.0, 35, 0.2) * 0.08 + 0.04, 0, 0.16))
    col = np.clip(col * (1.0 + (fine * 0.022 + grain(n, 34, 0.012))[..., None]), 0, 1)
    save_rgb("dark_wood_base.png", col)
    h = 0.5 + rings * 0.16 + mid * 0.10 + fine * 0.05 - pores * 0.16
    normal_map("dark_wood_nrm.png", h, 2.8)
    rough = 0.38 + mid * 0.07 + rings * 0.12 + pores * 0.10 + grain(n, 36, 0.02)
    save_gray("dark_wood_rgh.png", rough)


def gen_paper():
    n = S
    u, v = grid(n)
    low = fft_noise(n, 2.2, 41, 0.1)
    fiber = fft_noise(n, 0.9, 42, 0.4)
    fine = fft_noise(n, 0.35, 43, 0.5)
    # directional fibers
    fx = np.abs(fft_noise(n, 1.1, 44, 0.3))
    col = mix(hex_rgb("#e4d3b2"), hex_rgb("#f6ecd6"), np.clip(0.5 + low * 0.15 + fiber * 0.08, 0, 1))
    col = mix(col, hex_rgb("#c6ad84"), np.clip((fx - 0.6) * 0.35 + (low - 0.5) * 0.12, 0, 0.35))
    col = col * (1.0 + (fine * 0.018 + grain(n, 45, 0.01))[..., None])
    # a few foxing specks
    rng = np.random.default_rng(46)
    for _ in range(90):
        cx, cy = rng.integers(0, n), rng.integers(0, n)
        r = rng.integers(2, 7)
        y0, y1 = max(0, cy - r * 2), min(n, cy + r * 2)
        x0, x1 = max(0, cx - r * 2), min(n, cx + r * 2)
        yy, xx = np.ogrid[y0:y1, x0:x1]
        d = ((xx - cx) ** 2 + (yy - cy) ** 2) / float(r * r)
        mask = np.exp(-d * 2.0) * rng.uniform(0.05, 0.16)
        col[y0:y1, x0:x1] = mix(col[y0:y1, x0:x1], hex_rgb("#a98858"), mask)
    save_rgb("paper_base.png", col)
    h = 0.5 + fiber * 0.12 + fine * 0.05 + fx * 0.08
    normal_map("paper_nrm.png", h, 1.6)


def gen_parchment():
    n = S
    u, v = grid(n)
    cloud = fft_noise(n, 2.4, 51, 0.09)
    mid = fft_noise(n, 1.5, 52, 0.25)
    fine = fft_noise(n, 0.4, 53, 0.5)
    edge = np.minimum(np.minimum(u, 1.0 - u), np.minimum(v, 1.0 - v))
    burn = np.clip(1.0 - edge / 0.11, 0.0, 1.0) ** 1.6
    t = np.clip(0.46 + cloud * 0.20 + mid * 0.10, 0, 1)
    col = mix(hex_rgb("#b98c4f"), hex_rgb("#efd6a2"), t)
    col = mix(col, hex_rgb("#7c5327"), np.clip(burn * 0.85 + (cloud - 0.5) * 0.35, 0, 0.9) * 0.55)
    col = mix(col, hex_rgb("#f8e8c2"), np.clip(mid * 0.12 + 0.08, 0, 0.2))
    # faint crease lines
    crease = np.exp(-((np.sin(2 * np.pi * (u * 3.0 + cloud * 0.15)) * 0.5 + 0.5) ** 12) * 40.0)
    crease += np.exp(-((np.sin(2 * np.pi * (v * 2.0 + mid * 0.12)) * 0.5 + 0.5) ** 12) * 40.0)
    col = mix(col, hex_rgb("#8d6738"), np.clip(crease * 0.3, 0, 0.35))
    col = col * (1.0 + (fine * 0.02 + grain(n, 54, 0.01))[..., None])
    save_rgb("parchment_base.png", col)
    h = 0.5 + cloud * 0.14 + mid * 0.12 + fine * 0.04 - crease * 0.10
    normal_map("parchment_nrm.png", h, 2.2)


def gen_leather():
    n = S
    u, v = grid(n)
    low = fft_noise(n, 2.0, 61, 0.12)
    # pebbled leather: ridges from absolute noise
    a = np.abs(fft_noise(n, 1.15, 62, 0.35))
    b = np.abs(fft_noise(n, 0.8, 63, 0.5))
    pebble = np.clip(1.0 - a * 1.5, 0.0, 1.0) ** 1.8
    creases = np.clip(1.0 - b * 1.8, 0.0, 1.0) ** 2.2
    t = np.clip(0.42 + low * 0.18 + pebble * 0.22 - creases * 0.22, 0, 1)
    col = mix(hex_rgb("#3c1c10"), hex_rgb("#8a4b2b"), t)
    col = mix(col, hex_rgb("#b06a3f"), np.clip(pebble * 0.25 + low * 0.08, 0, 0.25))
    col *= (1.0 + (grain(n, 64, 0.018))[..., None])
    save_rgb("leather_base.png", col)
    h = 0.45 + pebble * 0.32 - creases * 0.25 + low * 0.06
    normal_map("leather_nrm.png", h, 3.6)
    rough = 0.42 + pebble * 0.20 + creases * 0.16 + low * 0.05 + grain(n, 65, 0.025)
    save_gray("leather_rgh.png", rough)


def draw_filigree(size, seed=1):
    """Symmetric gold filigree mask for embossed book covers (0..1)."""
    img = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(img)
    c = size // 2
    gold = 255
    # outer frame
    m = int(size * 0.075)
    d.rectangle([m, m, size - m, size - m], outline=gold, width=max(4, size // 190))
    m2 = int(size * 0.095)
    d.rectangle([m2, m2, size - m2, size - m2], outline=gold, width=max(2, size // 420))
    # corner flourishes
    for sx, sy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
        ox = m + 26 if sx > 0 else size - m - 26
        oy = m + 26 if sy > 0 else size - m - 26
        for r in range(int(size * 0.045), int(size * 0.20), max(6, size // 190)):
            box = [ox - r, oy - r, ox + r, oy + r]
            start = 0 if (sx > 0 and sy > 0) else (90 if (sx > 0) else (270 if sy > 0 else 180))
            d.arc(box, start=start, end=start + 90, fill=gold, width=max(3, size // 300))
        d.ellipse([ox - size * 0.022, oy - size * 0.022, ox + size * 0.022, oy + size * 0.022], outline=gold, width=max(3, size // 260))
        d.ellipse([ox - size * 0.008, oy - size * 0.008, ox + size * 0.008, oy + size * 0.008], fill=gold)
    # central medallion: rings + 8-point star + radial petals
    for r, w in ((0.27, 10), (0.235, 5), (0.165, 4), (0.115, 8)):
        rr = int(size * r)
        d.ellipse([c - rr, c - rr, c + rr, c + rr], outline=gold, width=max(2, w * size // 2048))
    for k in range(16):
        ang = 2 * math.pi * k / 16
        r0 = size * 0.12
        r1 = size * (0.215 if k % 2 == 0 else 0.185)
        x0, y0 = c + math.cos(ang) * r0, c + math.sin(ang) * r0
        x1, y1 = c + math.cos(ang) * r1, c + math.sin(ang) * r1
        d.line([x0, y0, x1, y1], fill=gold, width=max(4, size // 220))
        if k % 2 == 0:
            px, py = c + math.cos(ang + 0.32) * size * 0.145, c + math.sin(ang + 0.32) * size * 0.145
            d.ellipse([px - 8, py - 8, px + 8, py + 8], fill=gold)
    # 8-point star
    pts = []
    for k in range(16):
        ang = 2 * math.pi * k / 16 - math.pi / 2
        rr = size * (0.125 if k % 2 == 0 else 0.04)
        pts.append((c + math.cos(ang) * rr, c + math.sin(ang) * rr))
    d.polygon(pts, fill=gold)
    d.ellipse([c - size * 0.022, c - size * 0.022, c + size * 0.022, c + size * 0.022], fill=0)
    # four decorative knots top/bottom/left/right
    for ang in (0, 90, 180, 270):
        a = math.radians(ang)
        cx, cy = c + math.cos(a) * size * 0.34, c + math.sin(a) * size * 0.34
        rr = size * 0.032
        d.ellipse([cx - rr, cy - rr, cx + rr, cy + rr], outline=gold, width=max(3, size // 280))
        d.ellipse([cx - rr * 0.45, cy - rr * 0.45, cx + rr * 0.45, cy + rr * 0.45], fill=gold)
    img = img.filter(ImageFilter.GaussianBlur(0.6))
    return np.asarray(img, dtype=np.float32) / 255.0


def gen_book_cover():
    n = S
    mask = draw_filigree(n)
    low = fft_noise(n, 2.0, 71, 0.14)
    grain_n = np.abs(fft_noise(n, 1.1, 72, 0.4))
    base = mix(hex_rgb("#0d2838"), hex_rgb("#1d5068"), np.clip(0.45 + low * 0.2 + grain_n * 0.10, 0, 1))
    base *= (1.0 + grain(n, 73, 0.02))[..., None]
    gold = mix(hex_rgb("#b98635"), hex_rgb("#ffe19a"), np.clip(0.45 + low * 0.3 + grain(n, 74, 0.04), 0, 1))
    col = base * (1.0 - mask[..., None]) + gold * mask[..., None]
    save_rgb("book_cover_base.png", col)
    h = mask * 0.55 + low * 0.06 + grain_n * 0.08 + grain(n, 75, 0.02)
    normal_map("book_cover_nrm.png", h, 3.0)


def gen_rock():
    n = S
    u, v = grid(n)
    low = fft_noise(n, 2.1, 81, 0.1)
    mid = fft_noise(n, 1.35, 82, 0.3)
    fine = fft_noise(n, 0.5, 83, 0.5)
    crack_a = np.abs(fft_noise(n, 1.15, 84, 0.32))
    crack_b = np.abs(fft_noise(n, 0.85, 85, 0.45))
    cracks = np.clip(1.0 - crack_a * 2.4, 0.0, 1.0) ** 2.4 + np.clip(1.0 - crack_b * 3.0, 0.0, 1.0) ** 3.0 * 0.5
    strata = np.sin(2 * np.pi * (v * 10.0 + low * 1.4)) * 0.5 + 0.5
    t = np.clip(0.42 + low * 0.18 + mid * 0.10 + strata * 0.10 - cracks * 0.25, 0, 1)
    col = mix(hex_rgb("#141b2b"), hex_rgb("#3a4d6e"), t)
    col = mix(col, hex_rgb("#7c624a"), np.clip((strata - 0.72) * 1.2 + low * 0.08, 0, 0.28))
    col = mix(col, hex_rgb("#0b1018"), np.clip(cracks * 0.65, 0, 0.7))
    col = mix(col, hex_rgb("#6c84a8"), np.clip(fine * 0.06 + 0.03, 0, 0.12) * (1 - cracks))
    col *= (1.0 + grain(n, 86, 0.015))[..., None]
    save_rgb("rock_base.png", col)
    h = 0.5 + low * 0.22 + mid * 0.12 + strata * 0.10 + fine * 0.04 - cracks * 0.34
    normal_map("rock_nrm.png", h, 3.6)
    rough = 0.74 + mid * 0.08 - fine * 0.04 + cracks * 0.10 + grain(n, 87, 0.025)
    save_gray("rock_rgh.png", rough)


def gen_grass():
    n = S
    u, v = grid(n)
    low = fft_noise(n, 2.0, 91, 0.12)
    mid = fft_noise(n, 1.2, 92, 0.35)
    fine = fft_noise(n, 0.35, 93, 0.5)
    # blade-like periodic strokes via high-freq ridged noise
    blades = np.clip(1.0 - np.abs(fft_noise(n, 0.85, 94, 0.45)) * 2.2, 0, 1) ** 2.0
    t = np.clip(0.40 + low * 0.20 + mid * 0.10 + blades * 0.20, 0, 1)
    col = mix(hex_rgb("#143821"), hex_rgb("#3f8a45"), t)
    col = mix(col, hex_rgb("#86b954"), np.clip(blades * 0.35 + low * 0.06, 0, 0.42))
    col = mix(col, hex_rgb("#0c2418"), np.clip(-low * 0.35, 0, 0.35))
    # tiny flower flecks
    rng = np.random.default_rng(95)
    for _ in range(150):
        cx, cy = rng.integers(0, n), rng.integers(0, n)
        r = rng.integers(2, 5)
        y0, y1 = max(0, cy - r), min(n, cy + r + 1)
        x0, x1 = max(0, cx - r), min(n, cx + r + 1)
        yy, xx = np.ogrid[y0:y1, x0:x1]
        mask = ((xx - cx) ** 2 + (yy - cy) ** 2 <= r * r).astype(np.float32) * rng.uniform(0.5, 0.9)
        fc = hex_rgb("#f2e3a2") if rng.random() < 0.65 else hex_rgb("#e8a2b8")
        col[y0:y1, x0:x1] = mix(col[y0:y1, x0:x1], fc, mask)
    col *= (1.0 + (fine * 0.03 + grain(n, 96, 0.015))[..., None])
    save_rgb("grass_base.png", col)
    h = 0.45 + blades * 0.30 + mid * 0.12 + low * 0.10 + fine * 0.05
    normal_map("grass_nrm.png", h, 3.2)


def gen_brass():
    n = S
    u, v = grid(n)
    low = fft_noise(n, 2.0, 101, 0.12)
    brushed = fft_noise(n, 0.65, 102, 0.5)
    # stretch horizontally: periodic pattern along U
    streak = np.sin(2 * np.pi * (v * 36.0 + low * 0.5)) * 0.5 + 0.5
    patina_n = fft_noise(n, 1.6, 103, 0.2)
    patina = np.clip((patina_n - 0.35) * 0.8, 0, 0.4)
    t = np.clip(0.55 + low * 0.12 + streak * 0.08, 0, 1)
    col = mix(hex_rgb("#8a5e21"), hex_rgb("#e5b458"), t)
    col = mix(col, hex_rgb("#fff0b8"), np.clip(streak * 0.22 + low * 0.10, 0, 0.35))
    col = mix(col, hex_rgb("#4e5a38"), patina * 0.55)
    col *= (1.0 + (brushed * 0.035 + grain(n, 104, 0.015))[..., None])
    save_rgb("brass_base.png", col)
    h = 0.5 + streak * 0.10 + brushed * 0.06 + low * 0.05
    normal_map("brass_nrm.png", h, 1.7)
    rough = 0.26 + patina * 0.30 + streak * 0.06 + brushed * 0.03 + grain(n, 105, 0.02)
    save_gray("brass_rgh.png", rough)


def gen_fabric():
    n = S
    u, v = grid(n)
    low = fft_noise(n, 2.0, 111, 0.12)
    weave_u = np.sin(2 * np.pi * u * 110.0) * 0.5 + 0.5
    weave_v = np.sin(2 * np.pi * v * 110.0) * 0.5 + 0.5
    checker = (np.sin(2 * np.pi * u * 55.0) * np.sin(2 * np.pi * v * 55.0)) * 0.5 + 0.5
    weave = np.clip(weave_u * weave_v * 0.7 + checker * 0.3, 0, 1)
    t = np.clip(0.42 + low * 0.18 + weave * 0.18, 0, 1)
    col = mix(hex_rgb("#5c141d"), hex_rgb("#b43a42"), t)
    col = mix(col, hex_rgb("#e06a65"), np.clip(weave * 0.22, 0, 0.25))
    col *= (1.0 + grain(n, 112, 0.015))[..., None]
    save_rgb("fabric_base.png", col)
    h = 0.45 + weave * 0.26 + low * 0.08
    normal_map("fabric_nrm.png", h, 2.4)


def gen_fur():
    n = S
    u, v = grid(n)
    low = fft_noise(n, 2.0, 121, 0.12)
    mid = fft_noise(n, 1.15, 122, 0.35)
    fine = fft_noise(n, 0.35, 123, 0.5)
    # tabby stripes: wavy bands varying mostly along U (wrapped around body U)
    warp = u * 6.0 + np.sin(v * 2 * np.pi * 2.0) * 0.18 + low * 0.35
    stripes = np.clip(1.0 - np.abs(np.sin(warp * np.pi)) * 2.2, 0.0, 1.0) ** 1.4
    strands = np.clip(1.0 - np.abs(fft_noise(n, 0.7, 124, 0.5)) * 2.2, 0, 1) ** 1.6
    t = np.clip(0.58 - stripes * 0.42 + mid * 0.10 + strands * 0.12, 0, 1)
    col = mix(hex_rgb("#9a4a18"), hex_rgb("#f0a552"), t)
    col = mix(col, hex_rgb("#ffe1ae"), np.clip(strands * 0.28 + fine * 0.05, 0, 0.35))
    col = mix(col, hex_rgb("#5e2a0d"), np.clip(stripes * 0.40, 0, 0.5))
    col *= (1.0 + grain(n, 125, 0.018))[..., None]
    save_rgb("fur_base.png", col)
    h = 0.45 + strands * 0.26 + mid * 0.10 - stripes * 0.08 + fine * 0.05
    normal_map("fur_nrm.png", h, 3.0)


def gen_ceramic():
    n = S
    u, v = grid(n)
    low = fft_noise(n, 2.0, 131, 0.1)
    fine = fft_noise(n, 0.4, 132, 0.5)
    t = np.clip(0.55 + low * 0.10 + fine * 0.05, 0, 1)
    col = mix(hex_rgb("#cfc5b2"), hex_rgb("#f3ecdc"), t)
    # speckles (iron spots)
    rng = np.random.default_rng(133)
    for _ in range(320):
        cx, cy = rng.integers(0, n), rng.integers(0, n)
        r = rng.integers(1, 4)
        y0, y1 = max(0, cy - r), min(n, cy + r + 1)
        x0, x1 = max(0, cx - r), min(n, cx + r + 1)
        yy, xx = np.ogrid[y0:y1, x0:x1]
        mask = ((xx - cx) ** 2 + (yy - cy) ** 2 <= r * r).astype(np.float32) * rng.uniform(0.25, 0.55)
        col[y0:y1, x0:x1] = mix(col[y0:y1, x0:x1], hex_rgb("#7d6a55"), mask)
    col *= (1.0 + grain(n, 134, 0.012))[..., None]
    save_rgb("ceramic_base.png", col)
    rough = 0.12 + low * 0.05 + fine * 0.02 + grain(n, 135, 0.015)
    save_gray("ceramic_rgh.png", rough)


def gen_marble():
    n = S
    u, v = grid(n)
    low = fft_noise(n, 2.2, 141, 0.1)
    fine = fft_noise(n, 0.5, 142, 0.5)
    veins_a = np.abs(fft_noise(n, 1.25, 143, 0.3))
    veins_b = np.abs(fft_noise(n, 0.95, 144, 0.45))
    v1 = np.clip(1.0 - veins_a * 3.4, 0.0, 1.0) ** 2.2
    v2 = np.clip(1.0 - veins_b * 4.2, 0.0, 1.0) ** 2.6
    t = np.clip(0.45 + low * 0.20 + v1 * 0.25, 0, 1)
    col = mix(hex_rgb("#0e1c33"), hex_rgb("#3c5f96"), t)
    col = mix(col, hex_rgb("#dbe8fb"), np.clip(v1 * 0.65 + v2 * 0.35, 0, 0.8))
    col = mix(col, hex_rgb("#c79a52"), np.clip(v2 * 0.25 + (low - 0.5) * 0.12, 0, 0.3))
    col *= (1.0 + (fine * 0.025 + grain(n, 145, 0.012))[..., None])
    save_rgb("marble_base.png", col)
    h = 0.5 + low * 0.10 + v1 * 0.12 + fine * 0.04
    normal_map("marble_nrm.png", h, 1.8)


def gen_starmap():
    n = S
    # painted background
    low = fft_noise(n, 2.2, 151, 0.1)
    fine = fft_noise(n, 0.45, 152, 0.5)
    bg = mix(hex_rgb("#060c1d"), hex_rgb("#15264c"), np.clip(0.42 + low * 0.25, 0, 1))
    bg = mix(bg, hex_rgb("#33204e"), np.clip(fft_noise(n, 1.8, 153, 0.15) * 0.16 + 0.04, 0, 0.22))
    bg *= (1.0 + (fine * 0.03 + grain(n, 154, 0.015))[..., None])
    img = Image.fromarray((np.clip(bg, 0, 1) * 255).astype(np.uint8), "RGB")
    d = ImageDraw.Draw(img, "RGBA")
    gold = (224, 180, 92, 215)
    pale = (244, 224, 170, 160)
    c = n // 2
    # outer rings
    for r, w in ((0.45, 7), (0.43, 3), (0.33, 5), (0.31, 2), (0.18, 4), (0.16, 2)):
        rr = int(n * r)
        d.ellipse([c - rr, c - rr, c + rr, c + rr], outline=gold, width=w)
    # tick marks around outer ring
    for k in range(96):
        a = 2 * math.pi * k / 96
        r0 = n * (0.395 if k % 4 == 0 else 0.415)
        r1 = n * 0.43
        d.line([c + math.cos(a) * r0, c + math.sin(a) * r0, c + math.cos(a) * r1, c + math.sin(a) * r1],
               fill=gold, width=4 if k % 4 == 0 else 2)
    # radial constellations: nodes + connecting lines
    rng = np.random.default_rng(155)
    for ring_i, (rmin, rmax, count) in enumerate(((0.19, 0.30, 5), (0.34, 0.42, 8))):
        for j in range(count):
            angle = 2 * math.pi * (j + rng.uniform(-0.2, 0.2)) / count
            pts = []
            for p in range(5):
                rr = n * rng.uniform(rmin, rmax)
                aa = angle + rng.uniform(-0.16, 0.16)
                pts.append((c + math.cos(aa) * rr, c + math.sin(aa) * rr))
            d.line(pts, fill=pale, width=2)
            for (x, y) in pts:
                rr = rng.uniform(4, 10)
                d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=(255, 232, 170, 230))
    # central compass rose / sun
    for k in range(16):
        a = 2 * math.pi * k / 16
        r_in = n * 0.055
        r_out = n * (0.15 if k % 2 == 0 else 0.105)
        p1 = (c + math.cos(a - 0.09) * r_in, c + math.sin(a - 0.09) * r_in)
        p2 = (c + math.cos(a) * r_out, c + math.sin(a) * r_out)
        p3 = (c + math.cos(a + 0.09) * r_in, c + math.sin(a + 0.09) * r_in)
        d.polygon([p1, p2, p3], fill=(238, 196, 105, 175 if k % 2 == 0 else 110), outline=gold)
    # scattered stars
    for _ in range(700):
        x, y = rng.integers(0, n), rng.integers(0, n)
        rr = rng.uniform(0.8, 3.2)
        alpha = int(rng.uniform(80, 230))
        d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=(240, 225, 190, alpha))
    # corner ornaments
    rng2 = np.random.default_rng(156)
    for sx, sy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
        ox = 70 if sx > 0 else n - 70
        oy = 70 if sy > 0 else n - 70
        for r in range(40, 160, 22):
            start = 0 if (sx > 0 and sy > 0) else (90 if sx > 0 else (270 if sy > 0 else 180))
            d.arc([ox - r, oy - r, ox + r, oy + r], start=start, end=start + 90, fill=gold, width=3)
    # pseudo script lines around center vertical areas
    for block in range(6):
        x0 = int(n * (0.04 + 0.065 * (block % 2)))
        y0 = int(n * (0.16 + block * 0.12))
        for ln in range(7):
            yy = y0 + ln * 16
            pts = []
            cyc = 0
            xx = x0
            while xx < x0 + 300 and xx < n * 0.24:
                step = int(rng2.uniform(7, 15))
                pts.append((xx, yy + int(rng2.normal(0, 2.5))))
                xx += step
            if len(pts) > 2:
                d.line(pts, fill=(230, 208, 165, 150), width=2)
    # vignette
    arr = np.asarray(img, dtype=np.float32) / 255.0
    u, v = grid(n)
    r = np.sqrt((u - 0.5) ** 2 + (v - 0.5) ** 2)
    vig = np.clip(1.0 - (r - 0.38) * 1.4, 0.35, 1.0)[..., None]
    arr *= vig
    save_rgb("starmap_base.png", arr)


def gen_iron():
    n = S
    low = fft_noise(n, 2.0, 161, 0.12)
    fine = fft_noise(n, 0.5, 162, 0.5)
    hammer = np.abs(fft_noise(n, 1.15, 163, 0.25))
    dents = np.clip(hammer * 0.8, 0, 0.5)
    col = mix(hex_rgb("#101319"), hex_rgb("#3b414d"), np.clip(0.42 + low * 0.2 + dents * 0.15, 0, 1))
    col = mix(col, hex_rgb("#6a4a2a"), np.clip(fft_noise(n, 1.7, 164, 0.15) * 0.1 + 0.04, 0, 0.16))
    col *= (1.0 + (fine * 0.025 + grain(n, 165, 0.015))[..., None])
    save_rgb("iron_base.png", col)
    rough = 0.48 + dents * 0.25 + low * 0.06 + grain(n, 166, 0.02)
    save_gray("iron_rgh.png", rough)


def gen_crystal_glow():
    n = 1024
    u, v = grid(n)
    cloud = fft_noise(n, 1.9, 171, 0.16)
    streaks = np.clip(1.0 - np.abs(fft_noise(n, 0.9, 172, 0.45)) * 2.4, 0, 1) ** 2.0
    t = np.clip(0.35 + cloud * 0.22 + streaks * 0.35 + (1.0 - v) * 0.18, 0, 1)
    col = mix(hex_rgb("#0b4f78"), hex_rgb("#62f2ff"), t)
    col = mix(col, hex_rgb("#f2ffff"), np.clip(streaks * 0.45 + cloud * 0.1, 0, 0.6))
    save_rgb("crystal_glow.png", col)


def main():
    jobs = [
        ("deck_wood", gen_deck_wood),
        ("dark_wood", gen_dark_wood),
        ("paper", gen_paper),
        ("parchment", gen_parchment),
        ("leather", gen_leather),
        ("book_cover", gen_book_cover),
        ("rock", gen_rock),
        ("grass", gen_grass),
        ("brass", gen_brass),
        ("fabric", gen_fabric),
        ("fur", gen_fur),
        ("ceramic", gen_ceramic),
        ("marble", gen_marble),
        ("starmap", gen_starmap),
        ("iron", gen_iron),
        ("crystal_glow", gen_crystal_glow),
    ]
    total = 0
    for name, fn in jobs:
        fn()
        sizes = [os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT) if f.startswith(name + "_")]
        total += sum(sizes)
        print(f"[tex] {name}: {sum(sizes)/1e6:.1f} MB across {len(sizes)} maps")
    print(f"[tex] TOTAL {total/1e6:.1f} MB -> {OUT}")


if __name__ == "__main__":
    main()