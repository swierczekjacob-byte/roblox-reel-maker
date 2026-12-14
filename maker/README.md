# Reel maker: cloud-side tools

Our own story-reel pipeline (Jacob, Dec 12: "we will build out our own" entirely, no paid tools). The
in-Studio side (cast, poses, faces, word-keyed part files, filming) is `kit`. This folder is
everything that runs in a cloud thread on plain CPU. Spec: `/mnt/project-files/skip-a-rock/reel-maker-spec.md`.

Needs: python3 with numpy, scipy, soundfile, pillow; ffmpeg; faster-whisper only when a take has no word times.

| Step | Command | Output |
| --- | --- | --- |
| Voice | `python3 maker/voice.py take.wav script.txt out [--speed 1.4]` | `out/voice.wav`, `out/words.json` |
| Sound | `python3 maker/sound.py out/voice.wav cues.json out/soundtrack.wav --words out/words.json` | the whole soundtrack, -14 LUFS |
| Hear the effects | `python3 maker/sound.py --demo out/demo` | one wav per kind |
| Check every shot | `python3 maker/sheets.py video.mp4 shots.json qa` | `qa/sheetA.jpg` ... (12 shots each) |
| Fix a range | `python3 maker/splice.py full.mp4 final.mp4 fix.mp4@12.345` | frame-exact splice, audio kept |

## Files the kit hands over
- `words.json` (from voice.py, read by the kit): `{duration, wpm, speed, words: [{w, s, e}]}`, one entry per
  script word, seconds in the finished voice. Shots are keyed to word numbers, so this file is the timeline.
- `cues.json` (from the kit): `[{t, kind, params, gain_db, seed}]`, seconds on the final timeline.
- `shots.json` (from the kit): `[{id, s, e, note}]`, seconds on the final timeline.

## Voice rules (voice.py)
Speed and pitch go up together by plain resampling (1.4x is Jacob's pick), like a sped-up tape; never a
time-stretch. Pauses are trimmed to 0.07 s inside a sentence and 0.16 s between sentences, cutting only real
silence. Word edges are snapped onto the pauses so cuts land on the word. Expect 260-300 words a minute.

## Sound rules (sound.py)
Every effect is synthesized, no sound files, no music. Kinds: boing bonk boom click ding gulp poof pop riser
slide_down slide_up sparkle splat squeak stomp thud tick whoosh zip. A cue's peak lands on its `t`. The same
kind again within 0.35 s plays quieter; a cue on a word start drops 4 dB. Voice -16 LUFS, hits -14, moves -20,
blips -24, master -14 LUFS with a -2 dBFS ceiling. The report must show `effects` = `cues`.

## After filming
Stitch segments, mux `soundtrack.wav`, then run sheets.py and look at every sheet. Fix shots in the part
file; when no timing changed, re-film only the range between two shot cuts and splice it in.

## Captions (captions.py)
`python3 maker/captions.py picture.mp4 words.json out.mp4 --audio soundtrack.wav` burns the reference reels'
captions: one word at a time, ALL CAPS, Inter Black at 5.2% of the height, white with a dark stroke, centred at 53%,
names/numbers/one-word lines/!? words in green, pink, yellow, red in turn, a 80 ms pop-in.
