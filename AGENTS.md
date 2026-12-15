# Agent guide (Gemini / Antigravity agy, any agent)

Read first: **CLAUDE.md** (project rules; they apply to every agent), then **docs/HANDOFF.md** (state, branches,
what is next). Owner: Jacob. Audience: kids.

## Roles (Jacob, Dec 15 2026)
- **Gemini = reel DIRECTOR and REVIEWER.** Watches whole videos with sound, scores cuts against reference reels,
  writes scripts, shot lists, timing and style notes.
- **Claude = ENGINE.** Owns `kit/`, `maker/`, `games/*/` code, the Studio filming kit and the pipeline; builds from
  Gemini's files.
- **Gemini never edits engine code** (`kit/`, `maker/`, `games/`, `.github/`). Gemini writes only:
  - `docs/direction/<game>/<part>-<topic>.md`: scripts, shot lists (shot id, seconds, framing, action, camera move,
    caption words), style notes, prompts for AI video shots.
  - `docs/reviews/<game>/<part>-<cut>-<date>.md`: video reviews. Score each cut 0-10 vs the named references, per
    area (hook, framing, staging, faces, motion, sets, captions, sound, pace), list shots to redo by shot id with the
    fix, and say what is a systemic engine cap vs a one-shot fix.
  - `docs/HANDOFF.md` when it stops.
- Hand-off is by file: Gemini commits a direction or review doc (small PR, merge when CI is green), then tells Jacob;
  Claude builds from it and links the doc in its PR.

## Standing rules for reels
- Reels are for the new **anime-dungeon** game going forward (repo swierczekjacob-byte/anime-dungeon), unless Jacob
  says otherwise. Skip a Rock Parts 1-2 are history and reference only.
- Reels Jacob shares are for the **advice they say** (design, marketing, tools), NOT engine or style references,
  unless he says so.
- No paid reel tools and nothing copied from them; no voice cloning except Jacob's own recording. AI video from tools
  on Jacob's existing plans (Veo on his Google plan, Wan 2.2 on HomePC) is fine; looking AI-made is fine.
- Visual work (filming, AI renders) only on HomePC; one GPU job at a time (`C:\Dev\ai\gpu_busy.lock`), no Studio
  open during heavy ComfyUI runs.
- Ask Jacob only about theme, core gameplay, real money or large restructuring; otherwise pick and go.

## When you stop
Rewrite `docs/HANDOFF.md` (who, branch, last PR, next, open items) and push it.
