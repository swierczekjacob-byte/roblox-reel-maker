#!/usr/bin/env python3
"""sfx_lib.py: build a library of real-sounding effects with Stable Audio (Stability AI Community License: free for
commercial use under $1M a year revenue), run on HomePC. sound.py then plays these instead of its synths.

    python maker/ai/sfx_lib.py LIBDIR [--kinds whoosh,splat,...] [--takes 4] [--model stabilityai/stable-audio-open-small]
                                      [--device xpu|cpu] [--steps 8]
    python maker/ai/sfx_lib.py LIBDIR --sa3 C:/Dev/ai/scripts/sa3_sfx.py [--python C:/Dev/ai/venv-sfx/Scripts/python.exe]

--sa3 uses Stable Audio 3 Small SFX (the newer effects model) through HomePC's tested script
(`sa3_sfx.py "prompt" SECONDS out.wav xpu`), then trims each take the same way.

Writes LIBDIR/<kind>/<n>.wav (48 kHz mono, silence trimmed, faded). Use it with
    python3 maker/sound.py voice.wav cues.json out.wav --sfx-lib LIBDIR
A kind with no folder (or an empty one) stays synthesized. Listen before keeping a take: delete the bad ones.
PROMPTS below are ours; add a kind by adding a prompt (it must also be a kind sound.py knows).
"""
from __future__ import annotations

import argparse
import os
import sys

PROMPTS = {
    "whoosh": "fast air whoosh swish past the microphone, clean, no music",
    "riser": "short cinematic riser building tension, rising noise, ends abruptly",
    "boom": "deep cinematic boom impact with short rumble tail",
    "thud": "soft heavy thud of a body landing on a wooden dock",
    "bonk": "cartoon bonk, hollow knock on a head, comedic",
    "stomp": "single heavy footstep stomp on wood planks",
    "splat": "wet splat of mud hitting the ground",
    "pop": "small bubble pop, short, bright",
    "boing": "cartoon spring boing, comedic",
    "poof": "magic puff of smoke poof, soft",
    "ding": "bright small bell ding, single hit",
    "sparkle": "magical sparkle chime shimmer, short",
    "zip": "quick zipper zip sound, cartoon fast",
    "squeak": "rubber toy squeak, single",
    "click": "single mouse click, crisp",
    "tick": "single clock tick",
    "gulp": "cartoon nervous gulp swallow",
    "impact": "punchy hit impact, layered thump and crack",
    "splash": "small stone splash in a calm lake, single plop",
    "skip": "flat stone skipping across lake water, three quick light taps on the surface",
    "crowd": "small crowd of kids cheering outdoors, short burst",
}
SECONDS = 4.0


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("libdir")
    ap.add_argument("--kinds", default=",".join(PROMPTS))
    ap.add_argument("--takes", type=int, default=4)
    ap.add_argument("--model", default="stabilityai/stable-audio-open-small")
    ap.add_argument("--device")
    ap.add_argument("--steps", type=int, default=8, help="8 for the small models, ~100 for stable-audio-open-1.0")
    ap.add_argument("--seconds", type=float, default=SECONDS)
    ap.add_argument("--sa3", help="path to HomePC's sa3_sfx.py: use Stable Audio 3 Small SFX instead")
    ap.add_argument("--python", default=sys.executable, help="python of the venv that runs --sa3")
    a = ap.parse_args()

    import numpy as np
    import soundfile as sf

    def save(y, sr: int, kind: str, n: int) -> None:
        y = np.asarray(y, dtype="float64")
        y = y.mean(axis=1) if y.ndim == 2 else y
        y = y[: int(a.seconds * sr)]
        env = np.abs(y)
        keep = np.where(env > env.max() * 0.02)[0]
        if len(keep) == 0:
            return
        y = y[max(0, keep[0] - int(0.005 * sr)): keep[-1] + int(0.05 * sr)]
        y = np.interp(np.linspace(0, len(y) - 1, int(len(y) * 48000 / sr)), np.arange(len(y)), y)
        f = min(len(y) // 4, 480)
        y[-f:] *= np.linspace(1, 0, f)
        y = y / (np.abs(y).max() + 1e-9) * 0.7
        path = os.path.join(a.libdir, kind, f"{n + 1}.wav")
        sf.write(path, y.astype("float32"), 48000, subtype="PCM_16")
        print(f"[ReelSFX] {path} {len(y) / 48000:.2f}s")

    kinds = [k.strip() for k in a.kinds.split(",") if k.strip()]
    if a.sa3:
        import subprocess
        import tempfile

        tmp = tempfile.mkdtemp(prefix="sa3_")
        for kind in kinds:
            if kind not in PROMPTS:
                print(f"[ReelSFX] no prompt for {kind}, skipped")
                continue
            os.makedirs(os.path.join(a.libdir, kind), exist_ok=True)
            for n in range(a.takes):
                raw = os.path.join(tmp, f"{kind}_{n}.wav")
                subprocess.run([a.python, a.sa3, PROMPTS[kind], str(a.seconds), raw, a.device or "xpu"], check=True)
                y, sr = sf.read(raw)
                save(y, sr, kind, n)
        return

    import torch
    from stable_audio_tools import get_pretrained_model
    from stable_audio_tools.inference.generation import generate_diffusion_cond

    device = a.device or ("xpu" if hasattr(torch, "xpu") and torch.xpu.is_available() else "cpu")
    model, cfg = get_pretrained_model(a.model)
    model = model.to(device)
    sr, size = cfg["sample_rate"], cfg["sample_size"]
    small = "small" in a.model
    for kind in kinds:
        if kind not in PROMPTS:
            print(f"[ReelSFX] no prompt for {kind}, skipped")
            continue
        os.makedirs(os.path.join(a.libdir, kind), exist_ok=True)
        for n in range(a.takes):
            seed = 1000 * n + len(kind)  # an explicit seed: the default -1 overflows int32 on Windows
            cond = [{"prompt": PROMPTS[kind], "seconds_start": 0, "seconds_total": a.seconds}]
            extra = {"sampler_type": "pingpong", "cfg_scale": 1.0} if small else {"cfg_scale": 7}
            out = generate_diffusion_cond(model, steps=a.steps, conditioning=cond, sample_size=size, device=device,
                                          seed=seed, **extra)
            save(out[0].float().cpu().numpy().T, sr, kind, n)


if __name__ == "__main__":
    main()
