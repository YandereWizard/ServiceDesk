#!/usr/bin/env python3
"""Synthesize the softphone ring and the hold-music bed.

Both files are original waveforms written for this game (public domain / CC0).
No sampled recordings and no third-party audio.

  audio/sfx/ring.wav        office double-ring, meant to loop
  audio/sfx/hold_music.wav  band-limited phone-line hold loop
"""

from __future__ import annotations

import wave
from pathlib import Path

import numpy as np


ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "audio" / "sfx"
SR = 22050


def write_wav(path: Path, samples: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = np.clip(samples, -1.0, 1.0)
    ints = (pcm * 32767.0).astype(np.int16)
    with wave.open(str(path), "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(SR)
        handle.writeframes(ints.tobytes())


def envelope(n: int, attack: float, release: float) -> np.ndarray:
    env = np.ones(n, dtype=np.float64)
    a = min(int(attack * SR), n // 4)
    r = min(int(release * SR), n // 4)
    if a > 0:
        env[:a] = np.linspace(0.0, 1.0, a)
    if r > 0:
        env[-r:] = np.linspace(1.0, 0.0, r)
    return env


def ring_cycle() -> np.ndarray:
    """North-American style double ring: 440+480 Hz, quiet, then silence."""

    def burst(duration: float) -> np.ndarray:
        n = int(SR * duration)
        t = np.arange(n, dtype=np.float64) / SR
        tone = np.sin(2 * np.pi * 440.0 * t) + np.sin(2 * np.pi * 480.0 * t)
        # A little 350 Hz warms it toward a handset, not a lab oscillator.
        tone += 0.18 * np.sin(2 * np.pi * 350.0 * t)
        return tone * 0.16 * envelope(n, 0.025, 0.04)

    gap = np.zeros(int(SR * 0.20))
    tail = np.zeros(int(SR * 2.15))
    cycle = np.concatenate([burst(0.42), gap, burst(0.42), tail])
    return cycle


def hold_loop() -> np.ndarray:
    """Eight-second chord loop, then a crude phone-band so it sounds like a line."""
    chords = (
        (48, 55, 60, 64),  # C
        (45, 52, 57, 60),  # Am
        (41, 48, 53, 57),  # F
        (43, 50, 55, 59),  # G
    )
    parts: list[np.ndarray] = []
    for chord in chords:
        n = int(SR * 2.0)
        t = np.arange(n, dtype=np.float64) / SR
        mix = np.zeros(n, dtype=np.float64)
        for midi in chord:
            freq = 440.0 * (2.0 ** ((midi - 69) / 12.0))
            mix += np.sin(2 * np.pi * freq * t) * 0.11
            mix += np.sin(2 * np.pi * freq * 2.0 * t) * 0.025
        mix *= envelope(n, 0.09, 0.09)
        parts.append(mix)
    music = np.concatenate(parts)
    kernel = np.ones(11, dtype=np.float64) / 11.0
    music = np.convolve(music, kernel, mode="same")
    low = np.convolve(music, np.ones(48) / 48.0, mode="same")
    # Pull out the sub-bass so a phone speaker could have made this.
    music = music - 0.62 * low
    rng = np.random.default_rng(7)
    hiss = rng.normal(0.0, 0.01, music.shape[0])
    hiss = np.convolve(hiss, np.ones(5) / 5.0, mode="same")
    music = (music + hiss) * 0.72
    # Ends already sit on the envelope. Nudge the join so a loop has no click.
    join = min(int(0.01 * SR), music.shape[0] // 8)
    fade = np.linspace(0.0, 1.0, join)
    music[:join] *= fade
    music[-join:] *= fade[::-1]
    return music


def main() -> None:
    write_wav(OUT / "ring.wav", ring_cycle())
    write_wav(OUT / "hold_music.wav", hold_loop())
    print(f"Wrote {OUT / 'ring.wav'}")
    print(f"Wrote {OUT / 'hold_music.wav'}")


if __name__ == "__main__":
    main()
