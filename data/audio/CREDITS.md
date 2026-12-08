# Audio credits

The hold bed is original synthesis for Service Desk. No sampled recordings and no third-party libraries. The waveform is public domain (CC0). Regenerate it with `python3 tools/synthesize_beds.py`.

The ring the slim desk plays is generated at runtime by `scripts/ringtone.gd` (Modern softphone, Desk phone, Classic). Those tones are original and not a copied ringtone. `audio/sfx/ring.wav` is the older bed and is not what the slim desk plays.

| File | What it is |
|------|------------|
| `scripts/ringtone.gd` | The ring you hear. A two-note softphone chime by default, plus a desk-phone dual tone and a classic beep. |
| `audio/sfx/ring.wav` | Older soft office-phone double ring. 440 Hz + 480 Hz, a quiet 350 Hz under it, then silence. |
| `audio/sfx/hold_music.wav` | Eight-second hold loop. Four quiet chords, low-passed and thinned so it sits in a phone band, plus a little hiss. |

Caller lines under `audio/calls/` are espeak-ng stand-ins baked by `tools/generate_call_tts.py`. They are placeholders, not a commercial voice license. See `data/voice/manifest.json`.
