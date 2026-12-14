# Roblox reel maker

Our own story-reel engine for Roblox games (Jacob's call: no paid tools, reused across games). What each folder
is and the short recipe: README.md. Why it is built this way (script rules, shot grammar, numbers): SPEC.md.
Full make-a-reel recipe: the `make-reel` skill. Engine API: kit/README.md, maker/README.md.

## Rules
- Nothing from paid reel tools goes in here (code, art, guide text, example stories). MIT code keeps its licence notice.
- No voice cloning except the owner's own recording.
- `kit/` and `maker/` stay game-neutral: anything game-specific lives in `games/<game>/` (`world.lua`, `KitCast.server.lua`,
  `parts/`). A fix a game needs in the engine goes in the engine for every game.
- Branches: main is the base (caught up Dec 14). Reel work in progress may sit on a feature branch (e.g. engine-v3):
  check open PRs / the reel thread before branching, and base new work on the branch it names.
- Filming runs only on Jacob's HomePC Studio lanes (real GPU), never the Dell. Cloud boxes do script, voice, sound,
  sheets and stitching on CPU.

## Checks (CI: .github/workflows/checks.yml, on every PR)
- `lune run kit/export.luau <game> <part>` must print 0 warnings for every part file; commit the shots/cues json it writes.
- `python3 -m compileall kit maker games` (tools need python3 with numpy, scipy, soundfile, pillow; ffmpeg; lune 0.11.2).
- Look at every contact sheet (`maker/sheets.py`) before calling a cut done.
