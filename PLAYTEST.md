# Playtest notes — Monday shift

## What to click

1. Open the project in **Godot 4.3** (4.1–4.7 scripts) → **F5**. The first open imports audio and registers scripts.
2. **Clock In — Start Shift**. Title shows the bank and the $3,000,000 goal.
3. Top-right **Incoming Call**, pulsing amber.
   - **Accept** → the caller's opener plays (`ring_intro`) and you type a greeting.
   - **Decline** → stress. Decline twice and the queue forces pickup.
4. **Greet** — type something like `Hi, how can I help?` A hello without an offer to help is a lower greeting score. Rudeness is worse.
5. **Name check** — type the name on the ticket (`Morgan Ellery` on the first call). Case and a trailing period don't matter. Two misses and you continue unverified.
6. **Diagnose** — the left panel is the KB. The second window mirrors it. Pick the cause the SOP names.
7. **Resolve** — click the steps **in order**. **Escalate** is the right close only when the SOP says so (Harper's outage). On the other calls, escalating is a bail-out and the grade says so.
8. **Close** — the sentence you pick is the tone score.
9. Read the grade. It lists greeting, verification, fix, speed, and tone. **Next call** until **End of day**.
10. The payday screen shows base + bonuses, the bank, and how many Mondays like this one stand between you and $3M.

**Hold**, any time before the close: sort the side-queue card into Spam / To-do / Escalate. Right answers take a little stress off. The call clock still runs. Patience is shorter for angry callers. If it hits zero they snap back and stress jumps.

**Death:** stack wrong answers on Riley or Harper, or just eat the overtime. At 100 you get the death screen. **Restart this morning** replays Monday from clock-in. Completed days stay in the bank (`user://career.cfg`). A death does not.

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

## Second window / dual display

Fantasy: primary screen = softphone + ticket workspace; second OS window = **Northwave Knowledge Base** (SOP glance board + live ticket mirror).

### How to try it

1. **F5** in Godot 4.3+.
2. On Clock In (or at the desk): click **Settings** (top-right) or press **Esc**.
3. Toggle **Second window**.
4. **One monitor:** the display picker is disabled with a note; the KB window opens **offset** on the same screen so both stay usable.
5. **Two+ monitors:** use **Target display** to choose which screen hosts the KB window (Godot `DisplayServer` screen list). The window centers on that screen.
6. Toggle off (or close the KB window’s title-bar X) → second window closes; preference persists in `user://settings.cfg`.
7. Restart the game with the toggle still on → KB window should reopen on the saved display.

### What you should see on the second window

- Header: Northwave Knowledge Base, live phase / stress / score
- Left: live ticket mirror (id, caller, subject) synced from the desk
- Right: Password Purge SOP quick reference (read-only)

Requires `display/window/subwindows/embed_subwindows=false` (already set) so Godot creates a real OS window, not an embedded sub-viewport.

## Known gaps for Phillip

| Item | Status |
|------|--------|
| Quality VO (replace espeak stand-ins) | Drop files from `data/voice/manifest.json` → `file` |
| Real speech-to-text for name check | Stub only (PTT records; typed fallback required) |
| Whisper / cloud STT | Needs a plugin or an API key policy |
| Mic/camera OS permissions | Player must allow when opting in; game continues if denied |
| Days after Monday | Bench variants are data-only; the queue is one Monday |
| Multi-monitor on some Linux/Wayland setups | Confirm screen indices / placement in your DE |
