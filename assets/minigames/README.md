# ServiceDesk second-monitor minigames: art and audio

Assets for three stress-relief minigames that run on the in-game second monitor of **ServiceDesk** (Godot 4.3). All are mobile-game parodies with no real game names, logos or characters.

| Folder | Game | Risk | PNGs | Audio files |
| --- | --- | --- | --- | --- |
| `autoslicer/` | **Auto Slicer** (auto fruit-slicing idle game) | easy, no penalty | 56 | 90 (+ OGG copies) |
| `saucer/` | **Saucer Rampage** (alien roguelike: farmers, cops, military) | medium | 76 | 17 (+ OGG copies) |
| `towerdef/` | **Tower Defense IT** (simple first pass) | high | 22 | none requested |
| `saucer/v2/` | **Saucer Rampage v2** (top-down wave-survival redesign) | medium | 65 | 39 (+ OGG copies) |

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

| File | Size | Frames | Alpha | Notes |
| --- | --- | --- | --- | --- |
| `auto_blade_spin_sheet.png` | 768x96 | 8 x 96x96 | transparent | Spinning auto-slicer blade (4-fold symmetric, loops). |
| `bg_autoslicer.png` | 960x540 | 1 | opaque | Background for the 960x540 panel (cutting board in the centre). |
| `blade_tier1.png` | 128x128 | 1 | transparent | Slicer upgrade sprite, tier 1 knife / 2 chef slicer / 3 energy blade. Diagonal, handle bottom-left. |
| `blade_tier2.png` | 128x128 | 1 | transparent | Slicer upgrade sprite, tier 1 knife / 2 chef slicer / 3 energy blade. Diagonal, handle bottom-left. |
| `blade_tier3.png` | 128x128 | 1 | transparent | Slicer upgrade sprite, tier 1 knife / 2 chef slicer / 3 energy blade. Diagonal, handle bottom-left. |
| `combo_badge.png` | 128x48 | 1 | transparent | Pill background for a combo counter. |
| `combo_burst_sheet.png` | 960x160 | 6 x 160x160 | transparent | Tintable star burst behind combo text, plays once. |
| `combo_digits_sheet.png` | 528x64 | 11 x 48x64 | transparent | Glyph strip: frame 0 = "x", frames 1-10 = digits 0-9 (build "x12"). |
| `combo_word_amazing.png` | 256x64 | 1 | transparent | Ready-made combo word popup (scale-tween it in). |
| `combo_word_great.png` | 256x64 | 1 | transparent | Ready-made combo word popup (scale-tween it in). |
| `combo_word_juicy.png` | 256x64 | 1 | transparent | Ready-made combo word popup (scale-tween it in). |
| `combo_word_nice.png` | 256x64 | 1 | transparent | Ready-made combo word popup (scale-tween it in). |
| `combo_word_unreal.png` | 256x64 | 1 | transparent | Ready-made combo word popup (scale-tween it in). |
| `fruit_apple.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_apple_half_l.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_apple_half_r.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_banana.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_banana_half_l.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_banana_half_r.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_golden_apple.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_golden_apple_half_l.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_golden_apple_half_r.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_kiwi.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_kiwi_half_l.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_kiwi_half_r.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_lemon.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_lemon_half_l.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_lemon_half_r.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_orange.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_orange_half_l.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_orange_half_r.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_pineapple.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_pineapple_half_l.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_pineapple_half_r.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_shadow.png` | 96x24 | 1 | transparent | Soft drop shadow, semi-transparent black. |
| `fruit_strawberry.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_strawberry_half_l.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_strawberry_half_r.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_watermelon.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_watermelon_half_l.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `fruit_watermelon_half_r.png` | 128x128 | 1 | transparent | Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice. |
| `icon_auto_slicer.png` | 96x96 | 1 | transparent | Shop icon: auto-slicer. |
| `icon_coin.png` | 48x48 | 1 | transparent | Coin icon (no currency symbol). |
| `icon_juice_multiplier.png` | 96x96 | 1 | transparent | Shop icon: juice multiplier. |
| `icon_multi_slice.png` | 96x96 | 1 | transparent | Shop icon: multi-slice. |
| `icon_relief.png` | 48x48 | 1 | transparent | Stress-relief icon (mint heart). |
| `icon_slice_speed.png` | 96x96 | 1 | transparent | Shop icon: slice speed. |
| `juice_droplets_sheet.png` | 96x32 | 3 x 32x32 | transparent | Tintable droplet particles: 3 sizes (small, medium, large). |
| `juice_splash_sheet.png` | 768x128 | 6 x 128x128 | transparent | Tintable (white) juice splash burst; set `modulate` to the fruit juice colour. |
| `pip_sheet.png` | 32x16 | 2 x 16x16 | transparent | Upgrade level pip: frame 0 on, frame 1 off. |
| `shop_button_sheet.png` | 800x56 | 4 x 200x56 | transparent | Shop button states: normal, hover, disabled, maxed. 9-slice margin 16. |
| `shop_panel.png` | 320x460 | 1 | transparent | Upgrade shop panel, **9-slice** (margin 24 px). |
| `shop_row_sheet.png` | 592x84 | 2 x 296x84 | transparent | Shop row background: 0 normal, 1 affordable. 9-slice margin 14. |
| `slash_flash_sheet.png` | 640x128 | 5 x 128x128 | transparent | Crescent slash flash, plays once at the slice point. |
| `slash_trail.png` | 256x48 | 1 | transparent | Slash trail texture for `Line2D` (stretch, alpha rises to the tip). |
| `sparkle_sheet.png` | 128x32 | 4 x 32x32 | transparent | Sparkle twinkle particle (white/yellow). |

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

| Sound | Length (s) | Peak dBFS | Active RMS dBFS | Notes |
| --- | --- | --- | --- | --- |
| `whoosh_1` | 0.331 | -6.95 | -20.0 |  |
| `whoosh_1_lo` | 0.37 | -6.95 | -20.0 |  |
| `whoosh_1_hi` | 0.293 | -6.94 | -20.0 |  |
| `whoosh_2` | 0.407 | -7.11 | -20.0 |  |
| `whoosh_2_lo` | 0.455 | -7.14 | -20.0 |  |
| `whoosh_2_hi` | 0.36 | -7.17 | -20.0 |  |
| `whoosh_3` | 0.272 | -5.69 | -20.0 |  |
| `whoosh_3_lo` | 0.303 | -5.7 | -20.0 |  |
| `whoosh_3_hi` | 0.241 | -5.76 | -20.0 |  |
| `whoosh_4` | 0.488 | -6.88 | -20.0 |  |
| `whoosh_4_lo` | 0.545 | -6.87 | -20.0 |  |
| `whoosh_4_hi` | 0.431 | -6.86 | -20.0 |  |
| `whoosh_5` | 0.352 | -6.61 | -20.0 |  |
| `whoosh_5_lo` | 0.391 | -6.64 | -20.0 |  |
| `whoosh_5_hi` | 0.31 | -6.64 | -20.0 |  |
| `slice_soft_1` | 0.225 | -1.5 | -20.37 |  |
| `slice_soft_1_lo` | 0.251 | -1.5 | -20.33 |  |
| `slice_soft_1_hi` | 0.199 | -1.5 | -19.77 |  |
| `slice_soft_2` | 0.225 | -1.5 | -20.98 |  |
| `slice_soft_2_lo` | 0.241 | -1.5 | -21.36 |  |
| `slice_soft_2_hi` | 0.192 | -1.5 | -21.44 |  |
| `slice_soft_3` | 0.223 | -1.5 | -20.77 |  |
| `slice_soft_3_lo` | 0.247 | -1.5 | -20.78 |  |
| `slice_soft_3_hi` | 0.196 | -1.5 | -20.8 |  |
| `slice_soft_4` | 0.222 | -1.5 | -21.72 |  |
| `slice_soft_4_lo` | 0.241 | -1.5 | -20.9 |  |
| `slice_soft_4_hi` | 0.197 | -1.5 | -20.24 |  |
| `slice_crunch_1` | 0.133 | -1.5 | -19.93 |  |
| `slice_crunch_1_lo` | 0.142 | -1.5 | -20.0 |  |
| `slice_crunch_1_hi` | 0.113 | -1.5 | -20.0 |  |
| `slice_crunch_2` | 0.142 | -1.5 | -17.67 |  |
| `slice_crunch_2_lo` | 0.15 | -1.5 | -18.91 |  |
| `slice_crunch_2_hi` | 0.12 | -1.5 | -18.35 |  |
| `slice_crunch_3` | 0.14 | -1.5 | -20.58 |  |
| `slice_crunch_3_lo` | 0.149 | -1.5 | -19.53 |  |
| `slice_crunch_3_hi` | 0.119 | -1.5 | -19.02 |  |
| `slice_crunch_4` | 0.141 | -1.5 | -20.11 |  |
| `slice_crunch_4_lo` | 0.15 | -1.5 | -20.07 |  |
| `slice_crunch_4_hi` | 0.119 | -1.5 | -20.42 |  |
| `slice_juicy_1` | 0.208 | -1.5 | -19.12 |  |
| `slice_juicy_1_lo` | 0.227 | -1.5 | -19.2 |  |
| `slice_juicy_1_hi` | 0.181 | -1.5 | -18.25 |  |
| `slice_juicy_2` | 0.194 | -1.5 | -20.63 |  |
| `slice_juicy_2_lo` | 0.209 | -1.5 | -20.62 |  |
| `slice_juicy_2_hi` | 0.166 | -1.5 | -19.41 |  |
| `slice_juicy_3` | 0.194 | -1.5 | -19.44 |  |
| `slice_juicy_3_lo` | 0.215 | -1.5 | -18.9 |  |
| `slice_juicy_3_hi` | 0.171 | -1.5 | -18.64 |  |
| `slice_juicy_4` | 0.208 | -1.5 | -19.89 |  |
| `slice_juicy_4_lo` | 0.217 | -1.5 | -20.31 |  |
| `slice_juicy_4_hi` | 0.173 | -1.5 | -19.04 |  |
| `slice_melon_1` | 0.337 | -1.5 | -18.49 |  |
| `slice_melon_1_lo` | 0.367 | -1.5 | -18.63 |  |
| `slice_melon_1_hi` | 0.299 | -1.5 | -18.23 |  |
| `slice_melon_2` | 0.342 | -1.5 | -16.33 |  |
| `slice_melon_2_lo` | 0.383 | -1.5 | -16.14 |  |
| `slice_melon_2_hi` | 0.304 | -1.5 | -16.15 |  |
| `slice_melon_3` | 0.346 | -1.5 | -16.16 |  |
| `slice_melon_3_lo` | 0.381 | -1.5 | -16.19 |  |
| `slice_melon_3_hi` | 0.302 | -1.5 | -16.09 |  |
| `slice_golden` | 1.058 | -1.5 | -25.91 |  |
| `splash_1` | 0.261 | -4.15 | -20.0 |  |
| `splash_1_lo` | 0.291 | -3.52 | -20.0 |  |
| `splash_1_hi` | 0.231 | -3.49 | -20.0 |  |
| `splash_2` | 0.344 | -3.47 | -20.0 |  |
| `splash_2_lo` | 0.384 | -3.48 | -20.0 |  |
| `splash_2_hi` | 0.304 | -3.52 | -20.0 |  |
| `splash_3` | 0.471 | -3.33 | -20.0 |  |
| `splash_3_lo` | 0.529 | -2.25 | -20.0 |  |
| `splash_3_hi` | 0.419 | -2.89 | -20.0 |  |
| `combo_01` | 1.265 | -6.63 | -22.0 |  |
| `combo_02` | 1.304 | -9.32 | -22.0 |  |
| `combo_03` | 1.231 | -8.81 | -22.0 |  |
| `combo_04` | 1.215 | -8.15 | -22.0 |  |
| `combo_05` | 1.304 | -7.88 | -22.0 |  |
| `combo_06` | 1.123 | -9.47 | -22.0 |  |
| `combo_07` | 1.251 | -7.87 | -22.0 |  |
| `combo_08` | 1.285 | -5.68 | -22.0 |  |
| `combo_big` | 2.258 | -6.53 | -20.0 |  |
| `upgrade_purchase` | 2.073 | -6.84 | -20.0 |  |
| `relief_tick` | 0.22 | -14.75 | -27.0 |  |
| `relief_tick_lo` | 0.248 | -14.78 | -27.0 |  |
| `relief_tick_hi` | 0.196 | -14.77 | -27.0 |  |
| `coin_tick` | 0.154 | -9.81 | -25.0 |  |
| `coin_tick_lo` | 0.173 | -9.99 | -25.0 |  |
| `coin_tick_hi` | 0.137 | -10.25 | -25.0 |  |
| `ui_click` | 0.064 | -12.48 | -23.94 |  |
| `ui_hover` | 0.054 | -19.23 | -29.92 |  |
| `ui_deny` | 0.184 | -16.09 | -25.99 |  |
| `bed_calm_loop` | 24.0 | -10.57 | -26.0 | seamless loop |

## Saucer Rampage (medium)

Side view, ground at the bottom. **Player**: alien pilot (idle 4, run 6, shoot 3) and the flying saucer (4-frame light/bob loop, two damage states, shield, shadow), tractor beam (6 frames), laser bolt, beam tile, muzzle flash and impact. **Enemies** by tier: farmers (pitchfork) + tractor, cops (pistol) + patrol car, soldiers (rifle) + jeep + tank, with the helicopter as the boss. Each human has walk (6), attack (4) and abducted (2) frames. **Effects**: explosion (8), shockwave, smoke, debris, abduction swirl, absorb pop, enemy projectiles. **Environment**: three 8-tile sets (farm, town, military base) and four background layers. **Progression UI**: 3 card frames (common/rare/legendary), 12 run-upgrade icons for "pick 1 of 3" cards, a permanent upgrade tree (12 icons, node frames locked/available/owned, link textures, background) and HUD icons.

Run upgrade icon names: `laser_damage`, `fire_rate`, `beam_power`, `saucer_armor`, `thrusters`, `abduct_range`, `chain_explosion`, `drones`, `biomass`, `crit_chance`, `bomb`, `slow_time`. Permanent tree icons: `hull_plating`, `energy_core`, `beam_tech`, `death_ray`, `cloaking`, `scrap_magnet`, `bio_lab`, `brain_jar`, `mind_control`, `shield_matrix`, `drone_bay`, `warp_drive`.

| File | Size | Frames | Alpha | Notes |
| --- | --- | --- | --- | --- |
| `abduct_pop_sheet.png` | 320x64 | 5 x 64x64 | transparent | Flash when a human is absorbed. |
| `abduct_swirl_sheet.png` | 576x96 | 6 x 96x96 | transparent | Rising swirl particles inside the beam. |
| `alien_idle_sheet.png` | 256x64 | 4 x 64x64 | transparent | Alien pilot idle. |
| `alien_run_sheet.png` | 384x64 | 6 x 64x64 | transparent | Alien pilot run. |
| `alien_shoot_sheet.png` | 192x64 | 3 x 64x64 | transparent | Alien raygun shot (frame 1 = flash). |
| `beam_cone_sheet.png` | 768x256 | 6 x 128x256 | transparent | Tractor beam cone (6 loop frames, top width 40 at the saucer, bottom 116). |
| `beam_mote_sheet.png` | 64x16 | 4 x 16x16 | transparent | Small beam particle. |
| `bg_panorama.png` | 960x540 | 1 | opaque | Full farm-town-base panorama (scroll it). |
| `bg_upgrade_tree.png` | 960x540 | 1 | opaque | Starfield background for the upgrade tree screen. |
| `bg_zone_base.png` | 960x540 | 1 | opaque | Zone background crop (soft, upscaled 1.5x). |
| `bg_zone_farm.png` | 960x540 | 1 | opaque | Zone background crop (soft, upscaled 1.5x). |
| `bg_zone_town.png` | 960x540 | 1 | opaque | Zone background crop (soft, upscaled 1.5x). |
| `card_frame_sheet.png` | 600x280 | 3 x 200x280 | transparent | Run upgrade card frame: 0 common, 1 rare, 2 legendary. Art window (18,40)-(182,150), title ribbon y 14-34, text box (18,160)-(182,262). |
| `cop_abducted_sheet.png` | 128x64 | 2 x 64x64 | transparent | Cop in the beam (2 frames). |
| `cop_attack_sheet.png` | 256x64 | 4 x 64x64 | transparent | Cop aims and fires; muzzle flash on frame 2. |
| `cop_walk_sheet.png` | 384x64 | 6 x 64x64 | transparent | Cop walk cycle (pistol low). |
| `debris_sheet.png` | 64x16 | 4 x 16x16 | transparent | Debris shards (4 variants). |
| `explosion_sheet.png` | 1024x128 | 8 x 128x128 | transparent | Explosion (8 frames). |
| `farmer_abducted_sheet.png` | 128x64 | 2 x 64x64 | transparent | Farmer lifted by the beam (2-frame flail). |
| `farmer_attack_sheet.png` | 256x64 | 4 x 64x64 | transparent | Farmer pitchfork thrust: wind-up, thrust, hit, recover. |
| `farmer_walk_sheet.png` | 384x64 | 6 x 64x64 | transparent | Farmer (pitchfork) walk cycle. |
| `helicopter_boss_sheet.png` | 768x128 | 4 x 192x128 | transparent | Helicopter boss (4 rotor positions). |
| `hud_icons_sheet.png` | 192x32 | 6 x 32x32 | transparent | HUD icons (frames): 0 biomass, 1 scrap, 2 energy, 3 health, 4 abducted, 5 wave flag. |
| `jeep_drive_sheet.png` | 512x80 | 4 x 128x80 | transparent | Military jeep with mounted gun. |
| `laser_beam_tile.png` | 64x24 | 1 | transparent | Tiling laser beam segment. |
| `laser_bolt_sheet.png` | 256x16 | 4 x 64x16 | transparent | Laser bolt projectile (4-frame flicker). |
| `laser_impact_sheet.png` | 320x64 | 5 x 64x64 | transparent | Laser impact burst. |
| `laser_muzzle_sheet.png` | 192x48 | 4 x 48x48 | transparent | Laser muzzle flash. |
| `patrolcar_drive_sheet.png` | 512x72 | 4 x 128x72 | transparent | Patrol car; siren alternates red/blue each frame. |
| `proj_bullet.png` | 16x8 | 1 | transparent | Enemy projectile. |
| `proj_missile_sheet.png` | 80x16 | 2 x 40x16 | transparent | Enemy projectile. |
| `proj_pitchfork.png` | 32x16 | 1 | transparent | Enemy projectile. |
| `proj_tank_shell.png` | 24x12 | 1 | transparent | Enemy projectile. |
| `run_icon_abduct_range.png` | 96x96 | 1 | transparent | Run-upgrade card icon (96x96). |
| `run_icon_beam_power.png` | 96x96 | 1 | transparent | Run-upgrade card icon (96x96). |
| `run_icon_biomass.png` | 96x96 | 1 | transparent | Run-upgrade card icon (96x96). |
| `run_icon_bomb.png` | 96x96 | 1 | transparent | Run-upgrade card icon (96x96). |
| `run_icon_chain_explosion.png` | 96x96 | 1 | transparent | Run-upgrade card icon (96x96). |
| `run_icon_crit_chance.png` | 96x96 | 1 | transparent | Run-upgrade card icon (96x96). |
| `run_icon_drones.png` | 96x96 | 1 | transparent | Run-upgrade card icon (96x96). |
| `run_icon_fire_rate.png` | 96x96 | 1 | transparent | Run-upgrade card icon (96x96). |
| `run_icon_laser_damage.png` | 96x96 | 1 | transparent | Run-upgrade card icon (96x96). |
| `run_icon_saucer_armor.png` | 96x96 | 1 | transparent | Run-upgrade card icon (96x96). |
| `run_icon_slow_time.png` | 96x96 | 1 | transparent | Run-upgrade card icon (96x96). |
| `run_icon_thrusters.png` | 96x96 | 1 | transparent | Run-upgrade card icon (96x96). |
| `saucer_damaged_1.png` | 160x96 | 1 | transparent | Saucer damage states (cracks + smoke). |
| `saucer_damaged_2.png` | 160x96 | 1 | transparent | Saucer damage states (cracks + smoke). |
| `saucer_idle_sheet.png` | 640x96 | 4 x 160x96 | transparent | Player saucer with blinking rim lights and bobbing pilot. |
| `saucer_nopilot.png` | 160x96 | 1 | transparent | Saucer, empty dome. |
| `saucer_shadow.png` | 160x32 | 1 | transparent | Ground shadow. |
| `saucer_shield_sheet.png` | 576x128 | 3 x 192x128 | transparent | Tintable energy shield (3-frame pulse). |
| `shockwave_sheet.png` | 640x128 | 5 x 128x128 | transparent | Tintable shockwave ring. |
| `smoke_puff_sheet.png` | 384x64 | 6 x 64x64 | transparent | Smoke puff. |
| `soldier_abducted_sheet.png` | 128x64 | 2 x 64x64 | transparent | Soldier in the beam (2 frames). |
| `soldier_attack_sheet.png` | 256x64 | 4 x 64x64 | transparent | Soldier shoots; muzzle flash on frame 2. |
| `soldier_walk_sheet.png` | 384x64 | 6 x 64x64 | transparent | Soldier walk cycle (rifle). |
| `tank_drive_sheet.png` | 640x96 | 4 x 160x96 | transparent | Tank tracks loop. |
| `tank_fire_sheet.png` | 480x96 | 3 x 160x96 | transparent | Tank fire: idle, fire+flash, recover. |
| `tiles_farm_sheet.png` | 512x64 | 8 x 64x64 | transparent | Farm tiles: 0 grass top, 1 dirt fill, 2 path top, 3 crop rows, 4 fence (prop), 5 hay bale (prop), 6 barn wall, 7 sunflower (prop). |
| `tiles_military_sheet.png` | 512x64 | 8 x 64x64 | transparent | Base tiles: 0 concrete top, 1 concrete fill, 2 sandbags (prop), 3 barrier (prop), 4 hazard stripes, 5 steel plate, 6 crate (prop), 7 barrel (prop). |
| `tiles_town_sheet.png` | 512x64 | 8 x 64x64 | transparent | Town tiles: 0 road top, 1 road fill, 2 sidewalk top, 3 brick wall, 4 window, 5 hydrant (prop), 6 bench (prop), 7 trash can (prop). |
| `tractor_drive_sheet.png` | 512x96 | 4 x 128x96 | transparent | Farm tractor (4-frame drive loop, exhaust puffs). |
| `tree_icon_beam_tech.png` | 64x64 | 1 | transparent | Permanent upgrade tree icon (64x64). |
| `tree_icon_bio_lab.png` | 64x64 | 1 | transparent | Permanent upgrade tree icon (64x64). |
| `tree_icon_brain_jar.png` | 64x64 | 1 | transparent | Permanent upgrade tree icon (64x64). |
| `tree_icon_cloaking.png` | 64x64 | 1 | transparent | Permanent upgrade tree icon (64x64). |
| `tree_icon_death_ray.png` | 64x64 | 1 | transparent | Permanent upgrade tree icon (64x64). |
| `tree_icon_drone_bay.png` | 64x64 | 1 | transparent | Permanent upgrade tree icon (64x64). |
| `tree_icon_energy_core.png` | 64x64 | 1 | transparent | Permanent upgrade tree icon (64x64). |
| `tree_icon_hull_plating.png` | 64x64 | 1 | transparent | Permanent upgrade tree icon (64x64). |
| `tree_icon_mind_control.png` | 64x64 | 1 | transparent | Permanent upgrade tree icon (64x64). |
| `tree_icon_scrap_magnet.png` | 64x64 | 1 | transparent | Permanent upgrade tree icon (64x64). |
| `tree_icon_shield_matrix.png` | 64x64 | 1 | transparent | Permanent upgrade tree icon (64x64). |
| `tree_icon_warp_drive.png` | 64x64 | 1 | transparent | Permanent upgrade tree icon (64x64). |
| `tree_link_sheet.png` | 128x10 | 2 x 64x10 | transparent | Tree link texture: 0 locked dashes, 1 active glow. 64x10, rotate/stretch. |
| `tree_node_sheet.png` | 264x88 | 3 x 88x88 | transparent | Tree node frame: 0 locked, 1 available, 2 owned (check badge). |

### Saucer Rampage audio

Same Python synthesis and mastering as above (WAV + OGG, peak -1.5 dBFS). `laser_1`-`laser_3`: exponentially falling saw+sine pew with a bright click, three pitch ranges; `laser_charge`; `beam_start` (rising sweep + noise), `beam_loop` (2.0 s seamless FM hum with shimmer, at a lower level), `beam_end`; `explosion_s/m/l` (noise sweep, falling sub thump, crackle, short reverb); `upgrade` (rising whoosh + bell arpeggio); `card_select`, `pickup_biomass`, `abduct_pop`, `hit_enemy`, `saucer_hit` (metallic clang), `wave_clear` (short fanfare).

| Sound | Length (s) | Peak dBFS | Active RMS dBFS | Notes |
| --- | --- | --- | --- | --- |
| `laser_1` | 0.2 | -7.02 | -18.96 |  |
| `laser_2` | 0.22 | -7.04 | -18.96 |  |
| `laser_3` | 0.24 | -7.38 | -18.96 |  |
| `laser_charge` | 0.595 | -12.45 | -22.02 |  |
| `beam_loop` | 2.0 | -15.65 | -24.91 | seamless loop |
| `beam_start` | 0.595 | -10.28 | -20.99 |  |
| `beam_end` | 0.5 | -11.26 | -21.98 |  |
| `explosion_s` | 0.844 | -1.53 | -17.0 |  |
| `explosion_m` | 1.135 | -1.5 | -17.06 |  |
| `explosion_l` | 1.737 | -1.5 | -18.25 |  |
| `upgrade` | 1.801 | -4.0 | -19.0 |  |
| `card_select` | 0.742 | -4.85 | -22.0 |  |
| `pickup_biomass` | 0.364 | -10.21 | -22.0 |  |
| `abduct_pop` | 0.284 | -9.46 | -20.0 |  |
| `hit_enemy` | 0.124 | -3.99 | -18.96 |  |
| `saucer_hit` | 0.847 | -1.64 | -18.0 |  |
| `wave_clear` | 2.459 | -5.84 | -19.0 |  |

## Tower Defense IT (high, simple first pass)

Server-room background (S-shaped glowing cable path from the left edge into the racks on the right), 4 towers (firewall, antivirus turret, coffee-fueled sysadmin, patch cannon; each idle + 3 fire frames), 4 enemies (virus, worm, trojan horse, ransomware boss padlock), projectiles, hit and death effects, HP bar parts, the breach warning banner and vignette, tower level pips, and UI icons.

`towerdef/path_waypoints.json` has the path centre-line as 960x540 pixel waypoints (entry at the left edge, breach point at the last waypoint where enemies drop into the racks). The path was traced from the background by colour, so treat the points as a starting layout for `Path2D`. Tower cells of 64x64 line up well with the background's floor tiles.

| File | Size | Frames | Alpha | Notes |
| --- | --- | --- | --- | --- |
| `bg_serverroom.png` | 960x540 | 1 | opaque | Server-room background with the glowing cable path. |
| `breach_banner_sheet.png` | 2048x80 | 4 x 512x80 | transparent | "BREACH DETECTED" banner, 4 flashing frames. |
| `breach_vignette.png` | 480x270 | 1 | transparent | Red edge vignette (480x270, scale 2x over the panel). |
| `enemy_death_sheet.png` | 384x64 | 6 x 64x64 | transparent | Tintable pixel pop death effect. |
| `enemy_ransomware_boss_sheet.png` | 512x128 | 4 x 128x128 | transparent | Ransomware boss (padlock). |
| `enemy_trojan_sheet.png` | 256x64 | 4 x 64x64 | transparent | Trojan (wooden horse) enemy. |
| `enemy_virus_sheet.png` | 192x48 | 4 x 48x48 | transparent | Virus enemy. |
| `enemy_worm_sheet.png` | 256x64 | 4 x 64x64 | transparent | Worm enemy. |
| `hit_spark_sheet.png` | 384x64 | 6 x 64x64 | transparent | Tintable hit spark. |
| `hp_bar_bg.png` | 48x8 | 1 | transparent | HP bar background. |
| `hp_bar_fill.png` | 44x4 | 1 | transparent | HP bar fill (white, tint it). |
| `projectiles_sheet.png` | 64x16 | 4 x 16x16 | transparent | Projectiles: 0 flame ball, 1 antivirus pill, 2 coffee drop, 3 patch. |
| `range_ring.png` | 256x256 | 1 | transparent | White range ring, tint + scale. |
| `tile_highlight_sheet.png` | 128x64 | 2 x 64x64 | transparent | Placement highlight: 0 valid, 1 invalid. |
| `tower_antivirus_barrel.png` | 64x64 | 1 | transparent | Antivirus barrel pointing right; rotate around (32,36). |
| `tower_antivirus_base.png` | 64x64 | 1 | transparent | Antivirus base (rotation-free). |
| `tower_antivirus_sheet.png` | 256x64 | 4 x 64x64 | transparent | Antivirus turret, composited (frame 0 idle, 1-3 firing). Use base + barrel for aiming. |
| `tower_firewall_sheet.png` | 256x64 | 4 x 64x64 | transparent | Firewall tower (brick wall + flames); fire frames flare. |
| `tower_level_pips_sheet.png` | 72x8 | 3 x 24x8 | transparent | Tower level pips (1, 2, 3 filled). |
| `tower_patchcannon_sheet.png` | 256x64 | 4 x 64x64 | transparent | Patch cannon (amber band-aid barrel). |
| `tower_sysadmin_sheet.png` | 256x64 | 4 x 64x64 | transparent | Coffee-fueled sysadmin throws coffee. |
| `ui_icons_sheet.png` | 480x48 | 10 x 48x48 | transparent | UI icons (frames): 0 bytes/cash, 1 lives/server, 2 wave, 3 play, 4 fast-forward, 5 pause, 6 sell, 7 upgrade, 8 range, 9 alert. |



## Saucer Rampage v2: top-down wave-survival arena shooter (added later)

The owner redesigned Saucer Rampage as a top-down wave-survival arena shooter. The player is an alien **on foot** with a big green head and a big gun, killing waves of humans (the existing farmer / cop / soldier / vehicle / helicopter-boss sprites in `saucer/` are reused). Kills drop XP orbs; level-ups give temporary run upgrades; long-term XP buys permanent upgrades. All new files are in **`saucer/v2/`** with the same style, palette and rules as before (transparent PNG, horizontal or grid sprite sheets with documented frame sizes). The earlier side-view Saucer assets in `saucer/` are untouched.

* Atlas: `saucer/v2/atlas_saucer_v2.png` (2048x2048) + `atlas_saucer_v2.json` (rect, frame_w, frame_h, frames_per_row, rows for every v2 PNG).
* Contact sheet: the v2 sections are appended at the bottom of [`contact_sheet.png`](contact_sheet.png).
* Generators: `_tools/gen_v2_player.py`, `_tools/gen_v2_pickups.py`, `_tools/gen_v2_icons.py`, `_tools/gen_audio_v2.py`, `_tools/build_v2.py` (atlas + contact sheet), `_tools/readme_v2.py`.

### Player alien and gun layer

* Player frames are 96x96. The ground point (between the feet) is about **(48, 84)** in each frame.
* Directional sheets are **grids**: rows = direction, columns = animation frame. Row order: **0 down, 1 down-right, 2 right, 3 up-right, 4 up, 5 up-left, 6 left, 7 down-left** (clockwise from down). In Godot use `Sprite2D` with `hframes = columns`, `vframes = 8`, and `frame = row * columns + column`.
* The **gun is a separate sprite** that rotates toward the aim. It is drawn pointing right, with its pivot at the grip. Put the gun in a child `Node2D` at the hand position and set its rotation to the aim angle. Set the sprite `offset` so the grip is at the node origin: offset = -(pivot) for a centred sprite, or use `centered = false` and offset = -pivot.
* Gun pivots (pixels from the top-left of the gun PNG): Ray Blaster **(22, 27)**, Plasma Shotgun **(22, 31)**, Disintegrator Beam **(21, 28)**.
* Draw order: when the aim points away from the camera (up half: up-right, up, up-left), draw the gun **behind** the player; otherwise in front. Muzzle flashes are separate and should be placed at the barrel tip and rotated with the gun (emitter at the left edge of the flash frame).

Suggested hand (gun pivot) position per facing direction, in the 96x96 player frame:

| Row | Direction | Hand position |
| --- | --- | --- |
| 0 | down | (57, 81.5) |
| 1 | down-right | (62.3, 79.3) |
| 2 | right | (64.5, 74) |
| 3 | up-right | (62.3, 68.7) |
| 4 | up | (57, 66.5) |
| 5 | up-left | (51.7, 68.7) |
| 6 | left | (49.5, 74) |
| 7 | down-left | (51.7, 79.3) |

### Asset list (v2)

| File | Size | Frames | Alpha | Notes |
| --- | --- | --- | --- | --- |
| `v2/beam_disintegrator_end_sheet.png` | 256x64 | 4 x 64x64 | transparent | Beam impact burst at the far end, 4 frames. |
| `v2/beam_disintegrator_start_sheet.png` | 192x48 | 4 x 48x48 | transparent | Beam glow at the muzzle, 4 frames. |
| `v2/beam_disintegrator_tile_sheet.png` | 256x32 | 4 x 64x32 | transparent | Beam body, 4 frames, tiles horizontally (seamless left/right). Stretch/scale X for length, rotate to aim. Origin at the muzzle. |
| `v2/gun_disintegrator_beam.png` | 80x40 | 1 | transparent | Disintegrator Beam (piercing continuous beam). Points right. Grip/pivot (21, 28). |
| `v2/gun_plasma_shotgun.png` | 72x44 | 1 | transparent | Plasma Shotgun (spread). Points right. Grip/pivot (22, 31). |
| `v2/gun_ray_blaster.png` | 64x40 | 1 | transparent | Ray Blaster (balanced). Separate layer, points right. Grip/pivot (22, 27). |
| `v2/guntree_disintegrator_beam_node1_base.png` | 96x96 | 1 | transparent | Gun-tree node 1: base gun. |
| `v2/guntree_disintegrator_beam_node2_wider_beam.png` | 96x96 | 1 | transparent | Gun-tree node 2: wider beam. |
| `v2/guntree_disintegrator_beam_node3_longer_beam.png` | 96x96 | 1 | transparent | Gun-tree node 3: longer beam. |
| `v2/guntree_disintegrator_beam_node4_overcharge.png` | 96x96 | 1 | transparent | Gun-tree node 4: overcharge. |
| `v2/guntree_disintegrator_beam_node5_chain.png` | 96x96 | 1 | transparent | Gun-tree node 5: chain. |
| `v2/guntree_plasma_shotgun_node1_base.png` | 96x96 | 1 | transparent | Gun-tree node 1: base gun. |
| `v2/guntree_plasma_shotgun_node2_wide_spread.png` | 96x96 | 1 | transparent | Gun-tree node 2: wide spread. |
| `v2/guntree_plasma_shotgun_node3_extra_pellets.png` | 96x96 | 1 | transparent | Gun-tree node 3: extra pellets. |
| `v2/guntree_plasma_shotgun_node4_knockback.png` | 96x96 | 1 | transparent | Gun-tree node 4: knockback. |
| `v2/guntree_plasma_shotgun_node5_plasma_burn.png` | 96x96 | 1 | transparent | Gun-tree node 5: plasma burn. |
| `v2/guntree_ray_blaster_node1_base.png` | 96x96 | 1 | transparent | Gun-tree node 1: base gun. |
| `v2/guntree_ray_blaster_node2_rapid.png` | 96x96 | 1 | transparent | Gun-tree node 2: rapid fire (chevrons). |
| `v2/guntree_ray_blaster_node3_charged.png` | 96x96 | 1 | transparent | Gun-tree node 3: charged shot. |
| `v2/guntree_ray_blaster_node4_piercing.png` | 96x96 | 1 | transparent | Gun-tree node 4: piercing shot. |
| `v2/guntree_ray_blaster_node5_ricochet.png` | 96x96 | 1 | transparent | Gun-tree node 5: ricochet. |
| `v2/levelup_banner_sheet.png` | 2048x112 | 4 x 512x112 | transparent | "LEVEL UP!" banner, 4 frames with twinkle; 512x112. |
| `v2/levelup_icon_armor.png` | 96x96 | 1 | transparent | Level-up card icon (temporary run upgrade): armor. |
| `v2/levelup_icon_crit.png` | 96x96 | 1 | transparent | Level-up card icon (temporary run upgrade): crit. |
| `v2/levelup_icon_damage.png` | 96x96 | 1 | transparent | Level-up card icon (temporary run upgrade): damage. |
| `v2/levelup_icon_fire_rate.png` | 96x96 | 1 | transparent | Level-up card icon (temporary run upgrade): fire rate. |
| `v2/levelup_icon_magnet.png` | 96x96 | 1 | transparent | Level-up card icon (temporary run upgrade): magnet (XP pull). |
| `v2/levelup_icon_max_hp.png` | 96x96 | 1 | transparent | Level-up card icon (temporary run upgrade): max HP. |
| `v2/levelup_icon_move_speed.png` | 96x96 | 1 | transparent | Level-up card icon (temporary run upgrade): move speed. |
| `v2/levelup_icon_pierce.png` | 96x96 | 1 | transparent | Level-up card icon (temporary run upgrade): pierce. |
| `v2/levelup_icon_projectile_count.png` | 96x96 | 1 | transparent | Level-up card icon (temporary run upgrade): projectile count. |
| `v2/levelup_icon_regen.png` | 96x96 | 1 | transparent | Level-up card icon (temporary run upgrade): regen. |
| `v2/muzzle_flash_beam_sheet.png` | 192x48 | 4 x 48x48 | transparent | Muzzle flash for Disintegrator, 4 frames, emitter at left edge. |
| `v2/muzzle_flash_plasma_sheet.png` | 192x48 | 4 x 48x48 | transparent | Muzzle flash for Plasma Shotgun (spread cone), 4 frames, emitter at left edge. |
| `v2/muzzle_flash_ray_sheet.png` | 192x48 | 4 x 48x48 | transparent | Muzzle flash for Ray Blaster, 4 frames; the emitter is at the left edge (x about 10, y 24). Rotate with the gun. |
| `v2/perm_fire_rate.png` | 96x96 | 1 | transparent | Permanent: fire rate. |
| `v2/perm_luck.png` | 96x96 | 1 | transparent | Permanent: luck (bonus, optional). |
| `v2/perm_starting_xp.png` | 96x96 | 1 | transparent | Permanent: starting XP. |
| `v2/perm_weapon_upgrade.png` | 96x96 | 1 | transparent | Permanent: weapon upgrade. |
| `v2/perm_xp_boost.png` | 96x96 | 1 | transparent | Permanent: XP boost. |
| `v2/perm_xp_radius.png` | 96x96 | 1 | transparent | Permanent: XP pickup radius. |
| `v2/pickup_beacon_beam_sheet.png` | 768x256 | 6 x 128x256 | transparent | Beam from the mothership down to the beacon, 6 frames, 128x256 per frame. |
| `v2/pickup_beacon_ground_sheet.png` | 256x64 | 4 x 64x64 | transparent | Mothership beacon pickup on the ground, 4-frame bob. |
| `v2/pickup_beacon_planted_sheet.png` | 256x64 | 4 x 64x64 | transparent | Planted beacon, 4 frames with expanding ground pulse ring. |
| `v2/pickup_beacon_vortex_sheet.png` | 1152x192 | 6 x 192x192 | transparent | Swirling vortex on the ground that pulls XP, 6-frame loop, 192x192. |
| `v2/pickup_mech_ground_sheet.png` | 320x80 | 4 x 80x80 | transparent | Robot mech pickup on the ground, 4-frame bob. |
| `v2/pickup_mech_idle.png` | 112x112 | 1 | transparent | Mech with pilot, idle. |
| `v2/pickup_mech_walk_sheet.png` | 672x112 | 6 x 112x112 | transparent | Mech with the alien in the cockpit, top-down walk, 6 frames. |
| `v2/pickup_rapidfire_aura_sheet.png` | 768x128 | 6 x 128x128 | transparent | Rapid Fire aura around the player, 6-frame rotating loop, 128x128. |
| `v2/pickup_rapidfire_ground_sheet.png` | 256x64 | 4 x 64x64 | transparent | Rapid Fire pickup (lightning orb), 4-frame bob. |
| `v2/pickup_saucer_ground_sheet.png` | 256x64 | 4 x 64x64 | transparent | Saucer pickup on the ground, 4-frame bob with ground glow. |
| `v2/pickup_saucer_inuse_sheet.png` | 384x96 | 4 x 96x96 | transparent | Player in the saucer, 4-frame bob with blinking rim lights and underside glow. Top-down. |
| `v2/pickup_saucer_shield_sheet.png` | 512x128 | 4 x 128x128 | transparent | Invincibility shield bubble, 4-frame pulse; draw over the saucer. |
| `v2/player_death_sheet.png` | 576x96 | 6 x 96x96 | transparent | Player death, 6 frames 96x96: 0 hurt flash, 1 stagger, 2 fallen on its side, 3-5 fade out while a soul wisp rises. |
| `v2/player_hurt_sheet.png` | 192x768 | 8 rows x 2 cols, 96x96 | transparent | Player hurt, grid 8 rows x 2 columns: frame 0 = strong red flash with X eyes, frame 1 = light flash. |
| `v2/player_idle_sheet.png` | 384x768 | 8 rows x 4 cols, 96x96 | transparent | Player alien idle, **grid**: 8 rows (direction) x 4 columns (frames). Row order top to bottom: down, down-right, right, up-right, up, up-left, left, down-left. |
| `v2/player_run_sheet.png` | 576x768 | 8 rows x 6 cols, 96x96 | transparent | Player alien run, grid 8 rows (same direction order) x 6 columns. |
| `v2/proj_plasma_pellet_sheet.png` | 72x24 | 3 x 24x24 | transparent | Plasma pellet, 3-frame pulse. Spawn several at spread angles. |
| `v2/proj_ray_blaster_sheet.png` | 144x20 | 3 x 48x20 | transparent | Ray Blaster bolt, 3-frame flicker, points right. |
| `v2/xp_bar_fill.png` | 32x16 | 1 | opaque | White fill (32x16) for the XP bar; tint it (e.g. gold/teal) and scale X by progress. Put it under the frame. |
| `v2/xp_bar_frame.png` | 320x32 | 1 | transparent | XP bar frame, **9-slice** margin 12. Inner trough is (8,8)-(312,24). |
| `v2/xp_orb_l_sheet.png` | 192x48 | 4 x 48x48 | transparent | Large XP orb (gold gem with sparkles), 4-frame bob. |
| `v2/xp_orb_m_sheet.png` | 192x48 | 4 x 48x48 | transparent | Medium XP orb (blue gem), 4-frame bob. |
| `v2/xp_orb_s_sheet.png` | 192x48 | 4 x 48x48 | transparent | Small XP orb (green gem), 4-frame bob.  |
| `v2/xp_pickup_sparkle_sheet.png` | 384x64 | 6 x 64x64 | transparent | Pickup sparkle burst, 6 frames, play once at the player. |

### v2 audio

Synthesized in Python like the earlier audio (numpy/scipy, no samples). 44.1 kHz 16-bit WAV in `saucer/v2/audio/wav/`, OGG copies in `saucer/v2/audio/ogg/`. Peak-limited to -1.5 dBFS; levels in `audio_report.json`; overview image `audio/audio_overview.png`. Files ending `_lo` / `_hi` are about -2 / +2 semitone pitch variants (resampled). `beam_disintegrator_loop` is a seamless 2.0 s loop (set Loop on import). Beam use: play `beam_disintegrator_start`, loop `beam_disintegrator_loop` while held, play `beam_disintegrator_end` on release.

| Sound | Length (s) | Peak dBFS | RMS dBFS | Notes |
| --- | --- | --- | --- | --- |
| `v2/audio/wav/gun_ray_blaster_1.wav` (+ ogg) | 0.22 | -3.28 | -10.05 |  |
| `v2/audio/wav/gun_ray_blaster_1_lo.wav` (+ ogg) | 0.248 | -2.92 | -9.99 |  |
| `v2/audio/wav/gun_ray_blaster_1_hi.wav` (+ ogg) | 0.196 | -3.34 | -10.0 |  |
| `v2/audio/wav/gun_ray_blaster_2.wav` (+ ogg) | 0.22 | -1.93 | -9.99 |  |
| `v2/audio/wav/gun_ray_blaster_2_lo.wav` (+ ogg) | 0.248 | -1.73 | -9.95 |  |
| `v2/audio/wav/gun_ray_blaster_2_hi.wav` (+ ogg) | 0.196 | -2.82 | -9.99 |  |
| `v2/audio/wav/gun_ray_blaster_3.wav` (+ ogg) | 0.22 | -1.5 | -9.96 |  |
| `v2/audio/wav/gun_ray_blaster_3_lo.wav` (+ ogg) | 0.248 | -2.47 | -9.98 |  |
| `v2/audio/wav/gun_ray_blaster_3_hi.wav` (+ ogg) | 0.196 | -2.66 | -9.99 |  |
| `v2/audio/wav/gun_plasma_shotgun_1.wav` (+ ogg) | 0.454 | -5.59 | -9.11 |  |
| `v2/audio/wav/gun_plasma_shotgun_1_lo.wav` (+ ogg) | 0.51 | -2.74 | -8.99 |  |
| `v2/audio/wav/gun_plasma_shotgun_1_hi.wav` (+ ogg) | 0.404 | -4.14 | -9.07 |  |
| `v2/audio/wav/gun_plasma_shotgun_2.wav` (+ ogg) | 0.454 | -5.57 | -9.14 |  |
| `v2/audio/wav/gun_plasma_shotgun_2_lo.wav` (+ ogg) | 0.51 | -3.11 | -9.01 |  |
| `v2/audio/wav/gun_plasma_shotgun_2_hi.wav` (+ ogg) | 0.404 | -3.61 | -9.05 |  |
| `v2/audio/wav/gun_plasma_shotgun_3.wav` (+ ogg) | 0.454 | -5.65 | -9.06 |  |
| `v2/audio/wav/gun_plasma_shotgun_3_lo.wav` (+ ogg) | 0.51 | -2.56 | -8.95 |  |
| `v2/audio/wav/gun_plasma_shotgun_3_hi.wav` (+ ogg) | 0.404 | -3.62 | -9.03 |  |
| `v2/audio/wav/beam_disintegrator_loop.wav` (+ ogg) | 2.0 | -12.79 | -6.25 | seamless loop |
| `v2/audio/wav/beam_disintegrator_start.wav` (+ ogg) | 0.3 | -10.15 | -14.04 |  |
| `v2/audio/wav/beam_disintegrator_end.wav` (+ ogg) | 0.35 | -6.79 | -16.8 |  |
| `v2/audio/wav/xp_pickup_s.wav` (+ ogg) | 0.404 | -9.32 | -10.18 |  |
| `v2/audio/wav/xp_pickup_s_lo.wav` (+ ogg) | 0.454 | -9.31 | -10.15 |  |
| `v2/audio/wav/xp_pickup_s_hi.wav` (+ ogg) | 0.359 | -9.32 | -10.14 |  |
| `v2/audio/wav/xp_pickup_m.wav` (+ ogg) | 0.404 | -9.3 | -10.14 |  |
| `v2/audio/wav/xp_pickup_m_lo.wav` (+ ogg) | 0.454 | -9.32 | -10.12 |  |
| `v2/audio/wav/xp_pickup_m_hi.wav` (+ ogg) | 0.359 | -9.3 | -10.11 |  |
| `v2/audio/wav/xp_pickup_l.wav` (+ ogg) | 0.404 | -9.07 | -10.11 |  |
| `v2/audio/wav/xp_pickup_l_lo.wav` (+ ogg) | 0.454 | -9.14 | -10.08 |  |
| `v2/audio/wav/xp_pickup_l_hi.wav` (+ ogg) | 0.359 | -9.2 | -10.03 |  |
| `v2/audio/wav/levelup_fanfare.wav` (+ ogg) | 2.719 | -4.89 | -6.48 |  |
| `v2/audio/wav/pickup_saucer_activate.wav` (+ ogg) | 1.866 | -5.58 | -13.64 |  |
| `v2/audio/wav/pickup_beacon_activate.wav` (+ ogg) | 2.447 | -5.63 | -9.71 |  |
| `v2/audio/wav/pickup_mech_activate.wav` (+ ogg) | 1.054 | -1.5 | -9.82 |  |
| `v2/audio/wav/pickup_rapidfire_activate.wav` (+ ogg) | 0.739 | -8.25 | -15.36 |  |
| `v2/audio/wav/mech_footstep_1.wav` (+ ogg) | 0.404 | -2.68 | -9.94 |  |
| `v2/audio/wav/mech_footstep_2.wav` (+ ogg) | 0.404 | -3.01 | -9.91 |  |
| `v2/audio/wav/mech_footstep_3.wav` (+ ogg) | 0.404 | -2.75 | -9.91 |  |
| `v2/audio/wav/mech_footstep_4.wav` (+ ogg) | 0.404 | -2.44 | -10.06 |  |

Not listened to (no audio output here); checked by waveform, spectrogram, level and loop-seam measurement.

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
