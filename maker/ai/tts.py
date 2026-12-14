#!/usr/bin/env python3
"""tts.py: an expressive narrator take with Chatterbox (Resemble AI, MIT), run on HomePC (Intel Arc: device xpu).

    python maker/ai/tts.py SCRIPT.txt OUTDIR [--ref voice_ref.wav] [--model turbo|classic] [--exaggeration 0.6]
                                          [--device xpu|cpu] [--seed 1]

Writes OUTDIR/take.wav (24 kHz mono, one sentence after another with a short gap) and OUTDIR/script_clean.txt
(the script with the [laugh]/[chuckle]/... tags taken out). Then, as for any take:
    python3 maker/voice.py OUTDIR/take.wav OUTDIR/script_clean.txt OUTDIR   (speed-up, pause trim, word times)

Script: one sentence or more per line; lines starting with # are notes. Turbo reads tags inline:
[laugh] [chuckle] [sigh] [gasp] [cough] ... The classic model ignores tags but has --exaggeration (0.25 calm ..
1.0+ wild; 0.5 default); pair a high exaggeration with --cfg 0.3 so it doesn't rush.

--ref: the voice to speak in, a clean ~10 s clip. RULE (Jacob): only our own house voice (a Kokoro take) or
Jacob's own recording. Never anyone else's voice. Without --ref the model's built-in voice is used.
Every clip carries Resemble's inaudible PerTh watermark.
"""
from __future__ import annotations

import argparse
import os
import re
import sys

TAG = re.compile(r"\[[a-z _-]+\]", re.I)


def sentences(path: str) -> list[str]:
    lines = [ln.strip() for ln in open(path, encoding="utf-8").read().splitlines()]
    text = " ".join(ln for ln in lines if ln and not ln.startswith("#"))
    return [s.strip() for s in re.split(r"(?<=[.!?])\s+", text) if s.strip()]


def pick_device(want: str | None) -> str:
    import torch

    if want:
        return want
    if hasattr(torch, "xpu") and torch.xpu.is_available():
        return "xpu"
    return "cuda" if torch.cuda.is_available() else "cpu"


def load(model: str, device: str):
    """Load on the CPU, then move the parts: from_pretrained(device="xpu") fails on Arc ("Attempting to deserialize
    object on a CUDA device"; HomePC check Dec 14)."""
    if model == "turbo":
        from chatterbox.tts_turbo import ChatterboxTurboTTS as Model
    else:
        from chatterbox.tts import ChatterboxTTS as Model
    m = Model.from_pretrained(device="cpu")
    if device != "cpu":
        for part in ("t3", "s3gen", "ve", "conds"):
            if getattr(m, part, None) is not None:
                setattr(m, part, getattr(m, part).to(device))
        m.device = device
    return m


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("script")
    ap.add_argument("outdir")
    ap.add_argument("--ref", help="voice reference clip (house voice or Jacob only)")
    ap.add_argument("--model", choices=["turbo", "classic"], default="turbo")
    ap.add_argument("--exaggeration", type=float, default=0.6, help="classic model only")
    ap.add_argument("--cfg", type=float, default=0.4, help="classic model only")
    ap.add_argument("--gap", type=float, default=0.3, help="silence between sentences (voice.py trims it)")
    ap.add_argument("--device")
    ap.add_argument("--seed", type=int, default=1)
    a = ap.parse_args()

    import soundfile as sf
    import torch

    sents = sentences(a.script)
    if not sents:
        sys.exit("[ReelTTS] the script is empty")
    os.makedirs(a.outdir, exist_ok=True)
    device = pick_device(a.device)
    torch.manual_seed(a.seed)
    model = load(a.model, device)
    print(f"[ReelTTS] {a.model} on {device}, {len(sents)} sentences")
    parts = []
    gap = torch.zeros(1, int(a.gap * model.sr))
    for i, s in enumerate(sents):
        text = s if a.model == "turbo" else TAG.sub("", s).strip()
        kw = {"audio_prompt_path": a.ref} if a.ref else {}
        if a.model == "classic":
            kw.update(exaggeration=a.exaggeration, cfg_weight=a.cfg)
        wav = model.generate(text, **kw).detach().cpu().float()
        if wav.dim() == 1:
            wav = wav.unsqueeze(0)
        parts += [wav, gap]
        print(f"[ReelTTS] {i + 1}/{len(sents)} {wav.shape[-1] / model.sr:.2f}s  {text[:60]}")
    # torchaudio.save needs TorchCodec on Windows: write with soundfile
    sf.write(os.path.join(a.outdir, "take.wav"), torch.cat(parts, dim=-1).squeeze(0).numpy(), model.sr)
    clean = " ".join(re.sub(r"\s+", " ", TAG.sub("", s)).strip() for s in sents)
    open(os.path.join(a.outdir, "script_clean.txt"), "w", encoding="utf-8").write(clean + "\n")
    print(f"[ReelTTS] wrote {a.outdir}/take.wav and script_clean.txt; next: maker/voice.py")


if __name__ == "__main__":
    main()
