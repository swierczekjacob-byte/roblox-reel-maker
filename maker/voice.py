#!/usr/bin/env python3
"""Reel maker: turn a narrator take into the house voice + word times.

  python3 maker/voice.py TAKE.wav SCRIPT.txt OUTDIR [--speed 1.4] [--words take_words.json]

Steps (spec section 3, /mnt/project-files/skip-a-rock/reel-maker-spec.md):
  1. word times for the raw take (faster-whisper, or --words = [{"w"|"text", "s"|"start", "e"|"end"}])
  2. trim silences: keep IN_SENTENCE s inside a sentence, BETWEEN s between sentences (measured in the
     final, sped-up audio). Only real silence is cut, never a word's tail.
  3. speed and pitch up TOGETHER by --speed (plain resample, like a sped-up tape; never a time-stretch)
  4. write OUTDIR/voice.wav (48 kHz mono) and OUTDIR/words.json = {duration, wpm, speed, words:[{w,s,e}]}
     with one entry per SCRIPT word (script lines starting with # are notes).
Prints duration, words per minute, words before 15 s and the longest gap.
"""
import argparse
import difflib
import json
import os
import re
import sys

import numpy as np
import soundfile as sf

SR = 48000
IN_SENTENCE = 0.07
BETWEEN = 0.15
BEAT = 0.30  # around one- or two-word sentences and after questions (the reference holds these longer)
COMMA = 0.135  # reference reels: comma pauses ~0.22 s and sentence pauses ~0.24 s as whisper hears them
XFADE = 0.004


def load_mono(path: str) -> np.ndarray:
    y, sr = sf.read(path, dtype="float32", always_2d=True)
    y = y.mean(axis=1)
    if sr != SR:
        n = int(round(len(y) * SR / sr))
        y = np.interp(np.linspace(0, len(y) - 1, n), np.arange(len(y)), y).astype("float32")
    return y


def script_words(path: str) -> list[str]:
    lines = [ln for ln in open(path, encoding="utf-8").read().splitlines() if ln.strip() and not ln.lstrip().startswith("#")]
    return " ".join(lines).split()


def norm(w: str) -> str:
    return re.sub(r"[^a-z0-9']", "", w.lower())


def whisper_words(y: np.ndarray) -> list[dict]:
    from faster_whisper import WhisperModel

    y16 = np.interp(np.linspace(0, len(y) - 1, int(len(y) * 16000 / SR)), np.arange(len(y)), y).astype("float32")
    model = WhisperModel(os.environ.get("REEL_WHISPER", "small.en"), device="cpu", compute_type="int8")
    segs, _ = model.transcribe(y16, language="en", word_timestamps=True)
    return [{"w": w.word.strip(), "s": float(w.start), "e": float(w.end)} for s in segs for w in s.words]


def read_words(path: str) -> list[dict]:
    raw = json.load(open(path))
    raw = raw["words"] if isinstance(raw, dict) else raw
    return [{"w": r.get("w", r.get("text")), "s": float(r.get("s", r.get("start"))), "e": float(r.get("e", r.get("end")))} for r in raw]


def align(script: list[str], heard: list[dict]) -> list[dict]:
    """One timed entry per script word. Words the recogniser merged, split or misheard get times
    spread evenly across the heard span they fall in."""
    a, b = [norm(w) for w in script], [norm(h["w"]) for h in heard]
    out: list[dict | None] = [None] * len(script)
    sm = difflib.SequenceMatcher(None, a, b, autojunk=False)
    for tag, i0, i1, j0, j1 in sm.get_opcodes():
        if tag == "equal":
            for k in range(i1 - i0):
                out[i0 + k] = {"w": script[i0 + k], "s": heard[j0 + k]["s"], "e": heard[j0 + k]["e"]}
        elif tag == "replace":
            s, e = heard[j0]["s"], heard[j1 - 1]["e"]
            n = i1 - i0
            for k in range(n):
                out[i0 + k] = {"w": script[i0 + k], "s": s + (e - s) * k / n, "e": s + (e - s) * (k + 1) / n}
    # script words the take never said (tag "delete"): squeeze them between their neighbours
    for i, o in enumerate(out):
        if o is None:
            prev = next((out[j]["e"] for j in range(i - 1, -1, -1) if out[j]), 0.0)
            nxt = next((out[j]["s"] for j in range(i + 1, len(out)) if out[j]), prev)
            out[i] = {"w": script[i], "s": prev, "e": max(prev, min(nxt, prev + 0.05)), "guess": True}
    return out  # type: ignore[return-value]


def silence_mask(y: np.ndarray) -> tuple[np.ndarray, int]:
    hop = SR // 200  # 5 ms
    n = len(y) // hop
    rms = np.sqrt(np.mean(y[: n * hop].reshape(n, hop) ** 2, axis=1) + 1e-12)
    loud = np.percentile(rms, 95)
    return rms < max(loud * 0.04, 10 ** (-52 / 20)), hop


def short_sentence(words: list[dict], i: int, forward: bool = False) -> bool:
    """True when the sentence ending at word i (or, forward, starting at word i) has at most 2 words."""
    pat = r"[.!?…][\"')\]]*$"
    if forward:
        n = 0
        for w in words[i:]:
            n += 1
            if re.search(pat, w["w"]):
                break
        return n <= 2
    n = 1
    for w in reversed(words[:i]):
        if re.search(pat, w["w"]):
            break
        n += 1
    return n <= 2


def trim(y: np.ndarray, words: list[dict], speed: float) -> tuple[np.ndarray, list[dict]]:
    quiet, hop = silence_mask(y)
    cuts: list[tuple[int, int]] = []  # sample ranges to remove
    inserts: list[tuple[int, int]] = []  # (sample, length) of silence to add
    for i in range(len(words) - 1):
        end = re.search(r"[.!?…][\"')\]]*$", words[i]["w"])
        if end and (words[i]["w"].rstrip("\"')]").endswith("?") or short_sentence(words, i) or short_sentence(words, i + 1, forward=True)):
            keep = BEAT * speed
        else:
            keep = (BETWEEN if re.search(r"[.!?…][\"')\]]*$", words[i]["w"]) else COMMA if re.search(r"[,;:—][\"')\]]*$", words[i]["w"]) else IN_SENTENCE) * speed
        lo = int(max(words[i]["e"] - 0.08, words[i]["s"]) * SR / hop)
        hi = int(min(words[i + 1]["s"] + 0.08, words[i + 1]["e"]) * SR / hop)
        best, run = (0, 0), None
        for f in range(lo, min(hi, len(quiet))):
            if quiet[f]:
                run = f if run is None else run
                if f + 1 - run > best[1] - best[0]:
                    best = (run, f + 1)
            else:
                run = None
        a, b = best[0] * hop, best[1] * hop
        extra = (b - a) - int(keep * SR)
        if extra > int(0.01 * SR):
            mid = (a + b) // 2
            cuts.append((mid - extra // 2, mid - extra // 2 + extra))
        elif extra < -int(0.02 * SR) and keep > IN_SENTENCE * speed and (b - a) >= int(0.015 * SR):
            # pause shorter than the reference's: lengthen it with silence in the middle of the real pause
            inserts.append(((a + b) // 2, -extra))
    # leading and trailing silence
    lead = int(max(words[0]["s"] - 0.05, 0) * SR)
    tail = int(min(words[-1]["e"] + 0.25, len(y) / SR) * SR)
    cuts = [(0, lead)] + cuts + [(tail, len(y))]
    cuts = [(a, b) for a, b in cuts if b > a]

    xf = int(XFADE * SR)
    edits = sorted([(a, b - a, 0) for a, b in cuts] + [(at, 0, n) for at, n in inserts])
    pieces, pos = [], 0
    for at, rem, ins in edits:
        if at < pos:
            continue
        pieces.append(y[pos:at].copy())
        if ins:
            pieces.append(np.zeros(ins, dtype=y.dtype))
        pos = at + rem
    pieces.append(y[pos:].copy())
    out = pieces[0]
    for p in pieces[1:]:
        if len(out) >= xf and len(p) >= xf:
            ramp = np.linspace(0, 1, xf, dtype="float32")
            out[-xf:] = out[-xf:] * (1 - ramp) + p[:xf] * ramp
            out = np.concatenate([out, p[xf:]])
        else:
            out = np.concatenate([out, p])

    def shift(t: float) -> float:
        s = t * SR
        d = 0.0
        for at, rem, ins in edits:
            if s >= at + rem:
                d += ins - rem
            elif s > at:
                d += ins - (s - at)
        return max((s + d) / SR, 0.0)

    moved = [{**w, "s": shift(w["s"]), "e": shift(w["e"])} for w in words]
    return out, moved


def speed_up(y: np.ndarray, speed: float) -> np.ndarray:
    n = int(round(len(y) / speed))
    return np.interp(np.linspace(0, len(y) - 1, n), np.arange(len(y)), y).astype("float32")


def snap(y: np.ndarray, words: list[dict]) -> list[dict]:
    """The recogniser's word edges are up to ~0.1 s off. Where a real pause sits between two words, move
    the first word's end and the next word's start onto the pause's edges, so cuts land on the word."""
    quiet, hop = silence_mask(y)
    runs, start = [], None
    for i, q in enumerate(np.append(quiet, False)):
        if q and start is None:
            start = i
        elif not q and start is not None:
            if (i - start) * hop / SR >= 0.04:
                runs.append((start * hop / SR, i * hop / SR))
            start = None
    for i in range(len(words) - 1):
        lo, hi = words[i]["e"] - 0.15, words[i + 1]["s"] + 0.15
        near = [r for r in runs if r[1] > lo and r[0] < hi and r[0] > words[i]["s"] and r[1] < words[i + 1]["e"]]
        if near:
            a, b = max(near, key=lambda r: r[1] - r[0])
            words[i]["e"], words[i + 1]["s"] = round(a, 3), round(b, 3)
    return words


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("take")
    ap.add_argument("script")
    ap.add_argument("outdir")
    ap.add_argument("--speed", type=float, default=1.4)
    ap.add_argument("--words")
    args = ap.parse_args()

    y = load_mono(args.take)
    script = script_words(args.script)
    heard = read_words(args.words) if args.words else whisper_words(y)
    if abs(len(heard) - len(script)) > max(3, len(script) * 0.08):
        print(f"[ReelVoice] WARNING take has {len(heard)} words, script has {len(script)}: lines may be missing", file=sys.stderr)
    words = align(script, heard)
    y, words = trim(y, words, args.speed)
    y = speed_up(y, args.speed)
    words = [{**w, "s": round(w["s"] / args.speed, 3), "e": round(w["e"] / args.speed, 3)} for w in words]
    words = snap(y, words)
    dur = len(y) / SR
    wpm = len(words) / dur * 60
    gaps = [(words[i + 1]["s"] - words[i]["e"], i) for i in range(len(words) - 1)]
    g, gi = max(gaps) if gaps else (0.0, 0)

    os.makedirs(args.outdir, exist_ok=True)
    peak = float(np.max(np.abs(y))) or 1.0
    sf.write(os.path.join(args.outdir, "voice.wav"), y * min(1.0, 0.89 / peak), SR, subtype="PCM_16")
    json.dump({"duration": round(dur, 3), "wpm": round(wpm, 1), "speed": args.speed, "words": words},
              open(os.path.join(args.outdir, "words.json"), "w"))
    guessed = sum(1 for w in words if w.get("guess"))
    print(f"[ReelVoice] {dur:.2f} s, {len(words)} words, {wpm:.0f} wpm (want 260-300), "
          f"{sum(1 for w in words if w['s'] < 15)} words before 15 s, longest gap {g:.2f} s after word {gi} "
          f"({words[gi]['w']!r}){', ' + str(guessed) + ' words timed by guess' if guessed else ''}")


if __name__ == "__main__":
    main()
