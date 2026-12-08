# ServiceDesk second-monitor minigames: art and audio

Assets for three stress-relief minigames that run on the in-game second monitor of **ServiceDesk** (Godot 4.3). All are mobile-game parodies with no real game names, logos or characters.

| Folder | Game | Risk | PNGs | Audio files |
| --- | --- | --- | --- | --- |
| `autoslicer/` | **Auto Slicer** (auto fruit-slicing idle game) | easy, no penalty | {{N_AS}} | {{NA_AS}} (+ OGG copies) |
| `saucer/` | **Saucer Rampage** (alien roguelike: farmers, cops, military) | medium | {{N_SR}} | {{NA_SR}} (+ OGG copies) |
| `towerdef/` | **Tower Defense IT** (simple first pass) | high | {{N_TD}} | none requested |

Review sheet: [`contact_sheet.png`](contact_sheet.png). Each game folder also has an `atlas_<game>.png` + `atlas_<game>.json`.

## Style and how it was made

* Same look as the first art set (`/workspace/servicedesk-art`): semi-flat stylized illustration, thin dark outlines, subtle rim-light/rim-shade cel shading, palette from the game UI (navy `#121820`, slate `#2a3848`, mint-teal `#3dba9c`, amber `#e0a030`, stress red `#d94c4c`).
* **Sprites, effects, tiles, icons, UI** are drawn procedurally in Python (numpy + Pillow + scipy) at 4x supersampling and box-downsampled, so edges are clean and the background is truly transparent (alpha 0, no magenta key or fringe). Sources are in `_tools/` (`gen_slicer.py`, `gen_saucer1.py`, `gen_saucer2.py`, `gen_td.py`, shared `lib.py`). Running them rebuilds every PNG. This was chosen over image generation because it gives exact frame sizes, identical outlines and consistent sprite sizes across hundreds of frames.
* **Five backgrounds** (`autoslicer/bg_autoslicer`, `saucer/bg_panorama` + 3 zone crops, `towerdef/bg_serverroom`) were illustrated with the image generation tool (kept in `_src/` at original size) and resized to 960x540. `saucer/bg_upgrade_tree` is drawn in Python.
* **Audio** is synthesized in Python (see below). No samples were used.

## Performance notes

* Everything is a transparent PNG (RGBA) except the 960x540 backgrounds.
* Consistent sizes per category: fruits 128x128; fruit particles 32x32 (droplets) / 128x128 (splash); humans 64x64; saucer 160x96; vehicles 128x72-96 / tank 160x96 / helicopter boss 192x128; tiles 64x64; towers and normal enemies 64x64 (virus 48x48, boss 128x128); icons 96x96 / 64x64 / 48x48 / 32x32.
* Animations are **horizontal sprite sheets**: frame width x frame height x frame count are listed in the tables (`_sheet` files are `frames * frame_w` wide). Frames never have padding.
* Particle textures are tiny and white so one texture is reused and tinted with `modulate`.
* `atlas_<game>.png` (2048 px wide) packs every non-background PNG of that game with a 2 px gap; `atlas_<game>.json` lists each sprite's rect and its `frame_w` / `frame_h` / `frames`. Use the atlas for one texture and one draw batch per game. The big backgrounds and `shop_panel` are not in the atlas (they are used as plain textures).
* Silhouettes were checked at 50% size on the contact sheet. The smallest readable pieces are the 16x16 projectiles and debris.

## Godot 4.3 how-to

* **Import**: for these PNGs use Filter = Linear (Nearest also looks fine for the 64 px tiles), Mipmaps off, Compress = Lossless (or VRAM Compressed for the big backgrounds).
* **Animated sheet** with `Sprite2D`: set `Hframes = frames` and animate `frame`, or build a `SpriteFrames` with `AtlasTexture` regions `Rect2(i * frame_w, 0, frame_w, frame_h)`. In the editor: AnimatedSprite2D -> SpriteFrames -> *Add frames from sprite sheet*, horizontal = frames, vertical = 1.
* **From the atlas**: `var a := AtlasTexture.new(); a.atlas = preload("res://assets/minigames/autoslicer/atlas_autoslicer.png"); a.region = Rect2(x, y, w, h)` using the numbers from the JSON.
* **Facing**: all characters and vehicles face right; use `flip_h` to walk left.
* **Cut fruit**: halves are drawn in the same 128x128 frame as the whole fruit, so spawn both halves where the whole fruit was, push them apart and rotate in opposite directions. Hide the whole fruit on slice.
* **Juice tint** (`modulate` on `juice_splash_sheet`, `juice_droplets_sheet`, `sparkle_sheet`): apple `#f3e9b0`, orange `#ffa93a`, watermelon `#ff5a62`, kiwi `#8ed44e`, lemon `#ffee7a`, strawberry `#ff5d6c`, banana `#fff3c4`, pineapple `#fff0a0`, golden_apple `#ffe27a`.
* **9-slice** (`NinePatchRect`): `shop_panel` margin 24; each `shop_button_sheet` frame (use an `AtlasTexture` per state) margin 16; `shop_row_sheet` frames margin 14.
* **Slash trail**: assign `slash_trail.png` to `Line2D.texture`, texture mode Stretch; the alpha ramps up toward the tip.
* **Beam cone**: place at the saucer's feet, origin top-centre; scale Y to the beam length. Tint with `modulate` for a danger variant.
* **Sound**: short effects are WAV 44.1 kHz 16-bit mono (`wav/`); OGG copies are in `ogg/`. Set `AudioStreamPlayer.pitch_scale` around 0.95-1.08 for extra variety on top of the `_lo` / `_hi` files. For loops set the import option: WAV -> Loop Mode = Forward (`beam_loop`, `bed_calm_loop`), or use the OGG with Loop on. `bed_calm_loop` is stereo, 24 s, and seamless (everything wraps, including the reverb tail); `beam_loop` is mono and exactly 2.0 s, seamless.

## Auto Slicer (easy)

Fruits (9): apple, orange, watermelon, kiwi, lemon, strawberry, banana, pineapple, golden apple, each with whole + two halves = 27 sprites. Plus juice splash (6 frames) and droplets (3 sizes), sparkle, slash trail, slash flash (5 frames), combo burst (6 frames), combo words and digits, 3 blade tiers, a spinning auto-blade (8 frames), 4 shop icons, coin and relief icons, shop panel / buttons / rows, and a background.

{{TAB_AS}}

### Auto Slicer audio

Synthesized from scratch with numpy/scipy (no samples). Layered recipes:

* **Whooshes (5)**: noise through a bandpass whose centre sweeps up 300-900 Hz to 2.2-5.2 kHz (STFT-shaped), skewed bell envelope, low "air" layer, lowpass at 9.5 kHz.
* **Soft wet slices (4)** for strawberry, kiwi, banana: 3 kHz snick transient, down-sweeping squish body with bubbly amplitude modulation, tiny rising bubble chirps, and a soft low thump.
* **Crunchy slices (4)** for apple, pineapple: sharper snick, 14-26 damped micro-click "cracks" with decaying density, band-limited crackle, stronger thump.
* **Juicy slices (4)** for orange, lemon: bright snick, 4.5-11 kHz spray, high wet bubbles.
* **Melon slices (3)**: deep 140 -> 52 Hz thud, low crackle, heavy wet body.
* **Golden slice** (1): soft slice + a bell sparkle run. **Splashes (3)**: small/medium/large, with decaying clouds of bubble chirps.
* **Combo chimes (8, rising)** `combo_01`-`combo_08` walk a major pentatonic scale from C5 to E6 (bell partials, a fifth above and an octave echo, small plate reverb); `combo_big` is a 5-note shimmer for big milestones.
* **Upgrade purchase**: two metallic coin pings, rising bell arpeggio and a soft pad swell with reverb. Also `relief_tick` (the steady drip), `coin_tick`, `ui_click`, `ui_hover`, `ui_deny`.
* **Pitch variants**: whooshes, slices, splashes, `relief_tick` and `coin_tick` each have `_lo` (about -2 semitones, a bit longer) and `_hi` (about +2 semitones, shorter) versions made by resampling, so the base file plus both variants and `pitch_scale` jitter avoid repetition.
* **Calm loop** `bed_calm_loop`: 24 s, four slow chords (F maj9, C maj7, A min9, G 6/9) of detuned warm pads with soft sub bass, sparse bell notes, airy noise, plate reverb; measured about -24 LUFS integrated so it sits under the effects.
* **Mastering**: trimmed at -55 dB with ~1.5 ms pre-roll and short fades (no clicks), DC removed, active-region RMS levelled per category (slices about -17 dBFS, whooshes -20, splashes -20, chimes -22, bed -26), then peak-limited to **-1.5 dBFS** (no clip anywhere; checked in `audio/audio_report.json`). Waveform/spectrogram overview: `audio/audio_overview.png`.

I could not play the sounds in this environment, so they are checked by waveform, spectrogram, level, and loop-seam measurements rather than by ear. Please give them a listen in-engine; the recipes are parameterised in `_tools/gen_audio_slicer.py` if anything needs to be brighter, wetter, or louder.

{{AUD_AS}}

## Saucer Rampage (medium)

Side view, ground at the bottom. **Player**: alien pilot (idle 4, run 6, shoot 3) and the flying saucer (4-frame light/bob loop, two damage states, shield, shadow), tractor beam (6 frames), laser bolt, beam tile, muzzle flash and impact. **Enemies** by tier: farmers (pitchfork) + tractor, cops (pistol) + patrol car, soldiers (rifle) + jeep + tank, with the helicopter as the boss. Each human has walk (6), attack (4) and abducted (2) frames. **Effects**: explosion (8), shockwave, smoke, debris, abduction swirl, absorb pop, enemy projectiles. **Environment**: three 8-tile sets (farm, town, military base) and four background layers. **Progression UI**: 3 card frames (common/rare/legendary), 12 run-upgrade icons for "pick 1 of 3" cards, a permanent upgrade tree (12 icons, node frames locked/available/owned, link textures, background) and HUD icons.

Run upgrade icon names: `laser_damage`, `fire_rate`, `beam_power`, `saucer_armor`, `thrusters`, `abduct_range`, `chain_explosion`, `drones`, `biomass`, `crit_chance`, `bomb`, `slow_time`. Permanent tree icons: `hull_plating`, `energy_core`, `beam_tech`, `death_ray`, `cloaking`, `scrap_magnet`, `bio_lab`, `brain_jar`, `mind_control`, `shield_matrix`, `drone_bay`, `warp_drive`.

{{TAB_SR}}

### Saucer Rampage audio

Same Python synthesis and mastering as above (WAV + OGG, peak -1.5 dBFS). `laser_1`-`laser_3`: exponentially falling saw+sine pew with a bright click, three pitch ranges; `laser_charge`; `beam_start` (rising sweep + noise), `beam_loop` (2.0 s seamless FM hum with shimmer, at a lower level), `beam_end`; `explosion_s/m/l` (noise sweep, falling sub thump, crackle, short reverb); `upgrade` (rising whoosh + bell arpeggio); `card_select`, `pickup_biomass`, `abduct_pop`, `hit_enemy`, `saucer_hit` (metallic clang), `wave_clear` (short fanfare).

{{AUD_SR}}

## Tower Defense IT (high, simple first pass)

Server-room background (S-shaped glowing cable path from the left edge into the racks on the right), 4 towers (firewall, antivirus turret, coffee-fueled sysadmin, patch cannon; each idle + 3 fire frames), 4 enemies (virus, worm, trojan horse, ransomware boss padlock), projectiles, hit and death effects, HP bar parts, the breach warning banner and vignette, tower level pips, and UI icons.

`towerdef/path_waypoints.json` has the path centre-line as 960x540 pixel waypoints (entry at the left edge, breach point at the last waypoint where enemies drop into the racks). The path was traced from the background by colour, so treat the points as a starting layout for `Path2D`. Tower cells of 64x64 line up well with the background's floor tiles.

{{TAB_TD}}

## Licenses and credits

* All PNGs, WAV and OGG files in this folder were created for this project (procedural drawing and synthesis, plus 5 backgrounds from the image generation tool). **No third-party art, audio, samples or Kenney packs were used, so no attribution is required.** The project owner can license the set as they wish.
* Text baked into images (combo words and digits, breach banner) uses **Lilita One**, by Juan Montoreano (SIL Open Font License 1.1, https://fonts.google.com/specimen/Lilita+One). Embedding rendered text in images is allowed by the OFL; no font file is shipped here.
* Software used: Python, numpy, scipy, Pillow, ffmpeg (libvorbis) for OGG.
* No trademarked names, logos or characters. The saucer game is "in the spirit of" an alien-invasion roguelike only in theme; the pilot, saucer, and humans are original designs.

## Known gaps

* The Saucer Rampage backgrounds are one illustrated panorama and three soft crops; per-zone backgrounds of native 960x540 resolution could be generated later.
* No shared sprite shadows for humans (only the saucer and a fruit shadow). Add a blob shadow in-engine.
* Tower Defense IT audio was not part of this pass; reuse the Saucer laser/explosion/upgrade sounds as stand-ins.
* Audio was verified by measurement only (no listening).
