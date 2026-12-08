import sys; sys.path.insert(0, '/workspace/servicedesk-minigame-art/_tools')
from lib import *
OUTD = ROOT + '/saucer'
P = {}
def cap(S, a, b, w, col, out=1.0, grad=None, shade=True):
    S.paint(S.m().capsule(a[0], a[1], b[0], b[1], w), col, outline=out, grad=grad, shade=shade)

def wheel(S, cx, cy, r, rot, hub=hexc('#9aa6b2'), tire=hexc('#1c2028'), spokes=6):
    S.paint(S.m().circle(cx, cy, r), tire, outline=1.0, shade=True)
    S.paint(S.m().circle(cx, cy, r*.62), hub, grad=(lighten(hub, .25), darken(hub, .3)), outline=.7)
    for i in range(spokes):
        a = rot+i*360/spokes
        S.light(S.m().line([polar(cx, cy, r*.12, a), polar(cx, cy, r*.55, a)], max(.8, r*.08)), darken(hub, .55), .9)
    S.paint(S.m().circle(cx, cy, r*.16), darken(hub, .4), outline=.4, shade=False)
    # tread ticks
    for i in range(10):
        a = -rot*1.0+i*36
        S.light(S.m().circle(*polar(cx, cy, r*.9, a), max(.6, r*.05)), (50, 56, 66), .9)

def head(S, x, y, col, hat=None, r=5):
    S.paint(S.m().circle(x, y, r), col, grad=(lighten(col, .12), darken(col, .1)), outline=.8)
    S.paint(S.m().circle(x+2.4, y-.6, 1.0), hexc('#111'), outline=0, shade=False)
    if hat == 'straw':
        S.paint(S.m().ellipse(x-8, y-5.5, x+9, y-1), hexc('#e8c45a'), outline=.8); S.paint(S.m().ellipse(x-4, y-10, x+5, y-3), hexc('#e8c45a'), outline=.8)
    elif hat == 'helmet':
        S.paint(S.m().ellipse(x-6.5, y-8, x+6.5, y+1.5) - S.m().rect(x-8, y-1.5, x+8, y+3), hexc('#58682f'), outline=.8)

# ---- tractor 128x96
def tractor(k):
    S = Spr(128, 96); bob = [0, -1, 0, -1][k]
    # exhaust smoke
    for i, (x, y, r, a) in enumerate([(104, 14-k*2, 3+k*.6, .7), (108, 6-k*1.5, 4+k*.6, .45)]): S.over(S.m().circle(x, y, r).blur(.6).a*a, hexc('#b8c0c8'))
    cap(S, (104, 36+bob), (104, 24+bob), 4.4, hexc('#58606c'), out=.9)
    # rear wheel (big) behind body
    # hood
    hood = S.m().rrect(60, 42+bob, 118, 70+bob, 5)
    S.paint(hood, hexc('#4aa04a'), grad=(hexc('#6cc46a'), hexc('#2c7a34')))
    S.paint(S.m().rect(62, 52+bob, 116, 55+bob), hexc('#e8c45a'), outline=0, shade=False)
    for i in range(5): S.light(S.m().line([(110, 46+bob+i*4), (116, 46+bob+i*4)], 1), hexc('#1c4a24'), .8)
    S.paint(S.m().rrect(113, 56+bob, 122, 66+bob, 2), hexc('#c6d0d8'), outline=.8)
    # cabin
    S.paint(S.m().rrect(22, 12+bob, 64, 58+bob, 6), hexc('#6cc46a'), grad=(hexc('#7ad672'), hexc('#2c7a34')))
    S.paint(S.m().rrect(28, 18+bob, 59, 44+bob, 3), hexc('#bfeff0'), grad=(hexc('#e8fbff'), hexc('#7ad0d8')), outline=.8)
    head(S, 44, 33+bob, hexc('#e8b88c'), 'straw', 5.2)
    S.paint(S.m().rrect(18, 8+bob, 68, 15+bob, 3), hexc('#2c7a34'), outline=.9)
    # wheels
    wheel(S, 38, 68, 24, k*16, hub=hexc('#e8c45a'), spokes=6)
    wheel(S, 100, 80, 14, k*28, hub=hexc('#e8c45a'), spokes=5)
    return S.final()
P['tractor_drive_sheet'] = sheet([tractor(k) for k in range(4)])

# ---- patrol car 128x72
def patrol(k):
    S = Spr(128, 72); bob = [0, -.8, 0, -.8][k]
    body = smooth(S.m().poly([(6, 48), (6, 36), (22, 32), (34, 18), (84, 18), (98, 32), (122, 36), (124, 48), (120, 54), (10, 54)]), 2.2)
    S.paint(body, hexc('#f2f6f9'), grad=(hexc('#ffffff'), hexc('#aab8c6')))
    # navy lower
    S.over((S.m().rect(0, 40+bob, 128, 60).a*body.a), hexc('#243a66'))
    S.paint(S.m().rect(12, 43, 116, 45), AMBER2, outline=0, shade=False)
    S.stroke(body, OUTLINE, 1.4, 1)
    # windows
    S.paint(S.m().poly([(38, 22), (58, 22), (58, 34), (30, 34)]), hexc('#9fd0e8'), grad=(hexc('#d8f0fa'), hexc('#6aa8c8')), outline=.9)
    S.paint(S.m().poly([(62, 22), (82, 22), (92, 34), (62, 34)]), hexc('#9fd0e8'), grad=(hexc('#d8f0fa'), hexc('#6aa8c8')), outline=.9)
    # light bar
    red_on = (k % 2 == 0)
    S.paint(S.m().rrect(52, 10, 74, 19, 3), hexc('#1c2028'), outline=.9)
    S.glow(S.m().circle(58 if red_on else 68, 14, 5), hexc('#ff4a4a') if red_on else hexc('#4a8aff'), 6, 1)
    S.paint(S.m().rrect(54, 11.5, 63, 17.5, 2), hexc('#ff4a4a') if red_on else hexc('#7a1c1c'), outline=.5, shade=False)
    S.paint(S.m().rrect(63, 11.5, 72, 17.5, 2), hexc('#4a8aff') if not red_on else hexc('#1c2c6a'), outline=.5, shade=False)
    S.paint(S.m().poly(star_pts(76, 41, 5, 2, 5, -90)), AMBER2, outline=.5, shade=False)
    S.paint(S.m().rrect(6, 42, 13, 46, 1.5), hexc('#ffe27a'), outline=.5, shade=False)   # headlight left? (tail)
    S.paint(S.m().rrect(116, 40, 124, 45, 1.5), hexc('#ffe27a'), outline=.5, shade=False)
    S.paint(S.m().rect(22, 38, 24, 53), darken(hexc('#aab8c6'), .2), outline=0, shade=False, alpha=.0)
    head(S, 74, 27, hexc('#c98f6b'), None, 4.2)
    wheel(S, 30, 56, 12, k*30, spokes=5); wheel(S, 98, 56, 12, k*30, spokes=5)
    return S.final()
P['patrolcar_drive_sheet'] = sheet([patrol(k) for k in range(4)])

# ---- jeep 128x80
def jeep(k):
    S = Spr(128, 80); bob = [0, -.8, 0, -.8][k]
    body = smooth(S.m().poly([(6, 56), (6, 34), (30, 30), (40, 30), (44, 22), (68, 22), (74, 30), (118, 34), (124, 42), (122, 56), (10, 62)]), 1.8)
    S.paint(body, hexc('#6a7c3a'), grad=(hexc('#8a9e50'), hexc('#475a24')))
    S.paint(S.m().rect(12, 42, 118, 46), hexc('#58682f'), outline=0, shade=False)
    for (x, y, r) in ((30, 40, 3), (60, 38, 2.4), (92, 44, 3), (108, 38, 2)): S.over(S.m().circle(x, y, r).a*body.a, hexc('#3e4a22'))
    # windshield frame
    cap(S, (68, 24), (72, 8+bob), 2.2, hexc('#2b3038'), out=.7, shade=False); cap(S, (46, 24), (46, 8+bob), 2.2, hexc('#2b3038'), out=.7, shade=False)
    S.paint(S.m().poly([(48, 10), (68, 10), (72, 28), (48, 28)]), hexc('#9fd0e8'), outline=.7, shade=False, alpha=.55)
    head(S, 56, 20+bob, hexc('#b98258'), 'helmet', 5)
    # rear mounted gun
    cap(S, (22, 30), (22, 18), 3.2, hexc('#2b3038'), out=.8); cap(S, (22, 18), (6, 14), 3.0, hexc('#3a4048'), out=.8)
    head(S, 22, 12, hexc('#b98258'), 'helmet', 4.6) if False else None
    S.paint(S.m().circle(120, 54, 8), hexc('#58682f'), outline=.9)  # spare tyre on right? (front bumper)
    S.paint(S.m().rrect(112, 40, 124, 46, 2), hexc('#ffe27a'), outline=.6, shade=False)
    S.paint(S.m().rect(4, 52, 126, 58), hexc('#2b3038'), outline=.8, shade=False)
    wheel(S, 32, 62, 14, k*30, hub=hexc('#6a7482'), spokes=5); wheel(S, 98, 62, 14, k*30, hub=hexc('#6a7482'), spokes=5)
    return S.final()
P['jeep_drive_sheet'] = sheet([jeep(k) for k in range(4)])

# ---- tank 160x96
def tank(k, fire=None):
    S = Spr(160, 96); bob = [0, -.7, 0, -.7][k % 4]
    recoil = [0, -5, -2][fire] if fire is not None else 0
    # barrel
    S.paint(S.m().rrect(100+recoil, 24+bob, 156+recoil, 33+bob, 2.5), hexc('#475a24'), grad=(hexc('#6a7c3a'), hexc('#3e4a22')))
    S.paint(S.m().rrect(148+recoil, 22+bob, 158+recoil, 35+bob, 2), hexc('#2b3038'), outline=.8)
    # tracks
    trk = S.m().rrect(8, 58, 152, 90, 15)
    S.paint(trk, hexc('#2b3038'), grad=(hexc('#4a525e'), hexc('#1a1e24')), outline=1.3)
    for i in range(11):
        x = 22+i*12.6-((k*3.15) % 12.6)
        if 14 < x < 146: S.over(S.m().rect(x-1, 59, x+1, 62).a, hexc('#14181f')); S.over(S.m().rect(x-1, 86, x+1, 89).a, hexc('#14181f'))
    for i, x in enumerate((26, 54, 80, 106, 132)):
        wheel(S, x, 74, 10 if i not in (0, 4) else 8, k*22, hub=hexc('#6a7482'), tire=hexc('#14181f'), spokes=5)
    # hull
    hull = S.m().poly([(14, 62), (22, 44), (130, 44), (146, 62)])
    S.paint(hull, hexc('#6a7c3a'), grad=(hexc('#8a9e50'), hexc('#475a24')))
    S.over((S.m().circle(50, 52, 4).a*hull.a), hexc('#3e4a22')); S.over((S.m().circle(100, 54, 5).a*hull.a), hexc('#3e4a22'))
    # turret
    tur = smooth(S.m().ellipse(46, 18+bob, 120, 50+bob) | S.m().rect(46, 34+bob, 120, 48+bob), 2)
    S.paint(tur, hexc('#6a7c3a'), grad=(hexc('#8a9e50'), hexc('#475a24')))
    S.paint(S.m().rrect(52, 22+bob, 78, 30+bob, 3), hexc('#58682f'), outline=.8, shade=False) if False else None
    S.paint(S.m().circle(76, 22+bob, 7), hexc('#58682f'), outline=1)
    S.paint(S.m().ellipse(70, 15+bob, 82, 22+bob), hexc('#2b3038'), outline=.8, shade=False)
    S.paint(S.m().rect(54, 38+bob, 112, 41+bob), hexc('#3e4a22'), outline=0, shade=False)
    if fire is not None and fire == 1:
        mx = 160+recoil
        S.paint(S.m().poly(star_pts(mx-6, 28.5+bob, 16, 5, 7, 0)), hexc('#ff9a1e'), outline=.6, shade=False)
        S.over(S.m().circle(mx-8, 28.5+bob, 7).a, hexc('#fff0a0')); S.over(S.m().circle(mx-9, 28.5+bob, 3.5).a, (255, 255, 255))
    return S.final()
P['tank_drive_sheet'] = sheet([tank(k) for k in range(4)])
P['tank_fire_sheet'] = sheet([tank(0, f) for f in range(3)])

# ---- helicopter boss 192x128
def heli(k):
    S = Spr(192, 128); bob = [0, -1.2, 0, 1.2][k]
    # tail boom
    S.paint(S.m().poly([(100, 50+bob), (176, 42+bob), (178, 52+bob), (100, 72+bob)]), hexc('#58682f'), grad=(hexc('#788a45'), hexc('#3e4a22')))
    S.paint(S.m().poly([(168, 44+bob), (184, 22+bob), (190, 24+bob), (180, 52+bob)]), hexc('#58682f'), outline=1)
    # tail rotor
    ang = k*45
    for a in (ang, ang+90):
        cap(S, polar(184, 44+bob, 4, a), polar(184, 44+bob, 16, a), 2.6, hexc('#2b3038'), out=.6, shade=False)
        cap(S, polar(184, 44+bob, 4, a+180), polar(184, 44+bob, 16, a+180), 2.6, hexc('#2b3038'), out=.6, shade=False)
    S.paint(S.m().circle(184, 44+bob, 3.4), hexc('#9aa6b2'), outline=.7)
    # skids
    cap(S, (46, 108+bob), (126, 108+bob), 3.4, hexc('#2b3038'), out=.8); cap(S, (66, 90+bob), (62, 108+bob), 2.6, hexc('#2b3038'), out=.6, shade=False); cap(S, (104, 90+bob), (108, 108+bob), 2.6, hexc('#2b3038'), out=.6, shade=False)
    # body
    body = smooth(S.m().ellipse(30, 44+bob, 128, 100+bob), 2)
    S.paint(body, hexc('#6a7c3a'), grad=(hexc('#8a9e50'), hexc('#475a24')))
    S.over((S.m().circle(86, 86+bob, 6).a*body.a), hexc('#3e4a22')); S.over((S.m().circle(60, 80+bob, 4).a*body.a), hexc('#3e4a22'))
    # cockpit
    S.paint(S.m().poly([(30, 70+bob), (38, 52+bob), (66, 48+bob), (74, 74+bob)]) | S.m().ellipse(30, 56+bob, 76, 80+bob), hexc('#9fd0e8'), grad=(hexc('#d8f0fa'), hexc('#5a98b8')), outline=1)
    head(S, 54, 66+bob, hexc('#b98258'), 'helmet', 5.2)
    # stub wing pod + missiles
    S.paint(S.m().rrect(78, 78+bob, 122, 90+bob, 4), hexc('#475a24'), outline=.9)
    for x in (84, 96, 108): S.paint(S.m().circle(x, 84+bob, 3), hexc('#2b3038'), outline=.6, shade=False)
    S.paint(S.m().poly([(26, 82+bob), (40, 92+bob), (30, 96+bob)]), hexc('#58606c'), outline=.8, shade=False) if False else None
    # mast & main rotor
    S.paint(S.m().rect(78, 32+bob, 86, 46+bob), hexc('#2b3038'), outline=.8, shade=False)
    sway = [0, 30, 60, 90][k]
    blur_w = 84
    S.over(S.m().ellipse(82-96, 26+bob, 82+96, 40+bob).blur(1.5).a*.22, hexc('#c8d2dc'))
    for a, L in ((sway, 92), (sway+180, 92)):
        dx = math.cos(math.radians(a))*L
        cap(S, (82, 33+bob), (82+dx, 33+bob+ (L*0.0)), 3.4, hexc('#3a4048'), out=.8, shade=False)
    S.paint(S.m().circle(82, 33+bob, 5), hexc('#9aa6b2'), outline=.8)
    return S.final()
P['helicopter_boss_sheet'] = sheet([heli(k).transpose(Image.FLIP_LEFT_RIGHT) for k in range(4)])  # faces right like everything else

# ---- tiles 64x64 (8 per set); horizontally seamless
def wrapx(f, x, *a):
    for dx in (-64, 0, 64): f(x+dx, *a)
def tile_ground_top(base, top, detail, blade_col=None, seed=1, depth=14):
    S = Spr(64, 64); r = rng(seed)
    S.over(S.m().rect(0, 0, 64, 64).a, base)
    S.over(S.m().rect(0, 0, 64, 64).a*np.linspace(0, 1, S.H)[:, None]*.25, darken(base, .5))
    return S
def noise_dots(S, r, n, cols, rmax=1.6, y0=0, y1=64, alpha=.7):
    for _ in range(n):
        x, y = r.uniform(0, 64), r.uniform(y0, y1); c = cols[r.integers(0, len(cols))]; rr = r.uniform(.5, rmax)
        for dx in (-64, 0, 64): S.light(S.m().circle(x+dx, y, rr), c, alpha)

def t_grass_top():
    S = tile_ground_top(hexc('#6a4a2e'), None, None, seed=1)
    r = rng(2); noise_dots(S, r, 40, [hexc('#7a5636'), hexc('#4e3620')], 2.2, 20, 64)
    S.over(S.m().rect(0, 0, 64, 18).a, hexc('#4aa04a')); S.over(S.m().rect(0, 0, 64, 9).a, hexc('#6cc46a'))
    for i in range(16):
        x = i*4+r.uniform(-1, 1); h = r.uniform(4, 8)
        for dx in (-64, 0, 64): S.over(S.m().poly([(x+dx-1.8, 16), (x+dx, 16+h), (x+dx+1.8, 16)]).a, hexc('#4aa04a'))
    S.over(S.m().rect(0, 17, 64, 18.6).a, hexc('#2c7a34'))
    return S.final()
def t_dirt_fill():
    S = tile_ground_top(hexc('#6a4a2e'), None, None, seed=3); r = rng(4)
    noise_dots(S, r, 70, [hexc('#7a5636'), hexc('#4e3620'), hexc('#8a6644')], 2.6)
    for _ in range(5):
        x, y = r.uniform(4, 60), r.uniform(4, 60)
        for dx in (-64, 0, 64): S.paint(S.m().ellipse(x+dx-4, y-2.5, x+dx+4, y+2.5), hexc('#8a8e94'), outline=.6, shade=True)
    return S.final()
def t_path_top():
    S = Spr(64, 64); r = rng(6)
    S.over(S.m().rect(0, 0, 64, 64).a, hexc('#a67a45')); S.over(S.m().rect(0, 0, 64, 7).a, hexc('#c49a5e'))
    S.over(S.m().rect(0, 0, 64, 2).a, hexc('#4aa04a')); noise_dots(S, r, 45, [hexc('#8a6334'), hexc('#c9a066'), hexc('#6e4e2a')], 2.0, 6, 64)
    for x in (4, 40): S.over(S.m().rect(x, 20, x+16, 22).a, hexc('#8a6334'))
    return S.final()
def t_rows():
    S = Spr(64, 64); r = rng(7)
    S.over(S.m().rect(0, 0, 64, 64).a, hexc('#6a4a2e'))
    for i in range(4):
        y = 6+i*15
        S.over(S.m().rect(0, y, 64, y+9).a, hexc('#7a5636')); S.over(S.m().rect(0, y+5, 64, y+9).a, hexc('#5a3e26'))
        for j in range(8):
            x = j*8+4
            S.paint(S.m().poly(lens_pts(x, y+2, -100, 11, 6)), hexc('#58b84a'), outline=.7, shade=False) 
            S.paint(S.m().poly(lens_pts(x, y+2, -60, 10, 5)), hexc('#7ad672'), outline=.7, shade=False)
    return S.final()
def t_fence():
    S = Spr(64, 64)
    for x in (4, 36):
        S.paint(S.m().rrect(x, 22, x+8, 64, 1.5), hexc('#a67a45'), grad=(hexc('#c49a5e'), hexc('#7a5230')), outline=1)
        S.paint(S.m().poly([(x, 22), (x+4, 18), (x+8, 22)]), hexc('#c49a5e'), outline=.9, shade=False)
    for y in (28, 42):
        S.paint(S.m().rect(-2, y, 66, y+6), hexc('#b88a50'), grad=(hexc('#d0a468'), hexc('#8a6334')), outline=1)
    return S.final()
def t_hay():
    S = Spr(64, 64)
    S.paint(S.m().rrect(6, 18, 58, 62, 10), hexc('#e8c45a'), grad=(hexc('#f6dc7a'), hexc('#c9a032')), outline=1.2)
    r = rng(8)
    for i in range(14):
        x = r.uniform(10, 54); y = r.uniform(22, 58)
        S.light(S.m().line([(x, y), (x+r.uniform(-8, 8), y+r.uniform(-3, 3))], .9), hexc('#a8821c'), .8)
    for x in (22, 42): S.paint(S.m().rect(x, 18, x+2.4, 62), hexc('#a8321f'), outline=.4, shade=False)
    return S.final()
def t_barn():
    S = Spr(64, 64)
    S.over(S.m().rect(0, 0, 64, 64).a, hexc('#b03a3a'))
    for x in range(0, 64, 8): S.over(S.m().rect(x, 0, x+1.4, 64).a, hexc('#7a2424'))
    S.over(S.m().rect(0, 0, 64, 64).a*np.linspace(0, 1, S.H)[:, None]*.15, (0, 0, 0))
    S.paint(S.m().rect(10, 14, 54, 58), hexc('#d94c4c'), grad=(hexc('#d94c4c'), hexc('#a02a2a')), outline=1.2, shade=False)
    S.light(S.m().line([(10, 14), (54, 58)], 3), hexc('#f2f6f9'), .95); S.light(S.m().line([(54, 14), (10, 58)], 3), hexc('#f2f6f9'), .95)
    S.stroke(S.m().rect(10, 14, 54, 58), hexc('#f2f6f9'), 1.6, 1)
    return S.final()
def t_flower():
    S = Spr(64, 64)
    cap(S, (32, 62), (32, 28), 3.2, hexc('#3d8a3a'), out=.8, shade=False)
    S.paint(S.m().poly(lens_pts(32, 52, -150, 16, 8)), hexc('#58b84a'), outline=.8); S.paint(S.m().poly(lens_pts(32, 46, -30, 16, 8)), hexc('#58b84a'), outline=.8)
    for i in range(10): S.paint(S.m().poly(lens_pts(*polar(32, 20, 3, i*36), i*36, 14, 8)), hexc('#ffd35e'), outline=.7)
    S.paint(S.m().circle(32, 20, 7), hexc('#6a4228'), grad=(hexc('#8a5a3a'), hexc('#4a2c18')), outline=.9)
    return S.final()
P['tiles_farm_sheet'] = sheet([t_grass_top(), t_dirt_fill(), t_path_top(), t_rows(), t_fence(), t_hay(), t_barn(), t_flower()])

def t_road_top():
    S = Spr(64, 64); r = rng(10)
    S.over(S.m().rect(0, 0, 64, 64).a, hexc('#3a4048')); S.over(S.m().rect(0, 0, 64, 6).a, hexc('#59626e')); S.over(S.m().rect(0, 5, 64, 7).a, hexc('#1c2028'))
    noise_dots(S, r, 50, [hexc('#4a525e'), hexc('#2b3038')], 1.4, 7, 64)
    S.over(S.m().rect(6, 34, 36, 40).a, hexc('#e8c45a')); S.over(S.m().rect(46, 34, 64+6, 40).a, hexc('#e8c45a')); S.over(S.m().rect(-24, 34, 6-30+30, 40).a, hexc('#e8c45a'))
    return S.final()
def t_road_fill():
    S = Spr(64, 64); r = rng(11)
    S.over(S.m().rect(0, 0, 64, 64).a, hexc('#323840')); noise_dots(S, r, 80, [hexc('#4a525e'), hexc('#242a32')], 1.6)
    return S.final()
def t_sidewalk():
    S = Spr(64, 64); r = rng(12)
    S.over(S.m().rect(0, 0, 64, 64).a, hexc('#9aa6b2')); S.over(S.m().rect(0, 0, 64, 8).a, hexc('#c6d0d8')); S.over(S.m().rect(0, 8, 64, 10).a, hexc('#6a7482'))
    for x in (0, 32): S.over(S.m().rect(x, 10, x+1.5, 64).a, hexc('#6a7482'))
    S.over(S.m().rect(0, 36, 64, 37.5).a, hexc('#6a7482')); noise_dots(S, r, 40, [hexc('#aab6c2'), hexc('#8894a0')], 1.2, 10, 64, .6)
    return S.final()
def t_brick():
    S = Spr(64, 64)
    S.over(S.m().rect(0, 0, 64, 64).a, hexc('#a8503a'))
    for row in range(8):
        y = row*8; off = 0 if row % 2 == 0 else 8
        S.over(S.m().rect(0, y, 64, y+1.2).a, hexc('#5a2e22'))
        for x in range(-16, 80, 16): S.over(S.m().rect(x+off, y, x+off+1.2, y+8).a, hexc('#5a2e22'))
    r = rng(13)
    for _ in range(14):
        x, y = r.uniform(0, 64), r.uniform(0, 64); S.over(S.m().rect(x, y, x+6, y+6).a*.18, hexc('#d98a6a') if r.random() > .5 else (0, 0, 0))
    return S.final()
def t_window():
    S = Spr(64, 64)
    S.over(S.m().rect(0, 0, 64, 64).a, hexc('#a8503a'))
    for row in range(8):
        y = row*8; off = 0 if row % 2 == 0 else 8
        S.over(S.m().rect(0, y, 64, y+1.2).a, hexc('#5a2e22'))
        for x in range(-16, 80, 16): S.over(S.m().rect(x+off, y, x+off+1.2, y+8).a, hexc('#5a2e22'))
    S.paint(S.m().rrect(12, 10, 52, 54, 3), hexc('#f2f6f9'), outline=1.2, shade=False)
    S.paint(S.m().rect(16, 14, 48, 50), hexc('#4a6a8a'), grad=(hexc('#ffe27a'), hexc('#e8a838')), outline=.8, shade=False)
    S.over(S.m().rect(31, 14, 33, 50).a, hexc('#f2f6f9')); S.over(S.m().rect(16, 31, 48, 33).a, hexc('#f2f6f9'))
    S.paint(S.m().rect(10, 52, 54, 57), hexc('#c6d0d8'), outline=.9)
    return S.final()
def t_hydrant():
    S = Spr(64, 64)
    S.paint(S.m().rrect(22, 22, 42, 58, 5), hexc('#d94c4c'), grad=(hexc('#f26a6a'), hexc('#a02a2a')), outline=1.1)
    S.paint(S.m().ellipse(20, 14, 44, 30), hexc('#d94c4c'), grad=(hexc('#f26a6a'), hexc('#a02a2a')), outline=1.1)
    S.paint(S.m().rrect(14, 32, 50, 40, 3), hexc('#d94c4c'), grad=(hexc('#f26a6a'), hexc('#a02a2a')), outline=1.1)
    for x in (14, 50): S.paint(S.m().circle(x, 36, 3.6), hexc('#c6d0d8'), outline=.8)
    S.paint(S.m().rrect(18, 54, 46, 62, 2), hexc('#a02a2a'), outline=1)
    S.paint(S.m().circle(32, 12, 3), hexc('#c6d0d8'), outline=.8)
    return S.final()
def t_bench():
    S = Spr(64, 64)
    for x in (10, 50): S.paint(S.m().rect(x-2, 36, x+2, 62), hexc('#3a4048'), outline=.8)
    for y in (26, 33): S.paint(S.m().rrect(4, y, 60, y+5, 2), hexc('#a67a45'), grad=(hexc('#c49a5e'), hexc('#7a5230')), outline=.9)
    S.paint(S.m().rrect(4, 42, 60, 48, 2), hexc('#a67a45'), grad=(hexc('#c49a5e'), hexc('#7a5230')), outline=.9)
    return S.final()
def t_trash():
    S = Spr(64, 64)
    S.paint(S.m().poly([(18, 22), (46, 22), (42, 62), (22, 62)]), hexc('#5a7a8a'), grad=(hexc('#7a9aaa'), hexc('#3a5260')), outline=1.1)
    for x in (26, 32, 38): S.light(S.m().line([(x, 28), (x-.5 if x < 32 else x+.5, 58)], 1.2), hexc('#2a3a44'), .8)
    S.paint(S.m().rrect(14, 16, 50, 24, 3), hexc('#7a9aaa'), outline=1)
    return S.final()
P['tiles_town_sheet'] = sheet([t_road_top(), t_road_fill(), t_sidewalk(), t_brick(), t_window(), t_hydrant(), t_bench(), t_trash()])

def t_conc_top():
    S = Spr(64, 64); r = rng(20)
    S.over(S.m().rect(0, 0, 64, 64).a, hexc('#7a8490')); S.over(S.m().rect(0, 0, 64, 8).a, hexc('#a0aab4')); S.over(S.m().rect(0, 8, 64, 10).a, hexc('#4a525e'))
    noise_dots(S, r, 50, [hexc('#8a94a0'), hexc('#6a7482')], 1.4, 10, 64); S.over(S.m().rect(31, 10, 32.4, 64).a, hexc('#4a525e'))
    return S.final()
def t_conc_fill():
    S = Spr(64, 64); r = rng(21)
    S.over(S.m().rect(0, 0, 64, 64).a, hexc('#6a7482')); noise_dots(S, r, 70, [hexc('#7a8490'), hexc('#58606c')], 1.6)
    S.over(S.m().rect(0, 31, 64, 32.4).a, hexc('#4a525e')); S.over(S.m().rect(31, 0, 32.4, 31).a, hexc('#4a525e'))
    return S.final()
def t_sandbags():
    S = Spr(64, 64)
    for row, (y, n, off) in enumerate([(46, 3, 0), (32, 2, 10), (20, 1, 21)]):
        for i in range(n):
            x = 4+off+i*20
            S.paint(S.m().ellipse(x, y, x+22, y+16), hexc('#b8a074'), grad=(hexc('#d0ba8a'), hexc('#8a7650')), outline=1.1)
            S.light(S.m().line([(x+4, y+8), (x+18, y+8)], .9), hexc('#8a7650'), .8)
    return S.final()
def t_barrier():
    S = Spr(64, 64)
    S.paint(S.m().poly([(4, 62), (14, 18), (50, 18), (60, 62)]), hexc('#aab4be'), grad=(hexc('#d0d8e0'), hexc('#7a8490')), outline=1.2)
    S.paint(S.m().poly([(9, 44), (11, 36), (53, 36), (55, 44)]), hexc('#e8a838'), outline=.8, shade=False)
    return S.final()
def t_hazard():
    S = Spr(64, 64)
    S.over(S.m().rect(0, 0, 64, 64).a, hexc('#2b3038'))
    for i in range(-4, 8): S.over(S.m().poly([(i*16, 64), (i*16+8, 64), (i*16+8+64, 0), (i*16+64, 0)]).a*0 + S.m().poly([(i*16-8, 64), (i*16+2, 64), (i*16+2+32, 0), (i*16-8+32, 0)]).a, hexc('#e8c45a'))
    return S.final()
def t_plate():
    S = Spr(64, 64)
    S.over(S.m().rect(0, 0, 64, 64).a, hexc('#58606c')); S.paint(S.m().rect(3, 3, 61, 61), hexc('#6a7482'), grad=(hexc('#7a8490'), hexc('#4a525e')), outline=1.2)
    for (x, y) in ((8, 8), (56, 8), (8, 56), (56, 56)): S.paint(S.m().circle(x, y, 2.4), hexc('#9aa6b2'), outline=.7)
    return S.final()
def t_crate():
    S = Spr(64, 64)
    S.paint(S.m().rrect(8, 14, 56, 62, 3), hexc('#58682f'), grad=(hexc('#788a45'), hexc('#3e4a22')), outline=1.2)
    S.light(S.m().line([(8, 14), (56, 62)], 2.2), hexc('#2f3a1a'), .9); S.light(S.m().line([(56, 14), (8, 62)], 2.2), hexc('#2f3a1a'), .9)
    S.stroke(S.m().rect(10, 16, 54, 60), hexc('#2f3a1a'), 1.6, 1)
    S.paint(S.m().rect(26, 32, 38, 42), hexc('#e8c45a'), outline=.6, shade=False)
    return S.final()
def t_barrel():
    S = Spr(64, 64)
    S.paint(smooth(S.m().ellipse(14, 12, 50, 62), 1.5) | S.m().rect(14, 22, 50, 52), hexc('#d98a14'), grad=(hexc('#f6a83a'), hexc('#a85e0c')), outline=1.2)
    for y in (24, 46): S.over(S.m().rect(14, y, 50, y+3).a, hexc('#7a4a0a'))
    S.paint(S.m().ellipse(14, 10, 50, 22), hexc('#f6a83a'), outline=1.1)
    S.paint(S.m().poly([(32, 28), (38, 40), (26, 40)]), hexc('#2b3038'), outline=.6, shade=False)
    return S.final()
P['tiles_military_sheet'] = sheet([t_conc_top(), t_conc_fill(), t_sandbags(), t_barrier(), t_hazard(), t_plate(), t_crate(), t_barrel()])

# ----- backgrounds -----
pano = Image.open(ROOT+'/_src/bg_saucer.jpg').convert('RGB')
pano.resize((960, 540), Image.LANCZOS).save(OUTD+'/bg_panorama.png', optimize=True)
def crop(x0, name):
    c = pano.crop((x0, 150, x0+640, 510)).resize((960, 540), Image.LANCZOS); c.save(OUTD+f'/{name}.png', optimize=True)
crop(0, 'bg_zone_farm'); crop(192, 'bg_zone_town'); crop(384, 'bg_zone_base')
# tree background: space + grid
r = rng(50); W, H = 960, 540
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
base = np.zeros((H, W, 3), np.float32)
g = np.clip(1-np.hypot(xx-W*.5, yy-H*.5)/700, 0, 1)
base += np.array(hexc('#121820'))*(0.6+0.4*g[..., None])
for (cx, cy, rr, col, a) in [(200, 150, 260, (61, 186, 156), .13), (760, 380, 300, (120, 80, 200), .12), (520, 480, 200, (224, 160, 48), .06)]:
    base += np.array(col)[None, None]*(a*np.clip(1-np.hypot(xx-cx, yy-cy)/rr, 0, 1)**2)[..., None]
img = Image.fromarray(base.clip(0, 255).astype(np.uint8), 'RGB'); d = ImageDraw.Draw(img, 'RGBA')
for x in range(0, W, 48): d.line([(x, 0), (x, H)], fill=(61, 186, 156, 14))
for y in range(0, H, 48): d.line([(0, y), (W, y)], fill=(61, 186, 156, 14))
for _ in range(220):
    x, y = r.uniform(0, W), r.uniform(0, H); s = r.choice([1, 1, 1, 2]); a = int(r.uniform(60, 220))
    d.ellipse([x-s, y-s, x+s, y+s], fill=(230, 237, 242, a))
img.save(OUTD+'/bg_upgrade_tree.png', optimize=True)

# ----- icons -----
def tile(accent, size=96):
    S = Spr(size, size)
    t = S.m().rrect(6, 6, size-6, size-6, 18)
    S.paint(t, SLATE, grad=(hexc('#35495f'), hexc('#1f2c3c')), outline=1.4)
    S.stroke(S.m().rrect(10, 10, size-10, size-10, 14), accent, 1.0, .85)
    return S
def bolt(S, x, y, s, col): S.paint(S.m().poly([(x+4*s, y-16*s), (x-14*s, y+4*s), (x-2*s, y+4*s), (x-8*s, y+18*s), (x+14*s, y-6*s), (x+2*s, y-6*s), (x+8*s, y-16*s)]), col, grad=(lighten(col, .4), darken(col, .2)))
def ic(name, accent, fn):
    S = tile(accent); fn(S); P[f'run_icon_{name}'] = S.final()
PINK = hexc('#ff4fa3'); GREEN = hexc('#7ad672')
def g_laser(S):
    S.paint(S.m().poly([(48, 48), (74, 20), (80, 26)]) | S.m().capsule(26, 70, 66, 30, 8), PINK, grad=(hexc('#ff9ac8'), hexc('#d9367e')))
    S.light(S.m().capsule(26, 70, 66, 30, 3), (255, 255, 255), .9); sparkle4(S, 70, 26, 12, (255, 255, 255), 1.0)
def g_rate(S):
    for i in range(3): S.paint(S.m().poly([(24+i*16, 28), (40+i*16, 48), (24+i*16, 68), (32+i*16, 68), (48+i*16, 48), (32+i*16, 28)]), AMBER2, grad=(hexc('#ffe27a'), hexc('#d98a14')), outline=.9)
def g_beam(S):
    S.paint(S.m().poly([(38, 22), (58, 22), (74, 74), (22, 74)]), hexc('#6adcf0'), grad=(hexc('#d8fbff'), hexc('#2a9ab0')), outline=1)
    S.paint(S.m().ellipse(26, 14, 70, 28), hexc('#aebccb'), outline=1); S.paint(S.m().circle(48, 52, 4), hexc('#ffd35e'), outline=.7); S.paint(S.m().rect(44.5, 56, 51.5, 66), hexc('#d94c4c'), outline=.6, shade=False)
def g_armor(S):
    S.paint(smooth(S.m().poly([(48, 16), (74, 26), (72, 54), (48, 78), (24, 54), (22, 26)]), 1.2), hexc('#8fa6bd'), grad=(hexc('#d0def0'), hexc('#4a6078')), outline=1.1)
    S.paint(S.m().poly([(48, 24), (66, 31), (64, 52), (48, 68)]), TEAL, grad=(hexc('#7aeed4'), hexc('#2a9a82')), outline=.7, shade=False)
    for (x, y) in ((30, 32), (66, 32)): S.over(S.m().circle(x, y, 1.6).a, hexc('#dfe6ec'))
def g_thrust(S):
    S.paint(S.m().poly([(48, 14), (62, 36), (58, 62), (38, 62), (34, 36)]), hexc('#dfe6ec'), grad=(hexc('#ffffff'), hexc('#8c98a4')), outline=1)
    S.paint(S.m().circle(48, 36, 6), hexc('#6adcf0'), outline=.8)
    S.paint(smooth(S.m().poly([(40, 62), (56, 62), (52, 80), (48, 88), (44, 80)]), 1), hexc('#ff9a1e'), grad=(hexc('#ffe27a'), hexc('#e8501a')), outline=.8)
def g_range(S):
    for r_, a in ((10, 1), (20, .8), (30, .6)): S.stroke(S.m().circle(48, 48, r_), hexc('#6adcf0'), 2, a)
    S.paint(S.m().circle(48, 48, 5), hexc('#6adcf0'), outline=.8)
    for ang in (-45, 45, 135, -135):
        x, y = polar(48, 48, 36, ang); S.paint(S.m().poly(rotpts([(x, y-5), (x+5, y+3), (x-5, y+3)], x, y, ang+90)), hexc('#e6edf2'), outline=.7, shade=False)
def g_chain(S):
    S.paint(S.m().poly(star_pts(44, 52, 20, 11, 10, 0)), hexc('#ff9a1e'), grad=(hexc('#ffe27a'), hexc('#e8501a')), outline=1)
    S.over(S.m().circle(44, 52, 7).a, (255, 245, 190))
    for (x, y, r_) in ((72, 24, 8), (24, 24, 6)):
        S.paint(S.m().poly(star_pts(x, y, r_, r_*.55, 8, 0)), hexc('#ffb62e'), outline=.8)
    S.light(S.m().line([(54, 40), (66, 30)], 1.6), hexc('#ffe27a'), .9); S.light(S.m().line([(36, 40), (28, 30)], 1.6), hexc('#ffe27a'), .9)
def g_drone(S):
    for (x, y, s) in ((34, 56, 1.0), (62, 36, .8)):
        S.paint(S.m().ellipse(x-18*s, y-6*s, x+18*s, y+7*s), hexc('#aebccb'), grad=(hexc('#e8f0f6'), hexc('#5f7690')), outline=1)
        S.paint(S.m().ellipse(x-9*s, y-14*s, x+9*s, y), hexc('#9af0ff'), outline=.9)
        S.paint(S.m().circle(x-9*s, y+1, 1.8), PINK, outline=.4, shade=False); S.paint(S.m().circle(x+9*s, y+1, 1.8), PINK, outline=.4, shade=False)
def g_bio(S):
    drop = smooth(S.m().circle(48, 56, 20) | S.m().poly([(30, 50), (48, 14), (66, 50)]), 1.5)
    S.paint(drop, GREEN, grad=(hexc('#b8ffa8'), hexc('#3fa44a')), outline=1.1)
    S.paint(S.m().rect(44, 46, 52, 68), (255, 255, 255), outline=.6, shade=False); S.paint(S.m().rect(38, 52, 58, 60), (255, 255, 255), outline=.6, shade=False)
def g_crit(S):
    S.stroke(S.m().circle(48, 48, 24), hexc('#ff6a6a'), 3, 1); S.stroke(S.m().circle(48, 48, 12), hexc('#ff6a6a'), 2.2, 1)
    for a in (0, 90, 180, 270): S.light(S.m().line([polar(48, 48, 14, a), polar(48, 48, 34, a)], 3), hexc('#ff6a6a'), 1)
    S.over(S.m().circle(48, 48, 3.2).a, (255, 255, 255))
def g_bomb(S):
    S.paint(S.m().circle(46, 54, 22), hexc('#3a4048'), grad=(hexc('#5a626e'), hexc('#1a1e24')), outline=1.2)
    S.over(S.m().ellipse(34, 40, 42, 50).a*.7, (255, 255, 255)); S.paint(S.m().rect(42, 28, 52, 34), hexc('#8c98a4'), outline=.8)
    S.light(S.m().line([(50, 30), (58, 22), (66, 24)], 2.4), hexc('#c9a066'), 1); sparkle4(S, 68, 22, 8, hexc('#ffd35e'), 1)
def g_time(S):
    S.paint(S.m().poly([(28, 20), (68, 20), (54, 48), (68, 76), (28, 76), (42, 48)]), hexc('#e8f4f8'), grad=(hexc('#ffffff'), hexc('#8fb0c0')), outline=1.1, alpha=.9)
    S.paint(S.m().poly([(34, 24), (62, 24), (48, 44)]), hexc('#e8a838'), outline=.5, shade=False)
    S.paint(S.m().poly([(34, 72), (62, 72), (48, 56)]), hexc('#e8a838'), outline=.5, shade=False)
    S.paint(S.m().rrect(24, 14, 72, 21, 3), hexc('#8a6334'), outline=.9); S.paint(S.m().rrect(24, 75, 72, 82, 3), hexc('#8a6334'), outline=.9)
for n, a, f in [('laser_damage', PINK, g_laser), ('fire_rate', AMBER2, g_rate), ('beam_power', hexc('#6adcf0'), g_beam), ('saucer_armor', TEAL2, g_armor), ('thrusters', hexc('#ff9a1e'), g_thrust),
                ('abduct_range', hexc('#6adcf0'), g_range), ('chain_explosion', hexc('#ff9a1e'), g_chain), ('drones', TEAL2, g_drone), ('biomass', GREEN, g_bio),
                ('crit_chance', hexc('#ff6a6a'), g_crit), ('bomb', hexc('#ff6a6a'), g_bomb), ('slow_time', AMBER2, g_time)]:
    ic(n, a, f)

# permanent tree icons (64x64 from 96 art)
def pic(name, accent, fn):
    S = tile(accent); fn(S); P[f'tree_icon_{name}'] = S.final().resize((64, 64), Image.LANCZOS)
def p_hull(S):
    S.paint(S.m().rrect(22, 22, 74, 74, 6), hexc('#8fa6bd'), grad=(hexc('#d0def0'), hexc('#4a6078')), outline=1.2)
    for (x, y) in ((28, 28), (68, 28), (28, 68), (68, 68)): S.paint(S.m().circle(x, y, 3), hexc('#dfe6ec'), outline=.7)
    S.light(S.m().line([(34, 48), (62, 48)], 3), hexc('#2a3848'), .7); S.light(S.m().line([(48, 34), (48, 62)], 3), hexc('#2a3848'), .7)
def p_core(S):
    S.paint(S.m().rrect(30, 22, 66, 76, 6), hexc('#2a3848'), grad=(hexc('#3c516a'), hexc('#1f2c3c')), outline=1.2); S.paint(S.m().rrect(40, 16, 56, 24, 2), hexc('#aebccb'), outline=.9)
    bolt(S, 48, 50, 1.2, hexc('#7aeed4'))
def p_beamtech(S):
    S.paint(S.m().poly([(40, 18), (56, 18), (76, 80), (20, 80)]), hexc('#6adcf0'), grad=(hexc('#d8fbff'), hexc('#2a9ab0')), outline=1)
    for i in range(3): S.light(S.m().line([(30+i*10, 70-i*14), (66-i*10, 70-i*14)], 2), (255, 255, 255), .8)
def p_deathray(S):
    S.paint(S.m().capsule(20, 60, 60, 36, 12), hexc('#8c98a4'), grad=(hexc('#dfe6ec'), hexc('#4a525e')), outline=1.1)
    S.paint(S.m().circle(64, 34, 8), PINK, outline=.9); S.light(S.m().line([(70, 30), (84, 22)], 4), PINK, 1); S.light(S.m().line([(70, 30), (84, 22)], 1.6), (255, 255, 255), 1)
    S.paint(S.m().rect(16, 62, 34, 76), hexc('#3a4048'), outline=.8)
def p_cloak(S):
    S.paint(smooth(S.m().ellipse(18, 40, 78, 66), 1), hexc('#aebccb'), grad=(hexc('#e8f0f6'), hexc('#5f7690')), outline=1, alpha=.45)
    S.paint(S.m().ellipse(34, 26, 62, 46), hexc('#9af0ff'), outline=.9, alpha=.45)
    for x in (30, 44, 58, 70): S.light(S.m().line([(x, 70), (x-3, 80)], 1.6), hexc('#aebccb'), .4)
    S.stroke(S.m().circle(48, 50, 30), TEAL2, 1.6, .5)
def p_magnet(S):
    S.paint(S.m().arc([22, 20, 74, 72], 180, 360, 14) | S.m().rect(22, 42, 34, 66) | S.m().rect(62, 42, 74, 66), hexc('#d94c4c'), grad=(hexc('#f26a6a'), hexc('#a02a2a')), outline=1.1)
    for x in (22, 62): S.paint(S.m().rect(x, 62, x+12, 72), hexc('#dfe6ec'), outline=.9)
    for i in range(3): sparkle4(S, 34+i*14, 76+(i%2)*2-8, 4, hexc('#ffd35e'), .9)
def p_biolab(S):
    S.paint(smooth(S.m().poly([(40, 18), (56, 18), (56, 40), (72, 74), (24, 74), (40, 40)]), 1), hexc('#cfeff0'), grad=(hexc('#ffffff'), hexc('#8fc8d0')), outline=1.1, alpha=.9)
    S.over(S.m().poly([(34, 56), (62, 56), (68, 70), (28, 70)]).a, GREEN)
    for (x, y, r_) in ((44, 62, 3), (54, 58, 2), (50, 66, 2)): S.over(S.m().circle(x, y, r_).a, hexc('#d8ffd0'))
    S.paint(S.m().rrect(36, 14, 60, 21, 3), hexc('#8a6334'), outline=.9)
def p_brain(S):
    S.paint(S.m().rrect(26, 38, 70, 76, 8), hexc('#bfeff0'), grad=(hexc('#e8fbff'), hexc('#7ad0d8')), outline=1.1, alpha=.85)
    S.paint(S.m().rrect(24, 30, 72, 40, 4), hexc('#58606c'), outline=.9)
    br = smooth(S.m().ellipse(32, 44, 64, 70), 1)
    S.paint(br, hexc('#ff8ab4'), grad=(hexc('#ffb0cc'), hexc('#d94c88')), outline=.8)
    S.light(S.m().line([(48, 46), (46, 54), (50, 60), (48, 68)], 1.2), hexc('#a8316a'), .9); S.light(S.m().line([(36, 56), (42, 58)], 1.2), hexc('#a8316a'), .9); S.light(S.m().line([(56, 52), (62, 58)], 1.2), hexc('#a8316a'), .9)
def p_mind(S):
    S.paint(S.m().circle(48, 48, 26), hexc('#fff0f6'), grad=(hexc('#ffffff'), hexc('#d8c8e8')), outline=1)
    for r_, c in ((20, hexc('#7a50c8')), (13, hexc('#ff4fa3')), (6, hexc('#101820'))): S.over(S.m().circle(48, 48, r_).a, c)
    sparkle4(S, 38, 38, 6, (255, 255, 255), .9)
def p_shield(S):
    hexp = lambda r_: [polar(48, 48, r_, 30+60*i) for i in range(6)]
    S.paint(S.m().poly(hexp(30)), hexc('#6adcf0'), grad=(hexc('#d8fbff'), hexc('#2a9ab0')), outline=1.2, alpha=.85)
    S.paint(S.m().poly(hexp(20)), hexc('#2a3848'), outline=.8, shade=False)
    S.paint(S.m().poly(hexp(11)), hexc('#6adcf0'), outline=.6, shade=False)
def p_drone(S):
    S.paint(S.m().rrect(18, 52, 78, 78, 5), hexc('#58606c'), grad=(hexc('#7a8490'), hexc('#3a4048')), outline=1.1)
    S.paint(S.m().rrect(34, 58, 62, 78, 3), hexc('#1a2533'), outline=.8, shade=False)
    S.paint(S.m().ellipse(30, 30, 66, 44), hexc('#aebccb'), grad=(hexc('#e8f0f6'), hexc('#5f7690')), outline=1); S.paint(S.m().ellipse(40, 22, 56, 34), hexc('#9af0ff'), outline=.8)
def p_warp(S):
    for i, r_ in enumerate((30, 22, 14)): S.stroke(S.m().circle(48, 48, r_), hexc('#a070ff'), 3.2-i*.6, 1)
    S.over(S.m().circle(48, 48, 7).a, (255, 255, 255)); S.light(S.m().line([(14, 48), (32, 48)], 2), hexc('#a070ff'), .9); S.light(S.m().line([(64, 48), (82, 48)], 2), hexc('#a070ff'), .9)
for n, a, f in [('hull_plating', hexc('#8fa6bd'), p_hull), ('energy_core', hexc('#7aeed4'), p_core), ('beam_tech', hexc('#6adcf0'), p_beamtech), ('death_ray', PINK, p_deathray),
                ('cloaking', TEAL2, p_cloak), ('scrap_magnet', hexc('#ff6a6a'), p_magnet), ('bio_lab', GREEN, p_biolab), ('brain_jar', hexc('#ff8ab4'), p_brain),
                ('mind_control', hexc('#a070ff'), p_mind), ('shield_matrix', hexc('#6adcf0'), p_shield), ('drone_bay', TEAL2, p_drone), ('warp_drive', hexc('#a070ff'), p_warp)]:
    pic(n, a, f)

# node frames (88x88 hex): locked, available, owned
fr = []
for st in ('locked', 'available', 'owned'):
    S = Spr(88, 88)
    hx = [polar(44, 44, 38, 30+60*i) for i in range(6)]; hx_in = [polar(44, 44, 31, 30+60*i) for i in range(6)]
    ring = S.m().poly(hx); inner = S.m().poly(hx_in)
    if st == 'locked': rc, g = hexc('#4a5a6c'), (hexc('#566a80'), hexc('#2f3b4a'))
    elif st == 'available': rc, g = TEAL2, (hexc('#8af2dc'), hexc('#2a9a82'))
    else: rc, g = AMBER2, (hexc('#ffe27a'), hexc('#d98a14'))
    if st != 'locked': S.glow(ring, rc, 5, .8)
    S.paint(ring, rc, grad=g, outline=1.4)
    S.paint(inner, hexc('#161e28'), grad=(hexc('#1f2c3c'), hexc('#121820')), outline=1.0, shade=False)
    if st == 'owned':
        S.paint(S.m().circle(70, 18, 9), TEAL, grad=(hexc('#7aeed4'), hexc('#2a9a82')), outline=1.1)
        S.light(S.m().line([(65.5, 18.5), (69, 22), (75, 14)], 2.2), (255, 255, 255), 1)
    if st == 'locked':
        S.paint(S.m().rrect(38, 42, 50, 54, 2), hexc('#8a98a8'), outline=.8, shade=False); S.light(S.m().arc([39.6, 32, 48.4, 48], 180, 360, 2.0), hexc('#8a98a8'), 1)
    fr.append(S.final())
P['tree_node_sheet'] = sheet(fr)
fr = []
for st in (0, 1):
    S = Spr(64, 10)
    if st == 0:
        for x in range(2, 64, 12): S.paint(S.m().rrect(x, 3.5, x+7, 6.5, 1.4), hexc('#4a5a6c'), outline=.5, shade=False)
    else:
        m = S.m().rrect(0, 3, 64, 7, 2); S.glow(m, TEAL2, 2, .9); S.over(m.a, TEAL2); S.over(S.m().rrect(0, 4, 64, 5.6, 1).a, (255, 255, 255))
    fr.append(S.final())
P['tree_link_sheet'] = sheet(fr)

# card frames 200x280
fr = []
for rarity, (c0, c1) in enumerate([(hexc('#6a8098'), hexc('#34455a')), (hexc('#5aa8f0'), hexc('#2a5a9a')), (hexc('#ffd35e'), hexc('#c9801a'))]):
    S = Spr(200, 280)
    card = S.m().rrect(4, 4, 196, 276, 16)
    if rarity == 2: S.glow(card, hexc('#ffd35e'), 6, .6)
    S.paint(card, c1, grad=(c0, c1), outline=1.7)
    S.paint(S.m().rrect(10, 10, 190, 270, 11), hexc('#161e28'), grad=(hexc('#1f2c3c'), hexc('#121820')), outline=1.0, shade=False)
    S.paint(S.m().rrect(18, 40, 182, 150, 8), hexc('#0f151d'), outline=1.0, shade=False)       # art window
    S.stroke(S.m().rrect(18, 40, 182, 150, 8), c0, 1.2, .9)
    S.paint(S.m().rrect(18, 14, 182, 34, 8), c1, grad=(c0, c1), outline=.9)                    # title ribbon
    S.paint(S.m().rrect(18, 160, 182, 262, 8), hexc('#1a2533'), outline=.8, shade=False)       # text box
    for (x, y) in ((24, 20), (176, 20)): S.over(S.m().circle(x, y, 2).a, hexc('#e6edf2'))
    if rarity == 2:
        for (x, y, r_) in ((186, 10, 8), (12, 270, 7), (192, 268, 5)): sparkle4(S, x, y, r_, (255, 245, 190), 1)
    if rarity >= 1:
        S.paint(S.m().rrect(70, 140, 130, 158, 8), c1, grad=(c0, c1), outline=.9)   # rarity gem plate
    fr.append(S.final())
P['card_frame_sheet'] = sheet(fr)

# HUD icons 32x32 sheet: biomass, scrap, energy, health, abducted, wave
fr = []
S = Spr(32, 32); S.paint(smooth(S.m().circle(16, 20, 9) | S.m().poly([(7.5, 18), (16, 3), (24.5, 18)]), 1), GREEN, grad=(hexc('#b8ffa8'), hexc('#3fa44a')), outline=1.1); fr.append(S.final())
S = Spr(32, 32); g_ = S.m().circle(16, 16, 9)
for k in range(8): g_ = g_ | S.m().poly(rotpts([(14, 3), (18, 3), (18, 8), (14, 8)], 16, 16, k*45))
S.paint(g_ - S.m().circle(16, 16, 3.4), hexc('#aebccb'), grad=(hexc('#e8f0f6'), hexc('#6f8aa0')), outline=1); fr.append(S.final())
S = Spr(32, 32); bolt(S, 16, 16, .75, hexc('#7aeed4')); fr.append(S.final())
S = Spr(32, 32); S.paint(smooth(S.m().circle(10.5, 12, 7.5) | S.m().circle(21.5, 12, 7.5) | S.m().poly([(3.2, 15), (28.8, 15), (16, 29)]), 1), hexc('#ff5d6c'), grad=(hexc('#ff8a94'), hexc('#cf2c46')), outline=1.1); fr.append(S.final())
S = Spr(32, 32); S.paint(S.m().poly([(12, 1), (20, 1), (26, 31), (6, 31)]), hexc('#6adcf0'), grad=(hexc('#d8fbff'), hexc('#2a9ab0')), outline=.9, alpha=.8)
S.paint(S.m().circle(16, 17, 3), hexc('#e8b88c'), outline=.7); S.paint(S.m().rect(14, 20, 18, 27), hexc('#d94c4c'), outline=.5, shade=False); fr.append(S.final())
S = Spr(32, 32); cap(S, (9, 29), (9, 4), 2.4, hexc('#8c98a4'), out=.8, shade=False); S.paint(S.m().poly([(10, 4), (26, 9), (10, 15)]), RED, outline=.8); fr.append(S.final())
P['hud_icons_sheet'] = sheet(fr)

for k, v in P.items(): save(v, f'{OUTD}/{k}.png')
print(len(P), 'written')
