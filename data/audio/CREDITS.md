# Audio credits

Both beds are original synthesis for Service Desk. No sampled recordings and no third-party libraries. The waveforms are public domain (CC0). Regenerate them with `python3 tools/synthesize_beds.py`.

| File | What it is |
|------|------------|
| `audio/sfx/ring.wav` | Soft office-phone double ring. 440 Hz + 480 Hz, a quiet 350 Hz under it, then silence, written to loop. |
| `audio/sfx/hold_music.wav` | Eight-second hold loop. Four quiet chords, low-passed and thinned so it sits in a phone band, plus a little hiss. |

Caller lines under `audio/calls/` are espeak-ng stand-ins baked by `tools/generate_call_tts.py`. They are placeholders, not a commercial voice license. See `data/voice/manifest.json`.
