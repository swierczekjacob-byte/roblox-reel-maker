#!/usr/bin/env python3
"""Burn reference-style captions: one word at a time, ALL CAPS, heavy sans, white with a dark stroke, centre at
~53% height, key words in colour (names, numbers, one-word lines, words ending in ! or ?).

  python3 maker/captions.py video.mp4 words.json out.mp4 [--font /path/Inter-Black.otf] [--audio soundtrack.wav]

words.json is voice.py's file ({words: [{w, s, e}]}). Each word stays up until the next word starts (or 0.6 s
after its own end at the end), like the reference reels.
"""
import argparse
import json
import os
import re
import subprocess
import tempfile

COLOURS = ["&H005AE678&", "&H00C878FF&", "&H003CDCFF&", "&H005050FF&"]  # ASS BGR: green, pink, yellow, red
NUM = re.compile(r"^(\d+|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|twenty|thirty|forty|"
                 r"fifty|hundred|thousand|thirty-eight|w\.m\.)$", re.I)


def is_key(word: str, prev: str, nxt: str, names: set) -> bool:
    bare = re.sub(r"[^\w.\-']", "", word)
    low = bare.lower().strip(".")
    if NUM.match(low) or NUM.match(bare.lower()):
        return True
    if low in names:
        return True
    if word.endswith("!") or word.endswith("?"):
        return True
    # a one-word line: previous word ended a sentence and this one does too
    if (prev == "" or prev[-1] in ".!?") and word[-1:] in ".!?":
        return True
    return False


def ts(t: float) -> str:
    t = max(0.0, t)
    h = int(t // 3600)
    m = int(t % 3600 // 60)
    s = t % 60
    return f"{h}:{m:02d}:{s:05.2f}"


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("video")
    ap.add_argument("words")
    ap.add_argument("out")
    ap.add_argument("--font", default="/usr/share/fonts/opentype/inter/Inter-Black.otf")
    ap.add_argument("--audio", default=None)
    ap.add_argument("--y", type=float, default=0.64, help="caption centre, fraction of height (0.64 keeps it on the chest, off faces)")
    ap.add_argument("--names", default="gus,wyn,wyn's,mayor,last,skip,skip.")
    ap.add_argument("--shots", help="shots.json, for --place")
    ap.add_argument("--place", default="", help="per-shot caption height, e.g. s42=0.86,s58=0.8 (needs --shots)")
    ap.add_argument("--style", default="word", choices=["word", "chunk"],
                    help="chunk = @polyversesim style: 2-3 words at a time, white + black outline, ONE keyword yellow")
    a = ap.parse_args()
    place = []
    if a.place and a.shots:
        sd = json.load(open(a.shots))
        sl = sd["shots"] if isinstance(sd, dict) else sd
        want = dict(kv.split("=") for kv in a.place.split(","))
        place = [(x["s"], x["e"], float(want[x["id"]])) for x in sl if x["id"] in want]
    words = json.load(open(a.words))["words"]
    names = set(x.strip() for x in a.names.lower().split(","))
    probe = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
                            "stream=width,height", "-of", "csv=p=0", a.video], capture_output=True, text=True)
    W, H = (int(x) for x in probe.stdout.strip().split(","))
    size = round(H * 0.052)
    if a.style == "chunk":
        size = round(H * 0.047)
    family = os.path.splitext(os.path.basename(a.font))[0]
    lines = [
        "[Script Info]", "ScriptType: v4.00+", f"PlayResX: {W}", f"PlayResY: {H}", "WrapStyle: 2", "",
        "[V4+ Styles]",
        "Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, "
        "Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, "
        "MarginR, MarginV, Encoding",
        f"Style: Cap,Inter Black,{size},&H00FFFFFF,&H00FFFFFF,&H00141414,&H64000000,-1,0,0,0,100,100,0,0,1,"
        f"{max(3, size // 11)},{max(1, size // 30)},5,40,40,0,1",
        "", "[Events]", "Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text",
    ]
    ci = 0
    y = round(H * a.y)
    if a.style == "chunk":
        # groups of up to 3 words (max ~16 letters), broken after . ! ? , : so a group never runs across a sentence
        groups, cur = [], []
        for i, w in enumerate(words):
            cur.append(i)
            txt = " ".join(words[j]["w"] for j in cur)
            if len(cur) == 3 or w["w"][-1:] in ".!?,:" or len(txt) >= 14:
                groups.append(cur); cur = []
        if cur:
            groups.append(cur)
        yellow = "{\\c&H0040D8FF&}"
        for gi, g in enumerate(groups):
            start = words[g[0]]["s"]
            end = words[groups[gi + 1][0]]["s"] if gi + 1 < len(groups) else words[g[-1]]["e"] + 0.6
            keyed = False
            parts = []
            for j in g:
                word = words[j]["w"]
                k = (not keyed) and is_key(word, words[j - 1]["w"] if j else "", "", names)
                keyed = keyed or k
                parts.append((yellow if k else "") + word.upper() + ("{\\c&H00FFFFFF&}" if k else ""))
            pop = "{\\fscx110\\fscy110\\t(0,90,\\fscx100\\fscy100)}"
            yy = next((round(H * py) for (ps, pe, py) in place if ps <= start < pe), y)
            lines.append(f"Dialogue: 0,{ts(start)},{ts(end)},Cap,,0,0,0,,{{\\pos({W // 2},{yy})}}{pop}" + " ".join(parts))
        words_iter = []
    else:
        words_iter = list(enumerate(words))
    for i, w in words_iter:
        word = w["w"]
        prev = words[i - 1]["w"] if i > 0 else ""
        nxt = words[i + 1]["w"] if i + 1 < len(words) else ""
        start = w["s"]
        end = words[i + 1]["s"] if i + 1 < len(words) else w["e"] + 0.6
        text = word.upper()
        colour = ""
        if is_key(word, prev, nxt, names):
            colour = "{\\c" + COLOURS[ci % len(COLOURS)] + "}"
            ci += 1
        # quick pop-in like the reference (105% -> 100% in 80 ms)
        pop = "{\\fscx108\\fscy108\\t(0,80,\\fscx100\\fscy100)}"
        yy = next((round(H * py) for (ps, pe, py) in place if ps <= start < pe), y)
        lines.append(f"Dialogue: 0,{ts(start)},{ts(end)},Cap,,0,0,0,,{{\\pos({W // 2},{yy})}}{pop}{colour}{text}")
    with tempfile.NamedTemporaryFile("w", suffix=".ass", delete=False) as f:
        f.write("\n".join(lines) + "\n")
        ass = f.name
    fontdir = os.path.dirname(a.font)
    cmd = ["ffmpeg", "-v", "error", "-y", "-i", a.video]
    if a.audio:
        cmd += ["-i", a.audio]
    cmd += ["-vf", f"ass={ass}:fontsdir={fontdir}", "-c:v", "libx264", "-crf", "16", "-preset", "medium",
            "-pix_fmt", "yuv420p"]
    if a.audio:
        cmd += ["-map", "0:v", "-map", "1:a", "-c:a", "aac", "-b:a", "192k", "-af", "apad", "-shortest"]
    else:
        cmd += ["-c:a", "copy"]
    cmd.append(a.out)
    subprocess.run(cmd, check=True)
    keys = sum(1 for i, w in enumerate(words) if is_key(w["w"], words[i - 1]["w"] if i else "", "", names))
    print(f"[ReelCaptions] {len(words)} words, {keys} in colour -> {a.out}")


if __name__ == "__main__":
    main()
