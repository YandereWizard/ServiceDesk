import sys, glob, os, json, math, zipfile
sys.path.insert(0, '/workspace/servicedesk-minigame-art/_tools')
from PIL import Image, ImageDraw, ImageFont
ROOT = '/workspace/servicedesk-minigame-art'
GAMES = {'autoslicer': 'Auto Slicer (easy)', 'saucer': 'Saucer Rampage (medium)', 'towerdef': 'Tower Defense IT (high)'}
FW = {  # frame width for sheets (default = frame height)
 'combo_digits_sheet': 48, 'shop_button_sheet': 200, 'shop_row_sheet': 296, 'pip_sheet': 16, 'juice_droplets_sheet': 32, 'sparkle_sheet': 32,
 'combo_burst_sheet': 160, 'juice_splash_sheet': 128, 'slash_flash_sheet': 128, 'auto_blade_spin_sheet': 96,
 'tractor_drive_sheet': 128, 'patrolcar_drive_sheet': 128, 'jeep_drive_sheet': 128, 'tank_drive_sheet': 160, 'tank_fire_sheet': 160, 'helicopter_boss_sheet': 192,
 'saucer_idle_sheet': 160, 'saucer_shield_sheet': 192, 'beam_cone_sheet': 128, 'laser_bolt_sheet': 64, 'laser_muzzle_sheet': 48, 'laser_impact_sheet': 64,
 'explosion_sheet': 128, 'smoke_puff_sheet': 64, 'debris_sheet': 16, 'shockwave_sheet': 128, 'abduct_swirl_sheet': 96, 'abduct_pop_sheet': 64, 'beam_mote_sheet': 16,
 'proj_missile_sheet': 40, 'tiles_farm_sheet': 64, 'tiles_town_sheet': 64, 'tiles_military_sheet': 64, 'tree_node_sheet': 88, 'tree_link_sheet': 64, 'card_frame_sheet': 200,
 'hud_icons_sheet': 32, 'tower_level_pips_sheet': 24, 'enemy_virus_sheet': 48, 'enemy_ransomware_boss_sheet': 128, 'enemy_death_sheet': 64, 'hit_spark_sheet': 64,
 'projectiles_sheet': 16, 'breach_banner_sheet': 512, 'ui_icons_sheet': 48, 'tile_highlight_sheet': 64,
}
def info(path):
    im = Image.open(path); n = os.path.basename(path)[:-4]; w, h = im.size
    if n.endswith('_sheet'):
        fw = FW.get(n, h); return w, h, fw, h, w//fw
    return w, h, w, h, 1
def has_alpha(path):
    im = Image.open(path)
    if im.mode != 'RGBA': return False
    return im.getchannel('A').getextrema()[0] < 255

# ------------- atlases -------------
def pack(game):
    files = sorted(glob.glob(f'{ROOT}/{game}/*.png'))
    items = []
    for f in files:
        n = os.path.basename(f)[:-4]
        if n.startswith('bg_') or n.startswith('atlas_') or n in ('shop_panel',): continue
        im = Image.open(f).convert('RGBA'); items.append((n, im))
    items.sort(key=lambda t: (-t[1].height, -t[1].width))
    W = 2048; x = y = rowh = 0; place = []
    for n, im in items:
        if x+im.width+2 > W: x = 0; y += rowh+2; rowh = 0
        place.append((n, im, x, y)); x += im.width+2; rowh = max(rowh, im.height)
    H = 1
    while H < y+rowh: H *= 2
    atlas = Image.new('RGBA', (W, H), (0, 0, 0, 0)); meta = {}
    for n, im, px, py in place:
        atlas.paste(im, (px, py))
        _, _, fw, fh, fc = info(f'{ROOT}/{game}/{n}.png')
        meta[n] = {'x': px, 'y': py, 'w': im.width, 'h': im.height, 'frame_w': fw, 'frame_h': fh, 'frames': fc}
    atlas.save(f'{ROOT}/{game}/atlas_{game}.png', optimize=True)
    json.dump({'image': f'atlas_{game}.png', 'size': [W, H], 'sprites': meta}, open(f'{ROOT}/{game}/atlas_{game}.json', 'w'), indent=1)
    return W, H, len(meta)
atl = {g: pack(g) for g in GAMES}
print(atl)

# ------------- contact sheet -------------
F = lambda s, b=False: ImageFont.truetype('/usr/share/fonts/truetype/sand-box/google/Nunito/Nunito-VariableFont_wght.ttf', s)
fb = F(26); fm = F(14); fs = F(12)
try: fb.set_variation_by_axes([800])
except Exception: pass
SHEET_W = 1800; bg = (18, 24, 32)
def checker(im):
    c = Image.new('RGBA', im.size, (30, 40, 52, 255)); d = ImageDraw.Draw(c)
    for yy in range(0, im.height, 12):
        for xx in range(0, im.width, 12):
            if (xx//12+yy//12) % 2: d.rectangle([xx, yy, xx+11, yy+11], fill=(38, 50, 64, 255))
    c.alpha_composite(im.convert('RGBA')); return c
def fruit_strip():
    names = ['apple', 'orange', 'watermelon', 'kiwi', 'lemon', 'strawberry', 'banana', 'pineapple', 'golden_apple']
    ims = []
    for n in names:
        row = Image.new('RGBA', (384, 128), (0, 0, 0, 0))
        for j, s in enumerate(['', '_half_l', '_half_r']): row.alpha_composite(Image.open(f'{ROOT}/autoslicer/fruit_{n}{s}.png'), (j*128, 0))
        ims.append(row)
    sh = Image.new('RGBA', (384*3, 128*3), (0, 0, 0, 0))
    for i, r in enumerate(ims): sh.alpha_composite(r, ((i % 3)*384, (i//3)*128))
    return sh
def section(title, subtitle, items, maxw=420, maxh=260):
    """items: (label, PIL image, scale)"""
    cells = []
    for label, im, sc in items:
        im = im.convert('RGBA'); s = sc
        if im.width*s > maxw: s = maxw/im.width
        if im.height*s > maxh: s = min(s, maxh/im.height)
        im2 = im.resize((max(1, int(im.width*s)), max(1, int(im.height*s))), Image.LANCZOS if s < 1 else Image.NEAREST if s > 1.99 else Image.BICUBIC)
        cells.append((label, checker(im2)))
    x = 20; y = 70; rowh = 0; pos = []
    _d = ImageDraw.Draw(Image.new('RGB', (10, 10)))
    for label, im in cells:
        cw = max(im.width, int(_d.textlength(label, font=fs)))
        if x+cw > SHEET_W-20: x = 20; y += rowh+34; rowh = 0
        pos.append((label, im, x, y)); x += cw+22; rowh = max(rowh, im.height)
    total_h = y+rowh+40
    sec = Image.new('RGB', (SHEET_W, total_h), bg); d = ImageDraw.Draw(sec)
    d.text((20, 14), title, font=fb, fill=(94, 196, 176)); d.text((20, 46), subtitle, font=fs, fill=(150, 168, 184))
    for label, im, px, py in pos:
        sec.paste(im.convert('RGB'), (px, py)); d.text((px, py+im.height+4), label, font=fs, fill=(210, 220, 228))
    return sec
def L(game, name, sc=1.0, label=None):
    p = f'{ROOT}/{game}/{name}.png'; w, h, fw, fh, fc = info(p)
    return (label or f'{name}  {w}x{h}' + (f' ({fc}x {fw}x{fh})' if fc > 1 else ''), Image.open(p), sc)
secs = []
A = lambda *n: [L('autoslicer', x) for x in n]
secs.append(section('Auto Slicer (easy)  -  Fruit: whole + left half + right half, 128x128 each', 'Semi-flat style, thin dark outlines, rim-light cel shading; palette from servicedesk-art', [('9 fruits (whole | half L | half R), 128x128 each', fruit_strip(), 1.0)], 1160, 400))
secs.append(section('Auto Slicer  -  effects, blades, UI', 'tintable white particles (juice splash, droplets, sparkle, burst) | 3 blade tiers | upgrade shop', [
    L('autoslicer', 'juice_splash_sheet', 1.0), L('autoslicer', 'juice_droplets_sheet', 2), L('autoslicer', 'sparkle_sheet', 2), L('autoslicer', 'slash_trail', 1), L('autoslicer', 'slash_flash_sheet', 1),
    L('autoslicer', 'combo_burst_sheet', 1), L('autoslicer', 'auto_blade_spin_sheet', 1), L('autoslicer', 'blade_tier1', 1.5), L('autoslicer', 'blade_tier2', 1.5), L('autoslicer', 'blade_tier3', 1.5),
    L('autoslicer', 'combo_digits_sheet', 1), L('autoslicer', 'combo_word_nice', 1), L('autoslicer', 'combo_word_juicy', 1), L('autoslicer', 'combo_word_amazing', 1), L('autoslicer', 'combo_badge', 1.5),
    L('autoslicer', 'icon_slice_speed', 1.4), L('autoslicer', 'icon_multi_slice', 1.4), L('autoslicer', 'icon_auto_slicer', 1.4), L('autoslicer', 'icon_juice_multiplier', 1.4), L('autoslicer', 'icon_coin', 2), L('autoslicer', 'icon_relief', 2), L('autoslicer', 'pip_sheet', 3),
    L('autoslicer', 'shop_panel', .8), L('autoslicer', 'shop_button_sheet', 1), L('autoslicer', 'shop_row_sheet', 1), L('autoslicer', 'fruit_shadow', 1)], 560, 300))
bgsec = section('Backgrounds (960x540, opaque)', 'generated with the image tool, resized; the Saucer zone backgrounds are crops of the panorama', [
    ('autoslicer/bg_autoslicer  960x540', Image.open(f'{ROOT}/autoslicer/bg_autoslicer.png'), .45), ('saucer/bg_panorama', Image.open(f'{ROOT}/saucer/bg_panorama.png'), .45),
    ('saucer/bg_zone_farm', Image.open(f'{ROOT}/saucer/bg_zone_farm.png'), .45), ('saucer/bg_zone_town', Image.open(f'{ROOT}/saucer/bg_zone_town.png'), .45), ('saucer/bg_zone_base', Image.open(f'{ROOT}/saucer/bg_zone_base.png'), .45),
    ('saucer/bg_upgrade_tree', Image.open(f'{ROOT}/saucer/bg_upgrade_tree.png'), .45), ('towerdef/bg_serverroom', Image.open(f'{ROOT}/towerdef/bg_serverroom.png'), .45)], 430, 250)
secs.append(bgsec)
secs.append(section('Saucer Rampage (medium)  -  characters (64x64 frames; walk 6, attack 4, abducted 2)', 'farmer -> cop -> soldier tiers; alien pilot idle 4 / run 6 / shoot 3; all face right (flip_h in Godot)', [L('saucer', n, 1.0) for n in
    ['farmer_walk_sheet', 'farmer_attack_sheet', 'farmer_abducted_sheet', 'cop_walk_sheet', 'cop_attack_sheet', 'cop_abducted_sheet', 'soldier_walk_sheet', 'soldier_attack_sheet', 'soldier_abducted_sheet', 'alien_idle_sheet', 'alien_run_sheet', 'alien_shoot_sheet']], 400, 80))
secs.append(section('Saucer Rampage  -  vehicles, boss, saucer, effects', '4-frame drive loops; tank fire 3; helicopter boss 4; beam cone 6; explosion 8', [L('saucer', n, 1.0) for n in
    ['tractor_drive_sheet', 'patrolcar_drive_sheet', 'jeep_drive_sheet', 'tank_drive_sheet', 'tank_fire_sheet', 'helicopter_boss_sheet', 'saucer_idle_sheet', 'saucer_damaged_1', 'saucer_damaged_2', 'saucer_shield_sheet', 'beam_cone_sheet', 'explosion_sheet', 'shockwave_sheet', 'smoke_puff_sheet', 'laser_bolt_sheet', 'laser_muzzle_sheet', 'laser_impact_sheet', 'abduct_swirl_sheet', 'abduct_pop_sheet', 'beam_mote_sheet', 'debris_sheet', 'proj_pitchfork', 'proj_bullet', 'proj_tank_shell', 'proj_missile_sheet']], 560, 300))
secs.append(section('Saucer Rampage  -  environment tiles (64x64), cards, upgrade icons, tree', 'tile order is listed in the README; run-upgrade icons 96x96; permanent-tree icons 64x64', [L('saucer', n, 1.0) for n in
    ['tiles_farm_sheet', 'tiles_town_sheet', 'tiles_military_sheet', 'card_frame_sheet', 'tree_node_sheet', 'tree_link_sheet', 'hud_icons_sheet']] +
    [(f'run_icon_{n}', Image.open(f), 1.0) for n, f in [(os.path.basename(f)[9:-4], f) for f in sorted(glob.glob(f'{ROOT}/saucer/run_icon_*.png'))]] +
    [(f'tree_icon_{os.path.basename(f)[10:-4]}', Image.open(f), 1.5) for f in sorted(glob.glob(f'{ROOT}/saucer/tree_icon_*.png'))], 640, 300))
secs.append(section('Tower Defense IT (high)  -  towers (64x64: idle + 3 fire frames), enemies, effects, UI', 'simple first pass; path centre-line is in path_waypoints.json', [L('towerdef', n, 1.5) for n in
    ['tower_firewall_sheet', 'tower_antivirus_sheet', 'tower_sysadmin_sheet', 'tower_patchcannon_sheet', 'enemy_virus_sheet', 'enemy_worm_sheet', 'enemy_trojan_sheet', 'enemy_ransomware_boss_sheet', 'enemy_death_sheet', 'hit_spark_sheet', 'projectiles_sheet', 'tower_antivirus_base', 'tower_antivirus_barrel', 'tower_level_pips_sheet', 'hp_bar_bg', 'hp_bar_fill', 'ui_icons_sheet', 'tile_highlight_sheet', 'range_ring', 'breach_banner_sheet']], 640, 260))
# audio panels
aud = [Image.open(f'{ROOT}/autoslicer/audio/audio_overview.png'), Image.open(f'{ROOT}/saucer/audio/audio_overview.png')]
secs.append(section('Audio waveforms + spectrograms (selection)', 'Auto Slicer: whooshes, wet/soft, crunchy, juicy, melon slices, splash, rising combo chimes, purchase, calm loop | Saucer: laser, beam, explosion, upgrade ...', [('autoslicer/audio (12 of 90 files)', aud[0], 1.0), ('saucer/audio (12 of 17 files)', aud[1], 1.0)], 900, 500))
H = sum(s.height for s in secs)
cs = Image.new('RGB', (SHEET_W, H+10), bg); y = 0
for s in secs: cs.paste(s, (0, y)); y += s.height
cs.save(f'{ROOT}/contact_sheet.png', optimize=True)
print('contact', cs.size)

# ------------- README -------------
DESC = {
 'fruit_': 'Fruit sprite. `fruit_<n>` = whole, `_half_l` / `_half_r` = cut halves drawn in place (show the cut face), so move them apart and rotate them on slice.',
 'fruit_shadow': 'Soft drop shadow, semi-transparent black.', 'juice_splash': 'Tintable (white) juice splash burst; set `modulate` to the fruit juice colour.',
 'juice_droplets': 'Tintable droplet particles: 3 sizes (small, medium, large).', 'sparkle': 'Sparkle twinkle particle (white/yellow).', 'slash_trail': 'Slash trail texture for `Line2D` (stretch, alpha rises to the tip).',
 'slash_flash': 'Crescent slash flash, plays once at the slice point.', 'combo_burst': 'Tintable star burst behind combo text, plays once.', 'combo_digits': 'Glyph strip: frame 0 = "x", frames 1-10 = digits 0-9 (build "x12").',
 'combo_word': 'Ready-made combo word popup (scale-tween it in).', 'combo_badge': 'Pill background for a combo counter.', 'blade_tier': 'Slicer upgrade sprite, tier 1 knife / 2 chef slicer / 3 energy blade. Diagonal, handle bottom-left.',
 'auto_blade_spin': 'Spinning auto-slicer blade (4-fold symmetric, loops).', 'icon_slice_speed': 'Shop icon: slice speed.', 'icon_multi_slice': 'Shop icon: multi-slice.', 'icon_auto_slicer': 'Shop icon: auto-slicer.',
 'icon_juice_multiplier': 'Shop icon: juice multiplier.', 'icon_coin': 'Coin icon (no currency symbol).', 'icon_relief': 'Stress-relief icon (mint heart).', 'pip_sheet': 'Upgrade level pip: frame 0 on, frame 1 off.',
 'shop_panel': 'Upgrade shop panel, **9-slice** (margin 24 px).', 'shop_button': 'Shop button states: normal, hover, disabled, maxed. 9-slice margin 16.', 'shop_row': 'Shop row background: 0 normal, 1 affordable. 9-slice margin 14.',
 'bg_autoslicer': 'Background for the 960x540 panel (cutting board in the centre).',
 'farmer_walk': 'Farmer (pitchfork) walk cycle.', 'farmer_attack': 'Farmer pitchfork thrust: wind-up, thrust, hit, recover.', 'farmer_abducted': 'Farmer lifted by the beam (2-frame flail).',
 'cop_walk': 'Cop walk cycle (pistol low).', 'cop_attack': 'Cop aims and fires; muzzle flash on frame 2.', 'cop_abducted': 'Cop in the beam (2 frames).',
 'soldier_walk': 'Soldier walk cycle (rifle).', 'soldier_attack': 'Soldier shoots; muzzle flash on frame 2.', 'soldier_abducted': 'Soldier in the beam (2 frames).',
 'alien_idle': 'Alien pilot idle.', 'alien_run': 'Alien pilot run.', 'alien_shoot': 'Alien raygun shot (frame 1 = flash).',
 'tractor_drive': 'Farm tractor (4-frame drive loop, exhaust puffs).', 'patrolcar_drive': 'Patrol car; siren alternates red/blue each frame.', 'jeep_drive': 'Military jeep with mounted gun.',
 'tank_drive': 'Tank tracks loop.', 'tank_fire': 'Tank fire: idle, fire+flash, recover.', 'helicopter_boss': 'Helicopter boss (4 rotor positions).',
 'saucer_idle': 'Player saucer with blinking rim lights and bobbing pilot.', 'saucer_damaged': 'Saucer damage states (cracks + smoke).', 'saucer_nopilot': 'Saucer, empty dome.', 'saucer_shield': 'Tintable energy shield (3-frame pulse).', 'saucer_shadow': 'Ground shadow.',
 'beam_cone': 'Tractor beam cone (6 loop frames, top width 40 at the saucer, bottom 116).', 'laser_bolt': 'Laser bolt projectile (4-frame flicker).', 'laser_beam_tile': 'Tiling laser beam segment.', 'laser_muzzle': 'Laser muzzle flash.',
 'laser_impact': 'Laser impact burst.', 'explosion': 'Explosion (8 frames).', 'smoke_puff': 'Smoke puff.', 'debris': 'Debris shards (4 variants).', 'shockwave': 'Tintable shockwave ring.',
 'abduct_swirl': 'Rising swirl particles inside the beam.', 'abduct_pop': 'Flash when a human is absorbed.', 'beam_mote': 'Small beam particle.', 'proj_': 'Enemy projectile.',
 'tiles_farm': 'Farm tiles: 0 grass top, 1 dirt fill, 2 path top, 3 crop rows, 4 fence (prop), 5 hay bale (prop), 6 barn wall, 7 sunflower (prop).',
 'tiles_town': 'Town tiles: 0 road top, 1 road fill, 2 sidewalk top, 3 brick wall, 4 window, 5 hydrant (prop), 6 bench (prop), 7 trash can (prop).',
 'tiles_military': 'Base tiles: 0 concrete top, 1 concrete fill, 2 sandbags (prop), 3 barrier (prop), 4 hazard stripes, 5 steel plate, 6 crate (prop), 7 barrel (prop).',
 'run_icon_': 'Run-upgrade card icon (96x96).', 'tree_icon_': 'Permanent upgrade tree icon (64x64).', 'tree_node': 'Tree node frame: 0 locked, 1 available, 2 owned (check badge).', 'tree_link': 'Tree link texture: 0 locked dashes, 1 active glow. 64x10, rotate/stretch.',
 'card_frame': 'Run upgrade card frame: 0 common, 1 rare, 2 legendary. Art window (18,40)-(182,150), title ribbon y 14-34, text box (18,160)-(182,262).', 'hud_icons': 'HUD icons (frames): 0 biomass, 1 scrap, 2 energy, 3 health, 4 abducted, 5 wave flag.',
 'bg_panorama': 'Full farm-town-base panorama (scroll it).', 'bg_zone': 'Zone background crop (soft, upscaled 1.5x).', 'bg_upgrade_tree': 'Starfield background for the upgrade tree screen.',
 'tower_firewall': 'Firewall tower (brick wall + flames); fire frames flare.', 'tower_antivirus_sheet': 'Antivirus turret, composited (frame 0 idle, 1-3 firing). Use base + barrel for aiming.', 'tower_antivirus_base': 'Antivirus base (rotation-free).', 'tower_antivirus_barrel': 'Antivirus barrel pointing right; rotate around (32,36).',
 'tower_sysadmin': 'Coffee-fueled sysadmin throws coffee.', 'tower_patchcannon': 'Patch cannon (amber band-aid barrel).', 'tower_level_pips': 'Tower level pips (1, 2, 3 filled).',
 'enemy_virus': 'Virus enemy.', 'enemy_worm': 'Worm enemy.', 'enemy_trojan': 'Trojan (wooden horse) enemy.', 'enemy_ransomware': 'Ransomware boss (padlock).', 'enemy_death': 'Tintable pixel pop death effect.', 'hit_spark': 'Tintable hit spark.',
 'hp_bar_bg': 'HP bar background.', 'hp_bar_fill': 'HP bar fill (white, tint it).', 'projectiles': 'Projectiles: 0 flame ball, 1 antivirus pill, 2 coffee drop, 3 patch.', 'breach_banner': '"BREACH DETECTED" banner, 4 flashing frames.', 'breach_vignette': 'Red edge vignette (480x270, scale 2x over the panel).',
 'ui_icons': 'UI icons (frames): 0 bytes/cash, 1 lives/server, 2 wave, 3 play, 4 fast-forward, 5 pause, 6 sell, 7 upgrade, 8 range, 9 alert.', 'tile_highlight': 'Placement highlight: 0 valid, 1 invalid.', 'range_ring': 'White range ring, tint + scale.', 'bg_serverroom': 'Server-room background with the glowing cable path.',
}
def desc(n):
    best = ''
    for k, v in DESC.items():
        if n.startswith(k) and len(k) > len(best): best = k
    return DESC.get(best, '')
def table(game):
    rows = ['| File | Size | Frames | Alpha | Notes |', '| --- | --- | --- | --- | --- |']; cnt = 0
    for f in sorted(glob.glob(f'{ROOT}/{game}/*.png')):
        n = os.path.basename(f)[:-4]
        if n.startswith('atlas_'): continue
        w, h, fw, fh, fc = info(f); cnt += 1
        fr = f'{fc} x {fw}x{fh}' if fc > 1 else '1'
        rows.append(f'| `{n}.png` | {w}x{h} | {fr} | {"transparent" if has_alpha(f) else "opaque"} | {desc(n)} |')
    return '\n'.join(rows), cnt
def audio_table(game):
    rep = json.load(open(f'{ROOT}/{game}/audio/audio_report.json')); rows = ['| Sound | Length (s) | Peak dBFS | Active RMS dBFS | Notes |', '| --- | --- | --- | --- | --- |']
    for k, v in rep.items(): rows.append(f'| `{k}` | {v["dur"]} | {v["peak_db"]} | {v["rms_db"]} | {"seamless loop" if v.get("loop") else ""} |')
    return '\n'.join(rows), len(rep)
tabs = {g: table(g) for g in GAMES}
a1, n1 = audio_table('autoslicer'); a2, n2 = audio_table('saucer')
counts = {g: tabs[g][1] for g in GAMES}
json.dump({'png': counts, 'audio': {'autoslicer': n1, 'saucer': n2}, 'atlas': atl}, open('/tmp/counts.json', 'w'))
readme = open(f'{ROOT}/_tools/README_template.md').read()
readme = readme.replace('{{TAB_AS}}', tabs['autoslicer'][0]).replace('{{TAB_SR}}', tabs['saucer'][0]).replace('{{TAB_TD}}', tabs['towerdef'][0]).replace('{{AUD_AS}}', a1).replace('{{AUD_SR}}', a2)
for k, v in {'{{N_AS}}': counts['autoslicer'], '{{N_SR}}': counts['saucer'], '{{N_TD}}': counts['towerdef'], '{{NA_AS}}': n1, '{{NA_SR}}': n2}.items(): readme = readme.replace(k, str(v))
open(f'{ROOT}/README.md', 'w').write(readme)
print('README written', counts)
