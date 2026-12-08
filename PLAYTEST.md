# Playtest notes — compact desk

## What to click

1. Open the project in **Godot 4.3** (4.1–4.7 scripts) → **F5**. The first open imports audio and registers scripts.
2. **New Game** on the HelpNow menu. Monday is six short calls. The phone rings, the ring loop plays, and the green **Answer** button shakes. The left card says **Incoming call...** with **Answer** and red **Decline**. Click Answer, click the phone, or press Enter. You should hear the caller, and the same words stay on the ticket.
3. Greet them (thanks, service desk, help). Hold V and the **You:** bubble follows along, or Type instead. Type the caller's name. The account opens on its own. Two wrong tries can ask them to repeat it. The third looks them up and adds stress. Notes under the name collect the issue, what you asked, and a red flag when the caller ID does not match. Ask the useful questions, pick the best fix (or Escalate to security when the flag is there), close with "anything else I can help with", and stamp a resolution code. The stepper along the top of the ticket shows where you are.
4. Esc pauses. Save writes a JSON slot. Clock-out writes the autosave.
5. Settings (menu or pause) has theme, one window or two screens, master / music / SFX / caller voices / minigames, the mic list, a level meter, and the push-to-talk key.

The classic Monday and Tuesday click-path is below. That desk is still in the project. F5 does not open it.

## Classic desk (not the boot path)

The old title was **Clock In — Start Shift**. It showed the bank and the $3,000,000 goal.

1. Top-right **Incoming Call**, pulsing amber.
   - **Accept** → the caller's opener plays (`ring_intro`) and you type a greeting.
   - **Decline** → stress. Decline twice and the queue forces pickup.
4. **Greet** — type something like `Hi, how can I help?` A hello without an offer to help is a lower greeting score. Rudeness is worse.
5. **Name check** — the portrait is a question mark and the issue is hidden. Type the name (`Morgan Ellery` on the first call). Case, punctuation, and a one-letter slip still match. Two misses and you continue unverified, with vague causes.
6. **Intake** — ask three relevant questions. The left panel fills in. A useless question costs patience. Then the real causes unlock.
7. **Diagnose** — pick the cause the SOP names.
8. **Resolve** — click the steps **in order**. **Escalate** is the right close only when the SOP says so (Harper's outage, Sloane's fileshare). On the other calls, escalating is a bail-out and the grade says so.
9. **Close** — the sentence you pick is most of the tone score. Patience left is the rest.
10. Read the grade (greeting, verification, intake, fix, speed, tone). **Next** starts a 15-second break. **Ready** skips it. The last call goes to payday.
11. The payday screen shows base + bonuses, the bank, and how many shifts like this one stand between you and $3M. Clock out. The next Clock In is Tuesday.

**Hold**, any time before the close: hold music starts and you sort the side-queue card into Spam / To-do / Escalate. Right answers take a little stress off. The call clock still runs. The patience bar drains faster on hold. At zero the caller hangs up (a D, plus stress).

**Death:** stack wrong answers, or eat the overtime. At 100 you get the death screen. **Restart this morning** replays the current day from clock-in. Completed days and the day index stay in `user://career.cfg`. A death does not bank that morning.

**Voice:** on Windows, hold **V**. Speech is built in. Settings says **Built-in speech: ready**. **Test microphone** shows the words, and **Test voice** speaks a caller line. **Test ringtone** plays the softphone chime. Elsewhere, type the line, or install the optional Python model in the README.

Optional AV (right rail) is unchanged: camera and mic never block the keyboard.

Monday queue:

| # | Caller | Type | What the KB wants |
|---|--------|------|-------------------|
| 1 | Morgan Ellery | Password | Stale MFA, then the three steps in order |
| 2 | Sam Okonkwo | Printer | Stuck queue, not a dead printer |
| 3 | Jordan Hale | Printer | Same fix, anxious caller |
| 4 | Alex Nguyen | VPN | Stale profile, not a password reset |
| 5 | Casey Brooks | Software | Software Center, remove the forum installer |
| 6 | Priya Raman | Password | Lockout from retries, not Caps Lock |
| 7 | Riley Cho | VPN | Same fix, they are angry and impatient |
| 8 | Harper Quinn | Outage | Escalate as SEV-2. The checklist is a trap |

Devon Park (software) and Quinn Vasquez (outage) are in `data/calls/` and `shift_monday.json` → `bench`.

Optional AV (right rail):

- **Enable camera** — shows webcam preview if CameraServer finds a device; otherwise stays “WEBCAM OFFLINE”.
- Missing cam/mic **never** blocks the loop.

## Dropping in AI voice clips

Path: `audio/calls/password_purge/<line_id>.ogg` (`.wav` / `.mp3` also OK).

| line_id | When it plays |
|---------|----------------|
| `ring_intro` | On Accept (greeting) — espeak sample shipped |
| `name_correct` / `name_wrong` | After name confirm / fail — espeak shipped |
| `diagnose_mfa_stale` / `diagnose_keyboard` | After diagnose pick — espeak shipped |
| `resolve_success` / `resolve_partial` | After checklist / partial — espeak shipped |

Quality is placeholder (espeak-ng). Re-bake with Piper/ElevenLabs for ship VO.

Regenerate (free, no API key):

```bash
python3 tools/generate_call_tts.py data/calls/password_purge.json --list
python3 tools/generate_call_tts.py data/calls/password_purge.json
# or one line:
python3 tools/generate_call_tts.py data/calls/password_purge.json --only name_correct
```

Paid bake (dev machine only — keys in env, never at runtime):

```bash
export ELEVENLABS_API_KEY=…   # or OPENAI_API_KEY
python3 tools/generate_call_tts.py data/calls/password_purge.json \
  --backend eleven --voice-id <id>
```

If a clip is missing, captions still show; OS TTS may speak if the host exposes voices.

## Second monitor

The first launch asks where the games should live. **Two screens** opens a real OS window on another display. **One window** keeps the desk and the games together: **Tab**, or the bar at the top, slides between them. Settings (Esc) has the same choice, plus fullscreen for the game window and a side-by-side option when this window is at least 1500 pixels wide. The desk button labeled **One window** / **Two screens** switches it mid-shift. Closing the game window, or unplugging the second display, falls back to one window and tells you.

The hold sorter stays on the desk. It does not move to the game window.

### How to try it

1. **F5** in Godot 4.3+.
2. Answer the prompt, or open **Settings** and pick **Two screens** or **One window**.
3. **Tab** to the games (one window). On two screens, look at the other display.
4. Pick **Low**, **Medium**, or **High**.
5. Take a call on the desk. Auto Slicer and Saucer Rampage keep playing if Auto is on. Tower Defense keeps running either way. The strip on the game screen shows the caller, patience, and stress, and flashes while the phone is ringing.
6. **SOP** on the game screen shows the ticket text. The fix on the desk is unchanged.

### What you should see

- Three cards: Auto Slicer, Saucer Rampage, Tower Defense IT.
- Saucer Rampage: a top-down arena, an XP bar, waves of humans, and an armory of long-term upgrades. The gun fires while you walk.
- A call strip that tracks the desk.

Requires `display/window/subwindows/embed_subwindows=false` (already set) so two screens is a real OS window.

## Known gaps for Phillip

| Item | Status |
|------|--------|
| Quality VO (replace espeak stand-ins) | Drop files from `data/voice/manifest.json` → `file` |
| Real speech-to-text for name check | Windows uses built-in System.Speech. Other systems type, or use the optional Python model. |
| Whisper / cloud STT | Needs a plugin or an API key policy |
| Mic/camera OS permissions | Player must allow when opting in; game continues if denied |
| Days after Monday | Bench variants are data-only; the queue is one Monday |
| Multi-monitor on some Linux/Wayland setups | Confirm screen indices / placement in your DE |
