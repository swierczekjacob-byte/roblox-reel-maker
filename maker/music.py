"""music.py: our own music bed for a reel, synthesised from a section list (no samples, no licences).

    python3 maker/music.py games/<game>/parts/<part>.music.json out/<part>/music.wav [--seconds 64.4]

The section file is a JSON list, in time order:
    [{"t": 0.0, "style": "tick", "key": "A", "bpm": 100}, {"t": 5.9, "style": "town"}, ...,
     {"t": 57.6, "style": "silence"}, {"t": 57.95, "style": "hit"}, ...]
Each section runs until the next one starts. key/bpm carry over when left out.
Styles: tick (sub drone + clock ticks), town (minor piano arpeggio, soft kick + hat), flash (warm pad + music box,
no drums), build (pulsing bass, driving drums, rising pad, a noise riser into a silence/hit, low-pass sweeping open), sparse (slow piano notes), silence, hit (boom + full
chord), end (wide chord, slow).
Each style has a low-pass (STYLE_LP; "lp": Hz in a section overrides) and a level (STYLE_DB; "db").
sound.py --music lays it under the voice and ducks it while the narrator talks.
"""
from __future__ import annotations

import argparse
import json

import numpy as np
import soundfile as sf
from scipy.signal import butter, lfilter

SR = 48000
NOTE = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}
# progressions as (root offset in semitones from the key, minor?) per bar
PROG = {
    "minor": [(0, True), (8, False), (3, False), (10, False)],  # i VI III VII
    "warm": [(3, False), (10, False), (0, True), (8, False)],  # III VII i VI: the relative major side
}


STYLE_DB = {"tick": 0.0, "town": -4.0, "flash": -11.0, "sparse": -13.0, "build": 4.0, "hit": 5.0, "end": 3.0}
# per-section low-pass (Hz; "lp" in a section overrides): memories and mysteries go dark and muffled, builds open up.
# Gate 10: the bed sat bright and even (hats + saw pads up to 20 kHz in every section); the refs' music goes dark
# above ~8 kHz in quiet stretches and opens on the big moments.
STYLE_LP = {"tick": 3500, "town": 6000, "flash": 2200, "sparse": 1800, "build": (1200, 11000), "hit": 12000, "end": 7000}


def section_filter(buf: np.ndarray, sections: list[dict], seconds: float) -> np.ndarray:
    """Time-varying low-pass (STFT mask, 4th-order slope) following each section's cutoff; a build sweeps open."""
    from scipy.signal import istft, stft

    nper = 2048
    hop = nper // 4
    f, t, _ = stft(buf[:, 0], SR, nperseg=nper, noverlap=nper - hop)
    cut = np.full(len(t), 20000.0)
    for i, sec in enumerate(sections):
        t0 = float(sec["t"])
        t1 = float(sections[i + 1]["t"]) if i + 1 < len(sections) else seconds
        lp = sec.get("lp", STYLE_LP.get(sec["style"], 20000))
        sel = (t >= t0) & (t < t1)
        if isinstance(lp, (list, tuple)):
            u = (t[sel] - t0) / max(t1 - t0, 0.1)
            cut[sel] = lp[0] * (lp[1] / lp[0]) ** (u ** 1.6)  # exponential sweep, opening hardest at the end
        else:
            cut[sel] = float(lp)
    k = 6  # ~65 ms glide between sections
    lc = np.convolve(np.pad(np.log(cut), (k, k), mode="edge"), np.ones(k) / k, mode="same")[k:-k]
    cut = np.exp(lc)
    mask = 1.0 / np.sqrt(1.0 + (f[:, None] / cut[None, :]) ** 8)
    out = np.zeros_like(buf)
    for c in range(buf.shape[1]):
        _, _, z = stft(buf[:, c], SR, nperseg=nper, noverlap=nper - hop)
        _, y = istft(z * mask, SR, nperseg=nper, noverlap=nper - hop)
        out[:, c] = y[: len(buf)] if len(y) >= len(buf) else np.pad(y, (0, len(buf) - len(y)))
    return out


def noise_rise(rng: np.random.Generator, dur: float) -> np.ndarray:
    """White-noise swell + rising tone for the last bar of a build; ends hard on the next section."""
    n = int(dur * SR)
    t = np.arange(n) / SR / max(dur, 1e-3)
    b, a = butter(2, [400 / (SR / 2), 6000 / (SR / 2)], "band")
    x = lfilter(b, a, rng.standard_normal(n)) * t ** 2.5
    f = 220 * 2 ** (2 * t)
    x += 0.25 * np.sin(2 * np.pi * np.cumsum(f) / SR) * t ** 2
    return x


def hz(midi: float) -> float:
    return 440.0 * 2 ** ((midi - 69) / 12)


def chord(root: int, minor: bool) -> list[int]:
    return [root, root + (3 if minor else 4), root + 7]


def env(n: int, a: float, d: float) -> np.ndarray:
    t = np.arange(n) / SR
    return np.minimum(1.0, t / max(a, 1e-4)) * np.exp(-t / max(d, 1e-4))


def piano(f: float, dur: float, vel: float = 1.0) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = sum(np.sin(2 * np.pi * f * k * t) * (0.6 ** (k - 1)) * np.exp(-t * (1.5 + k * 1.2)) for k in range(1, 6))
    return x * env(n, 0.004, 1.6) * vel


def musicbox(f: float, dur: float, vel: float = 1.0) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * f * 3 * t) * np.exp(-t * 6)
    return x * env(n, 0.002, 0.7) * vel


def pad(freqs: list[float], dur: float, rng: np.random.Generator) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for f in freqs:
        for det in (-0.12, 0.0, 0.11):
            ph = rng.uniform(0, 1)
            x += 2 * ((f * (1 + det / 100) * t + ph) % 1.0) - 1  # saw
    b, a = butter(2, 1400 / (SR / 2))
    x = lfilter(b, a, x) / (3 * len(freqs))
    fade = np.minimum(1, np.minimum(t / 0.35, (dur - t) / 0.35))
    return x * np.clip(fade, 0, 1)


def kick(vel: float = 1.0) -> np.ndarray:
    n = int(0.35 * SR)
    t = np.arange(n) / SR
    f = 45 + 75 * np.exp(-t * 30)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9) * vel


def hat(rng: np.random.Generator, vel: float = 1.0) -> np.ndarray:
    n = int(0.06 * SR)
    b, a = butter(2, [3500 / (SR / 2), 8000 / (SR / 2)], "band")
    return lfilter(b, a, rng.standard_normal(n)) * np.exp(-np.arange(n) / SR * 80) * vel * 0.18  # softer hats (gate 7: the bed read as a constant hiss)


def tick(vel: float = 1.0) -> np.ndarray:
    n = int(0.03 * SR)
    t = np.arange(n) / SR
    return np.sin(2 * np.pi * 2400 * t) * np.exp(-t * 260) * vel


def boom() -> np.ndarray:
    n = int(1.6 * SR)
    t = np.arange(n) / SR
    f = 38 + 60 * np.exp(-t * 6)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 2.2)


def add(buf: np.ndarray, x: np.ndarray, at: float, pan: float = 0.0, gain: float = 1.0) -> None:
    a = int(at * SR)
    if a >= len(buf) or a + len(x) <= 0:
        return
    if a < 0:
        x, a = x[-a:], 0
    x = x[: len(buf) - a] * gain
    buf[a:a + len(x), 0] += x * (1 - max(0.0, pan))
    buf[a:a + len(x), 1] += x * (1 + min(0.0, pan))


def render(sections: list[dict], seconds: float) -> np.ndarray:
    rng = np.random.default_rng(11)
    buf = np.zeros((int(seconds * SR) + SR, 2))
    key, bpm = 9, 100.0
    for i, sec in enumerate(sections):
        key = NOTE[sec["key"]] if "key" in sec else key
        bpm = float(sec.get("bpm", bpm))
        t0 = float(sec["t"])
        t1 = float(sections[i + 1]["t"]) if i + 1 < len(sections) else seconds
        style = sec["style"]
        beat = 60.0 / bpm
        bar = beat * 4
        base = 45 + key  # bass octave
        prog = PROG["warm" if style == "flash" else "minor"]
        nbars = int(np.ceil((t1 - t0) / bar))
        for b in range(nbars):
            tb = t0 + b * bar
            root, minor = prog[b % 4]
            ch = chord(base + root, minor)
            if style == "tick":
                add(buf, pad([hz(ch[0] - 12), hz(ch[0])], min(bar, t1 - tb) + 0.3, rng), tb, gain=0.5)
                for k in range(8):
                    tt = tb + k * beat / 2
                    if tt < t1:
                        add(buf, tick(1.0 if k % 2 == 0 else 0.55), tt, pan=0.3 if k % 2 else -0.3, gain=0.35)
                add(buf, kick(0.6), tb)
            elif style == "town":
                add(buf, pad([hz(n + 12) for n in ch], min(bar, t1 - tb) + 0.3, rng), tb, gain=0.25)
                arp = [ch[0] + 24, ch[1] + 24, ch[2] + 24, ch[1] + 24, ch[0] + 36, ch[2] + 24, ch[1] + 24, ch[2] + 24]
                for k, n in enumerate(arp):
                    tt = tb + k * beat / 2
                    if tt < t1:
                        add(buf, piano(hz(n), 1.2, 0.8 if k % 4 == 0 else 0.55), tt, pan=-0.25 + 0.07 * k, gain=0.32)
                for k in range(4):
                    tt = tb + k * beat
                    if tt < t1:
                        if k in (0, 2):
                            add(buf, kick(0.8), tt)
                        add(buf, hat(rng, 0.8 if k % 2 else 0.5), tt + beat / 2, pan=0.4)
                add(buf, np.sin(2 * np.pi * hz(ch[0]) * np.arange(int(min(bar, t1 - tb) * SR)) / SR) * 0.35, tb)
            elif style == "flash":
                add(buf, pad([hz(n + 12) for n in ch] + [hz(ch[0] + 24)], min(bar, t1 - tb) + 0.4, rng), tb, gain=0.4)
                mel = [ch[2] + 36, ch[1] + 36, ch[0] + 36, ch[1] + 36]
                for k, n in enumerate(mel):
                    tt = tb + k * beat
                    if tt < t1:
                        add(buf, musicbox(hz(n), 0.9, 0.7), tt, pan=0.3, gain=0.3)
            elif style == "build":
                lift = (tb - t0) / max(t1 - t0, 0.1)
                add(buf, pad([hz(n + 12) for n in ch], min(bar, t1 - tb) + 0.3, rng), tb, gain=0.25 + 0.25 * lift)
                for k in range(8):
                    tt = tb + k * beat / 2
                    if tt < t1:
                        sub = np.sin(2 * np.pi * hz(ch[0]) * np.arange(int(beat / 2 * SR)) / SR) * env(int(beat / 2 * SR), 0.005, 0.2)
                        add(buf, sub, tt, gain=0.5)
                        add(buf, kick(0.9), tt) if k % 2 == 0 else add(buf, hat(rng, 1.0), tt, pan=-0.3)
                        add(buf, piano(hz(ch[k % 3] + 24), 0.6, 0.5 + 0.4 * lift), tt, pan=0.2, gain=0.3)
                if b == nbars - 1 and i + 1 < len(sections) and sections[i + 1]["style"] in ("silence", "hit"):
                    rd = min(bar, t1 - t0)
                    add(buf, noise_rise(rng, rd), t1 - rd, gain=0.35)
            elif style == "sparse":
                for k, n in enumerate([ch[0] + 24, ch[2] + 24]):
                    tt = tb + k * beat * 2
                    if tt < t1:
                        add(buf, piano(hz(n), 2.0, 0.7), tt, pan=-0.2 + 0.4 * k, gain=0.32)
                add(buf, pad([hz(ch[0])], min(bar, t1 - tb) + 0.3, rng), tb, gain=0.3)
            elif style == "hit" and b == 0:
                add(buf, boom(), tb, gain=0.9)
                nb = int(1.2 * SR)
                bb, ab = butter(2, [150 / (SR / 2), 3000 / (SR / 2)], "band")
                add(buf, lfilter(bb, ab, rng.standard_normal(nb)) * np.exp(-np.arange(nb) / SR * 3.5), tb, gain=0.25)
                for n in ch:
                    add(buf, piano(hz(n + 12), 2.5, 1.0), tb, gain=0.35)
                    add(buf, piano(hz(n + 24), 2.5, 0.8), tb, gain=0.3)
            elif style == "hit":
                add(buf, pad([hz(n + 12) for n in ch], min(bar, t1 - tb) + 0.3, rng), tb, gain=0.35)
                for k in range(4):
                    tt = tb + k * beat
                    if tt < t1:
                        add(buf, kick(0.9), tt)
            elif style == "end" and b == 0:
                add(buf, boom(), tb, gain=0.6)
                add(buf, pad([hz(n + 12) for n in ch] + [hz(ch[0] + 24)], t1 - tb + 0.5, rng), tb, gain=0.5)
                for n in ch:
                    add(buf, piano(hz(n + 24), 3.0, 0.8), tb, gain=0.3)
        # silence: nothing is laid; whatever rings from before is cut at the section start
        if style == "silence":
            a, z = int(t0 * SR), int(t1 * SR)
            ramp = np.linspace(1, 0, min(int(0.06 * SR), z - a))
            seg = buf[a:z]
            seg[: len(ramp)] *= ramp[:, None]
            seg[len(ramp):] = 0
    buf = buf[: int(seconds * SR)]
    buf = section_filter(buf, sections, seconds)
    # per-section level ("db", default by style): quiet flashback/mystery, loud build/hit, so the mix breathes
    gl = np.zeros(len(buf))
    for i, sec in enumerate(sections):
        a = int(float(sec["t"]) * SR)
        z = int(float(sections[i + 1]["t"]) * SR) if i + 1 < len(sections) else len(buf)
        gl[a:z] = float(sec.get("db", STYLE_DB.get(sec["style"], 0.0)))
    k = int(0.08 * SR)
    gl = np.convolve(np.pad(gl, (k, k), mode="edge"), np.ones(k) / k, mode="same")[k:-k]
    buf *= (10 ** (gl / 20))[:, None]
    pk = np.max(np.abs(buf))
    return buf / pk * 0.7 if pk > 0 else buf


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("sections")
    ap.add_argument("out")
    ap.add_argument("--seconds", type=float, default=None)
    args = ap.parse_args()
    sections = json.load(open(args.sections))
    seconds = args.seconds or float(sections[-1]["t"]) + 3.0
    x = render(sections, seconds)
    sf.write(args.out, x, SR, subtype="PCM_16")
    print(f"[ReelMusic] {len(sections)} sections, {seconds:.2f} s -> {args.out}")


if __name__ == "__main__":
    main()
