import sys; sys.path.insert(0, '/workspace/servicedesk-minigame-art/_tools')
from lib import *
OUTD = ROOT + '/towerdef'
P = {}
def cap(S, a, b, w, col, out=1.0, grad=None, shade=True):
    S.paint(S.m().capsule(a[0], a[1], b[0], b[1], w), col, outline=out, grad=grad, shade=shade)
def bolt(S, x, y, s, col): S.paint(S.m().poly([(x+4*s, y-16*s), (x-14*s, y+4*s), (x-2*s, y+4*s), (x-8*s, y+18*s), (x+14*s, y-6*s), (x+2*s, y-6*s), (x+8*s, y-16*s)]), col, grad=(lighten(col, .4), darken(col, .2)))
def flame(S, cx, by, h, w, k=0):
    outer = smooth(S.m().poly([(cx-w, by), (cx-w*.7, by-h*.5), (cx-w*.2+k, by-h*.75), (cx+k*1.5, by-h), (cx+w*.35, by-h*.6), (cx+w*.8, by-h*.4), (cx+w, by)]) | S.m().ellipse(cx-w, by-w*.9, cx+w, by+w*.5), 1)
    S.paint(outer, hexc('#ff7a1e'), grad=(hexc('#ffb62e'), hexc('#e8501a')), outline=.9)
    inner = smooth(S.m().poly([(cx-w*.5, by), (cx+k*.8, by-h*.6), (cx+w*.5, by)]) | S.m().ellipse(cx-w*.5, by-w*.6, cx+w*.5, by+w*.3), .8)
    S.over(inner.a, hexc('#ffe27a')); S.over(S.m().ellipse(cx-w*.22, by-w*.5, cx+w*.22, by+w*.2).a, (255, 255, 255))

# ---------------- towers: 4 frames each (idle, fire1, fire2, fire3), 64x64 ----------------
def t_firewall(f):
    S = Spr(64, 64)
    S.over(S.m().ellipse(8, 52, 56, 63).blur(1.2).a*.5, (0, 0, 0))
    wall = S.m().rrect(10, 26, 54, 58, 3)
    S.paint(wall, hexc('#c0503a'), grad=(hexc('#d9694c'), hexc('#8a2f26')), outline=1.3)
    for row in range(4):
        y = 28+row*8; off = 0 if row % 2 == 0 else 6
        S.over((S.m().rect(10, y+7, 54, y+8.2).a*wall.a), hexc('#4a1a14'))
        for x in range(10+off, 58, 12): S.over((S.m().rect(x, y, x+1.2, y+8).a*wall.a), hexc('#4a1a14'))
    for x in (10, 24, 38):
        S.paint(S.m().rect(x, 20, x+8, 27), hexc('#c0503a'), grad=(hexc('#d9694c'), hexc('#8a2f26')), outline=1.0)
    k = [0, 1, -1, 1][f]; h = [14, 24, 30, 20][f]
    flame(S, 32, 24, h, 9+(f in (1, 2))*3, k)
    flame(S, 18, 22, h*.55, 4.5, -k); flame(S, 46, 22, h*.5, 4.2, k)
    S.paint(S.m().rrect(25, 40, 39, 52, 2), hexc('#2a3848'), outline=.9, shade=False)
    bolt(S, 32, 46, .32, AMBER2) if False else None
    S.light(S.m().poly(star_pts(32, 46, 4.6, 2.2, 5, -90)), hexc('#ffd35e'), 1)
    if f in (1, 2):
        S.stroke(S.m().circle(32, 32, 18+f*8), hexc('#ffb62e'), 2.2, .75-f*.2)
    return S.final()
def antivirus_base():
    S = Spr(64, 64)
    S.over(S.m().ellipse(8, 50, 56, 63).blur(1.2).a*.5, (0, 0, 0))
    S.paint(S.m().circle(32, 36, 22), hexc('#3c516a'), grad=(hexc('#5a738c'), hexc('#26364a')), outline=1.4)
    S.paint(S.m().circle(32, 36, 16), hexc('#1f2c3c'), grad=(hexc('#2a3848'), hexc('#161e28')), outline=1, shade=False)
    for a in range(0, 360, 90): S.paint(S.m().circle(*polar(32, 36, 19, a+45), 1.7), hexc('#9aa6b2'), outline=.5, shade=False)
    S.paint(smooth(S.m().poly([(32, 24), (42, 28), (41, 38), (32, 47), (23, 38), (22, 28)]), .6), TEAL, grad=(hexc('#7aeed4'), hexc('#2a9a82')), outline=.8)
    S.light(S.m().line([(27, 36), (31, 40), (38, 31)], 2.4), (255, 255, 255), 1)
    return S.final()
def antivirus_barrel(recoil=0, flash=0):
    S = Spr(64, 64)
    r = recoil
    S.paint(S.m().rrect(30+r, 29, 62+r, 43, 4), hexc('#5a738c'), grad=(hexc('#8fa6bd'), hexc('#34475c')), outline=1.2)
    S.paint(S.m().rrect(54+r, 27, 63+r, 45, 3), hexc('#2b3038'), outline=.9)
    S.paint(S.m().circle(32, 36, 9), hexc('#3c516a'), grad=(hexc('#6a86a2'), hexc('#26364a')), outline=1.1)
    S.paint(S.m().circle(32, 36, 4), TEAL2, outline=.7)
    S.light(S.m().rect(36+r, 32, 52+r, 34), TEAL2, .9)
    if flash:
        S.glow(S.m().circle(62, 36, 6), hexc('#7aeed4'), 4, 1)
        S.over(S.m().poly(star_pts(61, 36, 8*flash, 2.6, 6, 0)).a, hexc('#9af5e2')); S.over(S.m().circle(60, 36, 3*flash).a, (255, 255, 255))
    return S.final()
def t_antivirus(f):
    base = Image.open(f'{OUTD}/tower_antivirus_base.png'); bar = antivirus_barrel([0, 3, 1, 0][f] * -1, [0, 1.0, .7, 0][f])
    im = base.copy(); im.alpha_composite(bar); return im
def t_sysadmin(f):
    S = Spr(64, 64)
    S.over(S.m().ellipse(10, 54, 54, 63).blur(1.2).a*.5, (0, 0, 0))
    # legs
    for x in (25, 36): cap(S, (x, 44), (x, 56), 6, hexc('#2a3848'), out=.9); S.paint(S.m().ellipse(x-4.5, 53, x+5.5, 59), hexc('#e6edf2'), outline=.8)
    # hoodie body
    S.paint(S.m().rrect(18, 28, 46, 49, 8), hexc('#4a6584'), grad=(hexc('#6a86a2'), hexc('#34475c')), outline=1.2)
    S.paint(S.m().rrect(25, 40, 39, 47, 3), hexc('#34475c'), outline=.7, shade=False)
    # head
    S.paint(S.m().circle(32, 20, 10), hexc('#e8b88c'), grad=(hexc('#f2cba6'), hexc('#c99870')), outline=1.1)
    S.paint(S.m().ellipse(21, 8, 43, 20) - S.m().rect(20, 15, 44, 22), hexc('#3a2a20'), grad=(hexc('#5a4030'), hexc('#2a1c14')), outline=1.0)
    S.paint(S.m().rrect(27, 16, 31.5, 21, 1.5), (255, 255, 255), outline=.7, shade=False); S.paint(S.m().rrect(34, 16, 38.5, 21, 1.5), (255, 255, 255), outline=.7, shade=False)
    S.over(S.m().circle(29.6, 18.6, 1).a, hexc('#111')); S.over(S.m().circle(36.6, 18.6, 1).a, hexc('#111'))
    S.light(S.m().line([(31.5, 18), (34, 18)], .8), hexc('#222'), 1)
    S.paint(S.m().arc([20, 8, 44, 30], 200, 340, 2.2), hexc('#2b3038'), outline=.6, shade=False) if False else None
    S.light(S.m().line([(23, 16), (22, 22), (26, 25)], 2.2), hexc('#2b3038'), 1)    # headset
    S.paint(S.m().circle(26, 25, 2), hexc('#6adcf0'), outline=.5, shade=False)
    # arms + mug
    lift = [0, -5, -9, -4][f]
    mug_x, mug_y = 48-[0, 0, 3, 1][f], 36+lift
    cap(S, (42, 34), (mug_x-4, mug_y+2), 5, hexc('#4a6584'), out=.9)
    tilt = [0, 15, 55, 25][f]
    mug = S.m().rrect(mug_x-8, mug_y-9, mug_x+7, mug_y+8, 3)
    mug = Mask.from_arr(S, Spr_rot(S, mug, tilt, mug_x, mug_y))
    S.paint(mug, hexc('#f2f6f9'), grad=(hexc('#ffffff'), hexc('#aab8c6')), outline=1.1)
    S.over(Mask.from_arr(S, Spr_rot(S, S.m().rect(mug_x-6, mug_y-8, mug_x+5, mug_y-4), tilt, mug_x, mug_y)).a, hexc('#6a4228'))
    if f == 0:
        for i, (dx, a) in enumerate(((0, .7), (4, .5), (-3, .4))): S.over(S.m().ellipse(mug_x-2+dx, mug_y-20+i*-3, mug_x+2+dx, mug_y-12+i*-3).blur(1).a*a, (235, 240, 245))
    if f >= 1:
        # coffee splash arc
        for i in range(5+f*2):
            t = i/(4+f*2); x = mug_x+6+t*(10+f*5); y = mug_y-2-math.sin(t*math.pi)*(8+f*4)+t*6
            S.paint(S.m().circle(x, y, 2.6-t*1.2), hexc('#8a5a3a'), grad=(hexc('#a56e48'), hexc('#5a3a22')), outline=.5)
    return S.final()
def Spr_rot(S, mask, ang, cx, cy):
    im = Image.fromarray((mask.a*255).astype(np.uint8), 'L').rotate(-ang, resample=Image.BILINEAR, center=(cx*S.ss, cy*S.ss))
    return np.asarray(im, np.float32)/255
def t_patch(f):
    S = Spr(64, 64)
    S.over(S.m().ellipse(8, 52, 58, 63).blur(1.2).a*.5, (0, 0, 0))
    rec = [0, -5, -3, -1][f]
    # barrel
    b = S.m().rrect(22+rec, 25, 60+rec, 39, 5)
    b = Mask.from_arr(S, Spr_rot(S, b, -12, 28, 36))
    S.paint(b, hexc('#8c98a4'), grad=(hexc('#c6d0d8'), hexc('#4a525e')), outline=1.3)
    band = Mask.from_arr(S, Spr_rot(S, S.m().rrect(36+rec, 24, 48+rec, 40, 1.5), -12, 28, 36))
    S.paint(band, AMBER2, grad=(hexc('#ffe27a'), hexc('#d98a14')), outline=.8)
    S.light(Mask.from_arr(S, Spr_rot(S, S.m().rect(40+rec, 29, 44+rec, 35), -12, 28, 36)), hexc('#7a4a0a'), .8)
    S.paint(Mask.from_arr(S, Spr_rot(S, S.m().rrect(56+rec, 22, 64+rec, 42, 2.5), -12, 28, 36)), hexc('#2b3038'), outline=.9)
    # carriage
    S.paint(S.m().poly([(14, 44), (36, 32), (44, 40), (38, 52), (14, 54)]), hexc('#3c516a'), grad=(hexc('#5a738c'), hexc('#26364a')), outline=1.2)
    wheel_ = lambda cx, cy, r: (S.paint(S.m().circle(cx, cy, r), hexc('#1c2028'), outline=1), S.paint(S.m().circle(cx, cy, r*.55), hexc('#aebccb'), outline=.7), S.over(S.m().circle(cx, cy, r*.2).a, hexc('#2a3848')))
    wheel_(22, 52, 9)
    wheel_(44, 54, 7)
    S.paint(S.m().circle(30, 38, 5), hexc('#3c516a'), outline=.9)
    if f >= 1:
        tip = (rotpts([(62+rec, 31)], 28, 36, -12)[0])
        S.glow(S.m().circle(*tip, 6), hexc('#ffd35e'), 4, .9)
        S.over(S.m().poly(star_pts(tip[0]+2, tip[1], 9-(f-1)*2.5, 3, 6, 0)).a, hexc('#ffb62e')); S.over(S.m().circle(tip[0], tip[1], 3.4-(f-1)).a, (255, 255, 255))
    return S.final()
S_ = Spr(64, 64)
P['tower_antivirus_base'] = antivirus_base(); save(P['tower_antivirus_base'], f'{OUTD}/tower_antivirus_base.png')
P['tower_antivirus_barrel'] = antivirus_barrel()
P['tower_firewall_sheet'] = sheet([t_firewall(f) for f in range(4)])
P['tower_antivirus_sheet'] = sheet([t_antivirus(f) for f in range(4)])
P['tower_sysadmin_sheet'] = sheet([t_sysadmin(f) for f in range(4)])
P['tower_patchcannon_sheet'] = sheet([t_patch(f) for f in range(4)])
fr = []
for n in (1, 2, 3):
    S = Spr(24, 8)
    for i in range(3): S.paint(S.m().rect(1+i*7.5, 1.5, 7+i*7.5, 6.5), AMBER2 if i < n else hexc('#2a3848'), outline=.7, shade=i < n)
    fr.append(S.final())
P['tower_level_pips_sheet'] = sheet(fr)

# ---------------- enemies: 4-frame sheets ----------------
def virus(f):
    S = Spr(48, 48); pulse = [0, 1.2, 0, -1.2][f]
    sp = S.m()
    for i in range(10):
        a = i*36+ (f*3)
        p0 = polar(24, 25, 12, a); p1 = polar(24, 25, 20+pulse*.6, a)
        sp = sp | S.m().poly(rotpts([(24+11, 25-3), (24+20+pulse*.6, 25), (24+11, 25+3)], 24, 25, a))
    S.paint(sp, hexc('#8a2fb0'), grad=(hexc('#b058d8'), hexc('#5a1a80')), outline=1)
    body = S.m().circle(24, 25, 13.5+pulse*.3)
    S.paint(body, hexc('#6adc50'), grad=(hexc('#a8f088'), hexc('#3fa44a')), outline=1.2)
    for (x, y, r) in ((17, 31, 2), (31, 33, 1.6), (30, 19, 1.3)): S.over(S.m().circle(x, y, r).a*.5, hexc('#2a7a30'))
    for x in (19, 29):
        S.paint(S.m().ellipse(x-3.2, 20, x+3.2, 28), (255, 255, 255), outline=.7, shade=False); S.over(S.m().circle(x+.6, 25, 1.6).a, hexc('#111'))
    S.light(S.m().line([(14.5, 18.4), (22, 21)], 2), hexc('#14301a'), 1); S.light(S.m().line([(34.5, 18.4), (27, 21)], 2), hexc('#14301a'), 1)
    S.light(S.m().arc([18, 28, 30, 36], 200, 340, 1.4), hexc('#14301a'), 1)
    return S.final()
def worm(f):
    S = Spr(64, 64); ph = f*math.pi/2
    segs = []
    for i in range(6):
        x = 12+i*8.5; y = 38+3.5*math.sin(ph+i*.9)*(1 if i else .6)
        segs.append((x, y, 7.2-(0 if i == 5 else i*.25)))
    for i, (x, y, r) in enumerate(segs[:-1]):
        S.paint(S.m().circle(x, y, r), hexc('#d9506e') if i % 2 == 0 else hexc('#ff7a98'), grad=(hexc('#ff9ab4'), hexc('#a8304e')), outline=1.1)
    x, y, r = segs[-1]
    S.paint(S.m().circle(x+2, y-1, 9), hexc('#ff7a98'), grad=(hexc('#ffb0c4'), hexc('#c0405e')), outline=1.2)
    S.paint(S.m().ellipse(x+3, y-6, x+10, y+1), (255, 255, 255), outline=.7, shade=False); S.over(S.m().circle(x+6.4, y-2.6, 1.6).a, hexc('#111'))
    S.light(S.m().line([(x+3, y-8), (x+9, y-5.5)], 1.6), hexc('#5a1428'), 1)
    S.paint(S.m().ellipse(x+3, y+2.5, x+9, y+6), hexc('#5a1428'), outline=.5, shade=False)
    return S.final()
def trojan(f):
    S = Spr(64, 64); bob = [0, -1.2, 0, -1.2][f]
    S.over(S.m().ellipse(8, 56, 56, 63).blur(1.2).a*.45, (0, 0, 0))
    leg = [(-4, 4), (4, -4), (-4, 4), (4, -4)][f]
    for (x, d) in ((18, leg[0]), (24, leg[1]), (40, leg[1]), (46, leg[0])):
        cap(S, (x, 42+bob), (x+d*.5, 56-max(0, d)*.4), 5.4, hexc('#a67a45'), out=.9)
    body = S.m().rrect(12, 24+bob, 52, 46+bob, 6)
    S.paint(body, hexc('#c49a5e'), grad=(hexc('#dcb878'), hexc('#8a6334')), outline=1.3)
    for x in (22, 32, 42): S.over((S.m().rect(x, 24+bob, x+1.2, 46+bob).a*body.a), hexc('#6a4a20'))
    neck = S.m().poly([(44, 32+bob), (52, 12+bob), (62, 14+bob), (60, 34+bob)])
    S.paint(neck, hexc('#c49a5e'), grad=(hexc('#dcb878'), hexc('#8a6334')), outline=1.2)
    S.paint(S.m().ellipse(50, 8+bob, 64, 20+bob), hexc('#c49a5e'), grad=(hexc('#dcb878'), hexc('#8a6334')), outline=1.2)
    S.paint(S.m().poly([(52, 9+bob), (54, 2+bob), (57, 9+bob)]), hexc('#a67a45'), outline=.8, shade=False)
    S.paint(S.m().ellipse(54, 10+bob, 59, 14+bob), (255, 255, 255), outline=.6, shade=False); S.over(S.m().circle(57, 12+bob, 1.2).a, hexc('#c01010'))
    S.paint(S.m().poly([(46, 14+bob), (36, 20+bob), (40, 30+bob), (46, 28+bob)]), hexc('#d94c4c'), outline=.8, shade=False)  # mane
    S.paint(S.m().rrect(20, 27+bob, 32, 38+bob, 2), hexc('#2a3848'), outline=.9, shade=False)  # hatch
    S.over(S.m().circle(26, 32+bob, 2).a, hexc('#ff4a4a'))   # glowing eye inside the hatch
    S.paint(S.m().circle(12, 26+bob, 3), hexc('#a67a45'), outline=.8, shade=False)
    return S.final()
def ransom(f):
    S = Spr(128, 128); sh = [0, 1.5, 0, -1.5][f]; pul = [0, 1, 2, 1][f]
    S.glow(S.m().circle(64, 72, 44), hexc('#ff2a4a'), 8, .35+pul*.1)
    S.over(S.m().ellipse(18, 112, 110, 126).blur(2).a*.5, (0, 0, 0))
    # shackle
    S.paint(S.m().arc([30, 6+sh, 98, 82+sh], 180, 360, 15) | S.m().rect(30, 44+sh, 45, 62+sh) | S.m().rect(83, 44+sh, 98, 62+sh), hexc('#aab6c2'), grad=(hexc('#e4eef5'), hexc('#6f8aa0')), outline=1.6)
    # body
    body = S.m().rrect(14+sh, 52, 114+sh, 112, 14)
    S.paint(body, hexc('#d94c4c'), grad=(hexc('#ff6a6a'), hexc('#8a1c2a')), outline=2.0)
    S.paint(S.m().rrect(22+sh, 60, 106+sh, 104, 9), hexc('#2a1218'), grad=(hexc('#4a1a24'), hexc('#1a0a0e')), outline=1.0, shade=False)
    # angry eyes
    for x in (46, 82):
        S.glow(S.m().ellipse(x-10+sh, 70, x+10+sh, 84), hexc('#ff2a4a'), 3, .7+pul*.1)
        S.paint(S.m().poly([(x-10+sh, 72+(3 if x < 64 else 0)-(0)), (x+10+sh, 72+(0 if x < 64 else 3)), (x+8+sh, 84), (x-8+sh, 84)]), hexc('#ff4a5a'), outline=.8, shade=False)
        S.over(S.m().ellipse(x-3+sh, 74, x+3+sh, 82).a, (255, 255, 255)); S.over(S.m().circle(x+sh, 79, 1.8).a, hexc('#101010'))
    S.light(S.m().line([(34+sh, 72), (56+sh, 77)], 3.2), hexc('#1a0a0e'), 1); S.light(S.m().line([(94+sh, 72), (72+sh, 77)], 3.2), hexc('#1a0a0e'), 1)
    # teeth / zipper mouth
    S.paint(S.m().rrect(38+sh, 92, 90+sh, 100, 3), hexc('#f2f6f9'), outline=.8, shade=False)
    for x in range(42, 90, 6): S.light(S.m().line([(x+sh, 92), (x+sh, 100)], 1), hexc('#2a1218'), 1)
    # ransom note chip: little keyhole + $ avoided -> bitcoin-free 'coin' glyph
    S.paint(S.m().circle(64+sh, 52, 8), hexc('#2a1218'), outline=.9, shade=False); S.over(S.m().poly([(61+sh, 60), (64+sh, 50), (67+sh, 60)]).a*.0, (0, 0, 0))
    S.over(S.m().circle(64+sh, 50, 2.6).a, hexc('#ff4a5a')); S.over(S.m().poly([(62.6+sh, 51), (65.4+sh, 51), (66.4+sh, 58), (61.6+sh, 58)]).a, hexc('#ff4a5a'))
    # chains
    for (x0, y0) in ((16+sh, 66), (112+sh, 90)):
        for i in range(3): S.paint(S.m().ellipse(x0-5, y0+i*8-3, x0+5, y0+i*8+4), hexc('#8c98a4'), outline=.8)
    return S.final()
P['enemy_virus_sheet'] = sheet([virus(f) for f in range(4)])
P['enemy_worm_sheet'] = sheet([worm(f) for f in range(4)])
P['enemy_trojan_sheet'] = sheet([trojan(f) for f in range(4)])
P['enemy_ransomware_boss_sheet'] = sheet([ransom(f) for f in range(4)])
S = Spr(48, 8); S.paint(S.m().rrect(1, 1, 47, 7, 3), hexc('#0f151d'), outline=.7, shade=False); P['hp_bar_bg'] = S.final()
S = Spr(44, 4); S.over(S.m().rrect(0, 0, 44, 4, 2).a, (255, 255, 255)); S.over(S.m().rrect(0, 0, 44, 1.6, 1).a, (255, 255, 255)); P['hp_bar_fill'] = S.final()
fr = []
for k in range(6):
    S = Spr(64, 64); t = k/5; al = 1-t**1.4; rg = rng(4)
    for i in range(14):
        a = rg.uniform(0, 360); d = 4+26*t*rg.uniform(.5, 1.1); sz = (6-4*t)*rg.uniform(.6, 1.2)
        x, y = polar(32, 32, d, a); S.over(S.m().rect(x-sz/2, y-sz/2, x+sz/2, y+sz/2).a*al, (255, 255, 255))
    S.over(S.m().circle(32, 32, 12*(1-t)).a*(1-t), (255, 255, 255))
    fr.append(S.final())
P['enemy_death_sheet'] = sheet(fr)
fr = []
for k in range(6):
    S = Spr(64, 64); t = k/5; al = 1-t**1.3
    S.stroke(S.m().circle(32, 32, 5+18*t), (255, 255, 255), 2.4*(1-t)+.6, al)
    for i in range(8):
        a = i*45+10; S.light(S.m().line([polar(32, 32, 6+12*t, a), polar(32, 32, 10+20*t, a)], 2*(1-t)+.6), (255, 255, 255), al)
    S.over(S.m().circle(32, 32, 8*(1-t)).a*al, (255, 255, 255))
    fr.append(S.final())
P['hit_spark_sheet'] = sheet(fr)

# projectiles 16x16: flame ball, antivirus pill, coffee drop, patch
fr = []
S = Spr(16, 16); flame(S, 8, 13, 10, 4.2, 0); fr.append(S.final())
S = Spr(16, 16); S.glow(S.m().ellipse(2, 5, 14, 11), TEAL2, 2, .9); S.paint(S.m().rrect(2, 5, 14, 11, 3), TEAL, grad=(hexc('#9af5e2'), hexc('#2a9a82')), outline=.9); S.over(S.m().rrect(5, 6.2, 12, 8, .8).a, (255, 255, 255)); fr.append(S.final())
S = Spr(16, 16); S.paint(smooth(S.m().circle(8, 10, 4.6) | S.m().poly([(3.8, 9), (8, 1.5), (12.2, 9)]), .6), hexc('#8a5a3a'), grad=(hexc('#a56e48'), hexc('#4a2c18')), outline=.9); S.over(S.m().ellipse(5.8, 8, 7.4, 11).a*.7, (255, 255, 255)); fr.append(S.final())
S = Spr(16, 16); S.paint(S.m().rrect(1, 4, 15, 12, 3), AMBER2, grad=(hexc('#ffe27a'), hexc('#d98a14')), outline=.9); S.paint(S.m().rect(5, 4, 11, 12), hexc('#fff3c4'), outline=.4, shade=False)
for (x, y) in ((7, 6.3), (9, 6.3), (7, 9.7), (9, 9.7)): S.over(S.m().circle(x, y, .6).a, hexc('#c9801a'))
fr.append(S.final())
P['projectiles_sheet'] = sheet(fr)

# breach
fr = []
for k in range(4):
    S = Spr(512, 80); on = [1.0, .55, 1.0, .55][k]
    m = S.m().rrect(4, 8, 508, 72, 12)
    S.glow(m, hexc('#ff2a4a'), 10, .8*on)
    S.paint(m, hexc('#a81a2a'), grad=(hexc('#e8344a'), hexc('#7a0f1c')), outline=2.0)
    stripes = np.zeros((S.H, S.W), np.float32)
    for i in range(-4, 30):
        x0 = i*40-k*10
        stripes += S.m().poly([(x0, 80), (x0+14, 80), (x0+14+40, 0), (x0+40, 0)]).a
    S.over(np.clip(stripes, 0, 1)*m.a*.28, (20, 8, 12))
    S.paint(S.m().rrect(14, 16, 498, 64, 8), hexc('#1a0a10'), outline=1.0, shade=False, alpha=.78)
    tm = S.m().text((256, 41), 'BREACH DETECTED', FONT_LILITA, 34)
    S.over(tm.grow(2).a, hexc('#2a0810')); S.over(tm.a*(.55+.45*on), (255, 235, 235))
    for x in (30, 482):
        S.paint(S.m().poly(star_pts(x, 40, 13, 5, 3, -90)), AMBER2, outline=1, shade=False); S.over(S.m().rect(x-1.2, 34, x+1.2, 42).a, hexc('#2a0810')); S.over(S.m().circle(x, 46, 1.4).a, hexc('#2a0810'))
    fr.append(S.final())
P['breach_banner_sheet'] = sheet(fr)
a = radial_gradient(960, 540, 480, 270, 620, (255, 30, 60), (255, 30, 60), 0.0, 0.62, power=2.2)
P['breach_vignette'] = Image.fromarray(a, 'RGBA').resize((480, 270), Image.BILINEAR)   # stretch to panel; 480x270 keeps size tiny
# UI icons 48x48 sheet
icons = []
def ui(fn):
    S = Spr(48, 48); fn(S); icons.append(S.final())
def i_bytes(S):
    S.paint(S.m().circle(24, 24, 19), AMBER2, grad=(hexc('#ffe27a'), hexc('#d98a14')), outline=1.4)
    S.paint(S.m().rrect(14, 14, 34, 34, 3), hexc('#2a3848'), outline=.9, shade=False)
    for i in range(3):
        S.light(S.m().line([(11, 18+i*6), (14, 18+i*6)], 1.4), hexc('#7a4a0a'), 1); S.light(S.m().line([(34, 18+i*6), (37, 18+i*6)], 1.4), hexc('#7a4a0a'), 1)
    S.over(S.m().rect(18, 18, 30, 30).a, hexc('#7aeed4')); S.over(S.m().rect(21, 21, 27, 27).a, hexc('#1f2c3c'))
def i_lives(S):
    for y in (6, 17, 28):
        S.paint(S.m().rrect(9, y, 39, y+9, 2.5), hexc('#3c516a'), grad=(hexc('#5a738c'), hexc('#26364a')), outline=1.0)
        S.over(S.m().circle(15, y+4.5, 1.5).a, hexc('#7aeed4')); S.over(S.m().circle(20, y+4.5, 1.5).a, AMBER2); S.over(S.m().rect(26, y+3.4, 35, y+5.6).a, hexc('#1a2533'))
    S.paint(S.m().rect(21, 38, 27, 43), hexc('#58606c'), outline=.7, shade=False); S.paint(S.m().rrect(12, 41, 36, 45, 2), hexc('#58606c'), outline=.7, shade=False)
def i_wave(S):
    S.paint(smooth(S.m().poly([(4, 28), (12, 28), (16, 14), (22, 38), (28, 8), (34, 32), (38, 22), (44, 22), (44, 27), (40, 27), (35, 38), (28, 20), (22, 46), (15, 26), (11, 33), (4, 33)]), .5), TEAL2, grad=(hexc('#9af5e2'), hexc('#2a9a82')), outline=1.0)
def i_play(S): S.paint(S.m().poly([(14, 8), (40, 24), (14, 40)]), TEAL2, grad=(hexc('#9af5e2'), hexc('#2a9a82')), outline=1.3)
def i_ff(S):
    for x in (6, 22): S.paint(S.m().poly([(x, 10), (x+16, 24), (x, 38)]), TEAL2, grad=(hexc('#9af5e2'), hexc('#2a9a82')), outline=1.2)
    S.paint(S.m().rect(40, 10, 44, 38), TEAL2, outline=.9)
def i_pause(S):
    for x in (11, 27): S.paint(S.m().rrect(x, 8, x+10, 40, 2.5), TEAL2, grad=(hexc('#9af5e2'), hexc('#2a9a82')), outline=1.2)
def i_sell(S):
    S.paint(S.m().poly([(6, 24), (22, 6), (42, 6), (42, 26), (26, 42)]), hexc('#aebccb'), grad=(hexc('#e8f0f6'), hexc('#6f8aa0')), outline=1.3)
    S.paint(S.m().circle(33, 15, 3.6), hexc('#2a3848'), outline=.8, shade=False); S.paint(S.m().rect(17, 22, 30, 26), hexc('#d94c4c'), outline=.7, shade=False)
def i_up(S):
    S.paint(S.m().poly([(24, 5), (42, 25), (31, 25), (31, 42), (17, 42), (17, 25), (6, 25)]), hexc('#7ad672'), grad=(hexc('#b8ffa8'), hexc('#3fa44a')), outline=1.3)
def i_range(S):
    S.stroke(S.m().circle(24, 24, 18), TEAL2, 2.4, 1); S.stroke(S.m().circle(24, 24, 9), TEAL2, 2, .7)
    S.over(S.m().circle(24, 24, 3).a, (255, 255, 255))
def i_alert(S):
    S.paint(smooth(S.m().poly([(24, 4), (45, 41), (3, 41)]), 1.2), hexc('#ff4a5a'), grad=(hexc('#ff7a88'), hexc('#c01a2c')), outline=1.5)
    S.over(S.m().rrect(21.6, 16, 26.4, 31, 2).a, (255, 255, 255)); S.over(S.m().circle(24, 36, 2.6).a, (255, 255, 255))
for f in (i_bytes, i_lives, i_wave, i_play, i_ff, i_pause, i_sell, i_up, i_range, i_alert): ui(f)
P['ui_icons_sheet'] = sheet(icons)
fr = []
for ok in (True, False):
    S = Spr(64, 64); c = hexc('#7ad672') if ok else hexc('#ff4a5a')
    m = S.m().rrect(3, 3, 61, 61, 8); S.over(m.a*.22, c); S.stroke(m, c, 1.6, .95)
    for (x, y) in ((8, 8), (56, 8), (8, 56), (56, 56)): S.over(S.m().circle(x, y, 2).a, c)
    if not ok:
        S.light(S.m().line([(20, 20), (44, 44)], 4), c, .9); S.light(S.m().line([(44, 20), (20, 44)], 4), c, .9)
    fr.append(S.final())
P['tile_highlight_sheet'] = sheet(fr)
S = Spr(256, 256, 2); ring = S.m().circle(128, 128, 124) - S.m().circle(128, 128, 120)
S.over(S.m().circle(128, 128, 124).a*.12, (255, 255, 255)); S.over(ring.a, (255, 255, 255)); P['range_ring'] = S.final()

for k, v in P.items(): save(v, f'{OUTD}/{k}.png')
# background + path waypoints
bg = Image.open(ROOT+'/_src/bg_td.jpg').convert('RGB'); bgs = bg.resize((960, 540), Image.LANCZOS); bgs.save(OUTD+'/bg_serverroom.png', optimize=True)
a = np.asarray(bgs).astype(float); teal = (a[..., 1] > 150) & (a[..., 2] > 140) & (a[..., 0] < 130)
pts = []
for x in range(0, 770, 24):
    ys = np.where(teal[:, x])[0]
    if len(ys): 
        # take largest cluster near the pipe (rows 150..450)
        ys = ys[(ys > 150) & (ys < 450)]
        if len(ys): pts.append((x, int(round(np.median(ys)))))
vx = None
cols = np.where(teal[300:400, 770:900].sum(0) > 40)[0]
if len(cols): vx = 770+int(np.median(cols))
print('path pts', pts[:3], '...', pts[-3:], 'vx', vx)
json.dump({'panel_size': [960, 540], 'note': 'approximate centre-line of the glowing cable path, drawn left to right then down into the server racks. pixels in the 960x540 background.', 'waypoints': pts, 'vertical_x': vx}, open(OUTD+'/path_waypoints_raw.json', 'w'))
print(len(P), 'written')
