#!/usr/bin/env python3
"""Reel maker: drop a re-filmed range into the full video, frame-exact, keeping the full video's audio.

  python3 maker/splice.py FULL.mp4 OUT.mp4 FIX.mp4@START [FIX2.mp4@START2 ...]

Use it only when no timing changed (same cuts, same length, same soundtrack). START is the range's start
in seconds on the full video's timeline and must sit on a shot cut; the fix must end on one too. The fix is
laid over the full video from START for its own length. Fails if the frame count changes.
"""
import subprocess
import sys


def probe(path: str, entry: str) -> str:
    return subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-count_packets", "-show_entries", entry,
                           "-of", "csv=p=0", path], capture_output=True, text=True, check=True).stdout.strip().split(",")[0]


def main() -> None:
    if len(sys.argv) < 4:
        sys.exit(__doc__)
    full, out, fixes = sys.argv[1], sys.argv[2], []
    for a in sys.argv[3:]:
        path, _, start = a.rpartition("@")
        if not path:
            sys.exit(f"[ReelSplice] write each fix as FILE@START, got {a!r}")
        fixes.append((path, float(start)))
    w, h = probe(full, "stream=width"), probe(full, "stream=height")
    has_audio = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "a", "-show_entries", "stream=index", "-of", "csv=p=0", full],
                               capture_output=True, text=True).stdout.strip() != ""
    cmd = ["ffmpeg", "-v", "error", "-y", "-i", full]
    chain, cur = [], "0:v"
    for i, (path, start) in enumerate(fixes, 1):
        cmd += ["-i", path]
        chain.append(f"[{i}:v]scale={w}:{h},setpts=PTS-STARTPTS+round({start}*FRAME_RATE)/FRAME_RATE/TB[f{i}]")
        chain.append(f"[{cur}][f{i}]overlay=eof_action=pass[v{i}]")
        cur = f"v{i}"
    cmd += ["-filter_complex", ";".join(chain), "-map", f"[{cur}]"]
    if has_audio:
        cmd += ["-map", "0:a", "-c:a", "copy"]
    cmd += ["-c:v", "libx264", "-crf", "14", "-preset", "fast", "-pix_fmt", "yuv420p", "-movflags", "+faststart", out]
    subprocess.run(cmd, check=True)
    a, b = probe(full, "stream=nb_read_packets"), probe(out, "stream=nb_read_packets")
    if a != b:
        sys.exit(f"[ReelSplice] frame count changed: {a} -> {b}. Do not use {out}")
    print(f"[ReelSplice] {out}: {len(fixes)} range(s) spliced, {b} frames, audio kept")


if __name__ == "__main__":
    main()
