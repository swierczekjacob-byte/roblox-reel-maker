# Engine v3: still per shot -> local image-to-video -> cut (Dec 14)

The OpenArt / Flashloop method, free and on our own hardware. The Studio kit still decides WHAT is on screen (our cast,
our sets, our framing, consistent every shot); a local image-to-video model (Wan 2.2 I2V in ComfyUI on HomePC) makes it MOVE.

1. Film or still the part as now (kit). `stills.py` pulls one clean frame per shot (shot start + 0.2 s) -> stills/<id>.png
2. `plan.py <part>` writes jobs.json: per shot the still, frame count (shot length at 16 fps + margin, 17..81, 4n+1),
   seed, size, and a MOTION PROMPT (games/<game>/parts/<part>.motion.json, written per part like the shot file; falls back
   to the shot note). One style line goes in front of every prompt.
3. HomePC: `comfy_batch.py jobs.json workflow_api.json outdir` drives ComfyUI's HTTP API (127.0.0.1:8188): uploads each
   still, fills the workflow's placeholders (__IMAGE__ __PROMPT__ __NEG__ __FRAMES__ __SEED__ __W__ __H__), queues it,
   waits, saves out/<id>.mp4. Resumable (skips done ids). The workflow is the official Wan 2.2 I2V template exported with
   "Save (API)" and the placeholders typed into its fields.
4. (HomePC) RIFE x2 + Real-ESRGAN on the clips if the GPU has time; else the cloud upscales with lanczos.
5. Cloud: `assemble.py jobs.json clipdir out.mp4` times every clip to its shot exactly (uses the first N frames; a short
   clip is slowed, never looped), scales to 1080x1920 30 fps, concatenates. Then sound.py, finish.py, captions.py as v2.
