"""Tiny supersampled 2D sprite toolkit (numpy + Pillow + scipy).
Style: semi-flat, thin dark outlines, rim-light / rim-shade cel shading. Matches servicedesk-art."""
import math, os, json
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy import ndimage

SS = 4
ROOT = '/workspace/servicedesk-minigame-art'
FONT_DIR = '/usr/share/fonts/truetype/sand-box/google'
FONT_LILITA = FONT_DIR + '/Lilita One/LilitaOne-Regular.ttf'
FONT_TITAN = FONT_DIR + '/Titan One/TitanOne-Regular.ttf'

def hexc(h):
    h = h.lstrip('#')
    if len(h) == 3: h = ''.join(c*2 for c in h)
    return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))
def mix(a, b, t): return tuple(a[i]*(1-t)+b[i]*t for i in range(3))
def lighten(c, t=.3): return mix(c, (255, 255, 255), t)
def darken(c, t=.3): return mix(c, (10, 14, 22), t)

# palette (from servicedesk-art README)
NAVY = hexc('#121820'); NAVY2 = hexc('#161e28'); SLATE = hexc('#2a3848'); SLATE2 = hexc('#243044')
TEAL = hexc('#3dba9c'); TEAL2 = hexc('#5ec4b0'); AMBER = hexc('#e0a030'); AMBER2 = hexc('#e8a838')
RED = hexc('#d94c4c'); TEXT = hexc('#e6edf2'); OUTLINE = hexc('#0f151d')

class Mask:
    def __init__(self, S):
        self.S = S
        self.im = Image.new('L', (S.W, S.H), 0)
        self.d = ImageDraw.Draw(self.im)
        self._a = None
    @property
    def a(self):
        if self._a is None:
            self._a = np.asarray(self.im, dtype=np.float32) / 255.0
        return self._a
    @staticmethod
    def from_arr(S, arr):
        m = Mask(S); m._a = arr.astype(np.float32); return m
    def _c(self, pts): return [v*self.S.ss for v in pts]
    def _dirty(self): self._a = None
    def ellipse(self, x0, y0, x1, y1):
        self.d.ellipse(self._c([x0, y0, x1, y1]), fill=255); self._dirty(); return self
    def circle(self, cx, cy, r): return self.ellipse(cx-r, cy-r, cx+r, cy+r)
    def rect(self, x0, y0, x1, y1):
        self.d.rectangle(self._c([x0, y0, x1, y1]), fill=255); self._dirty(); return self
    def rrect(self, x0, y0, x1, y1, r):
        self.d.rounded_rectangle(self._c([x0, y0, x1, y1]), radius=r*self.S.ss, fill=255); self._dirty(); return self
    def poly(self, pts):
        self.d.polygon([(pts[i]*self.S.ss, pts[i+1]*self.S.ss) for i in range(0, len(pts), 2)] if isinstance(pts[0], (int, float)) else [(x*self.S.ss, y*self.S.ss) for x, y in pts], fill=255); self._dirty(); return self
    def line(self, pts, w, round_caps=True):
        ss = self.S.ss
        P = [(x*ss, y*ss) for x, y in pts]
        self.d.line(P, fill=255, width=max(1, int(w*ss)), joint='curve')
        if round_caps:
            r = w*ss/2
            for x, y in (P[0], P[-1]):
                self.d.ellipse([x-r, y-r, x+r, y+r], fill=255)
        self._dirty(); return self
    def capsule(self, x0, y0, x1, y1, w): return self.line([(x0, y0), (x1, y1)], w)
    def arc(self, box, a0, a1, w):
        ss = self.S.ss
        self.d.arc([v*ss for v in box], a0, a1, fill=255, width=max(1, int(w*ss))); self._dirty(); return self
    def text(self, xy, s, font, size, anchor='mm', stroke=0):
        f = ImageFont.truetype(font, int(size*self.S.ss))
        self.d.text((xy[0]*self.S.ss, xy[1]*self.S.ss), s, font=f, fill=255, anchor=anchor, stroke_width=int(stroke*self.S.ss), stroke_fill=255)
        self._dirty(); return self
    def __and__(self, o): return Mask.from_arr(self.S, self.a*o.a)
    def __or__(self, o): return Mask.from_arr(self.S, np.maximum(self.a, o.a))
    def __sub__(self, o): return Mask.from_arr(self.S, np.clip(self.a-o.a, 0, 1))
    def shift(self, dx, dy):
        ss = self.S.ss
        return Mask.from_arr(self.S, ndimage.shift(self.a, (dy*ss, dx*ss), order=1, mode='constant'))
    def blur(self, r): return Mask.from_arr(self.S, ndimage.gaussian_filter(self.a, r*self.S.ss))
    def grow(self, r):
        rr = r*self.S.ss
        if rr < 0.5: return self
        # bbox-limited EDT
        a = self.a > 0.5
        if not a.any(): return self
        ys, xs = np.where(a); m = int(rr)+3
        y0, y1 = max(0, ys.min()-m), min(self.S.H, ys.max()+m+1)
        x0, x1 = max(0, xs.min()-m), min(self.S.W, xs.max()+m+1)
        sub = a[y0:y1, x0:x1]
        dist = ndimage.distance_transform_edt(~sub)
        out = np.zeros_like(self.a)
        out[y0:y1, x0:x1] = np.clip(rr + 0.5 - dist, 0, 1)
        out = np.maximum(out, self.a)
        return Mask.from_arr(self.S, out)

class Spr:
    """Supersampled premultiplied-alpha canvas with logical size w x h."""
    def __init__(self, w, h, ss=SS):
        self.w, self.h, self.ss = w, h, ss
        self.W, self.H = w*ss, h*ss
        self.buf = np.zeros((self.H, self.W, 4), np.float32)   # premult rgb, alpha (0..1)
    def m(self): return Mask(self)
    def over(self, mask_arr, color):
        """color: (3,) or (H,W,3) values 0..255; mask_arr: (H,W) alpha 0..1"""
        a = mask_arr[..., None]
        col = np.asarray(color, np.float32)
        if col.ndim == 1: col = col[None, None, :]
        src = np.concatenate([col*a/255.0, a], -1)
        self.buf = src + self.buf*(1-a)
    def paint(self, mask, fill, outline=1.1, shade=True, grad=None, hi=0.38, lo=0.30, outline_color=OUTLINE, shade_w=1.3, alpha=1.0):
        a = mask.a
        if outline:
            om = mask.grow(outline)
            self.over(np.clip(om.a-0.0, 0, 1)*alpha, outline_color)
        col = np.asarray(fill, np.float32)
        if grad is not None:
            ys = np.where(a.any(1))[0]
            y0, y1 = (ys.min(), ys.max()) if len(ys) else (0, 1)
            t = np.clip((np.arange(self.H)-y0)/max(1, y1-y0), 0, 1)[:, None, None]
            c0 = np.asarray(grad[0], np.float32)[None, None]; c1 = np.asarray(grad[1], np.float32)[None, None]
            col = np.broadcast_to(c0*(1-t)+c1*t, (self.H, self.W, 3))
        self.over(a*alpha, col)
        if shade:
            base = np.asarray(fill if grad is None else grad[0], np.float32)
            d = shade_w
            rim_hi = np.clip(a-mask.shift(d, d*1.1).a, 0, 1)*a
            rim_lo = np.clip(a-mask.shift(-d, -d*1.1).a, 0, 1)*a
            self.over(rim_hi*hi*alpha, lighten(tuple(base), .75))
            self.over(rim_lo*lo*alpha, darken(tuple(base), .7))
    def stroke(self, mask, color, w=1.0, alpha=1.0):
        """draw only an outline ring of the mask"""
        ring = np.clip(mask.grow(w).a-mask.a, 0, 1)
        self.over(ring*alpha, color)
    def glow(self, mask, color, r=4, strength=1.0):
        self.over(np.clip(mask.blur(r).a*strength, 0, 1), color)
    def clip_paint(self, mask, clip, fill, alpha=1.0):
        """paint fill (no outline) only inside clip∩mask"""
        self.over((mask.a*clip.a)*alpha, fill)
    def light(self, mask, color, alpha=0.5):
        self.over(mask.a*alpha, color)
    def stamp(self, other, x, y, scale=1.0, rot=0.0, alpha=1.0):
        """composite another Spr (premult) centred at logical (x,y), optional scale/rotation"""
        buf = other.buf
        if rot or scale != 1.0:
            # work on premult float via PIL per channel (mode F)
            chans = []
            for i in range(4):
                im = Image.fromarray(buf[..., i], 'F')
                nw, nh = int(im.width*scale*self.ss/other.ss), int(im.height*scale*self.ss/other.ss)
                if (nw, nh) != im.size: im = im.resize((max(1, nw), max(1, nh)), Image.BILINEAR)
                if rot: im = im.rotate(-rot, resample=Image.BILINEAR, expand=True)
                chans.append(np.asarray(im))
            buf = np.stack(chans, -1)
        h, w = buf.shape[:2]
        X0 = int(round(x*self.ss - w/2)); Y0 = int(round(y*self.ss - h/2))
        sx0, sy0 = max(0, -X0), max(0, -Y0); sx1, sy1 = min(w, self.W-X0), min(h, self.H-Y0)
        if sx1 <= sx0 or sy1 <= sy0: return
        src = buf[sy0:sy1, sx0:sx1]*alpha
        dst = self.buf[Y0+sy0:Y0+sy1, X0+sx0:X0+sx1]
        self.buf[Y0+sy0:Y0+sy1, X0+sx0:X0+sx1] = src + dst*(1-src[..., 3:4])
    def final(self):
        b = self.buf.reshape(self.h, self.ss, self.w, self.ss, 4).mean((1, 3))
        a = b[..., 3:4]
        rgb = np.where(a > 1e-4, b[..., :3]/np.maximum(a, 1e-4), 0)
        out = np.concatenate([np.clip(rgb*255, 0, 255), np.clip(a*255, 0, 255)], -1).astype(np.uint8)
        # kill nearly-invisible alpha noise & keep fully transparent bg exactly 0
        out[out[..., 3] < 3] = 0
        return Image.fromarray(out, 'RGBA')

def sheet(frames, pad=0):
    w, h = frames[0].size
    s = Image.new('RGBA', (len(frames)*w, h), (0, 0, 0, 0))
    for i, f in enumerate(frames): s.paste(f, (i*w, 0))
    return s

def save(img, path, quant=False):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, optimize=True)

def radial_gradient(w, h, cx, cy, r, c_in, c_out, a_in=1.0, a_out=0.0, power=1.0):
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    d = np.clip(np.hypot(xx-cx, yy-cy)/r, 0, 1)**power
    col = np.array(c_in)[None, None]*(1-d[..., None]) + np.array(c_out)[None, None]*d[..., None]
    a = (a_in*(1-d)+a_out*d)
    return np.dstack([col, a*255]).astype(np.uint8)

def polar(cx, cy, r, ang):  # ang degrees, 0=right, +cw (screen)
    t = math.radians(ang); return cx+r*math.cos(t), cy+r*math.sin(t)

# deterministic RNG helper
def rng(seed): return np.random.default_rng(seed)

# ---------- shape helpers ----------
def rotpts(pts, cx, cy, ang):
    t = math.radians(ang); c, s = math.cos(t), math.sin(t)
    return [(cx+(x-cx)*c-(y-cy)*s, cy+(x-cx)*s+(y-cy)*c) for x, y in pts]

def lens_pts(x, y, ang, L, W, n=16, bulge=0.5):
    """leaf/lens from base (x,y) pointing at ang degrees"""
    top, bot = [], []
    for i in range(n+1):
        t = i/n; w = W*math.sin(math.pi*t**(0.8+0.4*(bulge-0.5)*-1))/2
        top.append((x+t*L, y-w)); bot.append((x+t*L, y+w))
    return rotpts(top+bot[::-1], x, y, ang)

def star_pts(cx, cy, ro, ri, n, rot=0):
    pts = []
    for i in range(n*2):
        r = ro if i % 2 == 0 else ri
        a = math.radians(rot + i*180/n); pts.append((cx+r*math.cos(a), cy+r*math.sin(a)))
    return pts

def smooth(mask, r=1.2, k=8):
    a = ndimage.gaussian_filter(mask.a, r*mask.S.ss)
    return Mask.from_arr(mask.S, np.clip((a-0.5)*k+0.5, 0, 1))

def wedge_pts(cx, cy, r, a0, a1, n=12):
    pts = [(cx, cy)]
    for i in range(n+1):
        a = math.radians(a0+(a1-a0)*i/n); pts.append((cx+r*math.cos(a), cy+r*math.sin(a)))
    return pts

def sparkle4(S, cx, cy, r, color=(255, 255, 255), alpha=1.0, thin=0.22):
    m = S.m(); m.poly(star_pts(cx, cy, r, r*thin, 4)); S.over(m.a*alpha, color); return m

def font(path, size): return ImageFont.truetype(path, size)
