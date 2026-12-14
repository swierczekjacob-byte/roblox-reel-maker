#!/usr/bin/env python3
"""upscale.py: sharpen-upscale stills (thumbnails, icons, ad art) with Real-ESRGAN ncnn-vulkan (BSD-3; Vulkan, Intel Arc).

    python maker/ai/upscale.py IN.png OUT.png [--scale 4] [--model realesrgan-x4plus] [--width 1920]
                                              [--bin C:/Dev/ai/bin/realesrgan/realesrgan-ncnn-vulkan.exe]

IN can also be a folder (every png/jpg in it; OUT is then a folder). Models that ship with the exe:
realesrgan-x4plus (photos/3D renders, our default), realesrgan-x4plus-anime (flat cartoon art, UI icons),
realesr-animevideov3 (fast). --width resizes the result down to an exact width afterwards (Lanczos), e.g. a
4x pass on a 960 px Studio still then down to 1920 = a much cleaner 2x than a plain resize.
"""
from __future__ import annotations

import argparse
import os
import subprocess

DEFAULT_BIN = os.environ.get("ESRGAN_BIN", r"C:\Dev\ai\bin\realesrgan\realesrgan-ncnn-vulkan.exe")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("inp")
    ap.add_argument("out")
    ap.add_argument("--scale", type=int, default=4)
    ap.add_argument("--model", default="realesrgan-x4plus")
    ap.add_argument("--width", type=int)
    ap.add_argument("--bin", default=DEFAULT_BIN)
    a = ap.parse_args()
    if os.path.isdir(a.inp):
        os.makedirs(a.out, exist_ok=True)
    subprocess.run([a.bin, "-i", a.inp, "-o", a.out, "-n", a.model, "-s", str(a.scale), "-f", "png"], check=True)
    if a.width:
        from PIL import Image

        files = [os.path.join(a.out, f) for f in os.listdir(a.out)] if os.path.isdir(a.out) else [a.out]
        for f in files:
            im = Image.open(f)
            im.resize((a.width, round(im.height * a.width / im.width)), Image.LANCZOS).save(f)
    print(f"[ReelUpscale] {a.inp} -> {a.out} ({a.model} x{a.scale}{f', width {a.width}' if a.width else ''})")


if __name__ == "__main__":
    main()
