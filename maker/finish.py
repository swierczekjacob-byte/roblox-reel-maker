#!/usr/bin/env python3
"""finish.py: the story-reel packaging pass (refs @polyversesim.rblx / @stickman.deadzone, algorithm playbook Dec 14).

  python3 maker/finish.py picture.mp4 shots.json soundtrack.wav out.mp4 --part 2 --code STORY2 --icon icon.png
      [--hook "38 SKIPS...|AND IT NEVER STOPPED"] [--cta "BRING THE MAYOR?|YES OR NO" --cta-at 57.5]
      [--end 2.5] [--whip all|none|0.6]

Adds, in one decode/encode pass:
- a red "PART n" badge top-right on EVERY frame (inside the platform safe zone),
- hook text over the first shot (frame 1 = hook text + the strongest image),
- whip transitions: a fast horizontal motion-blur swipe on the 2 frames either side of a shot cut (all cuts, or the given
  fraction of them, picked evenly),
- an optional CTA over the end shot,
- the brand strip (icon + SKIP A ROCK! + on Roblox + Code X) over LIVE action for the last --end seconds: no dim card and
  no fade-out, so the last frame loops straight back into the first.
Then muxes the soundtrack (padded, never faded). Burn captions AFTER this (maker/captions.py --style chunk), so the
captions never smear in a whip.
"""
import argparse, json, os, subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
FONT = os.path.join(HERE, "fonts", "LuckiestGuy-Regular.ttf")


def text_layer(W, H, lines, y0, sizes, colours, stroke=8):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(img); y = y0
    for t, sz, c in zip(lines, sizes, colours):
        f = ImageFont.truetype(FONT, sz); w = d.textlength(t, font=f)
        if w > W * 0.8:  # shrink to fit the safe width
            sz = int(sz * W * 0.8 / w); f = ImageFont.truetype(FONT, sz); w = d.textlength(t, font=f)
        d.text(((W - w) / 2, y), t, font=f, fill=c, stroke_width=stroke, stroke_fill=(0, 0, 0)); y += int(sz * 1.12)
    return img


def badge(W, H, part):
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
    f = ImageFont.truetype(FONT, int(W * 0.05)); t = f"PART {part}"
    tw = d.textlength(t, font=f); bw, bh = int(tw + W * 0.05), int(W * 0.08)
    x1 = int(W * 0.85); x0 = x1 - bw; y0 = int(H * 0.09)
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle((x0 + 5, y0 + 7, x1 + 5, y0 + bh + 7), 18, fill=(0, 0, 0, 120))
    img = Image.alpha_composite(img, sh.filter(ImageFilter.GaussianBlur(4))); d = ImageDraw.Draw(img)
    d.rounded_rectangle((x0, y0, x1, y0 + bh), 18, fill=(222, 32, 38, 255), outline=(255, 255, 255, 255), width=4)
    d.text((x0 + (bw - tw) / 2, y0 + bh * 0.16), t, font=f, fill=(255, 255, 255), stroke_width=3, stroke_fill=(90, 0, 0))
    return img


def strip(W, H, icon, code):
    y0 = int(H * 0.15); img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle((int(W * .15), y0, int(W * .85), y0 + int(W * .22)), 40, fill=(0, 0, 0, 140))
    img = Image.alpha_composite(img, sh.filter(ImageFilter.GaussianBlur(5)))
    s = int(W * 0.17); ic = Image.open(icon).convert("RGBA").resize((s, s), Image.LANCZOS)
    m = Image.new("L", (s, s), 0); ImageDraw.Draw(m).rounded_rectangle((0, 0, s - 1, s - 1), int(s * .2), fill=255)
    img.paste(ic, (int(W * .17), y0 + int(W * .025)), m); d = ImageDraw.Draw(img); x = int(W * .17) + s + int(W * .03)
    for t, sz, c, dy in (("SKIP A ROCK!", .066, (255, 255, 255), .02), ("on Roblox", .048, (255, 214, 64), .095),
                         (f"Code {code}", .045, (120, 230, 90), .155)):
        d.text((x, y0 + int(W * dy)), t, font=ImageFont.truetype(FONT, int(W * sz)), fill=c, stroke_width=6, stroke_fill=(0, 0, 0))
    return img


def card(W, H, big, small):
    """Pop-up number card (dev-insider reels, ref Dgv8HUHgmKv): a dark rounded box, the number big in gold, a small
    white label under it, centred in the upper fifth."""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
    fb = ImageFont.truetype(FONT, int(W * .085)); fs = ImageFont.truetype(FONT, int(W * .04))
    bw = max(d.textlength(big, font=fb), d.textlength(small, font=fs)) + W * .08; bh = W * (.15 if small else .11)
    x0 = (W - bw) / 2; y0 = H * .12
    d.rounded_rectangle((x0, y0, x0 + bw, y0 + bh), 26, fill=(20, 20, 24, 235), outline=(255, 205, 60, 255), width=5)
    d.text(((W - d.textlength(big, font=fb)) / 2, y0 + W * .015), big, font=fb, fill=(255, 205, 60), stroke_width=3, stroke_fill=(0, 0, 0))
    if small:
        d.text(((W - d.textlength(small, font=fs)) / 2, y0 + W * .1), small, font=fs, fill=(255, 255, 255))
    return img


def prep(layer):  # RGBA layer -> (bbox, rgb float premult, alpha) over the non-empty area only
    a = np.asarray(layer); ys, xs = np.nonzero(a[:, :, 3])
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    sub = a[y0:y1, x0:x1].astype(np.uint16)
    return (y0, y1, x0, x1), sub[:, :, :3] * sub[:, :, 3:4], 255 - sub[:, :, 3:4]


def over(fr, L):
    (y0, y1, x0, x1), pre, inv = L
    r = fr[y0:y1, x0:x1].astype(np.uint16)
    fr[y0:y1, x0:x1] = ((pre + r * inv) // 255).astype(np.uint8)


def whip(fr, k, shift):  # horizontal box blur of width k + a sideways shift (edge clamped)
    W = fr.shape[1]
    if shift:
        idx = np.clip(np.arange(W) + shift, 0, W - 1); fr = fr[:, idx]
    if k > 1:
        c = np.cumsum(np.pad(fr.astype(np.int32), ((0, 0), (k // 2 + 1, k // 2), (0, 0)), mode="edge"), axis=1)
        fr = ((c[:, k:k + W] - c[:, :W]) // k).astype(np.uint8)
    return np.ascontiguousarray(fr)


def main():
    ap = argparse.ArgumentParser()
    for n in ("picture", "shots", "soundtrack", "out"): ap.add_argument(n)
    ap.add_argument("--part", required=True); ap.add_argument("--code", required=True); ap.add_argument("--icon", required=True)
    ap.add_argument("--hook", default=""); ap.add_argument("--cta", default=""); ap.add_argument("--cta-at", type=float, default=None)
    ap.add_argument("--card", action="append", default=[], help='"$10,000,000|THIS MONTH@3.2-5.0" (repeatable)')
    ap.add_argument("--end", type=float, default=2.5); ap.add_argument("--whip", default="all"); ap.add_argument("--fps", type=int, default=30)
    a = ap.parse_args()
    W, H = (int(x) for x in subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
            "stream=width,height", "-of", "csv=p=0", a.picture], capture_output=True, text=True).stdout.strip().split(","))
    dur = float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", a.soundtrack],
            capture_output=True, text=True).stdout)
    sd = json.load(open(a.shots)); shots = sd["shots"] if isinstance(sd, dict) else sd
    cuts = [x["s"] for x in shots if x["s"] > 0.05]
    if a.whip == "none": cuts = []
    elif a.whip != "all":
        f = float(a.whip); n = max(1, round(len(cuts) * f)); cuts = [cuts[round(i * (len(cuts) - 1) / max(1, n - 1))] for i in range(n)]
    B = prep(badge(W, H, a.part))
    hook = prep(text_layer(W, H, a.hook.split("|"), int(H * .155), [int(W * .085), int(W * .1)], [(255, 255, 255), (255, 214, 64)])) if a.hook else None
    hook_end = shots[1]["s"] if len(shots) > 1 else 1.5
    cta = prep(text_layer(W, H, a.cta.split("|"), int(H * .155), [int(W * .085), int(W * .07)], [(255, 255, 255), (255, 214, 64)])) if a.cta else None
    S = prep(strip(W, H, a.icon, a.code)); end0 = dur - a.end
    cards = []
    for c in a.card:
        txt, tt = c.rsplit("@", 1); t0, t1 = (float(x) for x in tt.split("-")); big, _, small = txt.partition("|")
        cards.append((t0, t1, prep(card(W, H, big, small))))
    N = int(round(dur * a.fps)); fb = W * H * 3
    dec = subprocess.Popen(["ffmpeg", "-v", "error", "-i", a.picture, "-vf", f"fps={a.fps},tpad=stop_mode=clone:stop_duration=5",
                            "-frames:v", str(N), "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], stdout=subprocess.PIPE)
    enc = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(a.fps),
                            "-i", "-", "-i", a.soundtrack, "-map", "0:v", "-map", "1:a", "-c:v", "libx264", "-crf", "16",
                            "-preset", "medium", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k", "-af", "apad",
                            "-t", f"{dur:.3f}", "-movflags", "+faststart", a.out], stdin=subprocess.PIPE)
    cf = [round(c * a.fps) for c in cuts]; nwh = 0
    for i in range(N):
        buf = dec.stdout.read(fb)
        if len(buf) < fb: break
        fr = np.frombuffer(buf, np.uint8).reshape(H, W, 3).copy(); t = i / a.fps
        near = min(cf, key=lambda c: abs(c - i), default=None)
        if near is not None and -2 <= i - near <= 1:  # 2 frames out, 2 in: strongest at the cut
            k = (i - near); s = {-2: 0.35, -1: 1.0, 0: 1.0, 1: 0.35}[k]; dirn = 1 if (near // 7) % 2 else -1
            fr = whip(fr, int(W * 0.14 * s) | 1, int(dirn * W * 0.06 * s * (1 if k < 0 else -1))); nwh += 1
        if hook and t < hook_end: over(fr, hook)
        if cta and a.cta_at is not None and a.cta_at <= t < end0: over(fr, cta)
        for (c0, c1, CL) in cards:
            if c0 <= t < c1: over(fr, CL)
        if t >= end0: over(fr, S)
        else: over(fr, B)  # the strip carries the brand at the end; the badge steps aside
        enc.stdin.write(fr.tobytes())
    enc.stdin.close(); enc.wait(); dec.kill()
    print(f"[ReelFinish] {N} frames, {len(cuts)} whips ({nwh} frames), badge PART {a.part}, hook {'yes' if hook else 'no'}, "
          f"strip from {end0:.2f} s (no fade) -> {a.out}")


if __name__ == "__main__":
    main()
