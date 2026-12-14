#!/usr/bin/env python3
"""plan.py shots.json stillsdir jobs.json [--motion part.motion.json] [--fps 16] [--w 448 --h 784] [--seed 1000]
Per shot: still, frames (4n+1, 17..81), seed, size, prompt = STYLE + motion line (or the shot note)."""
import argparse, json, os
STYLE = ("Roblox game animation, blocky Roblox avatars with smooth plastic skin and anime faces, the same characters and "
         "outfits as the first frame, cinematic, expressive acting, smooth natural motion, ")
NEG = ("blurry, distorted face, melting, morphing outfit, extra limbs, extra characters appearing, text, watermark, "
       "subtitles, realistic human skin, static frame, flicker")
ap = argparse.ArgumentParser(); ap.add_argument("shots"); ap.add_argument("stills"); ap.add_argument("out")
ap.add_argument("--motion"); ap.add_argument("--fps", type=int, default=16); ap.add_argument("--w", type=int, default=448)
ap.add_argument("--h", type=int, default=784); ap.add_argument("--seed", type=int, default=1000)
a = ap.parse_args()
d = json.load(open(a.shots)); shots = d["shots"] if isinstance(d, dict) else d
mot = json.load(open(a.motion)) if a.motion and os.path.exists(a.motion) else {}
jobs = []
for i, s in enumerate(shots):
    dur = s["e"] - s["s"]
    n = int(dur * a.fps + 0.999) + 4          # a little margin to trim the settle-in at the start
    n = max(17, min(81, n)); n = (n - 1 + 3) // 4 * 4 + 1   # Wan wants 4n+1 frames
    line = mot.get(s["id"]) or s.get("note", "").split(":", 1)[-1].strip()
    jobs.append({"id": s["id"], "start": s["s"], "dur": round(dur, 3), "still": (a.stills if ":" in a.stills[:3] else os.path.abspath(a.stills)) + "/" + s["id"] + ".png",
                 "frames": n, "fps": a.fps, "seed": a.seed + i, "w": a.w, "h": a.h, "prompt": STYLE + line, "neg": NEG})
json.dump({"jobs": jobs}, open(a.out, "w"), indent=1)
print(f"[v3 plan] {len(jobs)} jobs, {sum(j['frames'] for j in jobs)} frames total, motion lines {sum(1 for s in shots if s['id'] in mot)}/{len(shots)} -> {a.out}")
