#!/usr/bin/env python3
"""polish.py IN.wav OUT.wav [--ratio 2 --thresh -18 --no-eq]
Matching EQ toward the reference narration's long-term spectrum (smoothed, 200 Hz-11 kHz, clamped +-6 dB)
plus a gentle feed-forward compressor so the voice's loudness movement matches the references."""
import argparse, json, numpy as np, soundfile as sf
from scipy.signal import firwin2, fftconvolve
ap = argparse.ArgumentParser(); ap.add_argument("inp"); ap.add_argument("out")
ap.add_argument("--ratio", type=float, default=2.0); ap.add_argument("--thresh", type=float, default=-18.0)
import os; ap.add_argument("--eq", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "eq_curve.json")); ap.add_argument("--no-eq", action="store_true")
a = ap.parse_args()
y, sr = sf.read(a.inp, dtype="float64")
if not a.no_eq:
    c = json.load(open(a.eq)); f = np.array(c["f"]); g = np.array(c["g_db"])
    freqs = np.concatenate([[0], f, [sr/2]]); gains = 10**(np.concatenate([[g[0]], g, [g[-1]]])/20)
    h = firwin2(2049, freqs/(sr/2), gains)
    y = fftconvolve(y, h, mode="same")
# compressor on a 5 ms-hop RMS detector, attack 8 ms, release 90 ms, levels re the speech's loud peak
hop = int(sr*0.005); n = len(y)//hop + 1
pad = np.concatenate([y, np.zeros(n*hop-len(y))])
rms = np.sqrt((pad.reshape(n, hop)**2).mean(1) + 1e-12)
ref = np.percentile(rms[rms > 1e-4], 95)
lvl = 20*np.log10(rms/ref)
env = np.empty(n); cur = -60.0
aa, rr = np.exp(-5/8), np.exp(-5/90)
for i, l in enumerate(lvl):
    cur = aa*cur + (1-aa)*l if l > cur else rr*cur + (1-rr)*l
    env[i] = cur
over = np.maximum(env - a.thresh, 0)
gdb = -over*(1 - 1/a.ratio)
g = np.repeat(10**(gdb/20), hop)[:len(y)]
g = np.convolve(g, np.ones(hop)/hop, mode="same")
y = y*g
y *= 0.89/np.max(np.abs(y))
sf.write(a.out, y, sr, subtype="PCM_16")
print(f"[polish] max gain reduction {-gdb.min():.1f} dB, median {np.median(-gdb[lvl>-30]):.1f} dB")
