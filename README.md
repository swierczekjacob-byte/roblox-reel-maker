# Roblox reel maker

Our own story-reel engine for Roblox games (Jacob, Dec 12 2026: no paid tools, build our own, reuse it across
games). A reel is a script, a narrator take, and one shot file keyed to the words of the script. The picture is
the real game, filmed in Roblox Studio with real avatars; everything else runs on plain CPU.

| Folder | What | Game-specific? |
| --- | --- | --- |
| `kit/` | In-Studio engine: shot recorder, 22 poses, 28 drawn faces, camera moves, pre-film gates, stills mode, cloud exporter. API page: `kit/README.md` | no |
| `maker/` | Cloud tools: voice (speed-up, pause trim, word times), synthesized sound + mix, contact sheets, range splice. `maker/README.md` | no |
| `games/<game>/` | One folder per game: `world.lua` (its sets and looks), `KitCast.server.lua` (its cast), `parts/` (one file per reel), built `ReelKit.client.lua` | yes |
| `SPEC.md` | Why it is built this way: script rules, shot grammar, numbers | no |

## Make a reel (short form; the make-reel skill has the full recipe)
1. Script -> `games/<game>/parts/<part>.script.txt`.
2. `python3 maker/voice.py take.wav <script> out/<part>` -> `voice.wav`, `words.json` (or `kit/words2lua.py --from-script` before a voice exists).
3. Write `games/<game>/parts/<part>.lua`; `lune run kit/export.luau <game> <part>` until 0 warnings.
4. `python3 kit/build.py <game>`; film on a Studio lane (stills first, then segments).
5. `python3 maker/sound.py ...`, stitch, `python3 maker/sheets.py ...`, look at every sheet, fix by range with `maker/splice.py`.

## Add a game
Copy `games/skip-a-rock` to `games/<new>`, then rewrite two files: `world.lua` (named sets = a spot and a facing
in that game's map, plus looks) and `KitCast.server.lua` (how that game's characters become cast rigs). Nothing
in `kit/` or `maker/` should need to change; if it does, the change belongs in the engine for every game.

## Rules
- Nothing from paid reel tools goes in here (code, art, guide text, example stories). MIT projects may be used
  with their licence notice.
- No cloning of anyone's voice except the owner's own recording.
- Needs: python3 (numpy, scipy, soundfile, pillow), ffmpeg, lune; faster-whisper only for takes without word times.
