# Our own reel maker: build spec (Dec 12)

Jacob, 3:27-3:29 PM CT: no paid tools, "we will build out our own" entirely. This is the spec for it, written
from studying how Flashloop's story engine is organised (its free guides only). Method only: nothing of theirs
(engine code, shaders, face art, guide text, example stories) goes into our repo. Their terms forbid it.

Shape: the reel kit in the repo (kit) + one skill that walks a thread through a reel. No Studio
plugin, no server. Cloud thread: script, voice, shot file, sound, stitch, checks. HomePC lane: filming only.

## 1. Order of work (one prompt in, one reel out)
1. Premise test, then script (section 2).
2. Voice take -> word list `words.json` = [{w, s, e}] after speed-up and pause trimming (section 3).
3. Part file: cast + sets at top, then shots keyed by word number (section 4).
4. Dry check in code: every camera spot, feet, overlap, lens-clear, face-to-camera (section 6).
5. Stills of risky shots only, then film segments on HomePC.
6. Sound mix (section 5), stitch, contact sheets, fix by range, deliver.
Default is autopilot: decide anything the brief leaves out, never stop for script approval.

## 2. Script rules
- First sentence = one impossible rule the whole place lives by. Test: a stranger pictures it at once; breaking
  it has a cost; you can name 4 things that changed because of it; it hides a secret.
- Beats: rule + because -> the place adapting, one picture per line -> 2-3 quick people moments, each with a
  punchline -> the turn ("But last night...") -> "Then I noticed something." -> clue, escalation, quoted lines
  -> twist (the hidden cause) -> what the narrator does -> closing line of 4-10 words that calls back a joke.
- First person, kid narrator. Present tense for rules, past for the story. Short sentences, concrete numbers,
  every sentence a picture.
- Length after processing ~280-290 words a minute: 30 s = 145 words, 60 s = 290, 75 s = 360.
- For Skip a Rock the rule is ours already: nobody skips rocks here, and why.

## 3. Voice
- One take of the whole script. Source: Jacob's own voice (recorded, or cloned from his sample), else Kokoro
  am_adam.
- Processing, always: speed and pitch up TOGETHER by 1.4x (resample; never time-stretch), trim silences to
  0.07 s inside a sentence and 0.16 s between sentences, and carry each word's start/end through both steps.
- Print duration, words per minute (expect 260-300), words before 15 s, longest gap (over 0.4 s = fix).
- Word times from faster-whisper when the source has none. Word count must match the script.

## 4. Part file (the one thing written per reel)
Shots are keyed by WORD NUMBER (0-based, split on spaces), not seconds:
`shot(id, firstWord, lastWord, "what it shows", function(s) ... end)`; last shot's lastWord = nil.
A shot runs from its first word to the next shot's first word. Inside, times are seconds from shot start;
`s.w(i)` / `s.we(i)` give word i's start / end, `s.dur` the length. A script edit then moves every cut.

Per shot:
- `s.set(name)`: a place (our LakeLayout spots) + time of day/mood.
- `a = s.add(castMember, {pos, yaw, face, pose})`, at most 5 actors.
- Acting, all `(t, ...)`: `face(t, name)`, `pose(t, name)` (hold), `act(t, name, hold)` (pose then back to
  rest), `walk(t0, t1, to)`, `run(t0, t1, to)`, `move(t, to, dur)`, `turn(t, yaw)`, `look(t, yaw, pitch)`,
  `talk(t0, t1)`, `jump(t, h)`, `nod(t)`, `shakeHead(t)`, `emote(t, name)` (ours: stock Roblox emotes).
- Automatic, never written: blink, breathing, walk cycle while travelling, turn to face the way of travel.
- Helpers for camera targets: `a.head(t)`, `a.chest(t)`, `a.feet(t)`.
- Props: `s.prop(thing, {pos, yaw, scale})` with `walk/drive/move/turn/grow/show/hide`; max 6.
- One camera move: `push(target, d0, d1, opts)`, `orbit`, `track(a, b, dist)`, `glide(pos0, pos1, aim0, aim1)`,
  `drone(target, {dist, height, yaw0, yaw1})`, plus accents `crash(t)` (snap zoom), `whip(t)`, `shake(amt, t0, t1)`.
- `s.sfx(t, kind, params, gainDb)`, `s.poof(t, pos)`, `s.card(t0, t1, text)`.

Vocabularies to build (ours, drawn/posed by us, each checked once on the cast sheet for clipping):
- Poses (18): rest wave point point_l cheer shock hands_head facepalm shrug cross think fists reach recoil
  slump hold phone give sit.
- Faces (~28): neutral happy grin laugh joy shock gasp scared worried sad cry angry yell smug sly wink
  determined oops embarrassed love sleepy bored confused suspicious proud dizzy lookup talk.
- Rules learned the hard way by them, same for us: one parameter = one keyframe track, write an actor's
  actions in time order; a pose resets what came before it (re-state seated legs, run lean); teleport 0.01 s
  before a walk that starts from the new spot; a changed look is a second cast entry swapped in on a poof.

## 5. Sound
- Synthesized in Python, no files, no music: whoosh pop boing poof thud bonk ding sparkle slide_up slide_down
  zip boom riser squeak splat click tick stomp gulp. Params: pitch, length, brightness, seed.
- The cue's PEAK lands on the frame: whoosh peaks on the cut, riser ends on it, boom starts on it.
- A cue on every cut that changes place, every hit, pop, grow and reveal. Max two at once. Same kind within
  0.35 s plays quieter; alternate kinds. An effect within 0.1 s of a stressed word drops 4 dB or moves.
- Mix: voice -16 LUFS uncompressed, hits -14, moves -20, small blips -24, master -14 LUFS, true peak -2 dB.

## 6. Shot grammar and checks
- Cut per clause, ~1-1.5 s (about 50 shots a minute), never under 0.4 s. One-word lines get their own shot
  with a crash zoom + sound.
- Open on a slow high move over the place that shows the rule; second shot is the narrator in it.
- Every noun on screen. Reaction close-up after every surprise. Alternate wide / close / insert.
- Time of day is the mood: day setup, sunset danger, night mystery, warm sepia flashback, bright morning end.
- Distances: close-up 2-2.6 (aim just under head centre), medium 3-4.5, wide 6+. Portrait frame width is
  about 0.7 x distance on a wide lens, 0.55 x on a tight one: two actors 3 apart need the camera 5+ away.
- Faces in the upper two thirds; captions sit at ~70% height.
- Code checks before any filming: camera spot at the START and END of every move is outside every set piece
  and not behind a wall; each actor's yaw faces the camera side; no actor hidden behind another; crowd shots
  shoot down an aisle or from above.
- After filming: one frame from the middle of every shot, 12 per contact sheet, all looked at. Unclear tile
  = pull full frames of that shot before changing it.
- Fixes with no timing change: re-film only the range between shot cuts, overlay it onto the full video at
  its exact start with ffmpeg, keep the full video's audio, confirm the frame count is unchanged.

## 7. What is different for us
- Picture = real Roblox avatars in our lake, filmed in Studio (their picture is code-drawn blocks). So places
  are our LakeLayout sets, and "no depth of field" is their limit, not ours.
- Segments stay <= 27 s because of the capture cap; cut segments at shot cuts.
- Captions: Jacob adds them in CapCut unless he says otherwise.
