#!/usr/bin/env python3
"""Stitch lane segment captures into one 9:16 picture.

Each capture starts black and the picture appears at ROLL; the segment is trimmed from the end of that black for
its length, the middle 9:16 of the capture is kept, scaled to 1080x1920 and smoothed to 60 fps (the lane captures
~30 fps), then the pieces are joined.

  python3 maker/stitch.py out.mp4 seg1.mp4:23.75 seg2.mp4:23.94 seg3.mp4:16.73 [--audio soundtrack.wav]
"""
import argparse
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
    ap.add_argument("out")
    ap.add_argument("segs", nargs="+", help="video:length_seconds[:shift] (shift s added to the picture start; a picture that cuts 0.1 s before the shot list needs -0.1)")
    ap.add_argument("--audio", default=None)
    ap.add_argument("--fps", type=int, default=60)
    ap.add_argument("--fast", action="store_true", help="plain fps resample, no motion interpolation (the refs are 30 fps)")
    a = ap.parse_args()
    tmp = tempfile.mkdtemp(prefix="stitch")
    pieces = []
    for i, sg in enumerate(a.segs):
        parts = sg.split(":")
        shift = 0.0
        if len(parts) >= 3:
            try:
                shift = float(parts[-1])
                parts = parts[:-1]
            except ValueError:
                pass
        path, length = ":".join(parts[:-1]), parts[-1]
        start = max(0.0, black_end(path) + shift)
        piece = os.path.join(tmp, f"p{i}.mp4")
        vf = (
            "crop=trunc(ih*9/16/2)*2:ih:(iw-trunc(ih*9/16/2)*2)/2:0,scale=1080:1920:flags=lanczos,"
            + (f"fps={a.fps},setpts=PTS-STARTPTS" if a.fast else
               f"minterpolate=fps={a.fps}:mi_mode=mci:mc_mode=aobmc:vsbmc=1,setpts=PTS-STARTPTS")
        )
        subprocess.run(
            ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-ss", f"{start:.3f}", "-i", path, "-t", f"{float(length) - 0.12:.3f}",
             "-vf", vf + ",tpad=stop_mode=clone:stop_duration=0.12", "-an", "-c:v", "libx264", "-crf", "16", "-preset", "medium", "-pix_fmt", "yuv420p", piece],
            check=True,
        )
        print(f"[stitch] {os.path.basename(path)}: picture from {start:.2f} s, {length} s")
        pieces.append(piece)
    lst = os.path.join(tmp, "list.txt")
    with open(lst, "w") as f:
        for p in pieces:
            f.write(f"file '{p}'\n")
    cmd = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-f", "concat", "-safe", "0", "-i", lst]
    if a.audio:
        cmd += ["-i", a.audio, "-map", "0:v", "-map", "1:a", "-c:a", "aac", "-b:a", "256k", "-shortest"]
    cmd += ["-c:v", "copy", a.out]
    subprocess.run(cmd, check=True)
    print(f"[stitch] wrote {a.out}")


if __name__ == "__main__":
    main()
