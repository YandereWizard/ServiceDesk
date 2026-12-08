import sys; sys.path.insert(0, '/workspace/servicedesk-minigame-art/_tools')
from lib import *
OUTD = ROOT + '/saucer'
P = {}
def cap(S, a, b, w, col, out=1.0, grad=None, shade=True):
    S.paint(S.m().capsule(a[0], a[1], b[0], b[1], w), col, outline=out, grad=grad, shade=shade)
def d2(ang): t = math.radians(ang); return math.cos(t), math.sin(t)

SKIN = {'farmer': hexc('#e8b88c'), 'cop': hexc('#c98f6b'), 'soldier': hexc('#b98258')}

def humanoid(kind, mode, k, n):
    """64x64 side-view figure facing right. mode: walk | attack | abducted"""
    S = Spr(64, 64)
    skin = SKIN[kind]
    ph = 2*math.pi*k/n
    if mode == 'walk':
        bob = abs(math.sin(ph))*1.4
        hip = (31, 41.5-bob*.6); sh = (32, 26.5-bob)
        la = 34*math.sin(ph); lb = -la
        feet = []
        for a, off in ((la, 0), (lb, 1)):
            fx = hip[0]+18*math.sin(math.radians(a)); fy = min(60, hip[1]+18*math.cos(math.radians(a)) - 3.5*max(0, math.cos(ph+off*math.pi)*0+ (math.sin(math.radians(a)) if False else 0)))
            lift = 3.2*max(0, math.cos(ph if off == 0 else ph+math.pi))
            feet.append((fx, 59.5-lift))
        arm_sw = [-26*math.sin(ph), 26*math.sin(ph)]
        head = (33.5, 16-bob)
    elif mode == 'attack':
        hip = (31, 41.5); sh = (32, 26.5)
        feet = [(25, 59.5), (39, 59.5)]; arm_sw = [0, 0]; head = (34, 16)
    else:  # abducted: dangling, arms up
        hip = (32, 40); sh = (32, 25)
        flail = math.sin(ph)*8
        feet = [(27+flail*.5, 56), (37-flail*.5, 57)]; arm_sw = [0, 0]; head = (33, 14)
    # ---- palette
    if kind == 'farmer':
        pants = hexc('#3b6fb0'); pants_d = hexc('#2a5088'); shirt = hexc('#d94c4c'); boot = hexc('#6a4228')
    elif kind == 'cop':
        pants = hexc('#243a66'); pants_d = hexc('#182848'); shirt = hexc('#3d63a8'); boot = hexc('#14181f')
    else:
        pants = hexc('#58682f'); pants_d = hexc('#434f24'); shirt = hexc('#6a7c3a'); boot = hexc('#1c1a16')
    # ---- legs (back = index1, front = index0)
    def leg(i, back):
        f = feet[i]
        col = pants_d if back else pants
        cap(S, hip, (f[0]-1*(0), f[1]-3), 6.2, col)
        S.paint(S.m().ellipse(f[0]-5.2, f[1]-3.6, f[0]+7.8, f[1]+1.8), boot, outline=.9)
    leg(1, True)
    # ---- back arm placeholder (drawn before torso)
    def arm_to(target, front, col=None):
        cap(S, sh, target, 5.0, col or shirt, out=.9)
        S.paint(S.m().circle(*target, 2.7), skin, outline=.7)
    item_draw = None
    g = None
    if mode == 'walk':
        a_back = (sh[0]+13*math.sin(math.radians(arm_sw[1])), sh[1]+12*math.cos(math.radians(arm_sw[1])))
        a_front = (sh[0]+13*math.sin(math.radians(arm_sw[0]))+2, sh[1]+12*math.cos(math.radians(arm_sw[0])))
        if kind == 'farmer': a_front = (sh[0]+9, sh[1]+6); a_back = (sh[0]+3, sh[1]+12)
        if kind == 'soldier': a_front = (sh[0]+10, sh[1]+9); a_back = (sh[0]+4, sh[1]+9)
    elif mode == 'attack':
        p = k/(n-1)
        if kind == 'farmer':
            # wind-up -> thrust -> hit -> recover
            reach = [-4, 8, 16, 6][k]; ang = [-35, -5, 0, -20][k]
        elif kind == 'cop':
            reach = [4, 12, 14, 9][k]; ang = [-30, -4, -9, -20][k]
        else:
            reach = [6, 11, 12, 11][k]; ang = [-25, -5, -6, -8][k]
        dx, dy = d2(ang)
        g = (sh[0]+8+reach*.55, sh[1]+3+reach*.1+ang*.05)
        a_front = g; a_back = (g[0]-7*dx, g[1]-7*dy)
        if kind == 'cop': a_back = (g[0]-3, g[1]+1)
    else:
        a_front = (sh[0]+7, sh[1]-17); a_back = (sh[0]-5, sh[1]-16)
    if kind == 'soldier' and mode != 'abducted':
        pass
    # back arm
    arm_to(a_back, False, darken(shirt, .25))
    # torso
    torso = S.m().rrect(25, sh[1]-4, 39, hip[1]+2, 4)
    S.paint(torso, shirt, grad=(lighten(shirt, .12), darken(shirt, .18)))
    if kind == 'farmer':
        for x in (28, 31, 34, 37): S.over((S.m().rect(x, sh[1]-3, x+1, hip[1]+1).a*torso.a)*.25, darken(shirt, .5))
        for y in (30, 34, 38): S.over((S.m().rect(25, y, 39, y+1).a*torso.a)*.22, darken(shirt, .5))
        S.paint(S.m().rrect(27.5, 31, 38.5, hip[1]+3, 2.5), pants, outline=.8)
        S.paint(S.m().rect(29, sh[1]-3, 31, 32), pants, outline=.6, shade=False); S.paint(S.m().rect(35, sh[1]-3, 37, 32), pants, outline=.6, shade=False)
        S.paint(S.m().circle(30, 32, 1), AMBER, outline=.4, shade=False); S.paint(S.m().circle(36, 32, 1), AMBER, outline=.4, shade=False)
    elif kind == 'cop':
        S.paint(S.m().rect(25, hip[1]-2, 39, hip[1]+1), hexc('#14181f'), outline=.6, shade=False)
        S.paint(S.m().rect(30.5, hip[1]-2, 33.5, hip[1]+1), AMBER2, outline=.4, shade=False)
        S.paint(S.m().poly(star_pts(35.5, sh[1]+2, 2.6, 1.1, 5, -90)), AMBER2, outline=.5, shade=False)
        S.over(S.m().rect(26, sh[1]-3, 30, sh[1]-1).a*.0, (0, 0, 0))
    else:
        for (x, y, r) in ((28, 30, 2.3), (36, 33, 2.0), (30, 38, 1.8), (35, 27.5, 1.5)): S.over((S.m().circle(x, y, r).a*torso.a), hexc('#3e4a22'))
        S.paint(S.m().rrect(27, sh[1]-2, 38, sh[1]+9, 2), hexc('#4a5a2a'), outline=.7)
        S.paint(S.m().rect(28, sh[1]+1, 31, sh[1]+5), hexc('#3a461f'), outline=.4, shade=False)
    leg(0, False)
    # head
    hx, hy = head
    S.paint(S.m().circle(hx, hy, 8), skin, grad=(lighten(skin, .12), darken(skin, .1)))
    S.paint(S.m().rect(hx-3, hy+5, hx+3, hy+10), skin, outline=0, shade=False) if False else None
    open_mouth = (mode != 'walk')
    S.paint(S.m().ellipse(hx+2.6, hy-2.4, hx+5.6, hy+.6), (255, 255, 255), outline=.4, shade=False)
    S.paint(S.m().circle(hx+4.6, hy-.8, 1.1), hexc('#111'), outline=0, shade=False)
    if open_mouth:
        S.paint(S.m().ellipse(hx+2.8, hy+2.2, hx+6.4, hy+5.4), hexc('#5a1620'), outline=.5, shade=False)
    else:
        S.light(S.m().line([(hx+3, hy+3.6), (hx+6, hy+3.4)], .9), hexc('#5a2a20'), .9)
    S.paint(S.m().ellipse(hx+6.4, hy-.6, hx+9.2, hy+2.4), skin, outline=.6, shade=False)  # nose
    if kind == 'farmer':
        brim = S.m().ellipse(hx-11, hy-7, hx+13, hy-.5)
        S.paint(brim, hexc('#e8c45a'), grad=(hexc('#f6dc7a'), hexc('#c9a032')))
        S.paint(S.m().ellipse(hx-6, hy-13.5, hx+8, hy-3), hexc('#e8c45a'), grad=(hexc('#f6dc7a'), hexc('#c9a032')))
        S.paint(S.m().rect(hx-6, hy-6.5, hx+8, hy-4.2), hexc('#a8321f'), outline=.4, shade=False)
    elif kind == 'cop':
        S.paint(S.m().ellipse(hx-8, hy-11.5, hx+8.5, hy-.5) - S.m().rect(hx-9, hy-3, hx+10, hy+2), hexc('#2a4a88'), grad=(hexc('#3d63a8'), hexc('#20386a')))
        S.paint(S.m().ellipse(hx+2, hy-4.4, hx+15, hy-.8), hexc('#14181f'), outline=.7)
        S.paint(S.m().circle(hx+1, hy-6.5, 1.8), AMBER2, outline=.4, shade=False)
    else:
        S.paint(S.m().ellipse(hx-9, hy-11.5, hx+9, hy+1.5) - S.m().rect(hx-10, hy-2, hx+11, hy+3), hexc('#58682f'), grad=(hexc('#6a7c3a'), hexc('#434f24')))
        S.paint(S.m().rrect(hx-9.5, hy-3.4, hx+10.5, hy-.6, 1), hexc('#434f24'), outline=.6, shade=False)
        S.over((S.m().circle(hx-3, hy-8, 1.8).a), hexc('#3e4a22')); S.over((S.m().circle(hx+3, hy-6.5, 1.4).a), hexc('#3e4a22'))
    # ---- front arm + held item
    if mode == 'abducted':
        arm_to(a_front, True)
    elif kind == 'farmer':
        if mode == 'walk': ang = -62; gp = a_front
        else: ang = [-35, -5, 0, -20][k]; gp = g
        dx, dy = d2(ang)
        base = (gp[0]-14*dx, gp[1]-14*dy); tip = (gp[0]+14*dx, gp[1]+14*dy)
        cap(S, base, tip, 2.2, hexc('#a67a45'), out=.8)
        for off in (-3.6, 0, 3.6):
            nx, ny = -dy, dx
            s0 = (tip[0]+nx*off*.6, tip[1]+ny*off*.6); s1 = (tip[0]+nx*off+dx*8, tip[1]+ny*off+dy*8)
            cap(S, s0, s1, 1.5, hexc('#c6d0d8'), out=.6, shade=False)
        cap(S, (tip[0]+nx*-3.6*.6, tip[1]+ny*-3.6*.6), (tip[0]+nx*3.6*.6, tip[1]+ny*3.6*.6), 1.6, hexc('#8c98a4'), out=.5, shade=False)
        arm_to(gp, True)
    elif kind == 'cop':
        if mode == 'walk': gp = (sh[0]+8, sh[1]+11); ang = 60
        else: gp = g; ang = [-30, -4, -9, -20][k]
        dx, dy = d2(ang)
        arm_to(gp, True)
        gun = S.m().poly([(gp[0], gp[1]-1.6), (gp[0]+9, gp[1]-1.6), (gp[0]+9, gp[1]+.8), (gp[0]+3.6, gp[1]+.8), (gp[0]+3.6, gp[1]+5), (gp[0], gp[1]+5)])
        if mode == 'walk': pass
        gunpts = rotpts([(gp[0], gp[1]-1.6), (gp[0]+10, gp[1]-1.6), (gp[0]+10, gp[1]+.8), (gp[0]+4, gp[1]+.8), (gp[0]+4, gp[1]+5.2), (gp[0], gp[1]+5.2)], gp[0], gp[1], ang if mode == 'attack' else 55)
        S.paint(S.m().poly(gunpts), hexc('#2b3038'), grad=(hexc('#4a525e'), hexc('#1a1e24')), outline=.8)
        S.paint(S.m().circle(*gp, 2.7), skin, outline=.7)
        if mode == 'attack' and k == 2:
            mx, my = rotpts([(gp[0]+12, gp[1]-.4)], gp[0], gp[1], ang)[0]
            S.paint(S.m().poly(star_pts(mx+2, my, 6, 2.2, 6, 0)), hexc('#ffd35e'), outline=.4, shade=False)
            S.paint(S.m().circle(mx+1, my, 2.2), (255, 255, 255), outline=0, shade=False)
    else:
        if mode == 'walk': gp = a_front; ang = -28
        else: gp = g; ang = [-25, -5, -6, -8][k]
        dx, dy = d2(ang); nx, ny = -dy, dx
        # rifle: stock behind hand, barrel in front
        b0 = (gp[0]-9*dx, gp[1]-9*dy); b1 = (gp[0]+18*dx, gp[1]+18*dy)
        S.paint(S.m().poly([(b0[0]+nx*2.2, b0[1]+ny*2.2), (gp[0]+nx*1.6, gp[1]+ny*1.6), (gp[0]-nx*1.6, gp[1]-ny*1.6), (b0[0]-nx*3.2, b0[1]-ny*3.2)]), hexc('#6a4228'), outline=.8)
        cap(S, gp, b1, 2.6, hexc('#2b3038'), out=.8)
        cap(S, (gp[0]+3*dx, gp[1]+3*dy+1.8), (gp[0]+4*dx, gp[1]+4*dy+4.8), 1.8, hexc('#14181f'), out=.5, shade=False)
        arm_to(gp, True)
        S.paint(S.m().circle(gp[0]+8*dx+nx*1.6, gp[1]+8*dy+ny*1.6, 2.5), skin, outline=.6)
        if mode == 'attack' and k == 2:
            mx, my = b1[0]+3, b1[1]
            S.paint(S.m().poly(star_pts(mx+3, my, 7, 2.5, 6, 0)), hexc('#ffd35e'), outline=.4, shade=False)
            S.paint(S.m().circle(mx+1.5, my, 2.4), (255, 255, 255), outline=0, shade=False)
    if mode in ('walk', 'attack') and kind in ('farmer',) and False: pass
    return S.final()

for kind in ('farmer', 'cop', 'soldier'):
    P[f'{kind}_walk_sheet'] = sheet([humanoid(kind, 'walk', k, 6) for k in range(6)])
    P[f'{kind}_attack_sheet'] = sheet([humanoid(kind, 'attack', k, 4) for k in range(4)])
    P[f'{kind}_abducted_sheet'] = sheet([humanoid(kind, 'abducted', k, 2) for k in range(2)])

# ---------------- alien pilot 64x64 ----------------
def alien(mode, k, n):
    S = Spr(64, 64)
    ph = 2*math.pi*k/n
    g0, g1 = hexc('#9af08c'), hexc('#3fa44a')
    suit = hexc('#8fa6bd'); suit_d = hexc('#4a6078')
    if mode == 'run':
        bob = abs(math.sin(ph))*1.6; hip = (31, 43-bob*.5); sh = (31, 31-bob)
        la = 38*math.sin(ph); feet = [(hip[0]+16*math.sin(math.radians(a)), 59.5-3.4*max(0, math.cos(ph if i == 0 else ph+math.pi))) for i, a in enumerate((la, -la))]
        head = (33, 19-bob); ar = [-30*math.sin(ph), 30*math.sin(ph)]
    else:
        bob = math.sin(ph)*1.2; hip = (31, 44); sh = (31, 32+bob*.4)
        feet = [(26, 59.5), (37, 59.5)]; head = (33, 20+bob); ar = [0, 0]
    cap(S, hip, (feet[1][0], feet[1][1]-3), 5.4, suit_d); S.paint(S.m().ellipse(feet[1][0]-4.5, feet[1][1]-3, feet[1][0]+7, feet[1][1]+1.5), hexc('#26364a'), outline=.8)
    # back arm
    bk = (sh[0]+11*math.sin(math.radians(ar[1])), sh[1]+11*math.cos(math.radians(ar[1])))
    if mode == 'shoot': bk = (sh[0]+3, sh[1]+11)
    cap(S, sh, bk, 4.4, suit_d); S.paint(S.m().circle(*bk, 2.5), g1, outline=.6)
    torso = S.m().rrect(24, sh[1]-4, 38, hip[1]+2, 5)
    S.paint(torso, suit, grad=(lighten(suit, .15), suit_d))
    S.paint(S.m().rrect(26.5, sh[1]-1, 35.5, sh[1]+6, 2), TEAL, grad=(hexc('#7aeed4'), hexc('#2a9a82')), outline=.6)
    S.paint(S.m().rect(24, hip[1]-2, 38, hip[1]+.5), AMBER2, outline=.5, shade=False)
    cap(S, hip, (feet[0][0], feet[0][1]-3), 5.6, suit); S.paint(S.m().ellipse(feet[0][0]-4.5, feet[0][1]-3, feet[0][0]+7, feet[0][1]+1.5), hexc('#26364a'), outline=.8)
    # head: big bulb
    hx, hy = head
    S.paint(smooth(S.m().ellipse(hx-12, hy-12, hx+10, hy+9) | S.m().ellipse(hx-6, hy-4, hx+12, hy+10), 2), g0, grad=(g0, g1))
    # antenna
    cap(S, (hx-2, hy-11), (hx-4, hy-17), 1.2, g1, out=.6, shade=False); S.paint(S.m().circle(hx-4, hy-18, 2.2), hexc('#ff6a9e'), outline=.6)
    # eye
    eye = S.m().poly(rotpts([(hx+0, hy-3), (hx+9, hy-4), (hx+10.5, hy+2), (hx+3, hy+4)], hx+5, hy, 6))
    S.paint(eye, hexc('#101820'), outline=.6, shade=False)
    S.over(S.m().ellipse(hx+3, hy-3, hx+6, hy-.2).a*.9, (255, 255, 255))
    S.light(S.m().line([(hx+5, hy+6.5), (hx+8.5, hy+6.4)], .8), darken(g1, .5), .9)
    # front arm + raygun
    if mode == 'shoot':
        recoil = [0, 2.5, 0][k] if n == 3 else 0
        gp = (sh[0]+12-recoil, sh[1]+3)
        cap(S, sh, gp, 4.6, suit); S.paint(S.m().circle(*gp, 2.7), g1, outline=.6)
        gun = S.m().poly([(gp[0]-2, gp[1]-3), (gp[0]+11, gp[1]-2.4), (gp[0]+12.5, gp[1]-.2), (gp[0]+11, gp[1]+2.2), (gp[0]-.5, gp[1]+3), (gp[0]-1, gp[1]+7), (gp[0]-4, gp[1]+7)])
        S.paint(gun, hexc('#d94c8a'), grad=(hexc('#ff7aae'), hexc('#a02a62')), outline=.8)
        S.paint(S.m().circle(gp[0]+11.5, gp[1]-.3, 1.6), (255, 255, 255), outline=.4, shade=False)
        if k == 1:
            S.paint(S.m().poly(star_pts(gp[0]+15, gp[1]-.3, 6.5, 2.4, 6, 0)), hexc('#ff9ac8'), outline=.4, shade=False)
            S.paint(S.m().circle(gp[0]+14, gp[1]-.3, 2.4), (255, 255, 255), outline=0, shade=False)
    else:
        fr = (sh[0]+11*math.sin(math.radians(ar[0]))+1, sh[1]+11*math.cos(math.radians(ar[0])))
        cap(S, sh, fr, 4.6, suit); S.paint(S.m().circle(*fr, 2.7), g1, outline=.6)
    return S.final()
P['alien_idle_sheet'] = sheet([alien('idle', k, 4) for k in range(4)])
P['alien_run_sheet'] = sheet([alien('run', k, 6) for k in range(6)])
P['alien_shoot_sheet'] = sheet([alien('shoot', k, 3) for k in range(3)])

# ---------------- flying saucer 160x96 ----------------
def saucer(frame=0, damage=0, with_pilot=True):
    S = Spr(160, 96)
    cx = 80; by = 52
    # glow underside light
    # dome
    dome = S.m().ellipse(52, 8, 108, 62) - S.m().rect(40, 44, 120, 70)
    S.paint(dome, hexc('#bfeff0'), grad=(hexc('#e8fbff'), hexc('#7ad0d8')), outline=1.3, alpha=.9, shade=False)
    if with_pilot:
        bob = [0, -1, 0, 1][frame % 4]
        S.paint(smooth(S.m().ellipse(68, 24+bob, 92, 48+bob) | S.m().ellipse(72, 32+bob, 96, 48+bob), 1.2), hexc('#9af08c'), grad=(hexc('#9af08c'), hexc('#3fa44a')), outline=.9)
        S.paint(S.m().poly(rotpts([(80, 33+bob), (91, 32+bob), (93, 38+bob), (82, 40+bob)], 86, 36+bob, 6)), hexc('#101820'), outline=.5, shade=False)
        S.over(S.m().ellipse(83, 33+bob, 87, 36+bob).a*.9, (255, 255, 255))
        cap(S, (74, 25+bob), (71, 17+bob), 1.2, hexc('#3fa44a'), out=.5, shade=False)
        S.paint(S.m().circle(70.5, 16+bob, 2), hexc('#ff6a9e'), outline=.5, shade=False)
    S.over(S.m().ellipse(58, 13, 78, 26).a*dome.a*.55, (255, 255, 255))
    S.stroke(dome, hexc('#0f151d'), 1.3, 1.0)
    # hull
    hull = smooth(S.m().ellipse(10, 38, 150, 74), 2)
    S.paint(hull, hexc('#aebccb'), grad=(hexc('#e8f0f6'), hexc('#5f7690')), outline=1.5)
    band = S.m().ellipse(18, 46, 142, 66)
    S.over((band.a*hull.a)*.0, (0, 0, 0))
    rim = (S.m().ellipse(10, 38, 150, 74) - S.m().ellipse(10, 38, 150, 56)) if False else None
    S.light(S.m().ellipse(30, 46, 130, 60), hexc('#3a4e66'), .55)
    S.paint(S.m().ellipse(54, 63, 106, 77), hexc('#3a4e66'), grad=(hexc('#4a6584'), hexc('#26364a')), outline=1.1)
    S.paint(S.m().ellipse(66, 68, 94, 76), hexc('#1a2533'), outline=.6, shade=False)
    # rim lights: 7 lights, one phase lit
    cols_on = [hexc('#ff6a9e'), hexc('#ffe27a'), hexc('#7aeed4')]
    for i in range(7):
        x = 22+i*19.3; y = 56+ (3.5 - abs(i-3)*1.15) * -0.0 + 3.2*math.sin(math.pi*(i/6))
        lit = ((i+frame) % 3 == 0)
        c = cols_on[(i+frame) % 3] if lit else hexc('#2a3848')
        if lit: S.glow(S.m().circle(x, y, 3.6), c, 3.5, .9)
        S.paint(S.m().circle(x, y, 3.0), c, outline=.7, shade=False)
        if lit: S.over(S.m().circle(x-.8, y-.9, 1.0).a, (255, 255, 255))
    # damage
    if damage >= 1:
        S.paint(S.m().poly([(104, 42), (110, 50), (106, 52), (113, 62), (101, 52), (104, 49)]), hexc('#101820'), outline=.5, shade=False)
        S.over(S.m().ellipse(96, 42, 140, 66).blur(2).a*.0, (0, 0, 0))
    if damage >= 2:
        S.paint(S.m().poly([(40, 44), (48, 52), (43, 55), (50, 64), (36, 54), (41, 50)]), hexc('#101820'), outline=.5, shade=False)
        S.paint(S.m().rect(38, 50, 41, 52), AMBER, outline=0, shade=False, alpha=.0)
        for (x, y, r, a) in ((118, 38, 9, .8), (126, 28, 7, .6), (132, 18, 5, .4)): S.over(S.m().circle(x, y, r).blur(1.2).a*a, hexc('#3a4048'))
        for (x, y, r, a) in ((38, 40, 8, .8), (30, 30, 6, .55)): S.over(S.m().circle(x, y, r).blur(1.2).a*a, hexc('#3a4048'))
        S.over(S.m().circle(108, 56, 4).blur(1.5).a*.9, hexc('#ff9a1e'))
    return S.final()
P['saucer_idle_sheet'] = sheet([saucer(k) for k in range(4)])
P['saucer_damaged_1'] = saucer(1, 1); P['saucer_damaged_2'] = saucer(2, 2)
P['saucer_nopilot'] = saucer(0, 0, False)
# shield bubble 3 frames 192x128, tintable (white/cyan)
fr = []
for k in range(3):
    S = Spr(192, 128); r = [1.0, 1.03, 1.06][k]; a = [.55, .8, .55][k]
    m = S.m().ellipse(96-90*r, 64-58*r, 96+90*r, 64+58*r)
    S.over(m.a*.14, (160, 240, 255)); S.stroke(m, (190, 250, 255), 2.2, a)
    ring = m - S.m().ellipse(96-82*r, 64-52*r, 96+82*r, 64+52*r)
    S.over(ndimage.gaussian_filter(ring.a, 5)*.8*a, (140, 230, 255))
    for ang in range(0, 360, 60):
        x, y = polar(96, 64, 1, ang+ k*20); 
    sparkle4(S, 56+k*8, 36+k*3, 6, (255, 255, 255), .9)
    fr.append(S.final())
P['saucer_shield_sheet'] = sheet(fr)
S = Spr(160, 32, 2); S.over(S.m().ellipse(8, 8, 152, 26).blur(3).a*.5, (0, 0, 0)); P['saucer_shadow'] = S.final()

# ---------------- tractor beam 6 frames 128x256 (tintable-ish teal/white) ----------------
fr = []
for k in range(6):
    S = Spr(128, 256, 2)
    cone = S.m().poly([(44, 0), (84, 0), (122, 254), (6, 254)])
    a = cone.a.copy()
    ys = np.linspace(0, 1, S.H)[:, None]
    xs = np.linspace(-1, 1, S.W)[None, :]
    vert = (0.9-0.55*ys)
    edge = np.clip(1-np.abs(xs)**3, 0, 1)
    band = 0.55+0.45*np.sin(2*np.pi*(ys*6 - k/6))
    S.over(a*vert*edge*(0.25+0.3*band), (110, 240, 255))
    S.over(a*vert*np.clip(1-np.abs(xs)*1.4, 0, 1)*(0.35+0.25*band), (255, 255, 255))
    S.stroke(cone, (210, 255, 255), 1.0, .5)
    # rising motes
    rg = rng(100)
    for i in range(10):
        yy = ((rg.uniform(0, 1)-k/6*(1+i%3*.2)) % 1.0)
        xx = 64+(yy*50+ 4)*(rg.uniform(-.8, .8))
        S.over(S.m().circle(xx, yy*250, 1.8).a*(1-yy*.5), (255, 255, 255))
    fr.append(S.final())
P['beam_cone_sheet'] = sheet(fr)

# ---------------- laser ----------------
fr = []
for k in range(4):
    S = Spr(64, 16)
    L = [44, 48, 52, 48][k]
    m = S.m().rrect(64-L-4, 5, 60, 11, 3)
    S.glow(m, hexc('#ff4fa3'), 3, .9)
    S.over(m.a, hexc('#ff7ab8')); S.over(S.m().rrect(64-L+2, 6.5, 58, 9.5, 1.6).a, (255, 255, 255))
    fr.append(S.final())
P['laser_bolt_sheet'] = sheet(fr)
S = Spr(64, 24); m = S.m().rect(0, 7, 64, 17); S.glow(m, hexc('#ff4fa3'), 3, .9); S.over(m.a, hexc('#ff7ab8')); S.over(S.m().rect(0, 9, 64, 15).a, (255, 255, 255)); P['laser_beam_tile'] = S.final()
fr = []
for k in range(4):
    S = Spr(48, 48); r = [8, 14, 12, 7][k]; al = [1, 1, .8, .4][k]
    S.glow(S.m().circle(16, 24, r), hexc('#ff4fa3'), 4, al)
    S.over(S.m().poly(star_pts(16, 24, r*1.5, r*.5, 6, k*12)).a*al, hexc('#ff9ac8'))
    S.over(S.m().circle(16, 24, r*.55).a*al, (255, 255, 255))
    fr.append(S.final())
P['laser_muzzle_sheet'] = sheet(fr)
fr = []
for k in range(5):
    S = Spr(64, 64); t = k/4; al = 1-t**1.5
    S.over(S.m().circle(32, 32, 6+18*t).blur(1.2).a*al*.4, hexc('#ff4fa3'))
    S.stroke(S.m().circle(32, 32, 5+17*t), hexc('#ff9ac8'), 2.2*(1-t)+.6, al)
    for i in range(7):
        a = i*360/7+k*10; p0 = polar(32, 32, 6+14*t, a); p1 = polar(32, 32, 10+22*t, a)
        S.light(S.m().line([p0, p1], 1.8*(1-t)+.5), (255, 255, 255), al)
    S.over(S.m().circle(32, 32, 7*(1-t)).a, (255, 255, 255))
    fr.append(S.final())
P['laser_impact_sheet'] = sheet(fr)

# ---------------- explosions / smoke / debris / shockwave ----------------
fr = []
for k in range(8):
    S = Spr(128, 128); t = k/7; rg = rng(5)
    r = 14+44*(t**.55); al = 1-max(0, t-.55)*2.2
    blobs = [(64+rg.uniform(-1, 1)*r*.5, 64+rg.uniform(-1, 1)*r*.5, r*rg.uniform(.45, .75)) for _ in range(7)]
    m = S.m()
    for (x, y, rr) in blobs: m.circle(x, y, rr)
    m.circle(64, 64, r*.75)
    m = smooth(m, 1.8)
    S.paint(m, hexc('#ff7a1e'), grad=(hexc('#ffd35e'), hexc('#e8501a')), outline=1.6, shade=False, alpha=al)
    inner = S.m()
    for (x, y, rr) in blobs[:4]: inner.circle(64+(x-64)*.5, 64+(y-64)*.5, rr*.55*(1-t*.6))
    inner = smooth(inner, 1.5)
    S.over(inner.a*al, hexc('#fff0a0')); S.over(S.m().circle(64, 64, max(2, r*.3*(1-t))).a*al, (255, 255, 255))
    if t > .5: S.over(m.a*(t-.5)*1.3*(1-al*.5)*0.0, (60, 60, 70))
    fr.append(S.final())
P['explosion_sheet'] = sheet(fr)
fr = []
for k in range(6):
    S = Spr(64, 64); t = k/5; al = 1-t**1.4
    r = 9+16*t
    m = smooth(S.m().circle(32-3*t, 40-6*t, r) | S.m().circle(32+8*t, 38-9*t, r*.8) | S.m().circle(26-2*t, 34-12*t, r*.7), 1.4)
    S.paint(m, hexc('#9aa4b0'), grad=(hexc('#c9d2da'), hexc('#6a7684')), outline=1.2, alpha=al)
    fr.append(S.final())
P['smoke_puff_sheet'] = sheet(fr)
fr = []
for k in range(4):
    S = Spr(16, 16); rg = rng(30+k)
    pts = [(8+rg.uniform(-6, 6), 8+rg.uniform(-6, 6)) for _ in range(4)]
    S.paint(S.m().poly([(8, 1), (14, 9), (9, 15), (2, 9)] if k % 2 == 0 else [(3, 3), (13, 6), (12, 13), (4, 11)]), [hexc('#8a96a4'), hexc('#c8a050'), hexc('#58606c'), hexc('#d98a14')][k], outline=.9)
    fr.append(S.final())
P['debris_sheet'] = sheet(fr)
fr = []
for k in range(5):
    S = Spr(128, 128); t = k/4; al = (1-t)**1.2
    r = 12+52*t**.7
    m = S.m().circle(64, 64, r) - S.m().circle(64, 64, max(1, r-4*(1-t)-1))
    S.glow(m, (255, 255, 255), 3, .8*al); S.over(m.a*al, (255, 255, 255))
    fr.append(S.final())
P['shockwave_sheet'] = sheet(fr)

# ---------------- abduction fx ----------------
fr = []
for k in range(6):
    S = Spr(96, 96); rg = rng(8)
    for i in range(14):
        a = i*360/14+k*60/6*1.0; rr = 40*(1-((i/14+k/6) % 1.0))
        x, y = polar(48, 70-((i/14+k/6) % 1.0)*60, rr*.5, a*2)
        t = (i/14+k/6) % 1.0
        S.over(S.m().circle(x, y, 2.4*(1-t)+.8).a*(.5+.5*(1-t)), hexc('#9af0ff') if i % 2 else (255, 255, 255))
    fr.append(S.final())
P['abduct_swirl_sheet'] = sheet(fr)
fr = []
for k in range(5):
    S = Spr(64, 64); t = k/4; al = 1-t**1.5
    S.over(S.m().circle(32, 32, 22*(1-t)+4).blur(1.5).a*al*.85, hexc('#9af0ff'))
    S.over(S.m().circle(32, 32, 12*(1-t)).a*al, (255, 255, 255))
    S.stroke(S.m().circle(32, 32, 6+22*t), hexc('#c9fbff'), 1.8*(1-t)+.5, al)
    for i in range(6):
        a = i*60+k*14; S.over(S.m().circle(*polar(32, 32, 8+22*t, a), 1.8*(1-t)+.5).a*al, (255, 255, 255))
    fr.append(S.final())
P['abduct_pop_sheet'] = sheet(fr)
fr = []
for k in range(4):
    S = Spr(16, 16); r = [2.2, 3.6, 4.6, 3.0][k]
    S.over(S.m().circle(8, 8, r).blur(.6).a*.5, hexc('#9af0ff')); S.over(S.m().circle(8, 8, r*.55).a, (255, 255, 255))
    fr.append(S.final())
P['beam_mote_sheet'] = sheet(fr)

# enemy projectiles
S = Spr(32, 16); cap(S, (4, 8), (28, 8), 2.4, hexc('#a67a45'), out=.7); 
for y in (4, 8, 12): cap(S, (28, y), (31, y), 1.2, hexc('#c6d0d8'), out=.5, shade=False)
cap(S, (28, 4), (28, 12), 1.4, hexc('#8c98a4'), out=.5, shade=False); P['proj_pitchfork'] = S.final()
S = Spr(16, 8); S.paint(S.m().rrect(2, 2, 14, 6, 2), hexc('#ffd35e'), outline=.8, shade=False); S.over(S.m().rrect(7, 3, 13, 5, 1).a, (255, 255, 255)); P['proj_bullet'] = S.final()
S = Spr(24, 12); S.paint(S.m().poly([(2, 3), (16, 3), (22, 6), (16, 9), (2, 9)]), hexc('#58682f'), grad=(hexc('#788a45'), hexc('#3e4a22')), outline=.9); S.paint(S.m().rect(4, 3, 6.5, 9), hexc('#d98a14'), outline=.4, shade=False); P['proj_tank_shell'] = S.final()
fr = []
for k in range(2):
    S = Spr(40, 16)
    S.glow(S.m().ellipse(0, 4, 12+k*4, 12), hexc('#ff9a1e'), 2, 1)
    S.over(S.m().poly([(14, 8), (2-k*2, 4), (0-k*2, 8), (2-k*2, 12)]).a, hexc('#ffd35e'))
    S.paint(S.m().rrect(12, 4.5, 30, 11.5, 3), hexc('#dfe6ec'), grad=(hexc('#ffffff'), hexc('#8c98a4')), outline=.9)
    S.paint(S.m().poly([(30, 4.5), (38, 8), (30, 11.5)]), hexc('#d94c4c'), outline=.8)
    S.paint(S.m().poly([(12, 4.5), (8, 1), (16, 4.5)]), hexc('#58606c'), outline=.5, shade=False); S.paint(S.m().poly([(12, 11.5), (8, 15), (16, 11.5)]), hexc('#58606c'), outline=.5, shade=False)
    fr.append(S.final())
P['proj_missile_sheet'] = sheet(fr)

for k, v in P.items(): save(v, f'{OUTD}/{k}.png')
print(len(P), 'written')
