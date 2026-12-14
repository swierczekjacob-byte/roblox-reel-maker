#!/usr/bin/env python3
"""interp.py: smooth a Studio capture with RIFE frame interpolation (rife-ncnn-vulkan, MIT; Vulkan, runs on Intel Arc).

    python maker/ai/interp.py IN.mp4 OUT.mp4 [--x 2] [--fps 60] [--bin C:/Dev/ai/bin/rife-ncnn-vulkan]
                                              [--model rife-v4.6] [--work DIR]

--x 2 doubles the frames (30 -> 60 fps); --fps re-times the result to a fixed rate after (drops/duplicates as ffmpeg
does). Audio is copied as is. Frames go through PNG in a work folder (deleted at the end unless --keep).
Use it on lane captures with dropped frames, for 60 fps shorts, and for slow motion (--x 4 then keep the input fps).
"""
from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import tempfile

DEFAULT_BIN = os.environ.get("RIFE_BIN", r"C:\Dev\ai\bin\rife-ncnn-vulkan\rife-ncnn-vulkan.exe")


def fps_of(path: str) -> float:
    out = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=r_frame_rate",
                          "-of", "json", path], capture_output=True, text=True, check=True).stdout
    num, den = json.loads(out)["streams"][0]["r_frame_rate"].split("/")
    return float(num) / float(den)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("inp")
    ap.add_argument("out")
    ap.add_argument("--x", type=int, default=2, help="frame multiplier")
    ap.add_argument("--fps", type=float, help="final frame rate (default: input fps x --x)")
    ap.add_argument("--slowmo", action="store_true", help="keep the input fps: the clip plays --x times slower, no audio")
    ap.add_argument("--bin", default=DEFAULT_BIN)
    ap.add_argument("--model", default="rife-v4.6", help="model folder name next to the exe")
    ap.add_argument("--work")
    ap.add_argument("--keep", action="store_true")
    a = ap.parse_args()

    src_fps = fps_of(a.inp)
    work = a.work or tempfile.mkdtemp(prefix="rife_")
    fin, fout = os.path.join(work, "in"), os.path.join(work, "out")
    os.makedirs(fin, exist_ok=True)
    os.makedirs(fout, exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", a.inp, "-fps_mode", "passthrough", os.path.join(fin, "%08d.png")], check=True)
    n = len(os.listdir(fin))
    model = os.path.join(os.path.dirname(a.bin), a.model)
    subprocess.run([a.bin, "-i", fin, "-o", fout, "-n", str(n * a.x), "-m", model], check=True)
    rate = src_fps if a.slowmo else src_fps * a.x
    cmd = ["ffmpeg", "-v", "error", "-y", "-framerate", f"{rate:.6f}", "-i", os.path.join(fout, "%08d.png")]
    if not a.slowmo:
        cmd += ["-i", a.inp, "-map", "0:v", "-map", "1:a?", "-c:a", "copy"]
    if a.fps:
        cmd += ["-r", str(a.fps)]
    cmd += ["-c:v", "libx264", "-crf", "16", "-preset", "slow", "-pix_fmt", "yuv420p", a.out]
    subprocess.run(cmd, check=True)
    print(f"[ReelInterp] {n} frames at {src_fps:.2f} fps -> {n * a.x} frames at {rate:.2f} fps: {a.out}")
    if not (a.keep or a.work):
        shutil.rmtree(work, ignore_errors=True)


if __name__ == "__main__":
    main()
