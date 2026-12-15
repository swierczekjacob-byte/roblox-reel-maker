# Handoff

**Last:** Claude, Dec 15 2026. **Next:** Gemini (agy) takes direction + review; Claude keeps the engine.
Reels are PAUSED until Jacob says go.

## Gemini's first jobs
1. Read SPEC.md (shot grammar, numbers) and this file. Review the delivered Skip a Rock cuts (below) against the
   style target and write `docs/reviews/skip-a-rock/part1-v2-final-2026-12-15.md` as a baseline for what our engine
   output scores.
2. **Veo test:** check whether Veo on Jacob's Google plan can make shots (image-to-video from a Studio still, 9:16,
   4-6 s, keeps the Roblox avatar look and face). Use the same stills as the Wan test
   (`/mnt/project-files/skip-a-rock/reels/v3/part1/` stills; Wan results `ai-video-test-*.mp4`,
   `ai-video-test-results.md`). Compare on avatar fidelity, motion sense, faces, artefacts, speed, cost/quota.
   Write `docs/reviews/veo-vs-wan-2026-12-15.md` with a pick.
3. Draft direction for the first **anime-dungeon** reel in `docs/direction/anime-dungeon/` (concept, hook, script,
   shot list). Game state: anime-dungeon repo docs/design.md and docs/STATE.md.

## State (engine)
- `main`: kit v2 + maker + Part 1 v2 work (PR 1 merged) + CI (PR 3, 4).
- `engine-v3` (NOT merged): `maker/v3` stills -> Wan 2.2 14B I2V + lightx2v 4-step in ComfyUI on HomePC -> assemble.
  Test winner: ~245 s/clip at 384x672 49f, keeps avatar, real face acting; 5B model melts.
- `engine-p7` (faf56e2, NOT merged): motion-everywhere pass.
- `part1-v2`: old active reel line, merged to main.
- v3 Part 1 Wan render PAUSED at 27/65 clips on HomePC (comfy_batch resumes; jobs.json + stills in
  `skip-a-rock/reels/v3/part1/` in the project files; clips not uploaded yet).

## Delivered (project files, `skip-a-rock/reels/`)
- Part 1 remake `part1/v2-final/part1-v2.mp4` (posted version path); Part 2 `part2/part2-final.mp4` (held;
  v2-refilm voice/script ready, never filmed).

## Review history (scores vs references at 9-9.5)
- Best-of cuts plateaued at **~6-6.5/10** (Part 1 engine cut 6.5). Area scores best1: hook 5, framing 5.5,
  staging 6.5, faces 7, sets 7.5, captions 8, sound 8, pace 9.
- Systemic caps: R6 block arms wider than the 9:16 crop; pose-to-pose tweens without weight; flat light; mostly
  eye-level mediums; arms-out idle reactions; black night skies; captions over faces; held props upside down.
- Jacob found the 1.4x voice too fast: use ~1.25x.

## Style target
- Original ref: @stickman.deadzone / @tsumazi reels: cuts ~1 s (median 1.0, p25 0.73, p75 1.23), framing mix
  MED 35% OTS 15% CU 15% TWO 10% WIDE 10% INSERT 10%, real detailed maps, warm light, expressive anime faces,
  characters always doing something, fast male TTS.
- Since Dec 14 (Jacob): Flashloop/OpenArt-like look (constant motion, moving camera), built into our own engine, on
  par with paid tools; AI look is fine.
- Marketing rules: emotional 2-3 word hook text on a big face in frame 1; word captions 2-3 words, white + black
  outline, one yellow keyword, lower middle, clear of bottom 20% / right 15% / top 8%; red "PART n" badge top-right;
  end strip over live action last ~2.5 s (loops, no fade); post text first line = searchable hook.

## Open items
- Kit nits: held page/map props hang upside down; billboard props render blank.
- Decide Veo vs Wan (Gemini's test), then Claude wires the winner into `maker/v3`.
