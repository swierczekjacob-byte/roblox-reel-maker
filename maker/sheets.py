#!/usr/bin/env python3
"""Reel maker: contact sheets, one frame from the middle of every shot, 12 per sheet.

  python3 maker/sheets.py VIDEO.mp4 SHOTS.json OUTDIR [--at 0.5] [--only id,id]

SHOTS.json = [{"id": "r01", "s": 0.0, "e": 1.12, "note": "..."}, ...] in seconds (the kit exports it).
Writes OUTDIR/sheetA.jpg, sheetB.jpg, ... Look at every sheet before delivery. What they catch: a camera
inside a wall (empty or odd frame), a face turned away, an actor hidden behind another or a prop, a caption
over a face, a prop out of frame. A tile samples one instant, so a fast move can look empty: pull full frames
of that shot (--only id --at 0.2, 0.8) before changing it.
"""
import argparse
import json
import os
import subprocess
import sys
import tempfile

from PIL import Image, ImageDraw

TILE_W, TILE_H, COLS, ROWS, PAD, LABEL = 270, 480, 4, 3, 6, 22


def grab(video: str, t: float, path: str) -> bool:
    r = subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", f"{t:.3f}", "-i", video, "-frames:v", "1",
                        "-vf", f"scale={TILE_W}:{TILE_H}:force_original_aspect_ratio=decrease,pad={TILE_W}:{TILE_H}:(ow-iw)/2:(oh-ih)/2",
                        "-q:v", "3", path], capture_output=True)
    return r.returncode == 0 and os.path.exists(path)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("video")
    ap.add_argument("shots")
    ap.add_argument("outdir")
    ap.add_argument("--at", type=float, default=0.5, help="where in each shot to sample, 0..1")
    ap.add_argument("--only", help="comma list of shot ids")
    args = ap.parse_args()

    shots = json.load(open(args.shots))
    if args.only:
        want = set(args.only.split(","))
        shots = [s for s in shots if str(s["id"]) in want]
    if not shots:
        sys.exit("[ReelSheets] no shots")
    os.makedirs(args.outdir, exist_ok=True)
    per = COLS * ROWS
    missing = []
    with tempfile.TemporaryDirectory() as tmp:
        for n in range(0, len(shots), per):
            sheet = Image.new("RGB", (COLS * (TILE_W + PAD) + PAD, ROWS * (TILE_H + LABEL + PAD) + PAD), (24, 24, 28))
            d = ImageDraw.Draw(sheet)
            for i, s in enumerate(shots[n:n + per]):
                t = s["s"] + (s["e"] - s["s"]) * args.at
                x, y = PAD + (i % COLS) * (TILE_W + PAD), PAD + (i // COLS) * (TILE_H + LABEL + PAD)
                f = os.path.join(tmp, f"{n + i}.jpg")
                if grab(args.video, t, f):
                    sheet.paste(Image.open(f), (x, y + LABEL))
                else:
                    missing.append(str(s["id"]))
                    d.rectangle([x, y + LABEL, x + TILE_W, y + LABEL + TILE_H], outline=(200, 60, 60), width=3)
                d.text((x + 2, y + 4), f"{s['id']}  {t:.2f}s  ({s['e'] - s['s']:.2f}s)", fill=(240, 240, 240))
            name = os.path.join(args.outdir, f"sheet{chr(65 + n // per)}.jpg")
            sheet.save(name, quality=88)
            print(f"[ReelSheets] {name}: shots {shots[n]['id']}..{shots[min(n + per, len(shots)) - 1]['id']}")
    short = [str(s["id"]) for s in shots if s["e"] - s["s"] < 0.395]
    if short:
        print(f"[ReelSheets] under 0.4 s (too short to read): {' '.join(short)}")
    if missing:
        sys.exit(f"[ReelSheets] no frame for: {' '.join(missing)}")


if __name__ == "__main__":
    main()
