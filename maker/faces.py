"""faces.py: draw the reel face set as PNG decals (our own art, no store faces).

    python3 maker/faces.py OUTDIR [--sheet sheet.jpg]

Writes <face>.png and <face>+.png (mouth open, for talking) at 512x512 with a transparent background, laid out like a
classic Roblox face texture (the Head mesh wraps the whole image over its front). Style matched to the reference
reels' close-ups (Jacob Dec 13: "the faces need to be better"): big eyes with a coloured iris, a black pupil and two
white highlights, thick dark brows that carry the emotion, pink blush, small expressive mouths.
"""
from __future__ import annotations

import argparse
import math
import os

from PIL import Image, ImageDraw

S = 512
SS = 3  # supersampling
INK = (24, 18, 20, 255)
WHITE = (255, 255, 255, 255)
IRIS = (122, 72, 38, 255)
IRIS_DK = (70, 38, 20, 255)
BLUSH = (255, 140, 150, 110)
TEAR = (110, 190, 255, 235)
MOUTH = (120, 26, 38, 255)
TONGUE = (235, 105, 120, 255)
RED = (225, 50, 60, 255)

EY, MY = 0.44, 0.70
LX, RX = 0.33, 0.67

# eyes: open (normal), wide (shock), half (lidded), happy (^ arcs), closed (- lines), sad (droopy lid), angry (lid
# cut down to the middle), look_up, spiral, heart, wink (left open, right ^)
# brows: angle in degrees (+ = inner ends up = worried/sad, - = inner ends down = angry), lift (up = surprise)
# mouth: line, smile, grin (open smile with teeth), laugh (big open), o (small round), gasp (big round), frown, wavy,
# smirk, flat, yell (wide open, teeth), tongue
FACES = {
    "neutral": dict(eyes="open", brow=0, lift=0, mouth="line"),
    "happy": dict(eyes="open", brow=6, lift=0.01, mouth="smile", blush=True),
    "grin": dict(eyes="happy", brow=4, lift=0.01, mouth="grin", blush=True),
    "laugh": dict(eyes="happy", brow=10, lift=0.02, mouth="laugh", blush=True),
    "joy": dict(eyes="happy", brow=12, lift=0.03, mouth="laugh", blush=True, sparkle=True),
    "shock": dict(eyes="wide", brow=8, lift=0.05, mouth="gasp", small_pupil=True),
    "gasp": dict(eyes="wide", brow=10, lift=0.04, mouth="o"),
    "scared": dict(eyes="wide", brow=22, lift=0.03, mouth="wavy", sweat=True, small_pupil=True),
    "worried": dict(eyes="open", brow=20, lift=0.01, mouth="wavy", sweat=True),
    "sad": dict(eyes="sad", brow=22, lift=0, mouth="frown"),
    "cry": dict(eyes="closed", brow=26, lift=0, mouth="frown", tears=True, blush=True),
    "angry": dict(eyes="angry", brow=-26, lift=-0.02, mouth="frown", vein=True),
    "yell": dict(eyes="angry", brow=-28, lift=-0.01, mouth="yell", vein=True),
    "smug": dict(eyes="half", brow=-6, lift=0, mouth="smirk"),
    "sly": dict(eyes="half", brow=-10, lift=0, mouth="smirk", look=0.06),
    "wink": dict(eyes="wink", brow=4, lift=0.01, mouth="smile", blush=True),
    "determined": dict(eyes="angry", brow=-18, lift=0, mouth="flat"),
    "oops": dict(eyes="open", brow=16, lift=0.02, mouth="grin", sweat=True, look=-0.05),
    "embarrassed": dict(eyes="closed", brow=16, lift=0, mouth="wavy", blush=True, big_blush=True, sweat=True),
    "love": dict(eyes="heart", brow=8, lift=0.02, mouth="smile", blush=True),
    "sleepy": dict(eyes="closed", brow=6, lift=-0.01, mouth="o"),
    "bored": dict(eyes="half", brow=0, lift=-0.01, mouth="flat", look=0.05),
    "confused": dict(eyes="open", brow=0, lift=0, mouth="wavy", odd_brow=True, look=0.04),
    "suspicious": dict(eyes="half", brow=-12, lift=0, mouth="flat", look=-0.07),
    "proud": dict(eyes="happy", brow=-4, lift=0.01, mouth="smirk", blush=True),
    "dizzy": dict(eyes="spiral", brow=12, lift=0.02, mouth="wavy"),
    "lookup": dict(eyes="up", brow=10, lift=0.03, mouth="o"),
    "talk": dict(eyes="open", brow=4, lift=0.01, mouth="smile"),
}


def P(x: float, y: float) -> tuple[float, float]:
    return x * S * SS, y * S * SS


def ell(d: ImageDraw.ImageDraw, cx: float, cy: float, rx: float, ry: float, fill=None, outline=None, width: float = 0):
    (x, y), (w, h) = P(cx, cy), P(rx, ry)
    d.ellipse([x - w, y - h, x + w, y + h], fill=fill, outline=outline, width=int(width * SS))


def line(d: ImageDraw.ImageDraw, pts: list[tuple[float, float]], w: float, fill=INK):
    d.line([P(*p) for p in pts], fill=fill, width=int(w * SS), joint="curve")
    for p in (pts[0], pts[-1]):
        x, y = P(*p)
        r = w * SS / 2
        d.ellipse([x - r, y - r, x + r, y + r], fill=fill)


def arc(cx: float, cy: float, rx: float, ry: float, a0: float, a1: float, n: int = 24) -> list[tuple[float, float]]:
    return [(cx + rx * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + ry * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def eye(d: ImageDraw.ImageDraw, cx: float, side: int, f: dict) -> None:
    kind = f["eyes"]
    if kind == "wink" and side > 0:
        kind = "happy"
    elif kind == "wink":
        kind = "open"
    look = f.get("look", 0.0)
    rx, ry = 0.085, 0.10
    if kind in ("open", "wide", "half", "sad", "angry", "up"):
        if kind == "wide":
            rx, ry = 0.095, 0.115
        ell(d, cx, EY, rx, ry, fill=WHITE, outline=INK, width=7)
        ir = 0.062 if not f.get("small_pupil") else 0.04
        ix, iy = cx + look * 0.5, EY + (-0.035 if kind == "up" else 0.01)
        ell(d, ix, iy, ir, ir * 1.12, fill=IRIS)
        ell(d, ix, iy + ir * 0.35, ir * 0.8, ir * 0.55, fill=IRIS_DK)
        ell(d, ix, iy, ir * 0.48, ir * 0.52, fill=INK)
        ell(d, ix - ir * 0.38, iy - ir * 0.42, ir * 0.3, ir * 0.3, fill=WHITE)
        ell(d, ix + ir * 0.42, iy + ir * 0.4, ir * 0.14, ir * 0.14, fill=WHITE)
        # lids
        if kind == "half":
            x0, y0 = P(cx - rx - 0.01, EY - ry - 0.02)
            x1, y1 = P(cx + rx + 0.01, EY - ry * 0.15)
            d.rectangle([x0, y0, x1, y1], fill=(0, 0, 0, 0))
            line(d, [(cx - rx, EY - ry * 0.15), (cx + rx, EY - ry * 0.15)], 9)
        elif kind == "sad":
            pts = [(cx - rx * side, EY - ry * 0.55), (cx + rx * side, EY - ry * 0.05)]
            poly = [P(*pts[0]), P(*pts[1]), P(cx + rx * side * 1.2, EY - ry * 1.3), P(cx - rx * side * 1.2, EY - ry * 1.3)]
            d.polygon(poly, fill=(0, 0, 0, 0))
            line(d, pts, 8)
        elif kind == "angry":
            pts = [(cx - rx * side, EY - ry * 0.75), (cx + rx * side, EY - ry * 0.05)]
            pts = [(cx + rx * side * 1.05, EY - ry * 0.85), (cx - rx * side * 1.05, EY - ry * 0.1)]
            poly = [P(*pts[0]), P(*pts[1]), P(cx - rx * side * 1.3, EY - ry * 1.4), P(cx + rx * side * 1.3, EY - ry * 1.4)]
            d.polygon(poly, fill=(0, 0, 0, 0))
            line(d, pts, 9)
        else:
            line(d, arc(cx, EY, rx * 1.02, ry * 1.02, 200, 340), 11)  # heavy upper lash line
    elif kind == "happy":
        line(d, arc(cx, EY + 0.03, 0.075, 0.07, 200, 340), 10)
    elif kind == "closed":
        line(d, arc(cx, EY - 0.01, 0.075, 0.05, 20, 160), 10)
    elif kind == "spiral":
        pts = [(cx + 0.006 * t * math.cos(t), EY + 0.006 * t * math.sin(t)) for t in [i * 0.25 for i in range(56)]]
        line(d, pts, 6)
    elif kind == "heart":
        x, y = cx, EY
        poly = [(x, y + 0.07)] + arc(x - 0.035, y - 0.02, 0.04, 0.04, 135, 330) + arc(x + 0.035, y - 0.02, 0.04, 0.04, 210, 405)
        d.polygon([P(*p) for p in poly], fill=RED, outline=INK)


def brow(d: ImageDraw.ImageDraw, cx: float, side: int, f: dict) -> None:
    ang = f.get("brow", 0)
    if f.get("odd_brow") and side > 0:
        ang = -14
    y = EY - 0.16 - f.get("lift", 0)
    half = 0.07
    dy = math.tan(math.radians(ang)) * half
    inner = (cx - side * half, y - dy * 1.0)
    outer = (cx + side * half, y + dy * 0.6)
    line(d, [inner, outer], 15)


def mouth(d: ImageDraw.ImageDraw, f: dict, open_: bool) -> None:
    m = f["mouth"]
    if open_ and m in ("line", "smile", "flat", "smirk", "frown", "wavy", "talk"):
        m = {"frown": "frown_open", "wavy": "o", "smirk": "grin"}.get(m, "talk_open")
    cx = 0.5
    if m == "line":
        line(d, arc(cx, MY - 0.02, 0.05, 0.02, 20, 160), 7)
    elif m == "smile":
        line(d, arc(cx, MY - 0.035, 0.07, 0.05, 15, 165), 8)
    elif m == "flat":
        line(d, [(cx - 0.045, MY), (cx + 0.045, MY)], 7)
    elif m == "smirk":
        line(d, [(cx - 0.05, MY + 0.005), (cx + 0.02, MY + 0.005)] + arc(cx + 0.035, MY - 0.01, 0.02, 0.015, 120, 0, 8), 7)
    elif m == "frown":
        line(d, arc(cx, MY + 0.035, 0.055, 0.035, 200, 340), 8)
    elif m == "wavy":
        line(d, [(cx - 0.06 + 0.012 * i, MY + 0.008 * (1 if i % 2 else -1)) for i in range(11)], 6)
    elif m in ("grin", "laugh", "talk_open", "yell", "frown_open"):
        w, h = {"grin": (0.08, 0.05), "laugh": (0.1, 0.09), "talk_open": (0.055, 0.045), "yell": (0.1, 0.085), "frown_open": (0.06, 0.04)}[m]
        if m == "frown_open":
            poly = arc(cx, MY + h, w, h * 1.4, 180, 360)
        else:
            poly = [(cx - w, MY - h * 0.3), (cx + w, MY - h * 0.3)] + arc(cx, MY - h * 0.3, w, h * 1.6, 0, 180)
        d.polygon([P(*p) for p in poly], fill=MOUTH, outline=INK)
        d.line([P(*p) for p in poly + [poly[0]]], fill=INK, width=int(6 * SS))
        if m in ("grin", "yell", "laugh"):
            tx0, ty0 = P(cx - w * 0.85, MY - h * 0.3)
            tx1, ty1 = P(cx + w * 0.85, MY - h * 0.3 + h * 0.45)
            d.rectangle([tx0, ty0, tx1, ty1], fill=WHITE)
        if m in ("laugh", "talk_open", "yell"):
            ell(d, cx, MY + h * 0.95, w * 0.55, h * 0.4, fill=TONGUE)
    elif m == "o":
        ell(d, cx, MY, 0.028, 0.034, fill=MOUTH, outline=INK, width=6)
    elif m == "gasp":
        ell(d, cx, MY + 0.01, 0.045, 0.065, fill=MOUTH, outline=INK, width=7)
        ell(d, cx, MY + 0.045, 0.028, 0.022, fill=TONGUE)


def extras(d: ImageDraw.ImageDraw, f: dict) -> None:
    if f.get("blush"):
        big = 1.5 if f.get("big_blush") else 1.0
        for cx in (LX - 0.03, RX + 0.03):
            ell(d, cx, EY + 0.13, 0.055 * big, 0.03 * big, fill=BLUSH)
    if f.get("tears"):
        for cx in (LX, RX):
            x0, y0 = P(cx - 0.022, EY + 0.02)
            x1, y1 = P(cx + 0.022, EY + 0.3)
            d.rounded_rectangle([x0, y0, x1, y1], radius=int(0.02 * S * SS), fill=TEAR)
    if f.get("sweat"):
        x, y = 0.84, 0.25
        poly = [(x, y - 0.06)] + arc(x, y, 0.03, 0.035, -30, 210)
        d.polygon([P(*p) for p in poly], fill=TEAR, outline=INK)
    if f.get("vein"):
        x, y = 0.82, 0.18
        for a in (45, 135, 225, 315):
            line(d, [(x + 0.012 * math.cos(math.radians(a)), y + 0.012 * math.sin(math.radians(a))), (x + 0.04 * math.cos(math.radians(a + 20)), y + 0.04 * math.sin(math.radians(a + 20)))], 7, fill=RED)
    if f.get("sparkle"):
        for x, y in ((0.14, 0.2), (0.88, 0.32)):
            for a in (0, 90):
                line(d, [(x - 0.03 * math.cos(math.radians(a)), y - 0.03 * math.sin(math.radians(a))), (x + 0.03 * math.cos(math.radians(a)), y + 0.03 * math.sin(math.radians(a)))], 5, fill=(255, 220, 90, 255))


def draw(name: str, open_: bool) -> Image.Image:
    f = FACES[name]
    im = Image.new("RGBA", (S * SS, S * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    extras(d, f) if f.get("blush") else None
    for cx, side in ((LX, -1), (RX, 1)):
        eye(d, cx, side, f)
        brow(d, cx, side, f)
    mouth(d, f, open_)
    g = dict(f)
    g.pop("blush", None)
    extras(d, g)
    return im.resize((S, S), Image.LANCZOS)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("--sheet")
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    tiles = []
    for name in FACES:
        for op in (False, True):
            im = draw(name, op)
            im.save(os.path.join(a.out, name + ("+" if op else "") + ".png"))
            tiles.append((name + ("+" if op else ""), im))
    if a.sheet:
        cols, tw = 8, 192
        rows = math.ceil(len(tiles) / cols)
        sh = Image.new("RGB", (cols * tw, rows * tw), (238, 200, 170))  # peach skin behind, like on the head
        dd = ImageDraw.Draw(sh)
        for i, (n, im) in enumerate(tiles):
            t = im.resize((tw, tw), Image.LANCZOS)
            x, y = (i % cols) * tw, (i // cols) * tw
            sh.paste(t, (x, y), t)
            dd.text((x + 4, y + 2), n, fill=(60, 40, 40))
        sh.save(a.sheet, quality=88)
    print(f"[ReelFaces] {len(tiles)} faces -> {a.out}")


if __name__ == "__main__":
    main()
