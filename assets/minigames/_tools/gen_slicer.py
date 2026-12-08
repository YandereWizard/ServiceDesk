import sys; sys.path.insert(0, '/workspace/servicedesk-minigame-art/_tools')
from lib import *
OUTD = ROOT + '/autoslicer'
CX, CY = 64, 66
P = {}  # name -> PIL image

def finish_whole_half(name, fn):
    """fn(S, cut) draws whole (cut=False) or the cross-section (cut=True)."""
    S = Spr(128, 128); fn(S, False); whole = S.final()
    S2 = Spr(128, 128); fn(S2, True)
    # shadow-free cross-section; clip halves
    halves = []
    for side in ('l', 'r'):
        H = Spr(128, 128); H.buf = S2.buf.copy()
        xs = np.arange(H.W)[None, :, None]
        keep = (xs < 64*H.ss) if side == 'l' else (xs >= 64*H.ss)
        H.buf = H.buf*keep
        # dark cut edge line
        alive = (H.buf[..., 3] > 0.5).astype(np.float32)
        edge = np.zeros_like(alive)
        x0 = (64-1.0)*H.ss if side == 'l' else 64*H.ss
        edge[:, int(x0):int(x0+1.0*H.ss)] = 1
        H.over(edge*ndimage.maximum_filter(alive, size=3)*alive, darken((200, 190, 170), .55))
        halves.append(H.final())
    P[f'fruit_{name}'] = whole
    P[f'fruit_{name}_half_l'] = halves[0]
    P[f'fruit_{name}_half_r'] = halves[1]

def gloss(S, mask, x, y, w, h, a=.55):
    m = S.m().ellipse(x, y, x+w, y+h)
    S.over((m.a*mask.a)*a, (255, 255, 255))

def apple(S, cut, skin=(hexc('#ef5a55'), hexc('#b02f3d')), flesh=hexc('#f7efcf'), gold=False):
    body = smooth(S.m().ellipse(22, 30, 70, 106) | S.m().ellipse(58, 30, 106, 106) | S.m().ellipse(30, 24, 98, 102), 2)
    dent = S.m().ellipse(48, 22, 80, 40)
    body = body - dent
    if not cut:
        S.paint(body, skin[0], grad=skin)
        gloss(S, body, 32, 40, 14, 28)
        if gold:
            for (x, y, r) in [(88, 44, 5), (40, 84, 4)]: sparkle4(S, x, y, r*1.6)
        S.paint(S.m().line([(64, 34), (66, 18), (70, 12)], 3.4), hexc('#7a4a2a'), outline=1)
        S.paint(S.m(), (0, 0, 0)) if False else None
        S.paint(S.m().poly(lens_pts(68, 20, -30, 28, 13)), hexc('#58b84a'), outline=1)
    else:
        S.paint(body, skin[1], grad=skin)
        inner = smooth(S.m().ellipse(27, 33, 70, 100) | S.m().ellipse(58, 33, 101, 100) | S.m().ellipse(33, 29, 95, 96), 2) - dent.shift(0, 3)
        S.paint(inner, flesh, outline=0.8, shade=False)
        core = S.m().poly(lens_pts(64, 46, 90, 38, 24, n=16))
        S.paint(core, lighten(flesh, .1) if not gold else (255, 240, 170), outline=0.9, shade=False)
        for x in (56, 72):
            S.paint(S.m().poly(lens_pts(x, 60, 90, 11, 6.5)), hexc('#5b3420'), outline=0.6, shade=False)
        S.paint(S.m().line([(64, 36), (64, 26)], 2.4), hexc('#7a4a2a'), outline=0.8, shade=False)

def golden(S, cut):
    apple(S, cut, skin=(hexc('#ffe27a'), hexc('#d99a1d')), flesh=hexc('#fff3b8'), gold=True)

def orange(S, cut):
    body = S.m().circle(64, 68, 40)
    if not cut:
        sk = (hexc('#ffa93a'), hexc('#e8730f'))
        S.paint(body, sk[0], grad=sk)
        rng_ = rng(3)
        for _ in range(26):
            x, y = rng_.uniform(32, 96), rng_.uniform(36, 100)
            if math.hypot(x-64, y-68) < 36: S.light(S.m().circle(x, y, .8), darken(sk[1], .1), .55)
        gloss(S, body, 36, 42, 16, 22)
        S.paint(S.m().circle(64, 31, 3), hexc('#3d8a3a'), outline=.8, shade=False)
        S.paint(S.m().poly(lens_pts(66, 30, -20, 22, 11)), hexc('#58b84a'), outline=1)
    else:
        S.paint(body, hexc('#f08a1a'), grad=(hexc('#ffa93a'), hexc('#e8730f')))
        S.paint(S.m().circle(64, 68, 35), hexc('#fff0d2'), outline=0, shade=False)
        for i in range(8):
            a0 = i*45+3; a1 = a0+39
            S.paint(smooth(S.m().poly(wedge_pts(64, 68, 31, a0, a1)), .5), hexc('#ffb347'), outline=0, shade=False, grad=(hexc('#ffc060'), hexc('#ff9a1e')))
        S.paint(S.m().circle(64, 68, 4.5), hexc('#fff0d2'), outline=0, shade=False)
        gloss(S, S.m().circle(64, 68, 31), 40, 46, 14, 12, .22)

def watermelon(S, cut):
    body = smooth(S.m().ellipse(16, 32, 112, 106), 2)
    if not cut:
        sk = (hexc('#4fb35a'), hexc('#2a7a3c'))
        S.paint(body, sk[0], grad=sk)
        for i, x in enumerate(range(30, 100, 14)):
            st = S.m().poly([(x, 30), (x+7, 30), (x+9+((i-2.5)*2), 70), (x+5+((i-2.5)*3), 110), (x-3+((i-2.5)*3), 110), (x-4, 70)])
            S.over((st.a*body.a)*.55, hexc('#1d5a2d'))
        gloss(S, body, 24, 42, 15, 26, .4)
    else:
        S.paint(body, hexc('#2a7a3c'), grad=(hexc('#4fb35a'), hexc('#2a7a3c')))
        pith = smooth(S.m().ellipse(21, 37, 107, 101), 2)
        S.paint(pith, hexc('#d9f2c0'), outline=0, shade=False)
        flesh = smooth(S.m().ellipse(26, 42, 102, 96), 2)
        S.paint(flesh, hexc('#ff5a62'), grad=(hexc('#ff7078'), hexc('#e8404f')), outline=0, shade=False)
        rg = rng(7)
        for _ in range(11):
            x, y = rg.uniform(36, 92), rg.uniform(50, 88)
            S.paint(S.m().poly(lens_pts(x-3, y, rg.uniform(60, 120), 8, 4.5)), hexc('#2b1c22'), outline=0, shade=False)
        gloss(S, flesh, 34, 48, 18, 10, .22)

def kiwi(S, cut):
    body = smooth(S.m().ellipse(24, 36, 104, 100), 2)
    if not cut:
        sk = (hexc('#a97c50'), hexc('#7a5230'))
        S.paint(body, sk[0], grad=sk)
        rg = rng(11)
        for _ in range(60):
            x, y = rg.uniform(28, 100), rg.uniform(40, 96)
            if ((x-64)/40)**2+((y-68)/32)**2 < .9: S.light(S.m().line([(x, y), (x+1.2, y+1.4)], .9), hexc('#d6b184'), .8)
        gloss(S, body, 32, 44, 14, 16, .22)
    else:
        S.paint(body, hexc('#7a5230'), grad=(hexc('#a97c50'), hexc('#7a5230')))
        fl = smooth(S.m().ellipse(29, 41, 99, 95), 2)
        S.paint(fl, hexc('#8ed44e'), grad=(hexc('#a6e062'), hexc('#6fbe3a')), outline=0, shade=False)
        for i in range(24):
            a = math.radians(i*15)
            S.light(S.m().line([polar(64, 68, 9, i*15), polar(64, 68, 30, i*15)], .9), hexc('#d8f5a0'), .55)
        S.paint(S.m().ellipse(54, 59, 74, 77), hexc('#f4f6d6'), outline=0, shade=False)
        for i in range(14):
            x, y = polar(64, 68, 15, i*360/14)
            S.paint(S.m().poly(lens_pts(x-2, y, i*360/14, 5, 2.6)), hexc('#2b1c22'), outline=0, shade=False)

def lemon(S, cut):
    pts = []
    body = smooth(S.m().ellipse(22, 40, 106, 96) | S.m().ellipse(14, 60, 36, 74) | S.m().ellipse(92, 60, 114, 74), 2.2)
    if not cut:
        sk = (hexc('#fff176'), hexc('#e8c21d'))
        S.paint(body, sk[0], grad=sk)
        rg = rng(5)
        for _ in range(22):
            x, y = rg.uniform(30, 98), rg.uniform(46, 90)
            S.light(S.m().circle(x, y, .8), hexc('#c9a010'), .5)
        gloss(S, body, 32, 46, 18, 12, .5)
        S.paint(S.m().poly(lens_pts(100, 66, -20, 14, 6)), hexc('#58b84a'), outline=.8, shade=False) if False else None
    else:
        S.paint(body, hexc('#e8c21d'), grad=(hexc('#fff176'), hexc('#e8c21d')))
        fl = smooth(S.m().ellipse(27, 45, 101, 91) | S.m().ellipse(20, 61, 36, 71) | S.m().ellipse(92, 61, 108, 71), 2)
        S.paint(fl, hexc('#fffbd0'), outline=0, shade=False)
        for i in range(8):
            a0 = i*45+3
            S.paint(smooth(S.m().poly(wedge_pts(64, 68, 40, a0, a0+39)), .5) & S.m().ellipse(30, 48, 98, 88), hexc('#ffee7a'), outline=0, shade=False, grad=(hexc('#fff6a0'), hexc('#ffe45a')))
        S.paint(S.m().ellipse(60, 63, 68, 73), hexc('#fffbd0'), outline=0, shade=False)

def strawberry(S, cut):
    body = smooth(S.m().ellipse(26, 28, 102, 84) | S.m().poly([(30, 62), (98, 62), (64, 112)]), 4.5)
    if not cut:
        sk = (hexc('#ff5d6c'), hexc('#cf2c46'))
        S.paint(body, sk[0], grad=sk)
        rg = rng(2)
        for i in range(22):
            x, y = rg.uniform(34, 94), rg.uniform(38, 96)
            if body.a[int(y*S.ss), int(x*S.ss)] > .9 and (x-64)**2/((112-y)*0.55+10)**2 < 1:
                S.paint(S.m().ellipse(x-1.4, y-2, x+1.4, y+2), hexc('#ffe58a'), outline=.4, shade=False)
        gloss(S, body, 34, 36, 12, 22, .4)
        for a in (-150, -110, -75, -35, 10, 160):
            S.paint(S.m().poly(lens_pts(64, 30, a, 24, 11)), hexc('#58b84a'), outline=.9)
        S.paint(S.m().line([(64, 30), (66, 18)], 3), hexc('#3d8a3a'), outline=.8, shade=False)
    else:
        S.paint(body, hexc('#cf2c46'), grad=(hexc('#ff5d6c'), hexc('#cf2c46')))
        fl = smooth(S.m().ellipse(31, 33, 97, 80) | S.m().poly([(35, 62), (93, 62), (64, 103)]), 4)
        S.paint(fl, hexc('#ff8a94'), grad=(hexc('#ff9aa2'), hexc('#ff6a78')), outline=0, shade=False)
        core = smooth(S.m().ellipse(52, 40, 76, 76) | S.m().poly([(54, 64), (74, 64), (64, 92)]), 3)
        S.paint(core, hexc('#ffe4e6'), outline=0, shade=False)
        for a in (-150, -110, -75, -35, 10, 160):
            pass
        S.paint(S.m().poly(lens_pts(64, 30, -120, 20, 10)), hexc('#58b84a'), outline=.9)
        S.paint(S.m().poly(lens_pts(64, 30, -60, 20, 10)), hexc('#58b84a'), outline=.9)

def banana(S, cut):
    # arc from upper-left to upper-right, belly down
    pts_o, pts_i = [], []
    for i in range(41):
        t = i/40; a = math.radians(20+140*t)
        w = 19*math.sin(math.pi*min(1, max(0, t*0.92+0.04)))**0.6+3
        cx, cy, R = 64, 22, 52
        x, y = cx+R*math.cos(a), cy+R*math.sin(a)*0.95
        nx, ny = math.cos(a), math.sin(a)
        pts_o.append((x+nx*w*.5, y+ny*w*.5)); pts_i.append((x-nx*w*.5, y-ny*w*.5))
    body = smooth(S.m().poly(pts_o+pts_i[::-1]), 1.6)
    if not cut:
        sk = (hexc('#ffe45c'), hexc('#e6b61a'))
        S.paint(body, sk[0], grad=sk)
        S.light(S.m().line([(p[0], p[1]) for p in pts_i[4:-4:2]], 1.1), hexc('#c9971a'), .55)
        S.paint(S.m().circle(*pts_i[0], 3.2) | S.m().circle(*pts_o[-1], 3.2) | S.m().circle(*pts_i[-1], 3.2), hexc('#6b4a22'), outline=.8, shade=False)
        S.paint(S.m().line([pts_o[0], (pts_o[0][0]-3, pts_o[0][1]-10)], 4.2), hexc('#8aa04a'), outline=.9, shade=False) if False else None
        S.light(S.m().line([(p[0], p[1]-1) for p in pts_o[6:-8:2]], 1.2), (255, 255, 255), .45)
    else:
        S.paint(body, hexc('#e6b61a'), grad=(hexc('#ffe45c'), hexc('#e6b61a')))
        mid = S.m().ellipse(55, 66, 73, 92)
        S.paint(mid, hexc('#fff3c4'), outline=.9, shade=False)
        for dx in (-3, 3): S.light(S.m().circle(64+dx, 79, 1), hexc('#8a6a32'), .9)
        S.paint(S.m().circle(*pts_i[0], 3.2) | S.m().circle(*pts_o[-1], 3.2), hexc('#6b4a22'), outline=.8, shade=False)

def pineapple(S, cut):
    body = smooth(S.m().ellipse(34, 44, 94, 114), 2)
    crown = S.m()
    for a, L in ((-90, 34), (-120, 30), (-60, 30), (-148, 24), (-32, 24)):
        crown.poly(lens_pts(64, 52, a, L, 13))
    if not cut:
        S.paint(crown, hexc('#3fa648'), grad=(hexc('#58c85a'), hexc('#2c7d3a')))
        sk = (hexc('#ffcb3c'), hexc('#e0901a'))
        S.paint(body, sk[0], grad=sk)
        for k in range(-5, 6):
            S.over((S.m().line([(34+k*10, 40), (94+k*10, 120)], .9).a*body.a)*.55, hexc('#a8620d'))
            S.over((S.m().line([(94+k*10, 40), (34+k*10, 120)], .9).a*body.a)*.55, hexc('#a8620d'))
        gloss(S, body, 40, 56, 12, 30, .35)
    else:
        S.paint(crown, hexc('#3fa648'), grad=(hexc('#58c85a'), hexc('#2c7d3a')))
        S.paint(body, hexc('#e0901a'), grad=(hexc('#ffcb3c'), hexc('#e0901a')))
        fl = smooth(S.m().ellipse(38, 48, 90, 110), 2)
        S.paint(fl, hexc('#fff0a0'), grad=(hexc('#fff6b8'), hexc('#ffe466')), outline=0, shade=False)
        S.paint(S.m().rrect(57, 52, 71, 106, 6), hexc('#fff9d4'), outline=0, shade=False)
        for i in range(8):
            S.light(S.m().line([(44+i*0.4, 58+i*6.2), (56, 62+i*6)], .8), hexc('#e8c24a'), .6)
            S.light(S.m().line([(84-i*0.4, 58+i*6.2), (72, 62+i*6)], .8), hexc('#e8c24a'), .6)

FRUITS = [('apple', apple), ('orange', orange), ('watermelon', watermelon), ('kiwi', kiwi),
          ('lemon', lemon), ('strawberry', strawberry), ('banana', banana), ('pineapple', pineapple), ('golden_apple', golden)]
for n, f in FRUITS: finish_whole_half(n, f)

# ----- shadow -----
S = Spr(96, 24, 2); S.over(S.m().ellipse(4, 4, 92, 20).blur(2).a*.55, (0, 0, 0)); P['fruit_shadow'] = S.final()

# ----- juice splash: 6 frames 128x128, white/tintable -----
frames = []
for f in range(6):
    S = Spr(128, 128); t = f/5
    rg = rng(21)
    n = 12
    for i in range(n):
        ang = i*360/n + rg.uniform(-9, 9)
        r0 = 8+ 30*t*rg.uniform(.75, 1.1)
        L = 6 + 20*(1-abs(t-.35)*1.3)*rg.uniform(.8, 1.2)
        wd = max(1.5, 8*(1-t)**.9*rg.uniform(.8, 1.1))
        a0 = polar(64, 64, r0, ang); a1 = polar(64, 64, r0+max(2, L), ang)
        m = S.m().poly(lens_pts(a0[0], a0[1], ang, max(3, L), wd+3))
        S.paint(m, (255, 255, 255), outline=0, shade=True, hi=.0, lo=.22, alpha=max(0, 1-max(0, t-.55)*2.2))
        # droplet at tip
        if f >= 1:
            tip = polar(64, 64, r0+L+6*t, ang)
            S.paint(S.m().circle(*tip, max(1.2, 3.2*(1-t)+.6)), (255, 255, 255), outline=0, shade=False, alpha=max(0, 1-max(0, t-.55)*2.2))
    core = S.m().circle(64, 64, 14*(1-t)**.7+2)
    S.paint(core, (255, 255, 255), outline=0, shade=True, hi=0, lo=.2, alpha=max(0, 1-t*1.15))
    frames.append(S.final())
P['juice_splash_sheet'] = sheet(frames)

# ----- droplets: 3 sizes in 3x 32 frames + 2 streak shapes -----
fr = []
for r in (4.6, 7.4, 10.5):
    S = Spr(32, 32)
    tear = S.m().circle(16, 19, r) | S.m().poly([(16-r*.92, 18), (16, 19-r*2.0), (16+r*.92, 18)])
    tear = smooth(tear, 1)
    S.paint(tear, (255, 255, 255), outline=0, shade=True, hi=0, lo=.25)
    S.over(S.m().ellipse(16-r*.55, 19-r*.2, 16-r*.1, 19+r*.4).a*.8, (255, 255, 255))
    fr.append(S.final())
P['juice_droplets_sheet'] = sheet(fr)

# ----- sparkle 4-frame 32x32 -----
fr = []
for i, (r, al, rot) in enumerate([(5, .7, 0), (11, 1, 0), (14, 1, 20), (7, .5, 45)]):
    S = Spr(32, 32)
    m = S.m().poly(star_pts(16, 16, r, r*.22, 4, rot)); S.over(m.a*al, (255, 255, 255))
    S.over(S.m().circle(16, 16, r*.28).a*al, (255, 250, 200))
    fr.append(S.final())
P['sparkle_sheet'] = sheet(fr)

# ----- slash trail texture 256x48 (alpha 0 -> 1 left->right, tapered, white-hot core) -----
S = Spr(256, 48, 2)
top, bot = [], []
for i in range(65):
    t = i/64; w = 3+ 40*(t**1.6)*(1-0.15*t)
    top.append((4+t*248, 24-w/2)); bot.append((4+t*248, 24+w/2))
m = S.m().poly(top+bot[::-1])
img = m.a
xs = np.linspace(0, 1, S.W)[None, :]
fade = np.clip(xs**1.4, 0, 1)
S.over(ndimage.gaussian_filter(img, 2)*fade*.6, (170, 255, 235))
S.over(img*fade, (205, 255, 245))
core = S.m().poly([(p[0], 24+(p[1]-24)*.35) for p in top]+[(p[0], 24+(p[1]-24)*.35) for p in bot[::-1]])
S.over(core.a*fade, (255, 255, 255))
P['slash_trail'] = S.final()

# ----- slash flash arc 5 frames 128x128 -----
fr = []
for f, (al, sc, rev) in enumerate([(.7, .75, .45), (1, .95, .85), (1, 1.05, 1), (.65, 1.1, 1), (.25, 1.15, 1)]):
    S = Spr(128, 128)
    R = 56*sc
    cres = S.m().circle(64, 64, R) - S.m().circle(64+11*sc, 64+11*sc, R-1)
    sweep = S.m().poly(wedge_pts(64, 64, 200, 180+(1-rev)*0, 180+rev*100+30, 30))
    sweep_m = Mask.from_arr(S, ndimage.gaussian_filter(sweep.a, 1.5))
    arc = Mask.from_arr(S, cres.a*(sweep_m.a if rev < 1 else 1))
    S.glow(arc, (140, 255, 230), 3, 1.0*al)
    S.over(arc.a*al, (255, 255, 255))
    fr.append(S.final().rotate(-20, resample=Image.BICUBIC))
P['slash_flash_sheet'] = sheet(fr)

# ----- combo burst 6 frames 160x160 (white, tintable) -----
fr = []
for f in range(6):
    S = Spr(160, 160); t = f/5
    r = 30+ 44*(t**.6); al = 1-max(0, t-.5)*1.8
    S.over(S.m().poly(star_pts(80, 80, r, r*.52, 12, 8*f)).a*al, (255, 255, 255))
    S.over(S.m().circle(80, 80, r*.62).blur(2).a*al*.5, (255, 255, 255))
    fr.append(S.final())
P['combo_burst_sheet'] = sheet(fr)

# ----- combo words & digits -----
def word_img(txt, size, W, H, font_path=FONT_LILITA, col=(hexc('#fff3a0'), hexc('#ffb62e'))):
    S = Spr(W, H)
    tm = S.m().text((W/2, H/2+2), txt, font_path, size, stroke=0)
    S.over(tm.grow(3.6).a, hexc('#7a2f12'))
    S.over(tm.grow(2.2).a, hexc('#0f151d'))
    S.paint(tm, col[0], grad=col, outline=0, shade=False)
    S.over(np.clip(tm.a - tm.shift(0, 1.6).a, 0, 1)*.7, (255, 255, 255))
    return S.final()
for w in ('NICE!', 'GREAT!', 'JUICY!', 'AMAZING!', 'UNREAL!'):
    P['combo_word_'+w.strip('!').lower()] = word_img(w, 40, 256, 64)
glyphs = 'x0123456789'
P['combo_digits_sheet'] = sheet([word_img(g, 54, 48, 64) for g in glyphs])
S = Spr(128, 48)
pill = S.m().rrect(4, 6, 124, 42, 18)
S.paint(pill, SLATE, grad=(hexc('#35495f'), hexc('#1f2c3c')), outline=1.3)
S.stroke(S.m().rrect(7, 9, 121, 39, 15), TEAL, .9, .9)
P['combo_badge'] = S.final()

# ----- blades (3 tiers) 128x128, handle bottom-left, tip top-right -----
def blade(tier):
    S = Spr(128, 128)
    ang = -45
    def R(pts): return rotpts(pts, 64, 64, ang)
    if tier == 1:  # kitchen knife
        bl = S.m().poly(R([(30, 56), (92, 52), (112, 62), (92, 74), (30, 72)]))
        S.paint(bl, hexc('#c9d4de'), grad=(hexc('#eef3f7'), hexc('#9fb0c0')))
        S.light(S.m().poly(R([(34, 62), (96, 58), (104, 62), (34, 63.5)])), (255, 255, 255), .5)
        hd = S.m().rrect(*(lambda p: (p[0], p[1], p[2], p[3]))((6, 56, 32, 72)), 5)
        hd = S.m().poly(R([(6, 56), (32, 56), (32, 72), (6, 72)])) | S.m().circle(*R([(8, 64)])[0], 8)
        S.paint(hd, hexc('#8a5a3a'), grad=(hexc('#a56e48'), hexc('#6a4228')))
        for x in (14, 24): S.paint(S.m().circle(*R([(x, 64)])[0], 1.7), hexc('#d8dde2'), outline=.5, shade=False)
        S.paint(S.m().poly(R([(32, 54), (36, 54), (36, 74), (32, 74)])), hexc('#aab6c2'), outline=.8)
    elif tier == 2:  # chef's slicer with teal edge
        bl = S.m().poly(R([(30, 50), (92, 42), (118, 60), (112, 66), (92, 78), (30, 74)]))
        S.glow(bl, TEAL2, 3, .7)
        S.paint(bl, hexc('#d9e8ee'), grad=(hexc('#ffffff'), hexc('#8fa8ba')))
        S.light(S.m().poly(R([(32, 70), (100, 74), (112, 66), (96, 70), (32, 69)])), TEAL2, .95)
        for i in range(4): S.light(S.m().poly(R([(46+i*14, 50), (50+i*14, 50), (46+i*14, 56)])), (255, 255, 255), .5)
        hd = S.m().poly(R([(2, 54), (32, 54), (32, 72), (2, 72)]))
        S.paint(hd, hexc('#2a3848'), grad=(hexc('#3c516a'), hexc('#1f2c3c')))
        S.paint(S.m().poly(R([(30, 48), (36, 48), (36, 76), (30, 76)])), AMBER2, outline=.8)
        S.paint(S.m().circle(*R([(18, 63)])[0], 3.4), TEAL, outline=.7)
    else:  # energy blade, gold
        bl = S.m().poly(R([(28, 46), (96, 36), (122, 58), (96, 82), (28, 78), (22, 62)]))
        S.glow(bl, AMBER2, 6, .95)
        S.glow(bl, (255, 240, 160), 2.5, .8)
        S.paint(bl, hexc('#fff0b0'), grad=(hexc('#ffffff'), hexc('#ffc93c')))
        S.light(S.m().poly(R([(34, 62), (112, 58), (34, 60)])), (255, 255, 255), .95)
        for i in range(3): sparkle4(S, *R([(54+i*24, 48+ (i%2)*18)])[0], 4.5, (255, 255, 255), .95)
        hd = S.m().poly(R([(0, 52), (28, 50), (28, 74), (0, 74)]))
        S.paint(hd, hexc('#6a2fa0'), grad=(hexc('#8e4cc8'), hexc('#4a1f78')))
        S.paint(S.m().poly(R([(24, 40), (32, 40), (32, 84), (24, 84)])), AMBER2, outline=.8)
        S.paint(S.m().circle(*R([(12, 62)])[0], 4), (255, 245, 170), outline=.8, shade=False)
    return S.final()
for t in (1, 2, 3): P[f'blade_tier{t}'] = blade(t)

# ----- auto blade spinner 8 frames 96x96 (4-fold symmetry => 90 deg loop) -----
fr = []
for f in range(8):
    S = Spr(96, 96); rot = f*90/8
    disc = S.m().circle(48, 48, 38)
    S.paint(disc, hexc('#3c516a'), grad=(hexc('#4a6584'), hexc('#26364a')))
    for k in range(4):
        a = rot+k*90
        bladeM = S.m().poly(rotpts([(48, 48-4), (48, 48-44), (62, 48-30), (48, 48-4)], 48, 48, a))
        S.paint(bladeM, hexc('#e4eef5'), grad=(hexc('#ffffff'), hexc('#9db4c6')), outline=.9)
        S.light(S.m().poly(rotpts([(48, 46), (48, 48-40), (51, 48-30)], 48, 48, a)), TEAL2, .6)
    S.paint(S.m().circle(48, 48, 9), TEAL, grad=(hexc('#6fe0c6'), hexc('#2a8f78')))
    S.paint(S.m().circle(48, 48, 3.2), hexc('#e6edf2'), outline=.6, shade=False)
    fr.append(S.final())
P['auto_blade_spin_sheet'] = sheet(fr)

# ----- icons -----
def icon_tile(accent):
    S = Spr(96, 96)
    t = S.m().rrect(6, 6, 90, 90, 18)
    S.paint(t, SLATE, grad=(hexc('#35495f'), hexc('#1f2c3c')), outline=1.4)
    S.stroke(S.m().rrect(10, 10, 86, 86, 14), accent, 1.0, .85)
    return S
def ic_speed():
    S = icon_tile(AMBER2)
    bolt = S.m().poly([(54, 16), (30, 54), (46, 54), (38, 80), (68, 40), (51, 40), (60, 16)])
    S.paint(bolt, AMBER2, grad=(hexc('#ffe27a'), hexc('#e0901a')))
    for y in (30, 48, 64):
        S.light(S.m().line([(14, y), (24, y)], 2.4), TEAL2, .9)
    return S.final()
def ic_multi():
    S = icon_tile(TEAL2)
    S.paint(S.m().circle(48, 52, 22), hexc('#ef5a55'), grad=(hexc('#ff7a72'), hexc('#b02f3d')))
    for dx in (-14, 0, 14):
        S.paint(S.m().line([(34+dx*0.4+dx, 20), (62+dx*0.4+dx-28, 80)], 3), TEAL2, outline=.9, shade=False) if False else None
    for off in (-16, 0, 16):
        S.paint(S.m().line([(60+off, 16), (36+off, 80)], 3.2), hexc('#eef7fa'), outline=1, shade=False)
    return S.final()
def ic_auto():
    S = icon_tile(TEAL2)
    gear = S.m().circle(48, 48, 22)
    for k in range(8):
        a = k*45; x, y = polar(48, 48, 25, a)
        gear = gear | S.m().poly(rotpts([(44, 18), (52, 18), (51, 28), (45, 28)], 48, 48, a))
    gear = gear - S.m().circle(48, 48, 9)
    S.paint(gear, hexc('#9db4c6'), grad=(hexc('#e4eef5'), hexc('#6f8aa0')))
    S.paint(S.m().circle(48, 48, 6), TEAL, outline=.8)
    return S.final()
def ic_juice():
    S = icon_tile(hexc('#ff9a1e'))
    drop = smooth(S.m().circle(48, 56, 20) | S.m().poly([(30, 50), (48, 14), (66, 50)]), 1.5)
    S.paint(drop, hexc('#ff9a1e'), grad=(hexc('#ffc060'), hexc('#e8730f')))
    S.over(S.m().ellipse(36, 46, 42, 64).a*.7, (255, 255, 255))
    t = S.m().text((48, 60), 'x2', FONT_LILITA, 20)
    S.over(t.grow(1.4).a, OUTLINE); S.over(t.a, (255, 255, 255))
    return S.final()
P['icon_slice_speed'] = ic_speed(); P['icon_multi_slice'] = ic_multi(); P['icon_auto_slicer'] = ic_auto(); P['icon_juice_multiplier'] = ic_juice()

S = Spr(48, 48)
S.paint(S.m().circle(24, 24, 19), AMBER2, grad=(hexc('#ffe27a'), hexc('#d98a14')), outline=1.4)
S.paint(S.m().circle(24, 24, 13), hexc('#f2b53a'), outline=0, shade=False, grad=(hexc('#d98a14'), hexc('#ffd35e')))
S.paint(S.m().rrect(21, 15, 27, 33, 2.5), hexc('#fff0b0'), outline=.6, shade=False)
P['icon_coin'] = S.final()
S = Spr(48, 48)
heart = smooth(S.m().circle(16, 18, 10.5) | S.m().circle(32, 18, 10.5) | S.m().poly([(6.5, 22), (41.5, 22), (24, 42)]), 1.4)
S.paint(heart, TEAL, grad=(hexc('#7aeed4'), hexc('#2a9a82')), outline=1.4)
S.over(S.m().ellipse(10, 11, 16, 19).a*.7, (255, 255, 255))
P['icon_relief'] = S.final()
fr = []
for on in (True, False):
    S = Spr(16, 16); m = S.m().rrect(2, 4, 14, 12, 3)
    S.paint(m, TEAL if on else hexc('#1f2c3c'), grad=(hexc('#7aeed4'), hexc('#2a9a82')) if on else None, outline=.9, shade=on)
    fr.append(S.final())
P['pip_sheet'] = sheet(fr)

# ----- shop panel (9-slice margin 24), button states, row -----
S = Spr(320, 460)
pn = S.m().rrect(4, 4, 316, 456, 22)
S.paint(pn, SLATE2, grad=(hexc('#2a3848'), hexc('#161e28')), outline=1.6)
S.stroke(S.m().rrect(10, 10, 310, 450, 17), TEAL, 1.2, .9)
hd = S.m().rrect(14, 14, 306, 58, 12)
S.paint(hd, hexc('#1f2c3c'), outline=.8, shade=False, grad=(hexc('#2f4357'), hexc('#1a2533')))
for x in (24, 296):
    for y in (24, 436): S.paint(S.m().circle(x, y, 2.6), hexc('#5a738c'), outline=.6, shade=False)
P['shop_panel'] = S.final()
fr = []
for st in ('normal', 'hover', 'disabled', 'maxed'):
    S = Spr(200, 56)
    m = S.m().rrect(4, 4, 196, 52, 14)
    if st == 'normal': g = (hexc('#5ee0c4'), hexc('#2a9a82'))
    elif st == 'hover': g = (hexc('#9af5e0'), hexc('#3dba9c'))
    elif st == 'disabled': g = (hexc('#4a5a6c'), hexc('#2f3b4a'))
    else: g = (hexc('#ffe27a'), hexc('#d98a14'))
    S.paint(m, g[0], grad=g, outline=1.4)
    S.over(S.m().rrect(8, 7, 192, 24, 9).a*.28, (255, 255, 255))
    fr.append(S.final())
P['shop_button_sheet'] = sheet(fr)
fr = []
for st in (0, 1):
    S = Spr(296, 84)
    m = S.m().rrect(3, 3, 293, 81, 14)
    S.paint(m, hexc('#1f2c3c'), grad=(hexc('#2a3848'), hexc('#1a2533')), outline=1.3, shade=(st == 1))
    if st: S.stroke(S.m().rrect(7, 7, 289, 77, 11), TEAL2, 1.2, .95)
    fr.append(S.final())
P['shop_row_sheet'] = sheet(fr)

# ----- write -----
for k, v in P.items():
    save(v, f'{OUTD}/{k}.png')
print(len(P), 'png written')
# background
bg = Image.open(ROOT+'/_src/bg_slicer.jpg').convert('RGB').resize((960, 540), Image.LANCZOS)
bg.save(OUTD+'/bg_autoslicer.png', optimize=True)
