# Service Desk

Workplace comedy helpdesk. Monday and Tuesday on Northwave Floor 2: take the calls, read the KB, don't flatline. Base pay plus a grade bonus goes in the bank. Clocking out carries the bank into the next morning. The retirement number is $3,000,000.

**Design reference:** [THESIS.md](THESIS.md) — pillars, the current slice, and later milestones. Future features follow that document.

**Engine:** Godot 4 · **Current slice (`0.8.0-loop`):** HelpNow menu, save slots, and a compact four-step desk (verify, ask, fix, close), plus the three second-monitor games. The classic HelpNow workspace is still in the project. Scripts stay compatible with **4.1–4.7**. The project hint is 4.3.

## Requirements

- [Godot 4.3+](https://godotengine.org/download) recommended (project hint is `4.3`; scripts stay compatible with **4.1–4.7**)
- Keyboard + mouse
- Optional: webcam / mic. Typing always works. On Windows, speech is built in. Other systems can type, or use an optional local model (below).
- Optional for VO bake: `espeak-ng` + `ffmpeg`, or Piper / ElevenLabs / OpenAI (dev machine only)

Microphone capture needs `audio/driver/enable_input=true` in `project.godot`. That flag is already set.

## Open & run

1. Install Godot 4 → **Import** this repo’s `project.godot` (open it once so scripts and audio import).
2. Press **F5** (Play). The HelpNow menu offers **Continue**, **New Game**, **Load** (three slots and the autosave), **Settings**, and **Quit**.
3. **New Game** starts Monday: six short calls. Later mornings get busier, less patient, and about one complex call in five. About one call in fifteen fails the directory check on purpose.
4. The phone icon rings and shakes, and the ring loop plays until you answer or decline. The left card is the softphone: **Incoming call...**, a green **Answer** that buzzes in short bursts, and a red **Decline**. Click Answer, click the phone, or press **Enter**. Decline once and they call back. Decline again and the queue puts the call on your headset. The badge is how many are still waiting. The caller card stays a question mark until the account is pulled. The caller speaks the line: a baked clip when one exists, otherwise the OS text-to-speech voice. Captions stay on the ticket. Hold **V** and a **You:** bubble shows the live transcript. On Windows that uses the built-in recognizer. If speech is not available it says `You can type this line.` once.
5. **Intro** — greet them. Hold **V** (or type): a thanks, the words "service desk", and an offer to help, in any order. A pass chimes and toasts `✓ Greeting checked: passed`. A miss or a skip is a small rating hit and the call continues. The mic is optional. On Windows you do not install anything for speech.
6. **Caller intro** — they explain the problem. Hold **V** for the name, or click the field, press **Tab**, or **Type instead** and type it (a one-letter slip still counts). The right name pulls the account and reveals the portrait. A wrong name offers **Ask for name again** on the first two tries: say "Sorry, could you repeat your name?" or press the button. They repeat it, slower and spelled out the second time. The first ask costs a little patience and no stress. Another ask annoys them. The third wrong name looks the account up anyway, toasts `Looked them up for you (+stress)`, and adds a noticeable stress hit. Notes under the name fill in as you go. A social engineer still pulls up with a red flag in those notes. In the Fix step, changing that account costs stress, pay, and an incident line. **Escalate to security** pays the bonus.
7. **Info gathering** — pick two or three questions. Useful answers narrow the ticket. A useless one costs patience. On a complex call, search the knowledge base with words the caller used. The right article is a short walkthrough.
8. **Fix** — unlock, reset the password, re-register MFA, clear the print queue, map a drive, repair the app, remote in, or escalate. One action is the best pay. One is partial: less pay, and they call back tomorrow. Wrong actions add stress and break the combo. Escalating always works and always hurts first-call resolution.
9. **Resolution** — a closing line such as "Is there anything else I can help with?" (same pass / miss rules as the greeting), then one resolution code. The RESOLVED stamp hits, and the pay counter ticks. A run of clean calls shows a small multiplier next to pay. The ticket keeps a compact stepper: Intro, Caller Intro, Info Gathering, Fix, Resolution.
10. **Hold** (H) during the call opens the sorter. **Tab** still opens the three games. The next call waits **15 seconds**. **Ready** skips it.
11. Finish the queue for the report: handle time, first-call resolution, customer rating, pay, and streak. Clock-out writes an autosave in `user://saves/autosave.json` and updates `user://career.cfg`. Stress at 100 restarts **this morning**.

The older Monday and Tuesday graphs (Morgan through Sloane) are still under `data/calls/` and still run on the classic HelpNow desk. The game you boot does not put that desk on screen.

Two more variants (Devon, Quinn) are authored but not on Monday's headset. Add their paths in `data/shift_monday.json` to put them in the queue.

### Controls

| Key / control | What it does |
|---------------|----------------|
| Type in the line | Greeting, name, and free-typed questions. Always available. |
| **1–4** | Pick the question, cause, step, or close with that number. |
| **Enter** | Answer a ringing phone. Otherwise send the line you are typing, or confirm choice 1. |
| **H** | Hold, when the caller is on the line and you are not typing. |
| **G** | Open or close the daily goals list and the tip of the day. |
| **Ctrl+K** | Focus the search box. It filters the work notes. |
| **Hold V** (default) | Push-to-talk. It does not type into a field unless you clicked it, pressed Tab, or chose Type instead. On the greeting and the closing line, the transcript is checked when you release the key. |
| **Hold Space** | Also push-to-talk, unless a text field is focused (then Space types). Turn this off in Settings. |
| **Esc** | Pause: Resume, Save, Settings, Quit to Menu. On the main menu, Esc opens Settings. |
| **Tab** | Slide between the desk and the second monitor. Does nothing while you are typing. On two screens it reminds you the games are on the other display. |
| **Ready** | Skip the 15-second gap between calls. |
| **Hold** | Put the caller on the desk sorter. Hold music plays until you return. |
| **One window / Two screens** | The button on the title and the desk. Same choice as Settings. |
| **WASD** or arrows | Walk in Saucer Rampage. The mouse aims. The gun fires on its own. |
| **N** | Call the next tower-defense wave early, while that game is on screen. |

Settings persist in `user://settings.cfg` (theme, layout, master / music / SFX / caller voices / minigames / ring, ringtone, input device, push-to-talk, an optional Python path, caller-ID override, monitor mode). The caller-ID slider defaults to off (`0`). Saves (day, bank, stress, combo, callbacks, minigame progress, unlocked items) are JSON in `user://saves/`. A slot stores the settings path. It does not copy the sliders.

### HelpNow desk

The main screen is an original ITSM workspace for Northwave Corp. The brand on the window is **HelpNow**, with the subtitle Service Operations Workspace. There is no real vendor logo. The title bar has the current ticket, Queue (with a waiting count), Knowledge Base, and Second monitor. Under that: search, calls waiting, the day and call number, the shift clock, the bank against the $3,000,000 goal, daily goals, Edit layout, and a theme button.

The call progress line is Greet, Identify, Gather info, Diagnose, Fix, Close. The left column is the caller (portrait, name, department, duration, patience, Hold, Escalate, and the mic) with the knowledge panel under it. Facts you just heard pick up a NEW mark. Causes you have ruled out are struck through after you pick one. Fix steps stay locked until the diagnosis. The center is the incident form, the work notes, and the numbered choices. The right column is a compact stress meter and the queue. A shortcut bar sits on the bottom.

Until the typed name matches, the portrait is a question mark, the caller is **Unknown caller**, and the department and issue stay hidden.

**Daily goals** are a readout, not extra pay. The list is three calls without a D, finishing the last call under 70 stress, and closing the queue. The bank still updates only at clock-out. The tip of the day rotates with the day index.

### Themes

Light, Dark, and Help Desk '98 are Godot Theme resources built from the mockup color tokens. Help Desk '98 uses a teal desktop, silver bevels, navy title bars, and segmented meters. Pixelify Sans is the retro heading face. Inter and JetBrains Mono are the other faces. DejaVu Sans is the '98 body face. Licenses are in `assets/fonts/`.

The header button cycles the three themes. Settings has the same three buttons. The choice is `appearance/theme` in `user://settings.cfg` and it applies immediately.

### Edit layout

**Edit layout** puts drag handles and dashed outlines on Call, Knowledge, Incident, Stress, and Queue. Drop zones highlight while you drag. Presets are Default, Caller left, Caller right, and Compact. Reset to default, Cancel, and Done are on the edit bar. Esc cancels. The arrangement is `layout` in `user://settings.cfg` (preset, compact, and the three columns). A broken save opens as Default. The window stretches from 1280×720 through 4K with the project's canvas-items expand mode, and the three columns keep their stretch ratios.

### Second monitor

The first launch asks once. If two displays are plugged in, **Two screens** is the suggested choice. **One window** keeps the desk and the games in this window: **Tab** or the bar at the top slides between them, and a wide window (1500 pixels or more) can show them side by side when that option is on. Closing the game window, or unplugging the second display, falls back to one window and says so.

The game picker offers three cards:

| Card | Game | What you do | Stress |
|------|------|-------------|--------|
| Low | **Auto Slicer** | Drag through fruit. Auto-slice keeps going during a call and pays a little less. | Cuts ease stress, slowly, and a miss never adds any. |
| Medium | **Saucer Rampage** | Top-down wave survival. Walk, the gun fires, orbs level you up. Pick 1 of 3 upgrades for this run. | Kills and wave clears ease stress. Dying adds a little. |
| High | **Tower Defense IT** | Defend the server room. No autopilot. | Calling the next wave and clearing it eases a lot. A breach adds stress. The game keeps running during a call. |

**Saucer Rampage** is an arena shooter. Farmers, then cops, then military, then a helicopter. Killing drops XP orbs. Filling the bar levels you up for a temporary pick. When the run ends, that progress becomes long-term XP for the armory: an XP boost, a bigger pickup radius, boots, vitals, and a tree for each gun. The guns are **Ray Blaster** (balanced, free), **Plasma Shotgun** (close spread), and **Disintegrator Beam** (a piercing beam). Walk over a pickup to use it: the saucer makes you invincible for a few seconds, the mothership beacon pulls every orb in, the robot mech is a short speed boost, and rapid fire shoots 50% faster. Auto-play walks, kites, and shoots, and it is worse than playing it yourself.

Amounts live in `data/minigame_balance.json`. Game progress lives in `user://career.cfg` with the bank. The hold sorter stays on the desk. The second monitor has an **SOP** button for the current ticket.

The on-foot alien, guns, orbs, pickups, and gun-tree icons are the v2 set in `assets/minigames/saucer/v2/`. Every filename and size is in the Saucer Rampage v2 section of `assets/minigames/README.md`. Humans, vehicles, and the helicopter still come from the first saucer atlas. The gun is its own sprite: the grip sits on the hand for the facing direction, and it rotates toward the aim. A loose PNG in `assets/minigames/saucer/` still overrides a matching atlas name.

### Voice input

On Windows, push-to-talk uses the recognizer that ships with Windows (`System.Speech` through `tools/win_speech.ps1`). After a git pull, hold **V**. Settings says **Built-in speech: ready**. **Test microphone** shows the words as you talk. **Test voice** speaks one caller line through the same text-to-speech path the callers use. A keyword list covers the greeting, the closing line, and "sorry, could you repeat your name". Free dictation is used when that Windows language feature is installed. If it is not, those desk phrases still match, and you can type.

Linux and macOS do not have that recognizer. Typing works. An optional fallback is `tools/stt_helper.py` (Vosk, then whisper.cpp). The game looks for `python3`, then `python`. A full path in Settings is saved as `input/python_path`. Nothing is required for the rest of the game.

```bash
pip install vosk
# put the unpacked model at tools/models/vosk-model-small-en-us-0.15
# or set VOSK_MODEL=/path/to/model

# or whisper.cpp — whisper-cli on PATH or in tools/bin
export WHISPER_MODEL=/path/to/ggml-base.en.bin
```

No audio leaves the machine. The Windows recognizer does not need a model in this repo.

### Ringtone

The slim desk ring is synthesized in `scripts/ringtone.gd` (original tones, not a recorded phone). **Modern softphone** is the default: a two-note chime about every 2.6 seconds. **Desk phone** and **Classic** are the other choices in Settings. **Test ringtone** plays one cycle on the Ring bus. **Test click** plays the desk click on the SFX bus. The choice is `audio/ringtone` in `user://settings.cfg`.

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
| Hold sorter on the desk (it does not move to the second monitor) | ✅ | — |
| Second monitor: Auto Slicer, Saucer Rampage, Tower Defense IT | ✅ v2 alien, guns, orbs, pickups | — |
| One window or two screens, remembered, with a first-launch prompt | ✅ | — |
| Baked voice from `audio/calls/<voice_dir>/<line_id>.ogg` | ✅ espeak placeholders | Real VO, same paths |
| Missing clip → captions, then OS TTS (`audio/general/text_to_speech` is on). Pitch and rate follow the caller. The caller-voices slider sets the TTS volume | ✅ | — |
| `tts_stop` is not called while that setting is off | ✅ | — |
| Push-to-talk records; offline STT if Vosk or whisper.cpp is installed | ✅ pipeline, model not bundled | Ship a model |
| Settings: mic device, live meter, volume buses, saved to `user://settings.cfg` | ✅ | — |
| Call strip on the game screen (caller, patience, stress, ring flash) | ✅ | — |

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
scripts/                # desk, HelpNow view, themes, grades, pay, voice, second monitor, hold sorter
assets/fonts/           # Inter, JetBrains Mono, Pixelify Sans, DejaVu, with license files
scripts/minigames/       # slicer, saucer arena, tower defense
data/shift_monday.json   # 8-call queue + bench
data/shift_tuesday.json  # next morning, 8 harder calls
data/minigame_balance.json
assets/minigames/        # art and ogg, including the Saucer Rampage v2 alien set
data/calls/              # one JSON per caller
data/voice/manifest.json
data/audio/CREDITS.md    # hold bed and the older ring file (CC0, synthesized)
scripts/ringtone.gd      # the ring the slim desk actually plays
audio/calls/<voice_dir>/<line_id>.ogg
audio/sfx/ring.wav
audio/sfx/hold_music.wav
assets/art/              # title, desk, death, portraits, grades, stress frame (ART_ASSETS.md)
tools/generate_call_tts.py
tools/build_day_content.py
tools/week_content.py
tools/synthesize_beds.py
tools/stt_helper.py
tools/win_speech.ps1     # Windows built-in speech, no install
```

Pay, on a finished shift: **$186 base**, plus **S $72 / A $48 / B $28 / C $12 / D $0** per call. A hang-up is a D. Dying pays nothing for that morning. Once the name is verified, the card weighs greeting 13, verification 13, intake 12, fix 37, speed 12, tone 13. Patience left is folded into tone. The card lists why. A 15-second break eases about 0.35 stress per second.

Call content for the compact desk is generated by `tools/build_loop_catalog.py` into `data/loop/`. Headless check (after one editor import):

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
- **Settings:** title screen or Esc. Mic device, live level, master / ring / music / voice, push-to-talk key, one window or two screens. Saved to `user://settings.cfg`.
- **Tab** opens the games. They keep running when you go back to a call. Auto Slicer and Saucer Rampage can play themselves. Tower Defense does not.
