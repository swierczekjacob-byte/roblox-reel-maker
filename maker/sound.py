#!/usr/bin/env python3
"""Reel maker: synthesize every sound effect and mix the soundtrack. No sound files, no music.

  python3 maker/sound.py VOICE.wav CUES.json OUT.wav [--duration S]
  python3 maker/sound.py --demo OUTDIR        # one wav per kind, to listen to

CUES.json = [{"t": seconds, "kind": name, "params": {...}, "gain_db": 0, "seed": 1}, ...] on the final
timeline (the kit exports it). A cue's PEAK lands on t: a whoosh peaks on the cut, a riser ends on it,
a boom starts on it. Params any kind takes: f0 (Hz), dur (s), note (Hz), hi, lo (Hz), second (Hz), peak (0..1).

Mix (spec section 5): voice -16 LUFS untouched otherwise; hits -14, moves -20, blips -24; the same kind
again within 0.35 s plays 3 dB quieter each time (down to -6); a cue within 0.1 s of a word start drops
4 dB; master -14 LUFS with a -2 dBFS ceiling. Prints a JSON report.
"""
import argparse
import json
import os
import sys

import numpy as np
import soundfile as sf
from scipy.signal import lfilter

SR = 48000
CLASS = {  # kind -> (class, target LUFS)
    "boom": "hit", "thud": "hit", "bonk": "hit", "stomp": "hit", "splat": "hit",
    "whoosh": "move", "riser": "move", "slide_up": "move", "slide_down": "move", "zip": "move", "poof": "move",
    "boing": "move", "gulp": "move", "squeak": "move", "sparkle": "move",
    "pop": "blip", "ding": "blip", "click": "blip", "tick": "blip",
}
LEVEL = {"hit": -14.0, "move": -20.0, "blip": -24.0}
VOICE_LUFS, MASTER_LUFS, CEILING_DB = -17.3, -17.05, -1.0  # mono K-weighted; the stereo file (L~R) reads +3 = -14.05 LUFS like the refs
OUT_SR = 44100
AMBIENCE_REL = -21.0  # lake ambience under everything, dB under the voice: no digital-silence holes
# Matched to the @stickman.deadzone reels (re-measured Dec 13 with ffmpeg ebur128: -14.1 LUFS, LRA ~4; the music bed
# under their voice is the trending sound Jacob adds). Earlier note: mix -17.2 LUFS, peaks ~-1.2 dBFS, light limiting;
# most effects sit 15-25 dB under the voice, only ~1.5 accents per 10 s come within 15 dB, the odd one reaches it.
# Level of each kind's loudest 0.4 s, in dB relative to the voice's integrated loudness.
KIND_REL = {
    "boom": -6, "bonk": -11, "stomp": -11, "thud": -12, "splat": -11,
    "riser": -16, "boing": -15, "gulp": -15, "squeak": -16, "sparkle": -17, "poof": -18, "slide_up": -18,
    "slide_down": -18, "whoosh": -19, "zip": -19,
    "ding": -15, "tick": -15, "pop": -15, "click": -18,
}


# ---------- loudness (ITU-R BS.1770 K-weighting at 48 kHz, gated) ----------
_K1 = ([1.53512485958697, -2.69169618940638, 1.19839281085285], [1.0, -1.69065929318241, 0.73248077421585])
_K2 = ([1.0, -2.0, 1.0], [1.0, -1.99004745483398, 0.99007225036621])


def lufs(x: np.ndarray) -> float:
    if len(x) < SR // 10:
        x = np.concatenate([x, np.zeros(SR // 10 - len(x))])
    k = lfilter(*_K2, lfilter(*_K1, x))
    block, hop = int(0.4 * SR), int(0.1 * SR)
    if len(k) < block:
        ms = np.array([np.mean(k ** 2)])
    else:
        ms = np.array([np.mean(k[i:i + block] ** 2) for i in range(0, len(k) - block + 1, hop)])
    ms = ms[ms > 10 ** ((-70 + 0.691) / 10)]
    if len(ms) == 0:
        return -70.0
    rel = 10 * np.log10(np.mean(ms)) - 0.691 - 10
    ms = ms[10 * np.log10(ms) - 0.691 > rel]
    return float(-0.691 + 10 * np.log10(np.mean(ms))) if len(ms) else -70.0


def loudest(x: np.ndarray) -> float:
    """Loudness of the loudest 0.4 s of a short sound (what the ear takes as its level)."""
    k = lfilter(*_K2, lfilter(*_K1, np.concatenate([x, np.zeros(int(0.4 * SR))])))
    block, hop = int(0.4 * SR), int(0.05 * SR)
    ms = max(np.mean(k[i:i + block] ** 2) for i in range(0, len(k) - block + 1, hop))
    return float(-0.691 + 10 * np.log10(ms + 1e-12))


def db(g: float) -> float:
    return 10 ** (g / 20)


# ---------- synthesis helpers ----------
def tt(dur: float) -> np.ndarray:
    return np.arange(int(dur * SR)) / SR


def sweep(f0: float, f1: float, dur: float, curve: float = 1.0) -> np.ndarray:
    t = tt(dur)
    f = f0 + (f1 - f0) * (t / dur) ** curve
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def band(noise: np.ndarray, lo: float, hi: float) -> np.ndarray:
    spec = np.fft.rfft(noise)
    f = np.fft.rfftfreq(len(noise), 1 / SR)
    spec *= 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4)
    return np.fft.irfft(spec, len(noise))


def fade(x: np.ndarray, a: float = 0.003, r: float = 0.01) -> np.ndarray:
    na, nr = min(int(a * SR), len(x) // 2), min(int(r * SR), len(x) // 2)
    x = x.copy()
    x[:na] *= np.linspace(0, 1, na)
    x[len(x) - nr:] *= np.linspace(1, 0, nr)
    return x


# ---------- the kinds: each returns (samples, index of its peak) ----------
def k_whoosh(p, rng):
    dur, pk = p.get("dur", 0.5), p.get("peak", 0.6)
    t = tt(dur) / dur
    env = np.exp(-((t - pk) / 0.22) ** 2)
    n = rng.standard_normal(len(t))
    lo, hi = p.get("lo", 300), p.get("hi", 5000)
    x = band(n, lo, hi) * env + 0.5 * band(n, lo * 2, hi * 1.6) * env ** 3
    return fade(x, 0.02, 0.03), int(pk * len(t))


def k_riser(p, rng):
    dur = p.get("dur", 1.2)
    t = tt(dur) / dur
    x = band(rng.standard_normal(len(t)), 500, 9000) * t ** 2.2 + 0.35 * sweep(p.get("f0", 180), p.get("f0", 180) * 4, dur, 2.0) * t ** 2
    return fade(x, 0.05, 0.012), len(t) - 1


def k_boom(p, rng):
    dur, f0 = p.get("dur", 1.3), p.get("f0", 50)
    t = tt(dur)
    x = sweep(f0 * 2.4, f0, dur, 0.25) * np.exp(-t * 4.2 / dur * 1.3) + 0.5 * band(rng.standard_normal(len(t)), 30, 500) * np.exp(-t * 9)
    return fade(np.tanh(1.6 * x), 0.002, 0.05), int(0.012 * SR)


def k_thud(p, rng):
    dur, f0 = p.get("dur", 0.32), p.get("f0", 62)
    t = tt(dur)
    x = sweep(f0 * 2.0, f0, dur, 0.3) * np.exp(-t * 16) + 0.35 * band(rng.standard_normal(len(t)), 80, 900) * np.exp(-t * 55)
    return fade(x, 0.001, 0.02), int(0.006 * SR)


def k_stomp(p, rng):
    x, pk = k_thud({"dur": p.get("dur", 0.45), "f0": p.get("f0", 46)}, rng)
    t = tt(len(x) / SR)
    return x + 0.25 * band(rng.standard_normal(len(x)), 200, 2500) * np.exp(-t * 30), pk


def k_bonk(p, rng):
    dur, f0 = p.get("dur", 0.22), p.get("f0", 420)
    t = tt(dur)
    x = (np.sin(2 * np.pi * f0 * t) + 0.55 * np.sin(2 * np.pi * f0 * 2.76 * t) + 0.3 * np.sin(2 * np.pi * f0 * 5.4 * t)) * np.exp(-t * 26)
    return fade(x, 0.001, 0.01), int(0.003 * SR)


def k_splat(p, rng):
    dur = p.get("dur", 0.3)
    t = tt(dur)
    x = band(rng.standard_normal(len(t)), 150, p.get("hi", 2200)) * np.exp(-t * 20) + 0.6 * sweep(300, 90, dur, 0.4) * np.exp(-t * 24)
    return fade(x, 0.002, 0.02), int(0.008 * SR)


def k_pop(p, rng):
    dur = p.get("dur", 0.09)
    x = sweep(p.get("hi", 900), p.get("lo", 320), dur, 0.5) * np.exp(-tt(dur) * 45)
    return fade(x, 0.001, 0.01), int(0.004 * SR)


def k_boing(p, rng):
    dur, f0 = p.get("dur", 0.55), p.get("f0", 230)
    t = tt(dur)
    f = f0 * (1 + 0.45 * np.exp(-t * 5) * np.sin(2 * np.pi * 11 * t)) * (1 + 0.6 * t / dur)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 4.5)
    return fade(x, 0.003, 0.03), int(0.02 * SR)


def k_poof(p, rng):
    dur = p.get("dur", 0.45)
    t = tt(dur)
    x = band(rng.standard_normal(len(t)), 120, p.get("hi", 1800)) * (t / 0.03).clip(0, 1) * np.exp(-t * 9)
    return fade(x, 0.005, 0.05), int(0.04 * SR)


def k_ding(p, rng):
    dur, note = p.get("dur", 0.7), p.get("note", 1319)
    t = tt(dur)

    def bell(f, t0=0.0):
        tl = np.clip(t - t0, 0, None)
        return (np.sin(2 * np.pi * f * tl) + 0.35 * np.sin(2 * np.pi * f * 2.01 * tl) + 0.15 * np.sin(2 * np.pi * f * 3.0 * tl)) * np.exp(-tl * 7) * (t >= t0)

    x = bell(note)
    if p.get("second"):
        x = x + bell(p["second"], 0.11)
    return fade(x, 0.001, 0.05), int(0.002 * SR)


def k_sparkle(p, rng):
    dur = p.get("dur", 0.7)
    t = tt(dur)
    x = np.zeros(len(t))
    for i in range(9):
        t0, f = i * dur / 12 + rng.uniform(0, 0.02), rng.choice([2093, 2637, 3136, 3520, 4186, 5274])
        tl = np.clip(t - t0, 0, None)
        x += np.sin(2 * np.pi * f * tl) * np.exp(-tl * 22) * (t >= t0) * rng.uniform(0.5, 1)
    return fade(x, 0.001, 0.05), int(0.05 * SR)


def k_slide(p, rng, up: bool):
    dur = p.get("dur", 0.45)
    a, b = p.get("start", 250 if up else 900), p.get("end", 900 if up else 250)
    t = tt(dur)
    x = sweep(a, b, dur, 1.0) * (0.6 + 0.4 * np.sin(2 * np.pi * 28 * t) ** 2)
    return fade(x, 0.01, 0.04), len(t) - int(0.04 * SR)


def k_zip(p, rng):
    dur = p.get("dur", 0.18)
    t = tt(dur)
    x = sweep(p.get("lo", 300), p.get("hi", 3200), dur, 2.0) * 0.6 + 0.5 * band(rng.standard_normal(len(t)), 1500, 9000) * (t / dur) ** 2
    return fade(x, 0.004, 0.012), len(t) - int(0.015 * SR)


def k_squeak(p, rng):
    dur, f0 = p.get("dur", 0.16), p.get("f0", 1500)
    t = tt(dur)
    f = f0 * (1 + 0.35 * np.sin(np.pi * t / dur))
    return fade(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / dur) ** 0.5, 0.004, 0.01), len(t) // 2


def k_click(p, rng):
    dur = p.get("dur", 0.025)
    t = tt(dur)
    return fade(band(rng.standard_normal(len(t)), 1500, 9000) * np.exp(-t * 220), 0.0005, 0.004), int(0.001 * SR)


def k_tick(p, rng):
    dur = p.get("dur", 0.05)
    t = tt(dur)
    return fade(np.sin(2 * np.pi * p.get("f0", 2400) * t) * np.exp(-t * 110), 0.0005, 0.005), int(0.001 * SR)


def k_gulp(p, rng):
    dur, f0 = p.get("dur", 0.24), p.get("f0", 170)
    t = tt(dur)
    f = f0 * (1 - 0.35 * np.sin(np.pi * t / dur) + 1.3 * (t / dur) ** 3)
    return fade(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / dur), 0.005, 0.02), int(0.75 * len(t))


KINDS = {
    "whoosh": k_whoosh, "riser": k_riser, "boom": k_boom, "thud": k_thud, "stomp": k_stomp, "bonk": k_bonk,
    "splat": k_splat, "pop": k_pop, "boing": k_boing, "poof": k_poof, "ding": k_ding, "sparkle": k_sparkle,
    "slide_up": lambda p, r: k_slide(p, r, True), "slide_down": lambda p, r: k_slide(p, r, False),
    "zip": k_zip, "squeak": k_squeak, "click": k_click, "tick": k_tick, "gulp": k_gulp,
}


def render(kind: str, params: dict, seed: int) -> tuple[np.ndarray, int]:
    if kind not in KINDS:
        sys.exit(f"[ReelSound] unknown kind {kind!r}. Kinds: {' '.join(sorted(KINDS))}")
    x, pk = KINDS[kind](params or {}, np.random.default_rng(seed))
    x = x / (np.max(np.abs(x)) + 1e-9)
    x = x * db(VOICE_LUFS + KIND_REL[kind] - loudest(x))
    top = np.max(np.abs(x))
    return (x * db(-3) / top if top > db(-3) else x), pk  # very short hits: peak wins over loudness


def limit(x: np.ndarray, ceiling: float) -> np.ndarray:
    """Look-ahead peak limiter: gain follows the peak envelope, 5 ms ahead, 80 ms release."""
    look, rel = int(0.005 * SR), int(0.08 * SR)
    need = np.minimum(1.0, ceiling / np.maximum(np.abs(x), 1e-9))
    # earliest-needed gain, held over the look-ahead window
    pad = np.concatenate([need, np.ones(look)])
    win = np.lib.stride_tricks.sliding_window_view(pad, look + 1).min(axis=1)
    g = np.empty_like(win)
    cur, step = 1.0, 1.0 / rel
    for i, w in enumerate(win):
        cur = w if w < cur else min(1.0, cur + step * (1 - cur + 0.05))
        g[i] = cur
    return x * g


MUSIC_REL = -5.0  # music bed level (integrated) under the voice before ducking (Jacob Dec 13: "sound needs to be better")
DUCK_DB = -9.0  # extra cut while the narrator is talking; the bed comes up in the gaps and owns the silences


def music_bed(path: str, voice: np.ndarray, n: int) -> np.ndarray:
    mu, msr = sf.read(path, dtype="float64", always_2d=True)
    if mu.shape[1] == 1:
        mu = np.repeat(mu, 2, axis=1)
    if msr != SR:
        mu = np.stack([np.interp(np.linspace(0, len(mu) - 1, int(len(mu) * SR / msr)), np.arange(len(mu)), mu[:, c]) for c in range(2)], axis=1)
    out = np.zeros((n, 2))
    k = min(n, len(mu))
    out[:k] = mu[:k]
    out *= db(VOICE_LUFS + MUSIC_REL - lufs(out.mean(axis=1)))
    # voice envelope (20 ms RMS) -> duck gain, fast attack / slow release
    vv = np.zeros(n)
    vv[: min(n, len(voice))] = voice[:n]
    win = int(0.02 * SR)
    rms = np.sqrt(np.convolve(vv ** 2, np.ones(win) / win, mode="same"))
    talking = (rms > db(-45)).astype(float)
    g = np.empty(n)
    cur = 0.0
    att, rel = 1 - np.exp(-1 / (0.03 * SR)), 1 - np.exp(-1 / (0.3 * SR))
    for i in range(0, n, 48):  # 1 ms steps, held
        tgt = talking[i]
        cur += (tgt - cur) * (1 - (1 - (att if tgt > cur else rel)) ** 48)
        g[i:i + 48] = cur
    gain = db(DUCK_DB) ** g
    return out * gain[:, None]


VOICE_STYLE_DB = {"flash": -3.0, "sparse": -4.0, "silence": -3.0, "hit": 1.0}  # the narrator drops for memories and mysteries


def section_gain(sections: list[dict], n: int) -> np.ndarray:
    g = np.zeros(n)
    for i, sec in enumerate(sections):
        a = int(float(sec["t"]) * SR)
        z = int(float(sections[i + 1]["t"]) * SR) if i + 1 < len(sections) else n
        g[a:z] = float(sec.get("vdb", VOICE_STYLE_DB.get(sec["style"], 0.0)))
    k = int(0.3 * SR)
    g = np.convolve(np.pad(g, (k, k), mode="edge"), np.ones(k) / k, mode="same")[k:-k]
    return 10 ** (g / 20)


def mix(voice_path: str, cues: list[dict], out_path: str, duration: float | None, words: list[dict] | None, music_path: str | None = None, sections: list[dict] | None = None) -> dict:
    v, sr = sf.read(voice_path, dtype="float64", always_2d=True)
    v = v.mean(axis=1)
    if sr != SR:
        v = np.interp(np.linspace(0, len(v) - 1, int(len(v) * SR / sr)), np.arange(len(v)), v)
    n = int((duration or len(v) / SR) * SR)
    bed = np.zeros(max(n, len(v)))
    v_gain = db(VOICE_LUFS - lufs(v))
    if sections:  # the voice follows the story's sections (gate 6: loudness range 1.2 LU vs the refs' 2.7-6.4)
        sg = section_gain(sections, len(v))
        v = v * sg
        v_gain = db(VOICE_LUFS - lufs(v))
    bed[: len(v)] += v * v_gain

    fx = np.zeros(len(bed))
    last: dict[str, tuple[float, int]] = {}
    starts = np.array([w["s"] for w in words]) if words else np.array([])
    placed = 0
    for i, c in enumerate(sorted(cues, key=lambda c: c["t"])):
        x, pk = render(c["kind"], c.get("params") or {}, c.get("seed", i + 1))
        g = float(c.get("gain_db", 0))
        g = max(-6.0, min(6.0, g))
        t0, count = last.get(c["kind"], (-9.0, 0))
        count = count + 1 if c["t"] - t0 < 0.35 else 0
        last[c["kind"]] = (c["t"], count)
        g -= min(6.0, 3.0 * count)
        if len(starts) and np.min(np.abs(starts - c["t"])) < 0.1 and CLASS[c["kind"]] != "blip" and "gain_db" not in c:
            g -= 4.0
        a = int(c["t"] * SR) - pk
        if a < 0:
            x, a = x[-a:], 0
        x = x[: max(0, len(fx) - a)]
        fx[a:a + len(x)] += x * db(g)
        placed += 1
    fx_peak = float(np.max(np.abs(fx))) if placed else 0.0
    if fx_peak > db(-6):
        fx *= db(-6) / fx_peak

    m = bed + fx
    # lake ambience: soft lapping water (low band, slow swell) + a little air; L/R partly independent for width
    rng = np.random.default_rng(7)
    amb = []
    for ch in range(2):
        common = rng.standard_normal(len(m)) if ch == 0 else amb_common
        if ch == 0:
            amb_common = common
        own = rng.standard_normal(len(m))
        nz = 0.85 * common + 0.53 * own
        low = band(nz, 80, 700) * (0.6 + 0.4 * np.sin(2 * np.pi * (0.23 + 0.04 * ch) * np.arange(len(m)) / SR + ch))
        air = band(nz, 2500, 9000) * 0.25
        amb.append(low + air)
    amb = np.stack(amb, axis=1)
    amb *= db(VOICE_LUFS + AMBIENCE_REL - lufs(amb.mean(axis=1)))
    m = m[:, None] + amb
    if music_path:
        m = m + music_bed(music_path, v * v_gain, len(m))
    mono = m.mean(axis=1)
    m *= db(MASTER_LUFS - lufs(mono))
    for _ in range(3):  # limit, then make up the loudness the limiter took
        g = limit(np.max(np.abs(m), axis=1), db(CEILING_DB)) / np.maximum(np.max(np.abs(m), axis=1), 1e-9)
        m = m * g[:, None]
        miss = MASTER_LUFS - lufs(m.mean(axis=1))
        if abs(miss) <= 0.3:
            break
        m *= db(miss)
    m = np.clip(m, -db(CEILING_DB), db(CEILING_DB))
    m = m[:n] if duration else m
    out = np.stack([np.interp(np.linspace(0, len(m) - 1, int(len(m) * OUT_SR / SR)), np.arange(len(m)), m[:, c]) for c in range(2)], axis=1)
    sf.write(out_path, out, OUT_SR, subtype="PCM_16")
    m = m.mean(axis=1)
    return {"duration": round(len(m) / SR, 3), "master_lufs": round(lufs(m), 2),
            "peak_dbfs": round(20 * np.log10(np.max(np.abs(m)) + 1e-12), 2),
            "voice_gain_db": round(20 * np.log10(v_gain), 2), "effects": placed}


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("voice", nargs="?")
    ap.add_argument("cues", nargs="?")
    ap.add_argument("out", nargs="?")
    ap.add_argument("--duration", type=float)
    ap.add_argument("--words", help="words.json from voice.py: cues landing on a word start get -4 dB")
    ap.add_argument("--demo", metavar="OUTDIR")
    ap.add_argument("--music", help="music bed from maker/music.py, ducked under the voice")
    ap.add_argument("--sections", help="the part's music.json: the voice level follows its sections too")
    args = ap.parse_args()
    if args.demo:
        os.makedirs(args.demo, exist_ok=True)
        for kind in sorted(KINDS):
            x, _ = render(kind, {}, 1)
            sf.write(os.path.join(args.demo, kind + ".wav"), np.concatenate([np.zeros(SR // 10), x, np.zeros(SR // 10)]), SR, subtype="PCM_16")
        print(f"[ReelSound] wrote {len(KINDS)} kinds to {args.demo}")
        return
    if not (args.voice and args.cues and args.out):
        ap.error("need VOICE.wav CUES.json OUT.wav, or --demo OUTDIR")
    cues = json.load(open(args.cues))
    words = json.load(open(args.words))["words"] if args.words else None
    rep = mix(args.voice, cues, args.out, args.duration, words, args.music, json.load(open(args.sections)) if args.sections else None)
    rep["cues"] = len(cues)
    print(json.dumps(rep))
    if abs(rep["master_lufs"] - MASTER_LUFS) > 0.5 or rep["effects"] != len(cues):
        sys.exit("[ReelSound] mix is off target: check the report")


if __name__ == "__main__":
    main()
