#!/usr/bin/env python3
"""Build one picture from several lane runs, shot by shot.

Runs share the part's timing, so any shot can come from any run. A takes file says where each run's segments
start in part time and which run each shot comes from:

  {"runs": {"r11": [["seg1.mp4", 0.0], ["seg2.mp4", 23.75], ["seg3.mp4", 47.70]], "r10": [...]},
   "default": "r11", "pick": {"s05": "r10"}}

Each capture's picture starts where its opening black ends (ROLL). The middle 9:16 is kept, scaled to 1080x1920,
the shots are joined and smoothed to 60 fps in one pass.

  python3 maker/picktakes.py takes.json games/<game>/parts/<part>.shots.json out.mp4 [--audio soundtrack.wav]
"""
import argparse
import json
import os
import re
import subprocess
import tempfile


def black_end(path: str) -> float:
    r = subprocess.run(
        ["ffmpeg", "-hide_banner", "-t", "8", "-i", path, "-vf", "blackdetect=d=0.2:pix_th=0.06", "-an", "-f", "null", "-"],
        capture_output=True, text=True,
    )
    m = re.search(r"black_start:0(?:\.0+)? black_end:([\d.]+)", r.stderr)
    return float(m.group(1)) if m else 0.0


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("takes")
    ap.add_argument("shots")
    ap.add_argument("out")
    ap.add_argument("--audio", default=None)
    ap.add_argument("--fps", type=int, default=60)
    ap.add_argument("--fast", action="store_true", help="draft: repeat frames instead of motion interpolation")
    a = ap.parse_args()
    tk = json.load(open(a.takes))
    d = json.load(open(a.shots))
    shots = d["shots"] if isinstance(d, dict) else d
    starts = {}
    tmp = tempfile.mkdtemp(prefix="picktakes")
    pieces = []
    for i, s in enumerate(shots):
        run = tk.get("pick", {}).get(s["id"], tk["default"])
        segs = tk["runs"][run]
        seg = max((sg for sg in segs if sg[1] <= s["s"] + 1e-6), key=lambda sg: sg[1])
        if seg[0] not in starts:
            starts[seg[0]] = black_end(seg[0])
        src = starts[seg[0]] + (s["s"] - seg[1])
        dur = s["e"] - s["s"]
        piece = os.path.join(tmp, f"{i:03d}.mp4")
        subprocess.run(
            ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", seg[0], "-ss", f"{src:.3f}", "-t", f"{dur:.3f}",
             "-vf", "crop=trunc(ih*9/16/2)*2:ih:(iw-trunc(ih*9/16/2)*2)/2:0,scale=1080:1920:flags=lanczos,fps=30",
             "-an", "-c:v", "libx264", "-crf", "12", "-preset", "veryfast", "-pix_fmt", "yuv420p", piece],
            check=True,
        )
        pieces.append(piece)
        print(f"[picktakes] {s['id']} <- {run} {os.path.basename(seg[0])} @ {src:.2f}")
    lst = os.path.join(tmp, "list.txt")
    with open(lst, "w") as f:
        for p in pieces:
            f.write(f"file '{p}'\n")
    joined = os.path.join(tmp, "joined.mp4")
    subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-f", "concat", "-safe", "0", "-i", lst,
                    "-c:v", "libx264", "-crf", "12", "-preset", "veryfast", joined], check=True)
    # smooth to 60 fps; scene-change detection keeps cuts hard instead of blending across them
    cmd = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-i", joined]
    if a.audio:
        cmd += ["-i", a.audio, "-map", "0:v", "-map", "1:a", "-c:a", "aac", "-b:a", "256k", "-shortest"]
    vf = f"fps={a.fps}" if a.fast else f"minterpolate=fps={a.fps}:mi_mode=mci:mc_mode=aobmc:vsbmc=1:scd=fdiff:scd_threshold=8"
    cmd += ["-vf", vf,
            "-c:v", "libx264", "-crf", "16", "-preset", "fast", "-pix_fmt", "yuv420p", a.out]
    subprocess.run(cmd, check=True)
    print(f"[picktakes] wrote {a.out}")


if __name__ == "__main__":
    main()
