# Reel kit (TOOLS page): our own story reel maker, in-Studio side

Jacob (Dec 12): no paid tools, build our own; copy @stickman.deadzone's style (real-looking Roblox avatars, actions
that make sense, zero clipping). Spec: project files `skip-a-rock/reel-maker-spec.md`. Cloud tools (voice, sound,
contact sheets, range splice) live in `maker` (`maker/`); this folder is the picture side.

## Files
| File | What |
|---|---|
| `sequences.md` | shot library measured from 12 of his reels (numbers, framing mix, reusable sequences) |
| `ReelRec.lua` | pure Luau recorder: part file + words -> timeline; shared by Studio and the cloud exporter |
| `src/*.lua` + `build.py` | the Studio runner in pieces; `python3 kit/build.py <game>` writes `games/<game>/ReelKit.client.lua` |
| `games/<game>/ReelKit.client.lua` | BUILT, one LocalScript for the lane (don't edit by hand) |
| `games/<game>/KitCast.server.lua` | temp Script: our NPCs as R6 player avatars -> `ReplicatedStorage.ReelCast` |
| `games/<game>/parts/<part>.lua` | THE ONE FILE PER REEL (ModuleScript `ReelShots`) |
| `games/<game>/parts/<part>.words.json/.lua` | the voice's word list (ModuleScript `ReelWords`); `words2lua.py` converts |
| `games/<game>/parts/castsheet.lua` | every pose and face on our cast (film with Mode = stills) |
| `export.luau` | `lune run kit/export.luau <game> <part>`: code checks + `parts/<part>.shots.json` / `.cues.json` |
| `motioncheck.luau` | `lune run kit/motioncheck.luau`: weighted motion (`src/06_motion.lua`) on an R6 joint model: no arm path into head/torso, settles on target, no pops. Run after changing a pose, clip or 06_motion. Old tweens per shot: `s.motion("linear")`; per actor: `s.add(key, { motion = "linear" })` |

## Making a reel
1. Script -> voice -> `words.json` ({duration, words:[{w,s,e}]}) from `maker/voice.py`. No voice yet:
   `python3 kit/words2lua.py --from-script <script.md> parts/<part>.words.json` (estimated times).
2. `python3 kit/words2lua.py parts/<part>.words.json parts/<part>.words.lua` (word numbers in comments).
3. Write `parts/<part>.lua` (below). 4. `lune run kit/export.luau <game> <part>` until 0 warnings.
5. Lane: stills of risky shots (Mode = stills), then film segments (lane brief `skip-a-rock/lane-reelkit1.md`).
6. Cloud: sound from `cues.json`, sheets from `shots.json`, stitch, fix by range.

## Part file API
```lua
return function(K)
  K.name("part1"); K.look("gold"); K.cast({ Narr = "Narrator", Gus = "Gus" }); K.hideNpcs({ "Gus" })
  K.dress({ sign = { kind = "sign", set = "beach", x = -5, z = -1.5, text = "NO SKIPPING" } })  -- sign/pebbles/trophies
  K.fx("name", function(s, lt, params, env) ... end)   -- optional per-part effect, pure in lt; "none" runs otherwise
  K.shot("s01", firstWord, lastWord, "what it shows", function(s) ... end)  -- last shot: lastWord = nil
  K.tail(1.5)                                          -- seconds after the last word
end
```
Words are 0-based. A shot runs from its first word to the next shot's first word (shot 1 starts at 0).
Inside a shot all times are seconds from the shot start: `s.w(i)`, `s.we(i)` = word i start/end, `s.dur`.

**Shot:** `s.set(name, look)`; `a = s.add(key, { pos = {x, z}, yaw, face, pose, hold, away })` (max 5);
`s.prop(kind, { pos, y, yaw, scale, hidden })` -> `move(t, to, dur, y)` / `walk` / `drive`, `turn(t, yaw, dur)`,
`grow(t, scale, dur)`, `show(t)`, `hide(t)` (max 6); `s.sfx(t, kind, params, gainDb)`; `s.poof(t, {x, z})`;
`s.card(t0, t1, text)`; `s.fx(name, params)`.
- `pos` is set-relative studs: x right, z toward the camera side (the way the set faces). `yaw`: degrees off the
  set's way, `"back"`, `"left"`, `"right"`, or another actor's key (face them). `away = true` = meant to face away.

**Actor (all `(t, ...)`, write them in time order):** `face(t, name)`, `pose(t, name)` (holds), `act(t, name, hold)`
(pose, then back), `walk(t0, t1, {x, z})`, `run(t0, t1, {x, z})`, `move(t, {x, z}, dur)` (dur 0.01 = teleport),
`turn(t, yaw)`, `look(t, yawDeg, pitchDeg)` (head only), `talk(t0, t1)`, `jump(t, h)`, `nod(t)`, `shakeHead(t)`,
`emote(t, name)` (nearest pose for now), `hold(t, prop or nil)`. Camera targets: `a.head(t)`, `a.chest(t)`, `a.feet(t)`.
Automatic: blinks, breathing, walk/run cycle and facing the way of travel, mouth flaps while talking.

**Camera (one move per shot + accents):** `s.push(target, d0, d1, o)`, `s.orbit(target, { dist, yaw0, yaw1, h })`,
`s.track(a, b, dist, o)` (two-shot that follows both), `s.glide(p0, p1, aim0, aim1)` (set-frame `{x, y, z}`),
`s.drone(target, { dist, height, yaw0, yaw1 })`; accents `s.crash(t, amount)` (snap zoom), `s.whip(t)`,
`s.shake(amt, t0, t1)`. Distances: numbers in studs or `"CU"` 3.3, `"MCU"` 4.6, `"MED"` 6.5, `"FULL"` 9, `"WIDE"` 14.
Targets: an actor (head for close, chest for medium), `a.head()`/`chest()`/`feet()`, a prop, a dressing name, or
set-frame `{x, y, z}`. Options `o`: `side` (+1/-1), `yaw` (deg off the subject's facing, default 25; 160+ = from
behind), `h` (lens height over the aim point; default by distance, wide = high player camera), `fov`, `roll`.
Default when no camera is given: push on the first actor at MED.

## Vocabulary
Poses (18 + 4 extra): rest wave point point_l cheer shock hands_head facepalm shrug cross think fists reach recoil
slump hold phone give sit | wind release fish crouch. Faces (28): neutral happy grin laugh joy shock gasp scared
worried sad cry angry yell smug sly wink determined oops embarrassed love sleepy bored confused suspicious proud
dizzy lookup talk (+ automatic blink). Held props: stone rod bottle letter phone.

## Sets (Pond, from LakeLayout/Towns maths)
`dock` (dock end, backs to the lake), `dockout` (dock end, facing the lake: +z over the water), `beach` (backs to the
lake), `beachland` (facing the lake), `plaza` (facing the docks), `street`, `underdock`. Add offsets with
`K.sets({ name = { from = "beach", x, z, yaw } })`. Looks: day gold night morning flash.

## Checks
- Cloud (`export.luau`): shots under 0.4 s, > 5 actors / 6 props, unknown poses/faces/cast, two close-ups of one
  person in a row, missing camera.
- Studio, before ROLL (`[Reel] gate ...`): FEET (raycast, never in water), CAM at the START and END of every move
  (lens not inside or behind anything, not below 1.2 studs; push/orbit/drone/track turn 35-180 deg to fix),
  FACE (actor facing away from the lens unless `away`), HIDDEN (actor behind another), CLIP (torso/head inside a
  body or solid part). Stray DepthOfField/Blur off; blur only under 5 studs, focused on the subject.
- Output also prints `[Reel] SHOTS_JSON` / `[Reel] CUES_JSON` (same as the exporter's files).

## Filming
Lane: KitCast (Script, ServerScriptService), ReelShots + ReelWords (ModuleScripts, ReplicatedStorage), ReelKit
(LocalScript, StarterPlayerScripts, attributes `Segment` (1..N) and `Mode` ("film"/"stills")). Segments <= 27 s
on shot cuts (MCP capture stops at 30 s): black, READY, 3 s, ROLL, shots, black, CUT.
