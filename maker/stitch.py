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


def tail_black(path: str, after: float) -> float:
    """Start of the black tail (the take's end card) after `after` s, or a large number."""
    r = subprocess.run(
        ["ffmpeg", "-hide_banner", "-ss", f"{after:.3f}", "-i", path, "-vf", "blackdetect=d=0.03:pix_th=0.12", "-an", "-f", "null", "-"],
        capture_output=True, text=True,
    )
    m = re.findall(r"black_start:([\d.]+)", r.stderr)
    return after + float(m[0]) if m else 1e9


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
        # -t is an INPUT option here: as an output option it also cut the tpad hold (the cause of the black join frames)
        # a take can end a few frames before its length (F22: 4 and 8 black frames at the joins): stop before the black
        # tail and hold the last real frame instead
        avail = tail_black(path, start + 2.0) - start - 0.04
        use = min(float(length) - 0.12, avail)
        pad = float(length) - use
        if pad > 0.13:
            print(f"[stitch] {os.path.basename(path)}: picture ends {pad - 0.12:.2f} s early, holding the last frame")
        subprocess.run(
            ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-ss", f"{start:.3f}", "-t", f"{use:.3f}", "-i", path,
             "-vf", vf + f",tpad=stop_mode=clone:stop_duration={pad:.3f}", "-an", "-c:v", "libx264", "-crf", "16", "-preset", "medium", "-pix_fmt", "yuv420p", piece],
            check=True,
        )
        # belt and braces: any black frames left at the piece's end (VFR takes drift a few frames) become the last real one
        tb = tail_black(piece, max(0.0, float(length) - 1.5))
        if tb < float(length) - 0.01:
            fixed = piece.replace(".mp4", "f.mp4")
            subprocess.run(
                ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-t", f"{tb - 0.01:.3f}", "-i", piece,
                 "-vf", f"tpad=stop_mode=clone:stop_duration={float(length) - tb + 0.01:.3f}", "-an", "-c:v", "libx264",
                 "-crf", "16", "-preset", "medium", "-pix_fmt", "yuv420p", fixed],
                check=True,
            )
            print(f"[stitch] {os.path.basename(path)}: {float(length) - tb:.2f} s of black at the end held on the last frame")
            piece = fixed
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
