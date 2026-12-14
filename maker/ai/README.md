# maker/ai: local AI tools (HomePC only)

Free, open, commercial-use models that run on HomePC's Intel Arc B580 (or its CPU). Everything else in `maker/`
runs on a plain cloud CPU; these need the PC. Research + licences: project files
`tools-research/local-ai-tools.md` (Dec 14). Installed under `C:\Dev\ai` (models and venvs never go in this repo).

| Tool | Script | Venv / binary | Licence |
| --- | --- | --- | --- |
| Expressive voice (Chatterbox Turbo / classic) | `tts.py SCRIPT.txt OUT [--ref clip.wav]` -> `take.wav` -> `maker/voice.py` | `C:\Dev\ai\venv-chatterbox` | MIT (inaudible PerTh watermark) |
| Real effects library (Stable Audio) | `sfx_lib.py LIBDIR [--sa3 C:/Dev/ai/scripts/sa3_sfx.py]` -> `maker/sound.py ... --sfx-lib LIBDIR` | `C:\Dev\ai\venv-sfx` | Stability Community (free < $1M/yr) |
| Frame interpolation (RIFE) | `interp.py IN.mp4 OUT.mp4 [--x 2]` | `C:\Dev\ai\bin\rife-ncnn-vulkan` | MIT |
| Upscale stills (Real-ESRGAN) | `upscale.py IN OUT [--width 1920]` | `C:\Dev\ai\bin\realesrgan` | BSD-3 |
| Acted move -> R6 clip (MediaPipe) | `pose2r6.py MOVE.mp4 name` -> paste `clips_out/name.lua` into CLIPS | `C:\Dev\ai\venv-mocap` + `pose_landmarker_full.task` | Apache-2.0 |
| Music (ACE-Step 1.5) | `C:\Dev\ai\scripts\ace_music.py "caption" SECONDS BPM OUTDIR xpu` (needs ~7.5 GB VRAM: never beside ComfyUI) | `ACE-Step-1.5\venv_xpu` | MIT |

Rules
- Voice: `--ref` is only ever our house voice (a Kokoro take) or Jacob's own recording. Never clone anyone else.
- `[laugh]`-style tags live in the TTS script only; `tts.py` writes `script_clean.txt` for `voice.py`'s word match.
- Torch on Arc: wheels from `https://download.pytorch.org/whl/xpu`, `device="xpu"`; if a package pulls a CUDA/CPU
  torch, reinstall it with `--no-deps`.
- GPU runs wait while a Studio lane is filming (they share the card).
- `sound.py --sfx-lib`: a kind with takes in `LIBDIR/<kind>/` plays a take (picked by the cue's seed; its loudest
  10 ms lands on the cue time) at the same level rules as the synth; kinds without takes stay synthesized. Extra
  lib-only kinds: `splash`, `skip`, `crowd`.
- `pose2r6.py` output is a first draft: check it on the cast sheet and with `kit/motioncheck.luau` like any clip.

Checked on HomePC (Dec 14): Chatterbox Turbo on xpu 5.6 s of speech in 16.5 s (+10 s load); Stable Audio 3 Small SFX 4 s
in 4.4 s; RIFE a 1080x1920 in-between in 16 s; MediaPipe runs on CPU only. Chatterbox must load on the CPU and move to
xpu (tts.py does it); torchaudio.save needs TorchCodec on Windows, so tts.py writes with soundfile; Stable Audio needs
an explicit seed on Windows. HomePC's own runner scripts and notes: `C:\Dev\ai\README.md`.
GPU etiquette: one big model at a time. Hold `C:\Dev\ai\gpu_busy.lock` while generating; never run while a lane is in
Play or ComfyUI has a queue.
