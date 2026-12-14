#!/usr/bin/env python3
"""assemble.py jobs.json clipdir out.mp4 [--fps 30] [--skip 0.15] [--fallback video.mp4]
Each shot = its clip from --skip s in, exactly its duration (a short clip is slowed to fit, never looped), scaled/cropped
to 1080x1920, 30 fps; missing clips come from --fallback (the filmed take) at the same time. Concatenated, silent."""
import argparse, json, os, subprocess, tempfile
ap = argparse.ArgumentParser(); ap.add_argument("jobs"); ap.add_argument("clips"); ap.add_argument("out")
ap.add_argument("--fps", type=int, default=30); ap.add_argument("--skip", type=float, default=0.15); ap.add_argument("--fallback")
a = ap.parse_args(); jobs = json.load(open(a.jobs))["jobs"]; tmp = tempfile.mkdtemp(); parts = []; miss = []
VF = "scale=1080:1920:force_original_aspect_ratio=increase:flags=lanczos,crop=1080:1920,setsar=1"
for j in jobs:
    p = os.path.join(a.clips, j["id"] + ".mp4"); o = os.path.join(tmp, j["id"] + ".mp4")
    nf = round((j["start"] + j["dur"]) * a.fps) - round(j["start"] * a.fps)  # whole frames on the global grid: no drift
    dur = nf / a.fps
    if os.path.exists(p):
        have = float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", p], capture_output=True, text=True).stdout or 0)
        skip = min(a.skip, max(0, have - dur)); k = max(1.0, dur / max(0.05, have - skip))   # >1 = slow it down
        vf = f"trim=start={skip},setpts=(PTS-STARTPTS)*{k:.4f},{VF},fps={a.fps},tpad=stop_mode=clone:stop_duration=1,trim=end_frame={nf},setpts=PTS-STARTPTS"
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", p, "-vf", vf, "-an", "-c:v", "libx264", "-crf", "15", "-pix_fmt", "yuv420p", o], check=True)
    elif a.fallback:
        miss.append(j["id"])
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", f"{j['start']:.3f}", "-i", a.fallback, "-vf", f"{VF},fps={a.fps},tpad=stop_mode=clone:stop_duration=1,trim=end_frame={nf}", "-an",
                        "-c:v", "libx264", "-crf", "15", "-pix_fmt", "yuv420p", o], check=True)
    else:
        raise SystemExit(f"missing clip {j['id']} and no --fallback")
    parts.append(o)
lst = os.path.join(tmp, "list.txt"); open(lst, "w").write("".join(f"file '{p}'\n" for p in parts))
subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", lst, "-c", "copy", a.out], check=True)
print(f"[v3 assemble] {len(parts)} shots ({len(miss)} from the filmed take: {','.join(miss)}) -> {a.out}")
