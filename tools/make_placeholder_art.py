#!/usr/bin/env python3
"""Flat placeholder PNGs for assets/art/. Replace the files; keep the names."""

from __future__ import annotations

import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "assets" / "art"


def chunk(tag: bytes, data: bytes) -> bytes:
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)


def write_png(path: Path, w: int, h: int, pixels: bytes) -> None:
    # Never clobber a file that is already there. Real art shares these paths.
    if path.exists():
        return
    raw = b"".join(b"\x00" + pixels[y * w * 4 : (y + 1) * w * 4] for y in range(h))
    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    data = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)


def blank(w: int, h: int, rgba: tuple[int, int, int, int]) -> bytearray:
    px = bytearray(w * h * 4)
    for i in range(0, len(px), 4):
        px[i : i + 4] = bytes(rgba)
    return px


def put(px: bytearray, w: int, x: int, y: int, h: int, rgba: tuple[int, int, int, int]) -> None:
    if x < 0 or y < 0 or x >= w or y >= h:
        return
    i = (y * w + x) * 4
    px[i : i + 4] = bytes(rgba)


def fill_rect(px: bytearray, w: int, h: int, x0: int, y0: int, x1: int, y1: int, rgba: tuple[int, int, int, int]) -> None:
    for y in range(max(y0, 0), min(y1, h)):
        for x in range(max(x0, 0), min(x1, w)):
            put(px, w, x, y, h, rgba)


def fill_circle(px: bytearray, w: int, h: int, cx: int, cy: int, r: int, rgba: tuple[int, int, int, int]) -> None:
    rr = r * r
    for y in range(cy - r, cy + r + 1):
        for x in range(cx - r, cx + r + 1):
            if (x - cx) * (x - cx) + (y - cy) * (y - cy) <= rr:
                put(px, w, x, y, h, rgba)


def portrait(path: Path, shirt: tuple[int, int, int], skin: tuple[int, int, int], bg: tuple[int, int, int]) -> None:
    w = h = 256
    px = blank(w, h, bg + (255,))
    fill_rect(px, w, h, 0, 168, 256, 256, shirt + (255,))
    fill_circle(px, w, h, 128, 108, 52, skin + (255,))
    fill_circle(px, w, h, 108, 104, 5, (40, 44, 52, 255))
    fill_circle(px, w, h, 148, 104, 5, (40, 44, 52, 255))
    fill_rect(px, w, h, 112, 128, 144, 134, (150, 90, 90, 255))
    write_png(path, w, h, bytes(px))


def icon(path: Path, rgb: tuple[int, int, int], mark: str) -> None:
    w = h = 64
    px = blank(w, h, (18, 24, 32, 0))
    fill_rect(px, w, h, 6, 6, 58, 58, rgb + (255,))
    if mark == "phone":
        fill_rect(px, w, h, 22, 14, 42, 50, (18, 24, 32, 255))
        fill_rect(px, w, h, 26, 18, 38, 40, rgb + (255,))
    elif mark == "stress":
        fill_rect(px, w, h, 14, 30, 50, 40, (18, 24, 32, 255))
        fill_rect(px, w, h, 14, 30, 36, 40, (217, 76, 76, 255))
    elif mark == "kb":
        fill_rect(px, w, h, 16, 16, 48, 48, (18, 24, 32, 255))
        fill_rect(px, w, h, 20, 22, 44, 26, (230, 237, 242, 255))
        fill_rect(px, w, h, 20, 30, 40, 34, (230, 237, 242, 255))
    elif mark == "hold":
        fill_rect(px, w, h, 18, 16, 28, 48, (18, 24, 32, 255))
        fill_rect(px, w, h, 36, 16, 46, 48, (18, 24, 32, 255))
    write_png(path, w, h, bytes(px))


def bin_card(path: Path, rgb: tuple[int, int, int]) -> None:
    w = h = 128
    px = blank(w, h, (22, 30, 40, 255))
    fill_rect(px, w, h, 16, 16, 112, 112, rgb + (255,))
    fill_rect(px, w, h, 32, 36, 96, 48, (18, 24, 32, 255))
    fill_rect(px, w, h, 32, 58, 84, 68, (18, 24, 32, 255))
    fill_rect(px, w, h, 32, 78, 72, 88, (18, 24, 32, 255))
    write_png(path, w, h, bytes(px))


def background(path: Path) -> None:
    w, h = 1280, 720
    px = blank(w, h, (18, 26, 36, 255))
    fill_rect(px, w, h, 0, 0, w, 300, (22, 34, 48, 255))
    fill_rect(px, w, h, 0, 300, w, 360, (36, 56, 68, 255))
    fill_rect(px, w, h, 0, 460, w, h, (42, 36, 28, 255))
    # Two monitor slabs so the desk reads before real art arrives.
    fill_rect(px, w, h, 180, 120, 520, 340, (12, 18, 26, 255))
    fill_rect(px, w, h, 196, 136, 504, 308, (48, 92, 96, 255))
    fill_rect(px, w, h, 700, 110, 1100, 350, (12, 18, 26, 255))
    fill_rect(px, w, h, 716, 126, 1084, 318, (32, 48, 64, 255))
    write_png(path, w, h, bytes(px))


def main() -> None:
    # Real art lives in assets/art/. This only fills files that are still absent
    # (the 64px softphone icons and the hold-bin cards).
    people = {
        "morgan_ellery": ((47, 111, 98), (214, 176, 150), (24, 40, 44)),
        "priya_raman": ((138, 106, 50), (196, 150, 124), (36, 32, 24)),
        "sam_okonkwo": ((47, 111, 98), (150, 104, 72), (20, 36, 34)),
        "jordan_hale": ((138, 106, 50), (214, 176, 150), (40, 32, 22)),
        "alex_nguyen": ((47, 111, 98), (186, 146, 120), (22, 34, 40)),
        "riley_cho": ((138, 61, 61), (196, 150, 124), (40, 22, 24)),
        "casey_brooks": ((138, 106, 50), (214, 176, 150), (36, 28, 32)),
        "devon_park": ((47, 111, 98), (176, 140, 116), (20, 32, 36)),
        "harper_quinn": ((138, 61, 61), (150, 104, 72), (42, 20, 22)),
        "quinn_vasquez": ((138, 61, 61), (186, 146, 120), (36, 18, 22)),
    }
    for name, colors in people.items():
        portrait(ROOT / "portraits" / f"{name}.png", *colors)
    background(ROOT / "bg_office_desk.png")
    icon(ROOT / "icons" / "icon_phone.png", (61, 186, 156), "phone")
    icon(ROOT / "icons" / "icon_stress.png", (224, 160, 48), "stress")
    icon(ROOT / "icons" / "icon_kb.png", (61, 186, 156), "kb")
    icon(ROOT / "icons" / "icon_hold.png", (224, 160, 48), "hold")
    bin_card(ROOT / "minigame" / "bin_spam.png", (217, 76, 76))
    bin_card(ROOT / "minigame" / "bin_todo.png", (61, 186, 156))
    bin_card(ROOT / "minigame" / "bin_escalate.png", (224, 160, 48))
    hold = blank(960, 540, (16, 22, 30, 255))
    fill_rect(hold, 960, 540, 40, 40, 920, 500, (22, 30, 40, 255))
    write_png(ROOT / "minigame" / "bg_hold.png", 960, 540, bytes(hold))
    print("Wrote placeholder art under", ROOT)


if __name__ == "__main__":
    main()
