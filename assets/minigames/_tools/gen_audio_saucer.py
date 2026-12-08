import sys; sys.path.insert(0, '/workspace/servicedesk-minigame-art/_tools')
from alib import *
import json
OUT = '/workspace/servicedesk-minigame-art/saucer/audio'
R = lambda s: np.random.default_rng(s)
SOUNDS = {}
def reg(name, x, target, trimit=True):
    SOUNDS[name] = (trim(x) if trimit else x, target)

def laser(seed, f0, f1, dur=.2):
    r = R(seed); t = tt(dur); n = len(t)
    f = f0*(f1/f0)**(t/dur)**0.7
    ph = 2*np.pi*np.cumsum(f)/SR
    saw = 2*((ph/(2*np.pi)) % 1)-1
    y = (0.6*np.sin(ph)+0.35*saw*np.exp(-t/.05)+0.25*np.sin(2*ph+1))*np.exp(-t/(dur*.45))
    y += 0.2*hp(r.standard_normal(n), 4000)*np.exp(-t/.01)
    y = lp(y, 7500)
    return y*np.clip(t/.001, 0, 1)
for i, (f0, f1) in enumerate([(2400, 380), (2100, 330), (2700, 440)]): reg(f'laser_{i+1}', laser(i, f0, f1, .2+.02*i), -19)
reg('laser_charge', (lambda t: np.sin(2*np.pi*np.cumsum(200*(5**(t/0.6)))/SR)*np.clip(t/.6, 0, 1)**1.5*0.7+lp(R(9).standard_normal(len(t)), 3000)*.1*(t/.6))(tt(.6)), -22)

# tractor beam: start (rise), loop (2 s periodic), end (fall)
T = 2.0; t = tt(T)
def per_noise(N, lo, hi, seed):
    f = np.fft.rfftfreq(N, 1/SR); mag = (1/(1+(lo/np.maximum(f, 1))**4))*(1/(1+(f/hi)**4))
    sp = mag*np.exp(1j*R(seed).uniform(0, 2*np.pi, len(f))); sp[0] = 0
    x = np.fft.irfft(sp, N); return x/np.std(x)
beta = 2.2
hum = np.sin(2*np.pi*(110*t)+beta*np.sin(2*np.pi*3*t))*.6 + np.sin(2*np.pi*220*t+1.5*np.sin(2*np.pi*5*t+1))*.4 + .18*np.sin(2*np.pi*440*t+2.5*np.sin(2*np.pi*7*t))
shim = per_noise(len(t), 1800, 6000, 3)*(0.5+0.5*np.sin(2*np.pi*4*t))*.1
low = np.sin(2*np.pi*55*t)*.35
beam = hum+shim+low
reg('beam_loop', beam, -25, trimit=False)
t0 = tt(.6); sw = np.sin(2*np.pi*np.cumsum(90*(4**(t0/.6)))/SR)*(t0/.6)**1.2
reg('beam_start', (sw*.7+sweep_noise(.6, 400, 4000, 1.6, R(11))*.25*(t0/.6))*np.clip((.6-t0)/.03, 0, 1), -21)
t1 = tt(.5); sw2 = np.sin(2*np.pi*np.cumsum(360*(0.25**(t1/.5)))/SR)*np.exp(-t1/.22)
reg('beam_end', sw2*.8+sweep_noise(.5, 3000, 300, 1.6, R(12))*.2*np.exp(-t1/.2), -22)

# explosions
def explosion(dur, seed, low_f, bright):
    r = R(seed); y = np.zeros(int(dur*SR)); t = tt(dur)
    add(y, sweep_noise(dur, 5000*bright, 120, 2.6, r, .55)*np.exp(-t/(dur*.28))*1.0, 0)
    add(y, np.sin(2*np.pi*np.cumsum(low_f*(0.32**(t/dur)))/SR)*np.exp(-t/(dur*.3))*1.2, 0)
    add(y, hp(r.standard_normal(len(t)), 2500)*np.exp(-t/.02)*.8, 0)
    for _ in range(int(dur*18)):
        tm = r.exponential(dur*.25)
        if tm < dur*.9: add(y, click(r.uniform(300, 2500), r.uniform(.001, .004), .02, r.uniform(.2, .6)*np.exp(-tm/(dur*.3))), tm)
    return reverb(lp(y, 9000*bright), .15, .5, .15)
reg('explosion_s', explosion(.55, 21, 120, .9), -17)
reg('explosion_m', explosion(.95, 22, 90, .75), -16)
reg('explosion_l', explosion(1.5, 23, 65, .6), -15)

# upgrade (card pick) + run-up chime
y = np.zeros(int(1.1*SR)); t = tt(.35)
add(y, np.sin(2*np.pi*np.cumsum(300*(4**(t/.35)))/SR)*np.sin(np.pi*np.clip(t/.35, 0, 1))**.6*.5, 0)
for k, f in enumerate([523.25, 659.25, 783.99, 1046.5, 1318.5]): add(y, bell(f, .8, .25, .6, 1.1), .1+k*.07)
reg('upgrade', reverb(y, .3, .9, .28), -19)
y = np.zeros(int(.5*SR)); add(y, bell(1318.5, .4, .1, .8), 0); add(y, bell(1760, .3, .08, .4), .05); add(y, snick(R(1), 5000, .002, .0) if False else np.zeros(10), 0)
add(y, chirp(.05, 700, 1100, .015, amp=.4), 0)
reg('card_select', reverb(y, .2, .5, .15), -22)
y = np.zeros(int(.4*SR)); add(y, bubble(500, .09, 3.0, .9), 0); add(y, bell(1568, .3, .07, .5), .06); add(y, bell(2093, .25, .06, .35), .1)
reg('pickup_biomass', y, -22)
y = np.zeros(int(.35*SR)); t = tt(.22); add(y, np.sin(2*np.pi*np.cumsum(1500*(0.2**(t/.22)))/SR)*np.exp(-t/.09)*.8, 0); add(y, bubble(220, .06, 2.2, 1.0), .2); add(y, bubble(160, .04, 2.0, .6), .24)
reg('abduct_pop', y, -20)
y = np.zeros(int(.3*SR)); add(y, chirp(.12, 180, 70, .04, amp=1.0), 0); add(y, hp(R(31).standard_normal(int(.06*SR)), 1500)*exp_env(.06, .012)*.6, 0)
reg('hit_enemy', y, -19)
def metal(f, d, tau, amp=1.0):
    t = tt(d); return amp*sum(a*np.sin(2*np.pi*f*m*t)*np.exp(-t/(tau/m**.4)) for m, a in [(1, 1), (2.32, .7), (4.25, .5), (6.8, .3)])*np.clip(t/.0008, 0, 1)
y = np.zeros(int(.7*SR)); add(y, metal(420, .6, .25, .9), 0); add(y, chirp(.15, 120, 50, .06, amp=.8), 0); add(y, hp(R(32).standard_normal(int(.05*SR)), 2000)*exp_env(.05, .01)*.7, 0)
reg('saucer_hit', reverb(y, .12, .4, .12), -18)
y = np.zeros(int(1.6*SR))
for k, f in enumerate([392.0, 523.25, 659.25, 783.99]): add(y, bell(f, .8, .3, .7), k*.14)
add(y, bell(1046.5, 1.0, .4, .7), .56); add(y, bell(1318.5, 1.0, .4, .5), .56)
reg('wave_clear', reverb(y, .3, 1.0, .3), -19)

report = {}
for name, (x, tgt) in SOUNDS.items():
    x = x - np.mean(x)
    rms = rms_db(x) if name != 'beam_loop' else 20*np.log10(np.sqrt(np.mean(x**2)))
    scale = 10**((tgt-rms)/20); p = np.max(np.abs(x))*scale; lim = 10**(-1.5/20)
    if p > lim: scale *= lim/p
    y = x*scale
    if name != 'beam_loop': y = fade(y, .0003, .01)
    wp = f'{OUT}/wav/{name}.wav'; write_wav(wp, y); to_ogg(wp, f'{OUT}/ogg/{name}.ogg')
    report[name] = dict(dur=round(len(y)/SR, 3), peak_db=round(20*np.log10(np.max(np.abs(y))), 2), rms_db=round(rms_db(y), 2), clipped=bool(np.max(np.abs(y)) >= 1.0))
# loop seam check for beam_loop
b = SOUNDS['beam_loop'][0]; print('beam seam jump', abs(b[0]-b[-1]), 'typ', np.abs(np.diff(b)).mean())
report['beam_loop']['loop'] = True
json.dump(report, open(OUT+'/audio_report.json', 'w'), indent=1)
print(len(report), 'sounds; hot:', [k for k, v in report.items() if v['clipped'] or v['peak_db'] > -1.0])
