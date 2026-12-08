# Service Desk

Workplace comedy helpdesk. One Monday on Northwave Floor 2: take the calls, read the KB, don't flatline. Base pay plus a grade bonus goes in the bank. The retirement number is $3,000,000.

**Design reference:** [THESIS.md](THESIS.md) — pillars, the first playable, and later milestones. Future features follow that document.

**Engine:** Godot 4 · **Milestone 1:** a full Monday (8 calls, about 12 minutes if you read the SOP). Scripts stay compatible with **4.1–4.7**. The project hint is 4.3.

## Requirements

- [Godot 4.3+](https://godotengine.org/download) recommended (project hint is `4.3`; scripts stay compatible with **4.1–4.7**)
- Keyboard + mouse
- Optional: webcam / mic (opt-in; never required)
- Optional for VO bake: `espeak-ng` + `ffmpeg`, or Piper / ElevenLabs / OpenAI (dev machine only)

## Open & run

1. Install Godot 4 → **Import** this repo’s `project.godot` (open it once so scripts and audio import).
2. Press **F5** (Play).
3. **Clock In — Start Shift**. Eight calls, in order: Morgan (password), Sam (printer), Jordan (printer), Alex (VPN), Casey (software), Priya (password), Riley (VPN), Harper (outage).
4. **Accept**. Type a greeting (`Hi, how can I help?` is a full mark). Type the name on the ticket. Pick the diagnosis that matches the KB. Do the steps in order, or escalate when the KB says to. Pick a close. Read the grade.
5. **Hold** (during greet, name, diagnose, or resolve) opens a sorter. Correct bins ease stress slowly. The call clock keeps running, and patience runs out faster on angry callers.
6. Finish the queue for the payday screen. Stress at 100 opens the death screen and rewinds this morning. The bank only changes when you clock out.

Two more variants (Devon, Quinn) are authored but not on Monday's headset. Add their paths in `data/shift_monday.json` to put them in the queue.

See **[PLAYTEST.md](PLAYTEST.md)** for the click-path, voice drop-in, and the second window. Art file names are in **[ART_ASSETS.md](ART_ASSETS.md)**.

### From the command line (optional)

```bash
godot4 --path /path/to/ServiceDesk
```

## What works today vs next

| Feature | Today | Next |
|---------|-------|------|
| Monday queue, 5 call types, 2 variants each in `data/calls/` | ✅ | More days |
| Greet → name → diagnose → SOP resolve or escalate → close → S–D grade | ✅ | — |
| Stress at the top; 100 rewinds the morning; bank survives | ✅ | — |
| Base pay + per-grade bonus, end-of-day, progress toward $3M | ✅ | Persist across machines |
| Hold sorter (main window, or the KB window when it is open) | ✅ | — |
| Baked voice from `audio/calls/<voice_dir>/<line_id>.ogg` | ✅ espeak placeholders | Real VO, same paths |
| Missing clip → captions. OS TTS only if `audio/general/text_to_speech` is on | ✅ | — |
| `tts_stop` is not called while that setting is off | ✅ | — |
| Webcam / mic (opt-in, never required) | ✅ scaffold | Real STT |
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
data/shift_monday.json  # the 8-call queue + bench variants
data/calls/             # one JSON per caller
data/voice/manifest.json
audio/calls/<voice_dir>/<line_id>.ogg
assets/art/             # title, desk, death, portraits, grades, stress frame (ART_ASSETS.md)
tools/generate_call_tts.py
tools/build_day_content.py
```

Pay, on a finished Monday: **$186 base**, plus **S $72 / A $48 / B $28 / C $12 / D $0** per call. Dying pays nothing for that morning. Grades weigh greeting 15, verification 15, fix 40, speed 15, tone 15. The card lists why.

Headless check (after one editor import):

```bash
godot --headless --path . res://scenes/smoke.tscn
```

## Tips for playtesters

- Wrong name spikes stress; two fails escalate but the call continues.
- Resolve steps must be clicked in sequence.
- Stress at 100 ends the shift (manager override).
- Decline twice forces the call onto your headset (with stress).
- Camera/mic toggles are optional — play fully without them.
- **Second window:** Settings (or Esc) → toggle **Second window**. With two monitors, pick the target display; with one, the KB window opens offset on the same screen. Setting is saved to `user://settings.cfg`.
