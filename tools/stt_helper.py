#!/usr/bin/env python3
"""Offline speech-to-text helper for Service Desk push-to-talk.

The game writes a WAV and runs:

    python3 tools/stt_helper.py /path/to/clip.wav

Stdout is the transcript and nothing else. Exit 0 means the text is usable.
Exit 3 and the single line STT_UNAVAILABLE means the recording pipeline worked
and no local model is installed. The game keeps the typed fallback.

Search order (no network, no paid API):

1. Vosk, if `vosk` imports and a model directory exists.
   Look at $VOSK_MODEL, then tools/models/vosk-model-small-en-us-0.15,
   then tools/models/vosk.
2. whisper.cpp on PATH (`whisper-cli`, then `main`) with $WHISPER_MODEL
   or tools/models/ggml-base.en.bin.

Setup (optional — typing always works without this):

    pip install vosk
    # Small English model, public zip from alphacephei.com/vosk/models
    # Unpack so this path exists:
    #   tools/models/vosk-model-small-en-us-0.15

whisper.cpp instead:

    # Build whisper.cpp so `whisper-cli` is on PATH, then:
    export WHISPER_MODEL=/path/to/ggml-base.en.bin
"""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import sys
import wave
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


def fail(reason: str) -> int:
    print("STT_UNAVAILABLE")
    print(reason, file=sys.stderr)
    return 3


def vosk_model() -> Path | None:
    env = os.environ.get("VOSK_MODEL", "").strip()
    candidates = []
    if env:
        candidates.append(Path(env))
    candidates.append(ROOT / "tools" / "models" / "vosk-model-small-en-us-0.15")
    candidates.append(ROOT / "tools" / "models" / "vosk")
    for path in candidates:
        if path.is_dir() and (path / "conf").exists() or (path.is_dir() and (path / "am").exists()):
            return path
        if path.is_dir() and any(path.iterdir()):
            return path
    return None


def try_vosk(wav_path: Path) -> str | None:
    model_path = vosk_model()
    if model_path is None:
        return None
    try:
        from vosk import KaldiRecognizer, Model  # type: ignore
    except Exception:
        return None
    with wave.open(str(wav_path), "rb") as handle:
        rate = handle.getframerate()
        if handle.getnchannels() != 1:
            return None
        model = Model(str(model_path))
        rec = KaldiRecognizer(model, rate)
        rec.SetWords(False)
        while True:
            data = handle.readframes(4000)
            if not data:
                break
            rec.AcceptWaveform(data)
        try:
            payload = json.loads(rec.FinalResult())
        except json.JSONDecodeError:
            return ""
        return str(payload.get("text", "")).strip()


def whisper_bin() -> str | None:
    for name in ("whisper-cli", "whisper-cpp", "main"):
        found = shutil.which(name)
        if found:
            return found
    return None


def whisper_model() -> Path | None:
    env = os.environ.get("WHISPER_MODEL", "").strip()
    if env and Path(env).is_file():
        return Path(env)
    guess = ROOT / "tools" / "models" / "ggml-base.en.bin"
    if guess.is_file():
        return guess
    return None


def try_whisper(wav_path: Path) -> str | None:
    binary = whisper_bin()
    model = whisper_model()
    if binary is None or model is None:
        return None
    proc = subprocess.run(
        [binary, "-m", str(model), "-f", str(wav_path), "-nt", "-np"],
        check=False,
        capture_output=True,
        text=True,
    )
    if proc.returncode != 0:
        return None
    text = (proc.stdout or "").strip()
    lines = [line.strip() for line in text.splitlines() if line.strip()]
    return lines[-1] if lines else ""


def main(argv: list[str]) -> int:
    if len(argv) != 2:
        return fail("usage: stt_helper.py CLIP.wav")
    wav_path = Path(argv[1])
    if not wav_path.is_file():
        return fail("clip not found")
    text = try_vosk(wav_path)
    backend = "vosk"
    if text is None:
        text = try_whisper(wav_path)
        backend = "whisper.cpp"
    if text is None:
        return fail(
            "No Vosk model and no whisper.cpp model. "
            "See tools/stt_helper.py. Typing still works in the game."
        )
    # Transcript only. The game treats any other stdout as the words.
    sys.stdout.write(text.strip() + "\n")
    print(f"backend={backend}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
