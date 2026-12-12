# Reel sequence library (copied from @stickman.deadzone, Dec 12)

Source: 12 of his reels (Dg2mgygo522, Dg142wzoJpW 187K, Dg0smjLI7jY, Dg0sgrFo5lD, Dgz38Lmo4UH, DgyIWouInIU,
DgyDqQ1IU7J, DgxUphMobd7, Dgvz6bVBftN, DgvUgE8oS4A, DgvEhYIIrQR, Dgu65pzIUjP), 903 shots measured with ffmpeg scene
cuts, ~200 shots looked at frame by frame. Contact sheets: project files skip-a-rock/reelkit/refs/.
His end card says "Want to make videos like this? Use FLASHLOOP.AI" (sponsor; a paid AI tool, $19+/mo). The picture
itself is plain Roblox: Studio scene, Future lighting, depth of field, bloom, R6 avatars posed per shot.

## Numbers (copy exactly)
- Length 64-131 s (most 71-80 s). 64-111 shots. Shot length: median 1.00 s, p10 0.57, p25 0.73, p75 1.23, p90 1.53.
- First shot 1.2-2.6 s (the hook line). Last shot 4.1 s held (his sponsor card; ours = "Part 2" cliffhanger card).
- Captions: one word at a time, ALL CAPS, heavy geometric sans (Poppins/Montserrat ExtraBold look), white with a soft
  dark shadow, centred at ~50-55% height, now and then one coloured word (green, pink, red, yellow). Jacob adds these in
  CapCut. 720x1280 30 fps is enough (his uploads are 30 fps).
- Original creator: the reels carry a small "@tsumazi" watermark (Tsumazi on YouTube/TikTok); study those channels too.
- Voice (measured on a Tsumazi story): 4.65 words/s, male American TTS sped up ~1.3-1.45x (median pitch ~218 Hz).
  Closest free match: Kokoro am_adam generated at speed 1.0 and written at 1.4x sample rate. Samples:
  project files skip-a-rock/reels-voice/. Jacob voices in CapCut for now.
- A person is in ~85% of shots. No empty scenery shots longer than 0.9 s.

## Look
- Real Roblox avatars: R6 blocky bodies, pale peach skin, catalog hair seated on the head, graphic tees, faces
  that change per shot (smirk, shock, crying, closed-eye smile, angry, deadpan).
- Detailed real sets (house rooms, classroom, street with blossom trees, hospital, park). Warm afternoon or night
  with fairy lights. Background blurred on medium/close shots (DepthOfField), soft bloom, warm grade.
- Nothing hand-animated in a modern sense: each shot is a HELD pose (at most a small head turn) and a small camera
  push or pull; cuts and face swaps do the acting. Walking is rare. Characters are never idle: holding a thing, pointing, arms up, hands on head, sitting, leaning, running pose.
- No clipping, ever: feet on the floor, nothing through hair or another body, camera never inside a wall.

## Framing mix (share of shots)
| Code | Shot | Share | How |
|---|---|---|---|
| MED | medium single, waist-up, 3/4 front | 35% | cam at chest height, 15-35 deg off the face line, subject fills ~55% height |
| OTS | over-the-shoulder | 15% | back of A's head/shoulder big in one side of frame, B facing camera |
| TWO | two-shot side by side / facing | 10% | both waist-up, cam centred |
| CU | close-up face | 15% | head fills 35-50% of frame, slightly low, on emotional words |
| WIDE | establishing / crowd / building | 10% | whole room or street, people small but present |
| INS | insert object | 10% | prop fills frame: clock, phone, sign, letter, stone, bottle |
| BACK | from behind the subject | 3% | subject's back + what they look at |
| ODD | top-down, dutch 10-20 deg, extreme low | 2% | for shock beats |

Camera: lens close to subject, wide-ish (portrait vertical FOV ~55-70). Most shots a slow push-in (3-6% over the
shot) or a small lateral drift; dutch tilt 5-12 deg on ~1 in 5 shots.

## Sequences (reuse these blocks; durations in seconds)
- **HOOK** (opening rule): MED hero, arms-up or pointing pose, 1.3-1.6 | MED friend 1, 0.6-1.1 | TWO friends/elders
  0.6-1.1 | MED hero reaction 1.0.
- **RULE** (the weird town rule): WIDE place 1.0 | INS the rule object (sign/statue/stone) 0.9 | MED townsperson
  enforcing it 0.9 | CU hero reaction 0.8.
- **INTRO** (introduce a person): WIDE with them in it 0.7 | MED them doing their thing 1.0 | INS their item 0.6.
- **TALK** (exchange): OTS A->B 0.7 | OTS B->A 0.7 | CU reaction 0.8 (repeat; alternate sides; never two OTS from
  the same side in a row).
- **ACTION**: WIDE action 0.8 | MED actor mid-pose 0.7 | INS object 0.5 | CU reaction 0.8.
- **FLASH** (flashback): 2-4 shots in a different grade (warm faded or flat old-Roblox style), younger cast,
  MED/TWO only, 0.9-1.3 each.
- **FEEL** (emotional beat): slower: CU 1.2-1.7, low angle, night/warm light, one held pose.
- **TWIST**: 3-5 shots of 0.3-0.5 (INS, CU, WIDE) then a held CU reaction 1.5.
- **END**: held 3-4 s card shot: crowd or hero + a sign with the hook question.
