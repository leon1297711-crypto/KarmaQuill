#!/usr/bin/env python3
"""R20: procedural seamless ambient loop for the painted five-gates town (rain + harbour low rumble).

Generates `assets/audio/town_rain_loop.wav` (8.0 s, 32 kHz, mono, 16-bit). The noise is synthesised in the
frequency domain on a circular buffer, so the loop point is mathematically seamless (no click at wrap).
All original synthesis — no external samples. Fixed seed for reproducibility.
"""
from __future__ import annotations

import math
import wave
from pathlib import Path

import numpy as np

SR = 32000
DUR = 8.0
N = int(SR * DUR)
SEED = 20261226
OUT = Path(__file__).resolve().parent.parent / "assets" / "audio" / "town_rain_loop.wav"


def band_noise(mag_fn, rng: np.random.Generator) -> np.ndarray:
    freqs = np.fft.rfftfreq(N, 1.0 / SR)
    mag = mag_fn(freqs)
    phase = rng.uniform(0.0, 2.0 * math.pi, size=freqs.shape[0])
    spec = mag * np.exp(1j * phase)
    spec[0] = 0.0
    sig = np.fft.irfft(spec, n=N)
    peak = float(np.max(np.abs(sig))) or 1.0
    return sig / peak


def main() -> None:
    rng = np.random.default_rng(SEED)
    t = np.arange(N, dtype=np.float64) / SR

    # 1) Fine rain hiss: band-limited (~700 Hz - 6.5 kHz) with a gentle tilt towards mid frequencies.
    def rain_mag(f: np.ndarray) -> np.ndarray:
        lo = np.clip((f - 600.0) / 900.0, 0.0, 1.0)
        hi = np.clip((7200.0 - f) / 2600.0, 0.0, 1.0)
        tilt = 1.0 / np.sqrt(np.maximum(f, 200.0) / 1000.0)
        return lo * hi * tilt

    rain = band_noise(rain_mag, rng)

    # 2) Coarser drizzle wash: slower swells of mid-band noise.
    def wash_mag(f: np.ndarray) -> np.ndarray:
        c = (f - 1800.0) / 1400.0
        return np.exp(-0.5 * c * c) + 0.35 * np.exp(-0.5 * ((f - 4200.0) / 1800.0) ** 2)

    wash = band_noise(wash_mag, rng)

    # 3) Harbour low rumble (distant surf / fog horn breath) below ~220 Hz.
    def rumble_mag(f: np.ndarray) -> np.ndarray:
        lo = np.clip((f - 28.0) / 30.0, 0.0, 1.0)
        hi = np.clip((230.0 - f) / 140.0, 0.0, 1.0)
        return lo * hi / np.maximum(f, 40.0) ** 0.6

    rumble = band_noise(rumble_mag, rng)

    # Circular LFOs (integer cycles over the loop → seamless).
    swell_a = 0.84 + 0.16 * np.sin(2.0 * math.pi * 1.0 * t + 0.7)      # 0.125 Hz
    swell_b = 0.80 + 0.20 * np.sin(2.0 * math.pi * 3.0 * t + 2.1)      # 0.375 Hz
    swell_c = 0.78 + 0.22 * np.sin(2.0 * math.pi * 4.0 * t + 4.4)      # 0.500 Hz

    mix = rain * 0.50 * swell_a + wash * 0.22 * swell_b + rumble * 0.30 * swell_c

    # 4) Sparse soft window drips (circular decay) so the bed has a little life without rhythm.
    drips = np.zeros(N, dtype=np.float64)
    drip_positions = [0.83, 2.31, 3.72, 5.06, 6.48, 7.39]
    for i, start_s in enumerate(drip_positions):
        start = int(start_s * SR) % N
        length = int(0.085 * SR)
        idx = (start + np.arange(length)) % N
        dt = np.arange(length) / SR
        freq = 780.0 + 90.0 * ((i * 7) % 5)
        tap = np.sin(2.0 * math.pi * freq * dt) * np.exp(-dt * 46.0) * (0.030 + 0.006 * (i % 3))
        drips[idx] += tap
    mix += drips

    # Soft-clip & normalise to roughly -3 dBFS peak.
    mix = np.tanh(mix * 1.15)
    peak = float(np.max(np.abs(mix))) or 1.0
    mix = mix / peak * 0.70
    pcm = np.clip(mix * 32767.0, -32767, 32767).astype(np.int16)

    OUT.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    rms = float(np.sqrt(np.mean((pcm.astype(np.float64) / 32768.0) ** 2)))
    print(f"[gen_audio_v4] wrote {OUT} frames={N} sr={SR} dur={DUR:.1f}s peak={float(np.max(np.abs(pcm))) / 32768.0:.3f} rms={rms:.4f}")


if __name__ == "__main__":
    main()