#!/usr/bin/env python3
"""Offline speech-to-text helper for Service Desk push-to-talk.

The game writes a WAV under the Godot user directory and runs this file
with whichever Python it found (Windows: py -3, then python, then python3;
Linux and macOS: python3, then python). A path set in Settings wins.

    python3 tools/stt_helper.py CLIP.wav
    python3 tools/stt_helper.py --status

Stdout of a transcription is the transcript and nothing else. Exit 0 means
the text is usable. Exit 3 and the single line STT_UNAVAILABLE means the
recording pipeline worked and no local model is installed. The game keeps
the typed fallback. --status always exits 0 and prints vosk_* / whisper_* lines.

Search order (no network, no paid API):

1. Vosk, if `vosk` imports and a model directory exists.
   Look at $VOSK_MODEL, then tools/models/vosk-model-small-en-us-0.15,
   then tools/models/vosk. Paths are joined with pathlib, so Windows
   backslashes work.
2. whisper.cpp. Binaries are checked in tools/bin, then on PATH:
   whisper-cli, whisper-cli.exe, whisper-cpp, whisper-cpp.exe, main, main.exe.
   The model is $WHISPER_MODEL or tools/models/ggml-base.en.bin.

Setup (optional — typing always works without this):

    pip install vosk
    # Small English model, public zip from alphacephei.com/vosk/models
    # Unpack so this path exists:
    #   tools/models/vosk-model-small-en-us-0.15

Windows (PowerShell), from the repo folder:

    py -m pip install vosk
    # Unzip the model to tools\\models\\vosk-model-small-en-us-0.15

whisper.cpp instead:

    # Build whisper.cpp and put whisper-cli (or whisper-cli.exe) on PATH
    # or in tools/bin, then:
    export WHISPER_MODEL=/path/to/ggml-base.en.bin
"""

from __future__ import annotations

import json
import os
import shutil
import socket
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
        if not path.is_dir():
            continue
        if (path / "conf").exists() or (path / "am").exists() or any(path.iterdir()):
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
    names = (
        "whisper-cli",
        "whisper-cli.exe",
        "whisper-cpp",
        "whisper-cpp.exe",
        "main",
        "main.exe",
    )
    bin_dir = ROOT / "tools" / "bin"
    for name in names:
        candidate = bin_dir / name
        if candidate.is_file():
            return str(candidate)
    for name in names:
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


def report_status() -> int:
    try:
        import vosk  # type: ignore  # noqa: F401

        vosk_import = "yes"
    except Exception:
        vosk_import = "no"
    print(f"vosk_import={vosk_import}")
    print(f"vosk_model={'found' if vosk_model() else 'missing'}")
    print(f"whisper_bin={'found' if whisper_bin() else 'missing'}")
    print(f"whisper_model={'found' if whisper_model() else 'missing'}")
    return 0


def serve(portfile: Path) -> int:
    """Stay up and stream Vosk PartialResult lines over a localhost socket.

    The first thing written to portfile is either "UNAVAILABLE" or "PORT <n>".
    Frames are big-endian length plus payload. A payload of RATE + uint32
    sets the sample rate. A zero length finishes the utterance. 0xFFFFFFFF
    closes the process.
    """
    try:
        from vosk import KaldiRecognizer, Model
    except Exception:
        portfile.write_text("UNAVAILABLE\n", encoding="utf-8")
        return 3
    model_path = vosk_model()
    if model_path is None:
        portfile.write_text("UNAVAILABLE\n", encoding="utf-8")
        return 3
    srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    srv.bind(("127.0.0.1", 0))
    srv.listen(1)
    portfile.write_text("PORT %d\n" % srv.getsockname()[1], encoding="utf-8")
    model = Model(str(model_path))
    srv.settimeout(60)
    try:
        conn, _addr = srv.accept()
    except socket.timeout:
        return 0
    conn.settimeout(0.2)
    rec = None
    rate = 16000
    buf = b""
    while True:
        try:
            chunk = conn.recv(8192)
        except socket.timeout:
            continue
        if not chunk:
            break
        buf += chunk
        while len(buf) >= 4:
            n = int.from_bytes(buf[:4], "big")
            if n == 0xFFFFFFFF:
                conn.close()
                return 0
            if len(buf) < 4 + n:
                break
            payload = buf[4 : 4 + n]
            buf = buf[4 + n :]
            if n == 8 and payload.startswith(b"RATE"):
                rate = max(int.from_bytes(payload[4:8], "big"), 8000)
                rec = KaldiRecognizer(model, rate)
                continue
            if n == 0:
                text = ""
                if rec is not None:
                    text = json.loads(rec.FinalResult()).get("text", "") or ""
                    rec = KaldiRecognizer(model, rate)
                conn.sendall(("FINAL\t%s\n" % text.strip()).encode("utf-8"))
                continue
            if rec is None:
                rec = KaldiRecognizer(model, rate)
            if rec.AcceptWaveform(payload):
                text = json.loads(rec.Result()).get("text", "") or ""
            else:
                text = json.loads(rec.PartialResult()).get("text", "") or ""
            text = text.strip()
            if text:
                conn.sendall(("PARTIAL\t%s\n" % text).encode("utf-8"))
    conn.close()
    return 0


def main(argv: list[str]) -> int:
    if len(argv) == 2 and argv[1] == "--status":
        return report_status()
    if len(argv) == 3 and argv[1] == "--serve":
        return serve(Path(argv[2]))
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
