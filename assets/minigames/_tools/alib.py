import numpy as np, os, subprocess
from scipy import signal
from scipy.io import wavfile
SR = 44100

def tt(d): return np.arange(int(d*SR))/SR
def norm_len(x, n):
    y = np.zeros(n); m = min(n, len(x)); y[:m] = x[:m]; return y
def exp_env(d, tau, attack=0.0005):
    t = tt(d); e = np.exp(-t/tau)
    if attack > 0: e *= np.clip(t/attack, 0, 1)
    return e
def fade(x, a=0.002, b=0.01):
    x = x.copy(); na, nb = int(a*SR), int(b*SR)
    if na: x[:na] *= np.linspace(0, 1, na)
    if nb: x[-nb:] *= np.linspace(1, 0, nb)
    return x
def bp(x, lo, hi, order=3):
    hi = min(hi, SR/2*0.95)
    sos = signal.butter(order, [lo, hi], 'band', fs=SR, output='sos'); return signal.sosfilt(sos, x)
def hp(x, f, order=3): return signal.sosfilt(signal.butter(order, f, 'high', fs=SR, output='sos'), x)
def lp(x, f, order=3): return signal.sosfilt(signal.butter(order, min(f, SR/2*.95), 'low', fs=SR, output='sos'), x)
def white(n, r): return r.standard_normal(n)

def sweep_noise(dur, f0, f1, bw_oct, r, curve=1.0):
    """noise through a bandpass whose centre sweeps exponentially f0->f1 (STFT shaped)"""
    n = int(dur*SR); x = r.standard_normal(n)
    f, t, Z = signal.stft(x, SR, nperseg=1024, noverlap=896)
    prog = np.clip(t/dur, 0, 1)**curve
    fc = f0*(f1/f0)**prog
    g = np.exp(-0.5*((np.log2(f[:, None]+1)-np.log2(fc[None, :]))/(bw_oct/2.0))**2)
    _, y = signal.istft(Z*g, SR, nperseg=1024, noverlap=896)
    return norm_len(y, n)

def chirp(dur, f0, f1, tau, r=None, amp=1.0, shape='exp'):
    t = tt(dur)
    f = f0*(f1/f0)**(t/dur)
    ph = 2*np.pi*np.cumsum(f)/SR
    return amp*np.sin(ph)*np.exp(-t/tau)*np.clip(t/0.0008, 0, 1)

def add(buf, x, at):
    i = int(at*SR)
    if i >= len(buf): return
    m = min(len(x), len(buf)-i); buf[i:i+m] += x[:m]

def click(f, tau=0.0007, dur=0.006, amp=1.0, ph=0.0):
    t = tt(dur); return amp*np.sin(2*np.pi*f*t+ph)*np.exp(-t/tau)

def bubble(f0, dur=0.02, rise=1.9, amp=1.0):
    return chirp(dur, f0, f0*rise, dur*0.45, amp=amp)

def reverb_ir(d, r, tau, damp=4000, predelay=0.0):
    n = int(d*SR); t = np.arange(n)/SR
    ir = r.standard_normal(n)*np.exp(-t/tau)
    ir = lp(ir, damp, 2)
    ir[:int(predelay*SR)] = 0
    ir[0] = 0
    return ir/np.sqrt(np.sum(ir**2))
def reverb(x, wet=0.2, d=0.9, tau=0.22, seed=1, damp=5000):
    r = np.random.default_rng(seed); ir = reverb_ir(d, r, tau, damp)
    y = signal.fftconvolve(x, ir)[:len(x)+int(d*SR)]
    out = np.zeros(len(y)); out[:len(x)] += x*(1-wet*0.5)
    return out + wet*y*0.9

def circ_reverb(x, wet=0.3, d=1.8, tau=0.5, seed=1, damp=4500):
    """circular convolution so a loop tail wraps into the start"""
    r = np.random.default_rng(seed); n = len(x)
    ir = reverb_ir(d, r, tau, damp); h = np.zeros(n); h[:len(ir)] = ir
    y = np.fft.irfft(np.fft.rfft(x)*np.fft.rfft(h), n)
    return x*(1-wet*.5)+wet*y

def bell(f, dur=0.6, tau=0.18, amp=1.0, bright=1.0):
    t = tt(dur)
    parts = [(1.0, 1.0, 1.0), (2.0, 0.35*bright, 0.6), (3.01, 0.14*bright, 0.45), (4.2, 0.1*bright, 0.3), (5.4, 0.05*bright, 0.2)]
    y = sum(a*np.sin(2*np.pi*f*m*t)*np.exp(-t/(tau*dm)) for m, a, dm in parts)
    return amp*y*np.clip(t/0.002, 0, 1)

def resample_pitch(x, up, down):
    return signal.resample_poly(x, up, down)

def trim(x, thresh_db=-55, keep_pre=0.0015, tail_fade=0.012):
    peak = np.max(np.abs(x)) + 1e-12
    th = peak*10**(thresh_db/20)
    idx = np.where(np.abs(x) > th)[0]
    if len(idx) == 0: return x
    a = max(0, idx[0]-int(keep_pre*SR)); b = min(len(x), idx[-1]+int(0.004*SR))
    y = x[a:b].copy(); nf = min(len(y)//2, int(tail_fade*SR)); y[-nf:] *= np.linspace(1, 0, nf)
    return y

def normalize(x, peak_db=-1.5):
    p = np.max(np.abs(x))+1e-12; return x*(10**(peak_db/20)/p)

def softclip(x, drive=1.0):
    return np.tanh(x*drive)/np.tanh(drive)

def rms_db(x):
    # RMS over the active region (> -40 dB of peak) 
    p = np.max(np.abs(x)); act = x[np.abs(x) > p*0.01]
    return 20*np.log10(np.sqrt(np.mean(act**2))+1e-12)

def write_wav(path, x, stereo=False):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    y = np.clip(x, -1, 1); wavfile.write(path, SR, (y*32767).astype(np.int16))
def to_ogg(wav, ogg, q=5):
    os.makedirs(os.path.dirname(ogg), exist_ok=True)
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', wav, '-c:a', 'libvorbis', '-q:a', str(q), ogg], check=True)
