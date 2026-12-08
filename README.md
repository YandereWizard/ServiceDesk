# Service Desk

Workplace comedy helpdesk. Monday and Tuesday on Northwave Floor 2: take the calls, read the KB, don't flatline. Base pay plus a grade bonus goes in the bank. Clocking out carries the bank into the next morning. The retirement number is $3,000,000.

**Design reference:** [THESIS.md](THESIS.md) — pillars, the current slice, and later milestones. Future features follow that document.

**Engine:** Godot 4 · **Current slice (`0.5.0-week`):** Monday (8 calls) and Tuesday (8 harder calls). Scripts stay compatible with **4.1–4.7**. The project hint is 4.3.

## Requirements

- [Godot 4.3+](https://godotengine.org/download) recommended (project hint is `4.3`; scripts stay compatible with **4.1–4.7**)
- Keyboard + mouse
- Optional: webcam / mic. Typing always works. Speech needs a local model (below).
- Optional for VO bake: `espeak-ng` + `ffmpeg`, or Piper / ElevenLabs / OpenAI (dev machine only)

Microphone capture needs `audio/driver/enable_input=true` in `project.godot`. That flag is already set.

## Open & run

1. Install Godot 4 → **Import** this repo’s `project.godot` (open it once so scripts and audio import).
2. Press **F5** (Play).
3. **Clock In — Start Shift**. The HUD names the day. Monday is eight calls: Morgan (password), Sam (printer), Jordan (printer), Alex (VPN), Casey (software), Priya (password), Riley (VPN), Harper (outage). Clocking out banks the day and the next Clock In is Tuesday (Nora, Ines, Lee, Avery, Remy, Omar, Chris the VIP, Sloane).
4. The softphone rings until you **Accept** or **Decline**. The ticket is a question mark until you type the name. A greeting (`Hi, how can I help?` is a full mark) comes first.
5. Type the caller's name. Case, punctuation, and a one-letter slip still match. Two misses and you continue unverified, with a vague cause list.
6. Ask three useful questions (device, error, when it started, what changed, who else is affected). Each relevant answer fills the left panel. An irrelevant one costs patience. After enough answers the real causes unlock. Then pick the diagnosis, do the steps in order (or escalate when the KB says to), and pick a close.
7. Read the grade. The next call waits **15 seconds**. Stress eases a little. **Ready** skips the break.
8. **Hold** (during greet, name, intake, diagnose, or resolve) opens the sorter and starts the hold loop. Correct bins ease stress slowly. The call clock keeps running. The patience bar drains faster on hold, while you sit idle, and after a useless question. At zero the caller can hang up: that call is a D and stress jumps.
9. Finish the queue for the payday screen. Stress at 100 opens the death screen and restarts **this morning**. The bank only changes when you clock out. `user://career.cfg` stores the bank, finished days, and the day index.

Two more variants (Devon, Quinn) are authored but not on Monday's headset. Add their paths in `data/shift_monday.json` to put them in the queue.

### Controls

| Key / control | What it does |
|---------------|----------------|
| Type in the line | Greeting, name, and free-typed questions. Always available. |
| **Hold V** (default) | Push-to-talk. The transcript fills the current field. You still press the button to send it. |
| **Hold Space** | Also push-to-talk, unless a text field is focused (then Space types). Turn this off in Settings. |
| **Esc** | Settings: volumes, mic, push-to-talk key, caller-ID percent, second window. Also on the title screen. |
| **Ready** | Skip the 15-second gap between calls. |
| **Hold** | Put the caller on the sorter. Hold music plays until you return. |

Settings persist in `user://settings.cfg` (master / ring / music / voice, input device, push-to-talk, Python interpreter, caller-ID override). The caller-ID slider defaults to off (`0`). Turning it up shows a number and a likely name on that fraction of calls. You still type the name to confirm, and the portrait stays a question mark until you do.

### Voice input (optional)

Push-to-talk records from `AudioServer.input_device` into `user://stt_last.wav` (the OS user-data path, never a hardcoded `/tmp`). Godot then runs `tools/stt_helper.py`. On Windows it tries `py -3`, then `python`, then `python3`. On Linux and macOS it tries `python3`, then `python`. A full path in Settings overrides that search and is saved as `input/python_path` in `user://settings.cfg`.

With no model, the helper exits 3 and the desk says speech is unavailable. Typing is the fallback. Settings shows **Python found / not found** and **Model found / not found**. **Test voice** listens for two seconds and prints what came back.

Linux or macOS:

```bash
pip install vosk
# put the unpacked model at tools/models/vosk-model-small-en-us-0.15
# or set VOSK_MODEL=/path/to/model

# or whisper.cpp — whisper-cli (or whisper-cli.exe) on PATH or in tools/bin
export WHISPER_MODEL=/path/to/ggml-base.en.bin
```

### Windows (PowerShell)

Install Python from [python.org](https://www.python.org/downloads/windows/) and check **Add python.exe to PATH**. Open PowerShell in the repo folder:

```powershell
py -m pip install vosk
```

Download the small English Vosk model (`vosk-model-small-en-us-0.15`) from [alphacephei.com/vosk/models](https://alphacephei.com/vosk/models), unzip it, and leave the folder at:

```text
tools\models\vosk-model-small-en-us-0.15
```

Reopen Settings. The status line should read Python found and Model found. If `py` is not on PATH, paste the full path to `python.exe` into **Python interpreter**. Whisper.cpp is the other backend: put `whisper-cli.exe` or `main.exe` on PATH or in `tools\bin`, and the model at `tools\models\ggml-base.en.bin` (or set `WHISPER_MODEL`).

The helper tries Vosk first, then whisper.cpp. No audio leaves the machine. No model is bundled in this repo.

See **[PLAYTEST.md](PLAYTEST.md)** for the click-path, voice drop-in, and the second window. Art file names are in **[ART_ASSETS.md](ART_ASSETS.md)**.

### From the command line (optional)

```bash
godot4 --path /path/to/ServiceDesk
```

## What works today vs next

| Feature | Today | Next |
|---------|-------|------|
| Monday (8) and Tuesday (8, lower patience, VIP, email / wifi / badge / fileshare) | ✅ | More days |
| Ring loop and phone-line hold music (`audio/sfx/`, public domain — `data/audio/CREDITS.md`) | ✅ | — |
| Identity hidden until the name matches; caller-ID percent hook, default 0 | ✅ | Tune the percent |
| Intake questions that unlock the real cause list and count in the grade | ✅ | — |
| Patience bar, personality rates, hang-up at 0 | ✅ | — |
| 15s break, countdown, slight stress ease, Ready to skip | ✅ | — |
| Greet → name → intake → diagnose → SOP or escalate → close → S–D | ✅ | — |
| Stress at the top; 100 restarts that morning; bank and day index survive clock-out | ✅ | — |
| Base pay + per-call bonus, end-of-day, progress toward $3M | ✅ | Persist across machines |
| Hold sorter (main window, or the KB window when it is open) | ✅ | — |
| Baked voice from `audio/calls/<voice_dir>/<line_id>.ogg` | ✅ espeak placeholders | Real VO, same paths |
| Missing clip → captions. OS TTS only if `audio/general/text_to_speech` is on | ✅ | — |
| `tts_stop` is not called while that setting is off | ✅ | — |
| Push-to-talk records; offline STT if Vosk or whisper.cpp is installed | ✅ pipeline, model not bundled | Ship a model |
| Settings: mic device, live meter, volume buses, saved to `user://settings.cfg` | ✅ | — |
| Second window KB + live ticket | ✅ | — |

## Regenerating AI voice clips

Clips live at `audio/calls/password_purge/<line_id>.ogg` and must match JSON `line_id` fields.

```bash
# Every personality × call type line in the manifest
python3 tools/generate_call_tts.py --manifest data/voice/manifest.json --list

# Free/local bake (espeak-ng + ffmpeg). Skips clips already on disk.
python3 tools/generate_call_tts.py --manifest data/voice/manifest.json --skip-existing

# One legacy call graph (Morgan) 
python3 tools/generate_call_tts.py data/calls/password_purge.json --list
python3 tools/generate_call_tts.py data/calls/password_purge.json

# Piper (offline neural)
python3 tools/generate_call_tts.py data/calls/password_purge.json \
  --backend piper --piper-model /path/to/en_US-lessac-medium.onnx

# ElevenLabs or OpenAI — keys in env only, never at game runtime
export ELEVENLABS_API_KEY=…    # or OPENAI_API_KEY
python3 tools/generate_call_tts.py data/calls/password_purge.json \
  --backend eleven --voice-id <voice_id>
```

Details: `audio/calls/password_purge/README.md`.

## Project layout

```
project.godot
scenes/                 # main, shift_start, desk_hud
scripts/                # desk, grades, pay, voice, KB window, hold sorter
data/shift_monday.json   # 8-call queue + bench
data/shift_tuesday.json  # next morning, 8 harder calls
data/calls/              # one JSON per caller
data/voice/manifest.json
data/audio/CREDITS.md    # ring + hold beds (CC0, synthesized)
audio/calls/<voice_dir>/<line_id>.ogg
audio/sfx/ring.wav
audio/sfx/hold_music.wav
assets/art/              # title, desk, death, portraits, grades, stress frame (ART_ASSETS.md)
tools/generate_call_tts.py
tools/build_day_content.py
tools/week_content.py
tools/synthesize_beds.py
tools/stt_helper.py
```

Pay, on a finished shift: **$186 base**, plus **S $72 / A $48 / B $28 / C $12 / D $0** per call. A hang-up is a D. Dying pays nothing for that morning. Once the name is verified, the card weighs greeting 13, verification 13, intake 12, fix 37, speed 12, tone 13. Patience left is folded into tone. The card lists why. A 15-second break eases about 0.35 stress per second.

Headless check (after one editor import):

```bash
godot --headless --path . res://scenes/smoke.tscn
```

## Tips for playtesters

- The portrait and the issue stay hidden until the name matches. Caller ID, if the percent is above 0, is only a hint.
- Wrong name spikes stress; two fails and the call continues unverified, with vague causes and no intake credit.
- An irrelevant question costs patience. Three relevant ones unlock the real SOP.
- Resolve steps must be clicked in sequence.
- Stress at 100 ends the shift and restarts that morning.
- Decline twice forces the call onto your headset (with stress).
- Camera and speech are optional. Play fully on the keyboard.
- **Settings:** title screen or Esc. Mic device, live level, master / ring / music / voice, push-to-talk key. Second window mirrors the KB. Saved to `user://settings.cfg`.
