#!/usr/bin/env python3
"""pose2r6.py: turn a phone video of someone acting a move into an R6 acting clip for the kit (kit/src/04_poses.lua CLIPS).

    python maker/ai/pose2r6.py MOVE.mp4 NAME [--model pose_landmarker_full.task] [--fps 12] [--from 0.5] [--to 2.0]
                                             [--loop] [--mirror] [--out clips_out]

Uses MediaPipe Pose Landmarker (Apache-2.0, CPU is fine) for 3D body points per frame, then works out the R6 joint
angles the kit uses (x = raise forward / chin up, y = turn, z = out; right out = +z, left out = -z; Waist x < 0 =
lean forward). R6 has no elbows or knees: each arm points shoulder -> wrist, each leg hip -> ankle.
Writes OUT/NAME.lua (a CLIPS entry to paste in) and OUT/NAME.json (all frames). Keys are smoothed, then thinned
to the frames where a joint changes direction or moves more than --thin rad, so the kit's weighted motion still
adds its stagger and settle between them.

Filming tips: whole body in frame, phone still and upright, side light, plain clothes, face the phone (or use
--mirror if the actor used the other hand). One move per clip, under 4 s. Model file (Google, official):
https://storage.googleapis.com/mediapipe-models/pose_landmarker/pose_landmarker_full/float16/latest/pose_landmarker_full.task
Check every new clip on the cast sheet and with kit/motioncheck.luau before using it in a part.
"""
from __future__ import annotations

import argparse
import json
import math
import os

import numpy as np

# MediaPipe pose landmark indices
NOSE, L_EAR, R_EAR, L_SH, R_SH, L_WR, R_WR, L_HIP, R_HIP, L_ANK, R_ANK = 0, 7, 8, 11, 12, 15, 16, 23, 24, 27, 28
JOINTS = ("Neck", "Waist", "RightShoulder", "LeftShoulder", "RightHip", "LeftHip")
LIMIT = {"x": (-1.2, 3.05), "z": (-1.4, 1.4), "y": (-0.9, 0.9)}


def unit(v: np.ndarray) -> np.ndarray:
    return v / (np.linalg.norm(v) + 1e-9)


def frame_angles(p: np.ndarray) -> dict[str, list[float]]:
    """p: 33x3 world landmarks, MediaPipe camera axes (x right in the image, y down, z away from... the camera).
    Returns joint -> [x, y, z] in the kit's R6 terms."""
    up_w = np.array([0.0, -1.0, 0.0])  # phone upright: world up = image up
    sh_mid, hip_mid = (p[L_SH] + p[R_SH]) / 2, (p[L_HIP] + p[R_HIP]) / 2
    # hips frame (lower body): R = actor's right, U = world up, F = actor's forward
    rh = unit(p[R_HIP] - p[L_HIP])
    rh = unit(rh - up_w * rh.dot(up_w))
    fh = unit(np.cross(up_w, rh))
    # torso frame (arms, head)
    u = unit(sh_mid - hip_mid)
    r = unit(p[R_SH] - p[L_SH])
    r = unit(r - u * r.dot(u))
    f = unit(np.cross(u, r))
    out: dict[str, list[float]] = {}
    # Waist: lean (forward = negative x, like the kit's creep) and twist of the shoulders over the hips
    lean = math.atan2(u.dot(fh), u.dot(up_w))
    twist = math.atan2(-r.dot(fh), r.dot(rh))
    out["Waist"] = [-lean, twist, 0.0]

    def limb(a: int, b: int, fr: tuple) -> list[float]:
        R, U, F = fr
        d = unit(p[b] - p[a])
        dr, du, df = d.dot(R), d.dot(U), d.dot(F)
        x = math.atan2(df, -du)  # 0 hanging, pi/2 forward level, pi straight up
        proj = math.hypot(df, du)
        if proj < 0.35:  # pointing almost straight out sideways: the raise is undefined, fade it to 0 (a T arm = z only)
            x *= proj / 0.35
        z = math.asin(max(-1.0, min(1.0, dr)))  # +R = toward the actor's right
        return [x, 0.0, z]

    rs, ls = limb(R_SH, R_WR, (r, u, f)), limb(L_SH, L_WR, (r, u, f))
    # an arm turned IN across a forward arm is a y turn on R6 (z in would push the hand into the body: kit rule)
    if rs[2] < -0.1 and rs[0] > 0.6:
        rs[1], rs[2] = min(0.9, -rs[2] * 1.2), 0.0
    if ls[2] > 0.1 and ls[0] > 0.6:
        ls[1], ls[2] = max(-0.9, -ls[2] * 1.2), 0.0
    out["RightShoulder"], out["LeftShoulder"] = rs, ls
    out["RightHip"] = limb(R_HIP, R_ANK, (rh, up_w, fh))
    out["LeftHip"] = limb(L_HIP, L_ANK, (rh, up_w, fh))
    # Neck: nose from the middle of the ears, in the torso frame. Facing level, the nose sits ~0.25 rad under the ears.
    n = unit(p[NOSE] - (p[L_EAR] + p[R_EAR]) / 2)
    out["Neck"] = [math.atan2(n.dot(u), n.dot(f)) + 0.25, math.atan2(n.dot(r), n.dot(f)), 0.0]
    for j in out:
        x, y, z = out[j]
        out[j] = [float(np.clip(x, *LIMIT["x"])), float(np.clip(y, *LIMIT["y"])), float(np.clip(z, *LIMIT["z"]))]
    return out


def mirror(a: dict[str, list[float]]) -> dict[str, list[float]]:
    sw = {"RightShoulder": "LeftShoulder", "LeftShoulder": "RightShoulder", "RightHip": "LeftHip", "LeftHip": "RightHip"}
    m = {}
    for j, (x, y, z) in a.items():
        m[sw.get(j, j)] = [x, -y, -z]
    return m


def track(video: str, model: str, t0: float, t1: float | None) -> tuple[list[float], list[np.ndarray]]:
    import cv2
    import mediapipe as mp
    from mediapipe.tasks.python import BaseOptions, vision

    opts = vision.PoseLandmarkerOptions(base_options=BaseOptions(model_asset_path=model),
                                        running_mode=vision.RunningMode.VIDEO, num_poses=1)
    cap = cv2.VideoCapture(video)
    fps = cap.get(cv2.CAP_PROP_FPS) or 30.0
    times, frames, i = [], [], 0
    with vision.PoseLandmarker.create_from_options(opts) as lm:
        while True:
            ok, img = cap.read()
            if not ok:
                break
            t = i / fps
            i += 1
            if t < t0 or (t1 is not None and t > t1):
                continue
            res = lm.detect_for_video(mp.Image(image_format=mp.ImageFormat.SRGB, data=cv2.cvtColor(img, cv2.COLOR_BGR2RGB)), int(t * 1000))
            if res.pose_world_landmarks:
                frames.append(np.array([[q.x, q.y, q.z] for q in res.pose_world_landmarks[0]]))
                times.append(t - t0)
    return times, frames


def smooth(a: np.ndarray, k: int) -> np.ndarray:
    if k <= 1 or len(a) < k:
        return a
    pad = np.pad(a, ((k // 2, k // 2), (0, 0)), mode="edge")
    w = np.hanning(k + 2)[1:-1]
    w /= w.sum()
    return np.stack([np.convolve(pad[:, c], w, mode="valid") for c in range(a.shape[1])], axis=1)


def thin(ts: np.ndarray, vals: np.ndarray, tol: float) -> list[int]:
    """Keep first/last, and any frame where straight-line interpolation between kept keys misses by > tol."""
    keep = [0, len(ts) - 1]

    def split(i0: int, i1: int) -> None:
        if i1 - i0 < 2:
            return
        u = (ts[i0 + 1:i1] - ts[i0]) / (ts[i1] - ts[i0])
        lin = vals[i0] + u[:, None] * (vals[i1] - vals[i0])
        err = np.abs(vals[i0 + 1:i1] - lin).max(axis=1)
        k = int(np.argmax(err))
        if err[k] > tol:
            m = i0 + 1 + k
            keep.append(m)
            split(i0, m)
            split(m, i1)

    split(0, len(ts) - 1)
    return sorted(set(keep))


def lua_num(v: float) -> str:
    s = f"{v:.2f}".rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("video")
    ap.add_argument("name")
    ap.add_argument("--model", default=os.environ.get("POSE_MODEL", r"C:\Dev\ai\models\pose_landmarker_full.task"))
    ap.add_argument("--fps", type=float, default=12.0, help="sample rate before thinning")
    ap.add_argument("--from", dest="t0", type=float, default=0.0)
    ap.add_argument("--to", dest="t1", type=float)
    ap.add_argument("--loop", action="store_true")
    ap.add_argument("--mirror", action="store_true")
    ap.add_argument("--thin", type=float, default=0.12, help="rad: how far a key may be from the line through its neighbours")
    ap.add_argument("--joints", default=",".join(JOINTS), help="only these joints go in the clip (e.g. arms only)")
    ap.add_argument("--out", default="clips_out")
    a = ap.parse_args()

    times, frames = track(a.video, a.model, a.t0, a.t1)
    if len(frames) < 3:
        raise SystemExit("[ReelPose] fewer than 3 frames with a body found: check the video and the model path")
    step = 1.0 / a.fps
    grid = np.arange(0.0, times[-1] + 1e-6, step)
    angs = [mirror(frame_angles(f)) if a.mirror else frame_angles(f) for f in frames]
    joints = [j for j in a.joints.split(",") if j in JOINTS]
    cols = np.array([[v for j in joints for v in ang[j]] for ang in angs])
    cols = np.stack([np.interp(grid, times, cols[:, c]) for c in range(cols.shape[1])], axis=1)
    cols = smooth(cols, 3)
    keep = thin(grid, cols, a.thin)
    os.makedirs(a.out, exist_ok=True)
    keys = []
    for i in keep:
        pose = {j: [float(cols[i, 3 * n + c]) for c in range(3)] for n, j in enumerate(joints)}
        keys.append({"t": round(float(grid[i]), 3), "pose": pose})
    dur = round(float(grid[-1]), 3)
    json.dump({"name": a.name, "dur": dur, "loop": a.loop, "source": os.path.basename(a.video),
               "frames": [{"t": round(float(t), 3), "pose": frame_angles(f)} for t, f in zip(times, frames)], "keys": keys},
              open(os.path.join(a.out, a.name + ".json"), "w"), indent=1)
    lines = [f"\t-- {a.name}: from {os.path.basename(a.video)} (maker/ai/pose2r6.py); check on the cast sheet + motioncheck",
             f"\t{a.name} = {{ dur = {lua_num(dur)},{' loop = true,' if a.loop else ''} keys = {{"]
    for k in keys:
        body = ", ".join(f"{j} = {{ {', '.join(lua_num(v) for v in k['pose'][j])} }}" for j in joints)
        lines.append(f"\t\t{{ {lua_num(k['t'])}, {{ {body} }} }},")
    lines.append("\t} },")
    open(os.path.join(a.out, a.name + ".lua"), "w").write("\n".join(lines) + "\n")
    print(f"[ReelPose] {len(frames)} frames with a body, {len(keys)} keys over {dur}s -> {a.out}/{a.name}.lua")


if __name__ == "__main__":
    main()
