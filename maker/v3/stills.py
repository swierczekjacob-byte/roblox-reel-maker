#!/usr/bin/env python3
"""stills.py video.mp4 shots.json outdir [--at 0.2]: one frame per shot (shot start + at) -> outdir/<id>.png"""
import argparse, json, os, subprocess
ap = argparse.ArgumentParser(); ap.add_argument("video"); ap.add_argument("shots"); ap.add_argument("out"); ap.add_argument("--at", type=float, default=0.2)
a = ap.parse_args(); os.makedirs(a.out, exist_ok=True)
d = json.load(open(a.shots)); shots = d["shots"] if isinstance(d, dict) else d
for s in shots:
    t = s["s"] + min(a.at, max(0.0, (s["e"] - s["s"]) * 0.4))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", f"{t:.3f}", "-i", a.video, "-frames:v", "1", f"{a.out}/{s['id']}.png"], check=True)
print(f"[v3 stills] {len(shots)} -> {a.out}")
