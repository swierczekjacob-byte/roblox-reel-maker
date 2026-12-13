"""Offline previewer for kit/src/02_faces.lua.

Runs the real Lua (luau + a mock Roblox API: prelude.luau / epilogue.luau) to get the Frame tree each face builds,
then draws it with Roblox GUI semantics: AnchorPoint, scale/offset Position+Size, Rotation about the frame centre
(clockwise), UICorner (scale of the shorter side, clamped to a pill), UIStroke outside the border (px of the 200
canvas), ClipsDescendants, sibling ZIndex then creation order.

usage: python3 preview.py faces.lua out.png [cell_px]
"""
import json, math, subprocess, sys, os
from PIL import Image, ImageDraw, ImageChops, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
S = 4            # supersample
CANVAS = 200
PEACH = (238, 190, 152)

def run_lua(path):
    src = open(os.path.join(HERE, "prelude.luau")).read() + "\n" + open(path).read() + "\n" + open(os.path.join(HERE, "epilogue.luau")).read()
    tmp = os.path.join(HERE, "_run.luau")
    open(tmp, "w").write(src)
    out = subprocess.run([os.path.join("/tmp/luau", "luau"), tmp], capture_output=True, text=True)
    if out.returncode != 0:
        sys.exit("luau failed:\n" + out.stderr + out.stdout)
    return json.loads(out.stdout.strip().splitlines()[-1])

def mat_mul(a, b):
    return [[sum(a[i][k] * b[k][j] for k in range(3)) for j in range(3)] for i in range(3)]

def T(x, y): return [[1, 0, x], [0, 1, y], [0, 0, 1]]
def R(deg):
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
    return [[c, -s, 0], [s, c, 0], [0, 0, 1]]

def apply(m, pts):
    return [(m[0][0] * x + m[0][1] * y + m[0][2], m[1][0] * x + m[1][1] * y + m[1][2]) for x, y in pts]

def rrect(x0, y0, x1, y1, r, n=24):
    r = max(0.0, min(r, (x1 - x0) / 2, (y1 - y0) / 2))
    if r <= 0:
        return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
    pts = []
    for cx, cy, a0 in ((x1 - r, y0 + r, -90), (x1 - r, y1 - r, 0), (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180)):
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts

def poly_mask(pts, size):
    m = Image.new("L", size, 0)
    ImageDraw.Draw(m).polygon([(x * S, y * S) for x, y in pts], fill=255)
    return m

def draw_frame(img, node, pm, pw, ph, clip, size, rotated=False):
    w = node["sxs"] * pw + node["sxo"]
    h = node["sys"] * ph + node["syo"]
    x = node["pxs"] * pw + node["pxo"] - node["ax"] * w
    y = node["pys"] * ph + node["pyo"] - node["ay"] * h
    m = mat_mul(pm, mat_mul(T(x + w / 2, y + h / 2), mat_mul(R(node["rot"]), T(-w / 2, -h / 2))))
    if not node.get("vis", True):
        return
    corner = next((k for k in node["k"] if k["c"] == "UICorner"), None)
    stroke = next((k for k in node["k"] if k["c"] == "UIStroke"), None)
    r = 0.0
    if corner:
        r = min(corner["rs"] * min(w, h) + corner["ro"], min(w, h) / 2)
    fill = poly_mask(apply(m, rrect(0, 0, w, h, r)), size)
    if clip is not None:
        fill_c = ImageChops.multiply(fill, clip)
    else:
        fill_c = fill
    if node["bt"] < 1:
        col = tuple(int(node[c] * 255 + 0.5) for c in "rgb")
        a = fill_c.point(lambda v: int(v * (1 - node["bt"])))
        img.paste(col, (0, 0), a)
    if stroke and stroke["t"] > 0:
        t = stroke["t"]
        outer = poly_mask(apply(m, rrect(-t, -t, w + t, h + t, r + t if r > 0 else 0)), size)
        ring = ImageChops.subtract(outer, fill)
        if clip is not None:
            ring = ImageChops.multiply(ring, clip)
        col = tuple(int(stroke[c] * 255 + 0.5) for c in "rgb")
        img.paste(col, (0, 0), ring.point(lambda v: int(v * (1 - stroke["tr"]))))
    kclip = clip
    rotated = rotated or abs(node["rot"]) > 1e-6
    if node["clip"] and not rotated:  # Roblox ignores ClipsDescendants on rotated frames
        kclip = fill if clip is None else ImageChops.multiply(fill, clip)
    kids = [k for k in node["k"] if k["c"] == "Frame"]
    kids = sorted(enumerate(kids), key=lambda p: (p[1]["z"], p[0]))
    for _, k in kids:
        draw_frame(img, k, m, w, h, kclip, size, rotated)

def render_face(tree, px=240):
    size = (CANVAS * S, CANVAS * S)
    img = Image.new("RGB", size, PEACH)
    d = ImageDraw.Draw(img)
    d.rectangle([10 * S, 10 * S, 190 * S, 190 * S], outline=(226, 176, 140), width=S)
    draw_frame(img, tree, [[1, 0, 0], [0, 1, 0], [0, 0, 1]], CANVAS, CANVAS, None, size)
    return img.resize((px, px), Image.LANCZOS)

def main():
    src, out = sys.argv[1], sys.argv[2]
    px = int(sys.argv[3]) if len(sys.argv) > 3 else 200
    faces = run_lua(src)
    cols = 7
    rows = (len(faces) + cols - 1) // cols
    lab = 22
    sheet = Image.new("RGB", (cols * (px + 6), rows * (px + lab + 6)), (40, 40, 44))
    try:
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 15)
    except OSError:
        font = ImageFont.load_default()
    d = ImageDraw.Draw(sheet)
    for i, f in enumerate(faces):
        x, y = (i % cols) * (px + 6) + 3, (i // cols) * (px + lab + 6) + 3
        sheet.paste(render_face(f["f"], px), (x, y))
        d.text((x + 4, y + px + 2), f["name"], fill=(255, 255, 255), font=font)
    sheet.save(out)
    print("wrote", out, len(faces), "faces")

if __name__ == "__main__":
    main()
