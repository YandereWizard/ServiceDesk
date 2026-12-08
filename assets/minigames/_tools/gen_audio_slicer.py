import sys; sys.path.insert(0, '/workspace/servicedesk-minigame-art/_tools')
from alib import *
import json
OUT = '/workspace/servicedesk-minigame-art/autoslicer/audio'
R = lambda s: np.random.default_rng(s)
SOUNDS = {}   # name -> (array, target_rms_db)

def reg(name, x, target, pitch_variants=False, trimit=True):
    if trimit: x = trim(x)
    SOUNDS[name] = (x, target)
    if pitch_variants:
        SOUNDS[name+'_lo'] = (trim(resample_pitch(x, 9, 8)), target)    # ~ -2 semitones
        SOUNDS[name+'_hi'] = (trim(resample_pitch(x, 8, 9)), target)    # ~ +2 semitones

# ---------------- whooshes ----------------
for i, (dur, f0, f1, bw, curve, seed) in enumerate([
        (.34, 500, 3600, 1.5, 1.0, 1), (.42, 380, 2800, 1.7, 1.2, 2), (.28, 900, 5200, 1.4, .9, 3),
        (.50, 300, 2200, 1.9, 1.4, 4), (.36, 700, 4200, 1.6, 1.1, 5)]):
    r = R(seed); n = int(dur*SR)
    x = sweep_noise(dur, f0, f1, bw, r, curve)
    t = np.linspace(0, 1, n)
    env = np.sin(np.pi*t**0.72)**2.2
    air = bp(r.standard_normal(n), 150, 500)*0.25
    y = lp((x*1.0+air)*env, 9500)
    # tiny doppler-ish tonal edge
    y += 0.05*np.sin(2*np.pi*np.cumsum(f0*1.2*(f1/f0)**t**1.0)/SR)*env*0.0
    reg(f'whoosh_{i+1}', fade(y, .004, .02), -20, True)

# ---------------- slices ----------------
def wet_core(r, dur, f0, f1, tau, bw=1.6, bub=(2, 5), bubf=(500, 1500), pitch=1.0, amp=1.0):
    n = int(dur*SR)
    body = sweep_noise(dur, f0*pitch, f1*pitch, bw, r)*exp_env(dur, tau)
    m = lp(r.standard_normal(n), 140); m /= np.max(np.abs(m))+1e-9
    body *= np.clip(0.55+0.9*m, 0.05, 1.5)
    y = body*amp
    for _ in range(r.integers(*bub)):
        tb = r.uniform(.008, dur*.5)
        add(y, bubble(r.uniform(*bubf)*pitch, r.uniform(.012, .03), r.uniform(1.6, 2.3), r.uniform(.2, .45)*amp*np.exp(-tb/.07)), tb)
    return y

def snick(r, f=3500, tau=.0035, amp=1.0):
    d = .03; return hp(r.standard_normal(int(d*SR)), f)*exp_env(d, tau, .0002)*amp

def slice_soft(seed, pitch=1.0):
    r = R(seed); y = np.zeros(int(.26*SR))
    add(y, snick(r, 3000*pitch, .004, 1.1), 0)
    add(y, wet_core(r, .22, 2400, 520, .06, 1.6, (2, 5), (450, 1300), pitch, 1.0), 0.001)
    add(y, chirp(.05, 170*pitch, 75*pitch, .02, amp=.45), 0)
    return fade(y, .0005, .02)

def slice_crunch(seed, pitch=1.0):
    r = R(seed); y = np.zeros(int(.24*SR))
    add(y, snick(r, 4000*pitch, .003, 1.2), 0)
    nclick = int(r.integers(14, 26))
    times = np.sort(0.0015+r.exponential(.032, nclick))
    for k, tm in enumerate(times):
        add(y, click(r.uniform(1800, 5600)*pitch, r.uniform(.0005, .0012), .008, r.uniform(.35, 1.0)*np.exp(-tm/.05)*1.2, r.uniform(0, 6)), tm)
    y += bp(r.standard_normal(len(y)), 1500, 7000)*exp_env(.24, .028)*0.28
    add(y, wet_core(r, .16, 2000, 600, .035, 1.5, (1, 3), (600, 1500), pitch, .45), 0.006)
    add(y, chirp(.06, 220*pitch, 90*pitch, .022, amp=.6), 0)
    return fade(y, .0005, .02)

def slice_juicy(seed, pitch=1.0):
    r = R(seed); y = np.zeros(int(.3*SR))
    add(y, snick(r, 4500*pitch, .0028, 1.3), 0)
    spray = bp(r.standard_normal(int(.18*SR)), 4500*pitch, 11500)*exp_env(.18, .045, .001)*0.75
    add(y, spray, .002)
    add(y, wet_core(r, .2, 3200, 900, .05, 1.5, (3, 6), (800, 2300), pitch, .8), .004)
    add(y, chirp(.04, 190*pitch, 90*pitch, .015, amp=.3), 0)
    return fade(y, .0005, .02)

def slice_melon(seed, pitch=1.0):
    r = R(seed); y = np.zeros(int(.4*SR))
    add(y, snick(r, 2500*pitch, .004, .7), 0)
    add(y, chirp(.14, 140*pitch, 52*pitch, .055, amp=1.1), 0)
    times = np.sort(0.002+r.exponential(.04, 12))
    for tm in times: add(y, click(r.uniform(700, 3000)*pitch, r.uniform(.0008, .002), .012, r.uniform(.3, .9)*np.exp(-tm/.07)*1.1, r.uniform(0, 6)), tm)
    add(y, wet_core(r, .34, 1500, 280, .1, 1.7, (4, 8), (300, 900), pitch, 1.0), .004)
    return fade(y, .0005, .03)

def slice_gold(seed):
    y = np.zeros(int(.9*SR)); base = slice_soft(seed, 1.1)
    add(y, base, 0)
    for k, f in enumerate([2093, 2637, 3136, 4186]): add(y, bell(f, .7, .2, .22), .03+k*.045)
    return reverb(y, .25, .6, .18)

for i in range(4): reg(f'slice_soft_{i+1}', slice_soft(10+i, [1.0, .93, 1.07, .88][i]), -17, True)
for i in range(4): reg(f'slice_crunch_{i+1}', slice_crunch(20+i, [1.0, .9, 1.1, .95][i]), -16, True)
for i in range(4): reg(f'slice_juicy_{i+1}', slice_juicy(30+i, [1.0, 1.08, .92, 1.0][i]), -17, True)
for i in range(3): reg(f'slice_melon_{i+1}', slice_melon(40+i, [1.0, .9, 1.1][i]), -16, True)
reg('slice_golden', slice_gold(50), -19, False)

# ---------------- splashes ----------------
def splash(seed, size):
    r = R(seed); d = {'s': .28, 'm': .4, 'l': .55}[size]; y = np.zeros(int(d*SR))
    fscale = {'s': 1.3, 'm': 1.0, 'l': .7}[size]
    add(y, sweep_noise(d*.85, 3400, 1100, 2.0, r)*exp_env(d*.85, d*.22, .002)*.55, 0)
    nb = {'s': 14, 'm': 24, 'l': 36}[size]
    times = np.sort(r.exponential(d*.28, nb)); times = times[times < d*.9]
    for tm in times:
        add(y, bubble(r.uniform(350, 2400)*fscale, r.uniform(.008, .03), r.uniform(1.6, 2.4), r.uniform(.15, .55)*np.exp(-tm/(d*.5))), tm)
    add(y, snick(r, 3500, .006, .5), 0)
    return fade(y, .001, .03)
for i, s in enumerate(['s', 'm', 'l']): reg(f'splash_{i+1}', splash(60+i, s), -20, True)

# ---------------- combo chimes (rise in pitch) ----------------
PENT = [523.25, 587.33, 659.25, 783.99, 880.00, 1046.5, 1174.7, 1318.5]
for i, f in enumerate(PENT):
    d = 1.0; y = np.zeros(int(d*SR))
    add(y, bell(f, .8, .24, 1.0, 1+i*.06), 0)
    add(y, bell(f*1.5, .6, .14, .38), .042)
    add(y, bell(f*2.0, .5, .1, .2), .085)
    y += snick(R(70+i), 5000, .002, .06)[:len(y)].tolist() + [0]*0 if False else 0
    y = reverb(y, .22, .7, .2)
    reg(f'combo_{i+1:02d}', y, -22, False)
y = np.zeros(int(1.8*SR))
for k, f in enumerate([1046.5, 1318.5, 1568.0, 2093.0, 2637.0]): add(y, bell(f, 1.0, .3, .8-.07*k, 1.2), .0+k*.06)
add(y, bell(523.25, 1.4, .5, .5), 0); add(y, bell(783.99, 1.4, .5, .4), .0)
sh = bp(R(80).standard_normal(len(y)), 5000, 12000)*np.sin(np.pi*np.clip(tt(1.8)/1.4, 0, 1))**2*.06
reg('combo_big', reverb(y+sh, .32, 1.2, .35), -20, False)

# ---------------- upgrade purchase ----------------
def metal_ping(f, dur=.25, tau=.07, amp=1.0):
    t = tt(dur); return amp*sum(a*np.sin(2*np.pi*f*m*t)*np.exp(-t/(tau/m**.5)) for m, a in [(1, 1), (2.32, .6), (4.25, .35), (6.8, .15)])*np.clip(t/.0006, 0, 1)
y = np.zeros(int(1.6*SR))
add(y, metal_ping(2637, .3, .09, .8), 0); add(y, metal_ping(3951, .3, .08, .7), .055)
for k, f in enumerate([1046.5, 1318.5, 1568.0, 2093.0, 2637.0]): add(y, bell(f, .9, .26, .55), .14+k*.075)
t = tt(1.0); pad = sum(np.sin(2*np.pi*f*t) for f in (261.6, 329.6, 392.0))*np.sin(np.pi*np.clip(t/1.0, 0, 1))**2*.12
add(y, pad, .1)
reg('upgrade_purchase', reverb(y, .3, 1.0, .3), -20, False)
# relief tick / coin tick / UI
reg('relief_tick', bell(1396.9, .22, .05, 1.0, .6)*1.0, -27, True)
y = np.zeros(int(.2*SR)); add(y, metal_ping(3100, .15, .04, 1.0), 0); reg('coin_tick', y, -25, True)
y = np.zeros(int(.12*SR)); add(y, chirp(.06, 900, 500, .018, amp=1.0), 0); add(y, snick(R(90), 3000, .002, .25), 0); reg('ui_click', y, -24, False)
y = np.zeros(int(.1*SR)); add(y, chirp(.05, 1400, 1700, .015, amp=.7), 0); reg('ui_hover', y, -30, False)
y = np.zeros(int(.25*SR)); add(y, chirp(.18, 260, 150, .07, amp=1.0), 0); reg('ui_deny', y, -26, False)

# ---------------- background bed (24 s seamless loop, stereo) ----------------
N = int(24*SR)
def addw(buf, x, start):
    idx = (int(start) + np.arange(len(x))) % len(buf); buf[idx] += x
def midi(m): return 440*2**((m-69)/12)
chords = [  # root bass midi, voicing midi
    (41, [57, 60, 64, 67, 71]),   # Fmaj9-ish (F A C E G)
    (36, [55, 59, 64, 67, 71]),   # Cmaj7 (C E G B) -> G B E G B
    (45, [57, 60, 64, 67, 71]),   # Am9 (A C E G B)
    (43, [55, 59, 62, 64, 69]),   # G6/9
]
pad = np.zeros(N); padR = np.zeros(N)
slot = N//4; win_len = slot+int(3.0*SR)
tw = np.arange(win_len)/win_len; win = np.sin(np.pi*tw)**2
tl = np.arange(win_len)/SR
for ci, (root, notes) in enumerate(chords):
    start = ci*slot - int(1.5*SR)
    for ni, m in enumerate(notes):
        f = midi(m); vib = 1+0.0015*np.sin(2*np.pi*(0.18+0.03*ni)*tl+ni)
        for side, buf in ((0, pad), (1, padR)):
            sig = np.zeros(win_len)
            for det in (-7, 0, 7):
                ff = f*2**((det+ (3 if side else -3))/1200)
                ph = 2*np.pi*np.cumsum(ff*vib)/SR
                sig += np.sin(ph)+0.28*np.sin(2*ph+.5)+0.1*np.sin(3*ph+1.1)
            addw(buf, sig*win*0.05/ (1+ni*0.12), start)
    for buf in (pad, padR):
        f = midi(root); sig = np.sin(2*np.pi*f*tl)+0.2*np.sin(4*np.pi*f*tl)
        addw(buf, sig*win*0.17, start)
# soft bells
pr = R(5); pent_sets = [[69, 72, 74, 76, 79, 81], [72, 74, 76, 79, 83], [69, 72, 76, 79, 81], [67, 69, 74, 76, 81]]
bellL = np.zeros(N); bellR = np.zeros(N)
for ci in range(4):
    for _ in range(3):
        m = int(pr.choice(pent_sets[ci])); st = ci*slot+int(pr.uniform(.3, 5.5)*SR); b = bell(midi(m)*(1 if pr.random() > .3 else 2), 1.8, .5, pr.uniform(.05, .11), .5)
        pan = pr.uniform(.2, .8); addw(bellL, b*(1-pan)*1.4, st); addw(bellR, b*pan*1.4, st)
# air (loop-safe LFOs: integer cycles per 24 s)
n_ = np.arange(N)/SR; rr = R(6)
def periodic_noise(N, lo, hi, seed):
    r = R(seed); f = np.fft.rfftfreq(N, 1/SR)
    mag = (1/(1+(lo/np.maximum(f, 1))**4))*(1/(1+(f/hi)**4))
    spec = mag*np.exp(1j*r.uniform(0, 2*np.pi, len(f))); spec[0] = 0
    x = np.fft.irfft(spec, N); return x/np.std(x)
air = periodic_noise(N, 200, 1800, 6)*(0.55+0.45*np.sin(2*np.pi*3/24*n_+1))*(0.7+0.3*np.sin(2*np.pi*7/24*n_))
air2 = periodic_noise(N, 200, 1800, 7)*(0.55+0.45*np.sin(2*np.pi*4/24*n_+2))*(0.7+0.3*np.sin(2*np.pi*5/24*n_))
airL = air*0.012; airR = air2*0.012
L = circ_reverb(pad+bellL, .38, 2.2, .7, 11)+airL
Rr = circ_reverb(padR+bellR, .38, 2.2, .7, 12)+airR
bed = np.stack([L, Rr], 1)
bed = np.stack([lp(np.tile(bed[:, c], 3), 6500, 2)[N:2*N] for c in range(2)], 1)
bed = bed - bed.mean(0)
bed_rms = 20*np.log10(np.sqrt(np.mean(bed**2)))
bed = bed*10**((-26-bed_rms)/20)
peak = np.max(np.abs(bed)); print('bed peak dB', 20*np.log10(peak))
# loop continuity check
jump = np.abs(bed[0]-bed[-1]).max(); typical = np.abs(np.diff(bed, axis=0)).mean()
print('loop seam jump', jump, 'typical step', typical)

# ---------------- write all ----------------
report = {}
for name, (x, tgt) in SOUNDS.items():
    x = x - np.mean(x)
    rms = rms_db(x); scale = 10**((tgt-rms)/20)
    p = np.max(np.abs(x))*scale
    lim = 10**(-1.5/20)
    if p > lim: scale *= lim/p
    y = x*scale
    y = fade(y, .0003, .008)
    wp = f'{OUT}/wav/{name}.wav'; write_wav(wp, y)
    to_ogg(wp, f'{OUT}/ogg/{name}.ogg')
    report[name] = dict(dur=round(len(y)/SR, 3), peak_db=round(20*np.log10(np.max(np.abs(y))), 2), rms_db=round(rms_db(y), 2), clipped=bool(np.max(np.abs(y)) >= 1.0))
os.makedirs(OUT+'/wav', exist_ok=True)
wavfile.write(f'{OUT}/wav/bed_calm_loop.wav', SR, (np.clip(bed, -1, 1)*32767).astype(np.int16))
to_ogg(f'{OUT}/wav/bed_calm_loop.wav', f'{OUT}/ogg/bed_calm_loop.ogg', 4)
report['bed_calm_loop'] = dict(dur=24.0, peak_db=round(20*np.log10(peak), 2), rms_db=-26.0, clipped=False, loop=True)
json.dump(report, open(OUT+'/audio_report.json', 'w'), indent=1)
print(len(report), 'sounds'); 
bad = [k for k, v in report.items() if v['clipped'] or v['peak_db'] > -1.0]
print('clipped/hot:', bad)
