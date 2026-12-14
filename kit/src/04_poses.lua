
-- ============================================================ poses (R6 joint angles in radians)
-- x = raise forward / chin up, y = turn, z = out from the body (right side); R6MAP turns them into each joint's C0.
-- 18 poses. A pose holds until the next one; act() is a pose that goes back to what was held before.
local POSES = {
	"rest", "wave", "point", "point_l", "cheer", "shock", "hands_head", "facepalm", "shrug", "cross", "think", "fists",
	"reach", "recoil", "slump", "hold", "phone", "give", "sit", "lantern",
}
local P: { [string]: { [string]: { number } } } = {
	rest = { RightShoulder = { 0.05, 0, -0.04 }, LeftShoulder = { 0.05, 0, 0.04 } }, -- arms hang a hair in
	wave = { RightShoulder = { 2.7, 0, 0.4 }, LeftShoulder = { 0.05, 0, -0.03 }, Neck = { 0.1, 0, 0 } },
	point = { RightShoulder = { 1.55, 0, 0.1 }, LeftShoulder = { 0.05, 0, -0.03 } },
	point_l = { LeftShoulder = { 1.55, 0, -0.1 }, RightShoulder = { 0.05, 0, 0.03 } },
	cheer = { RightShoulder = { 2.8, 0, 0.45 }, LeftShoulder = { 2.8, 0, -0.45 }, Neck = { 0.25, 0, 0 } },
	-- engine pass 5 (Part 1 engine review: "arms-out reactions" read as a T-pose in 9:16): "whoa" hands raised in front
	-- of the chest, a little apart, instead of both arms flung out to the sides
	shock = { RightShoulder = { 1.25, 0.35, 0.22 }, LeftShoulder = { 1.25, -0.35, -0.22 }, Neck = { 0.12, 0, 0 }, Waist = { 0.14, 0, 0 } },
	hands_head = { RightShoulder = { 2.95, 0, 0.75 }, LeftShoulder = { 2.95, 0, -0.75 }, Neck = { -0.05, 0, 0 } },
	facepalm = { RightShoulder = { 2.35, 0, -0.5 }, LeftShoulder = { 0.05, 0, -0.03 }, Neck = { -0.3, 0, 0 } },
	shrug = { RightShoulder = { 0.55, 0.2, 0.6 }, LeftShoulder = { 0.55, -0.2, -0.6 }, Neck = { 0.05, 0, 0.15 } }, -- pass 5: 1.0 out ran off the 9:16 edges
	-- R6 has no elbows: arms folded = both arms forward-down turned in across the belly by y (+y turns the right arm in,
	-- -y the left); the old z values only twisted two straight-forward arms (gate 8: "zombie arms")
	cross = { RightShoulder = { 1.05, 0.65, 0 }, LeftShoulder = { 0.95, -0.65, 0 }, Neck = { 0.08, 0, 0 } },
	think = { RightShoulder = { 2.15, 0, -0.45 }, LeftShoulder = { 0.6, 0, 0.55 }, Neck = { 0.18, 0, 0.12 } },
	fists = { RightShoulder = { 1.3, 0.5, 0 }, LeftShoulder = { 1.25, -0.5, 0 }, Waist = { -0.08, 0, 0 } },
	reach = { RightShoulder = { 1.7, 0, 0 }, LeftShoulder = { 0.35, 0, 0 }, Waist = { -0.15, 0, 0 }, Neck = { 0.1, 0, 0 } },
	recoil = { RightShoulder = { 1.6, 0.7, 0.3 }, LeftShoulder = { 1.5, -0.7, -0.3 }, Waist = { 0.2, 0, 0 }, Neck = { -0.1, 0, 0 } }, -- hands up at the chest (F17: at face height they hid it)
	slump = { RightShoulder = { -0.05, 0, 0 }, LeftShoulder = { -0.05, 0, 0 }, Neck = { -0.45, 0, 0 }, Waist = { -0.18, 0, 0 } },
	hold = { RightShoulder = { 0.6, 0, -0.1 }, LeftShoulder = { 0.12, 0, 0 }, Neck = { -0.35, 0, 0 } },
	phone = { RightShoulder = { 1.9, 0, -0.35 }, LeftShoulder = { 0.1, 0, 0 }, Neck = { -0.4, 0, 0 } },
	lantern = { RightShoulder = { 0.55, 0, 0.12 }, LeftShoulder = { 0.05, 0, -0.03 } }, -- a lamp held out at the side, head up
	give = { RightShoulder = { 1.05, 0, -0.15 }, LeftShoulder = { 1.05, 0, 0.15 }, Neck = { -0.1, 0, 0 } },
	sit = { RightHip = { 1.57, 0, 0 }, LeftHip = { 1.57, 0, 0 }, RightShoulder = { 0.3, 0, 0 }, LeftShoulder = { 0.3, 0, 0 } },
	-- throw parts (Skip a Rock): wind up and release
	wind = { RightShoulder = { -0.5, 0, 0.85 }, LeftShoulder = { 1.0, 0, 0 }, Waist = { 0, 0.45, 0 }, RightHip = { 0.3, 0, 0 }, LeftHip = { -0.2, 0, 0 } },
	release = { RightShoulder = { 1.6, -0.4, 0 }, LeftShoulder = { -0.4, 0, 0 }, Waist = { -0.25, -0.6, 0 }, LeftHip = { 0.5, 0, 0 }, RightHip = { -0.3, 0, 0 } },
	fish = { RightShoulder = { 0.7, 0, -0.15 }, LeftShoulder = { 0.7, 0, 0.15 }, Neck = { -0.1, 0, 0 } },
	crouch = { RightHip = { 1.4, 0, 0 }, LeftHip = { 1.4, 0, 0 }, RightShoulder = { 0.5, 0, 0 }, LeftShoulder = { 0.3, 0, 0 }, Neck = { -0.35, 0, 0 } },
}
local DROP = { sit = 1.0, crouch = 0.6 } -- crouch 1.4 sank legs into the sand (gate review s56) -- poses that lower the body (studs); sit = on a 1-stud seat

-- ============================================================ acting clips (keyframed joint moves, Dec 13)
-- Our own story moves on the R6 rig (Roblox ships only a few stock R6 clips: no throw, talk, pick up, cry...).
-- Same joint values as the poses. Each clip: dur (s), loop, keys = { { t, { Joint = { x, y, z } } } }; joints a clip
-- names override the pose while it plays (eased in/out 0.15 s); root = { lift (studs), lean } optional per key.
-- add(name) keys use the pose list's joints; anything not named stays with the pose (and the idle clip under it).
local CLIPS: { [string]: any } = {
	-- explaining with both hands, head bobbing (talking people in the reference never hold still)
	talk = { dur = 1.6, loop = true, keys = {
		{ 0, { RightShoulder = { 0.7, 0, 0.15 }, LeftShoulder = { 0.25, 0, -0.1 }, Neck = { 0.05, 0.1, 0 } } },
		{ 0.4, { RightShoulder = { 1.1, 0, 0.35 }, LeftShoulder = { 0.35, 0, -0.15 }, Neck = { -0.05, 0.05, 0 } } },
		{ 0.8, { RightShoulder = { 0.5, 0, 0.1 }, LeftShoulder = { 0.9, 0, -0.35 }, Neck = { 0.08, -0.1, 0 } } },
		{ 1.2, { RightShoulder = { 0.35, 0, 0.1 }, LeftShoulder = { 1.15, 0, -0.3 }, Neck = { -0.03, -0.05, 0 } } },
		{ 1.6, { RightShoulder = { 0.7, 0, 0.15 }, LeftShoulder = { 0.25, 0, -0.1 }, Neck = { 0.05, 0.1, 0 } } },
	} },
	-- a full sidearm skip throw: wind back, step, whip through, follow through
	throw = { dur = 1.0, keys = {
		{ 0, { RightShoulder = { 0.1, 0, 0.1 }, LeftShoulder = { 0.3, 0, -0.1 }, Waist = { 0, 0, 0 } } },
		{ 0.35, { RightShoulder = { -0.9, 0, 1.1 }, LeftShoulder = { 1.3, 0, -0.2 }, Waist = { 0.1, 0.7, 0 }, RightHip = { 0.25, 0, 0 }, LeftHip = { -0.35, 0, 0 }, Neck = { 0, -0.4, 0 } } },
		{ 0.55, { RightShoulder = { 1.7, 0, 0.6 }, LeftShoulder = { -0.3, 0, -0.4 }, Waist = { -0.25, -0.7, 0 }, RightHip = { -0.3, 0, 0 }, LeftHip = { 0.55, 0, 0 }, Neck = { 0.1, 0.3, 0 } } },
		{ 0.8, { RightShoulder = { 1.0, 0, -0.5 }, LeftShoulder = { -0.4, 0, -0.3 }, Waist = { -0.3, -0.9, 0 }, RightHip = { -0.35, 0, 0 }, LeftHip = { 0.6, 0, 0 }, Neck = { 0.15, 0.45, 0 } } },
		{ 1.0, { RightShoulder = { 0.8, 0, -0.4 }, LeftShoulder = { -0.2, 0, -0.2 }, Waist = { -0.2, -0.8, 0 }, RightHip = { -0.3, 0, 0 }, LeftHip = { 0.5, 0, 0 }, Neck = { 0.2, 0.45, 0 } } },
	} },
	-- bend down, reach, come up holding it to the eyes
	pickup = { dur = 1.2, keys = {
		{ 0, { RightShoulder = { 0.1, 0, 0 }, Waist = { 0, 0, 0 }, Neck = { 0, 0, 0 } } },
		{ 0.45, { RightShoulder = { 0.9, 0, 0 }, LeftShoulder = { 0.4, 0, 0 }, Waist = { -0.55, 0, 0 }, Neck = { -0.35, 0, 0 } } },
		{ 0.7, { RightShoulder = { 1.0, 0, 0 }, LeftShoulder = { 0.4, 0, 0 }, Waist = { -0.5, 0, 0 }, Neck = { -0.3, 0, 0 } } },
		{ 1.2, { RightShoulder = { 1.9, 0, -0.3 }, LeftShoulder = { 0.2, 0, 0 }, Waist = { 0.05, 0, 0 }, Neck = { 0.05, 0.15, 0 } } },
	} },
	-- holding something up at the face, turning it, looking it over
	examine = { dur = 1.4, loop = true, keys = {
		{ 0, { RightShoulder = { 1.9, 0, -0.3 }, LeftShoulder = { 1.5, 0, 0.35 }, Neck = { 0.05, 0.12, 0 } } },
		{ 0.7, { RightShoulder = { 2.0, 0.25, -0.35 }, LeftShoulder = { 1.6, 0.2, 0.4 }, Neck = { 0.1, 0.2, 0.08 } } },
		{ 1.4, { RightShoulder = { 1.9, 0, -0.3 }, LeftShoulder = { 1.5, 0, 0.35 }, Neck = { 0.05, 0.12, 0 } } },
	} },
	-- hands over the face, shoulders shaking
	cry = { dur = 0.5, loop = true, keys = {
		{ 0, { RightShoulder = { 2.3, 0, -0.55 }, LeftShoulder = { 2.3, 0, 0.55 }, Neck = { -0.25, 0, 0 }, Waist = { -0.12, 0, 0 } } },
		{ 0.25, { RightShoulder = { 2.4, 0, -0.5 }, LeftShoulder = { 2.4, 0, 0.5 }, Neck = { -0.32, 0, 0 }, Waist = { -0.16, 0, 0 } } },
		{ 0.5, { RightShoulder = { 2.3, 0, -0.55 }, LeftShoulder = { 2.3, 0, 0.55 }, Neck = { -0.25, 0, 0 }, Waist = { -0.12, 0, 0 } } },
	} },
	-- scratching the head, puzzled
	scratch = { dur = 0.6, loop = true, keys = {
		{ 0, { RightShoulder = { 2.7, 0, 0.35 }, Neck = { 0.05, 0, -0.12 } } },
		{ 0.3, { RightShoulder = { 2.85, 0, 0.25 }, Neck = { 0.05, 0, -0.15 } } },
		{ 0.6, { RightShoulder = { 2.7, 0, 0.35 }, Neck = { 0.05, 0, -0.12 } } },
	} },
	-- come here
	beckon = { dur = 0.7, loop = true, keys = {
		{ 0, { RightShoulder = { 1.3, 0, 0.1 }, Neck = { 0.05, 0, 0.08 } } },
		{ 0.35, { RightShoulder = { 1.75, 0, 0.1 }, Neck = { 0.05, 0, 0.08 } } },
		{ 0.7, { RightShoulder = { 1.3, 0, 0.1 }, Neck = { 0.05, 0, 0.08 } } },
	} },
	-- a nervous look left and right
	lookaround = { dur = 1.6, keys = {
		{ 0, { Neck = { 0, 0, 0 }, Waist = { 0, 0, 0 } } },
		{ 0.45, { Neck = { 0, 0.7, 0 }, Waist = { 0, 0.15, 0 } } },
		{ 1.0, { Neck = { 0, -0.7, 0 }, Waist = { 0, -0.15, 0 } } },
		{ 1.6, { Neck = { 0.05, 0, 0 }, Waist = { 0, 0, 0 } } },
	} },
	-- an angry finger jabbing (side-on so it crosses the frame)
	jab = { dur = 0.4, loop = true, keys = {
		{ 0, { RightShoulder = { 1.4, 0, 0.1 }, LeftShoulder = { 0.2, 0, -0.25 }, Neck = { -0.05, 0, 0 }, Waist = { -0.1, 0, 0 } } },
		{ 0.2, { RightShoulder = { 1.7, 0, 0.05 }, LeftShoulder = { 0.2, 0, -0.25 }, Neck = { 0.02, 0, 0 }, Waist = { -0.15, 0, 0 } } },
		{ 0.4, { RightShoulder = { 1.4, 0, 0.1 }, LeftShoulder = { 0.2, 0, -0.25 }, Neck = { -0.05, 0, 0 }, Waist = { -0.1, 0, 0 } } },
	} },
	-- arms pumping overhead
	pump = { dur = 0.5, loop = true, keys = {
		{ 0, { RightShoulder = { 2.6, 0, 0.5 }, LeftShoulder = { 2.6, 0, -0.5 }, Neck = { 0.2, 0, 0 } } },
		{ 0.25, { RightShoulder = { 3.0, 0, 0.3 }, LeftShoulder = { 3.0, 0, -0.3 }, Neck = { 0.25, 0, 0 } } },
		{ 0.5, { RightShoulder = { 2.6, 0, 0.5 }, LeftShoulder = { 2.6, 0, -0.5 }, Neck = { 0.2, 0, 0 } } },
	} },
	-- clapping hands
	clap = { dur = 0.36, loop = true, keys = {
		{ 0, { RightShoulder = { 1.35, 0, 0.35 }, LeftShoulder = { 1.35, 0, -0.35 } } },
		{ 0.18, { RightShoulder = { 1.35, 0, -0.08 }, LeftShoulder = { 1.35, 0, 0.08 } } },
		{ 0.36, { RightShoulder = { 1.35, 0, 0.35 }, LeftShoulder = { 1.35, 0, -0.35 } } },
	} },
	-- a one-arm slap down onto something in front (round 4 hook, Fable: "arm from raised to the sign in 0.15 s"): the
	-- LEFT arm (the far arm on a side-on actor) up high, then struck down to level in 0.12 s with a small
	-- bounce; ends on point_l's arm, so start it over a point_l pose. Arm only: the head keeps its look().
	slap_l = { dur = 0.5, keys = {
		{ 0, { LeftShoulder = { 2.8, 0, -0.25 } } }, -- near straight up (beside the head, not over what it hits)
		{ 0.15, { LeftShoulder = { 2.95, 0, -0.3 } } },
		{ 0.27, { LeftShoulder = { 1.42, 0, -0.1 } } },
		{ 0.35, { LeftShoulder = { 1.68, 0, -0.1 } } },
		{ 0.5, { LeftShoulder = { 1.55, 0, -0.1 } } },
	} },
	-- creeping in, bent over (round 4, Fable s22: "crouch-walk, torso tilted 30 degrees"): the body leans in from the
	-- root, chin up to see ahead, hands a little forward, the head looking left then right. Legs stay with the walk
	-- (R6 has no knees: pair it with anim(t, "walk", { drop = ... }) and frame waist-up so the sunk feet are unseen).
	creep = { dur = 1.6, loop = true, keys = {
		{ 0, { Waist = { -0.85, 0.12, 0 }, Neck = { 0.45, 0.5, 0 }, RightShoulder = { 0.6, 0, 0.12 }, LeftShoulder = { 0.5, 0, -0.12 } } },
		{ 0.8, { Waist = { -0.85, -0.12, 0 }, Neck = { 0.45, -0.5, 0 }, RightShoulder = { 0.5, 0, 0.12 }, LeftShoulder = { 0.6, 0, -0.12 } } },
		{ 1.6, { Waist = { -0.85, 0.12, 0 }, Neck = { 0.45, 0.5, 0 }, RightShoulder = { 0.6, 0, 0.12 }, LeftShoulder = { 0.5, 0, -0.12 } } },
	} },
	-- round 6 (F25 s50: "arms out stiff, no hand to chin" on every take; the think POSE's arm, x 2.15 with z -0.45,
	-- points forward-up and OUT, the hand 1.8 off the body at head height). Hand to chin, worked out on the R6 joints
	-- (shoulder pivot at the arm's inner top edge): the right arm turned in across the chest (y 0.85) and raised (x ~2),
	-- its end under the chin ~0.7 in front of the face; the left arm folded across the belly under it; a small forward
	-- lean, the hand rubbing. No Neck key (a clip's joints replace look(), so the head stays free for look()).
	ponder = { dur = 0.6, loop = true, keys = {
		{ 0, { RightShoulder = { 2.05, 0.85, 0.3 }, LeftShoulder = { 0.55, -0.75, 0.8 }, Waist = { -0.1, 0, 0 } } },
		{ 0.3, { RightShoulder = { 1.9, 0.9, 0.22 }, LeftShoulder = { 0.6, -0.75, 0.8 }, Waist = { -0.13, 0, 0 } } },
		{ 0.6, { RightShoulder = { 2.05, 0.85, 0.3 }, LeftShoulder = { 0.55, -0.75, 0.8 }, Waist = { -0.1, 0, 0 } } },
	} },
	-- round 6 (s51 "the ticking got louder"): the right hand up beside the ear (arm straight up at the side of the head,
	-- its end at ear height just clear of the head's side), the other arm hanging loose; a small pulse. No Neck key.
	listen = { dur = 0.5, loop = true, keys = {
		{ 0, { RightShoulder = { 2.65, -0.6, 0.3 }, LeftShoulder = { 0.15, 0, -0.08 }, Waist = { -0.06, 0, 0 } } },
		{ 0.25, { RightShoulder = { 2.75, -0.6, 0.34 }, LeftShoulder = { 0.2, 0, -0.1 }, Waist = { -0.08, 0, 0 } } },
		{ 0.5, { RightShoulder = { 2.65, -0.6, 0.3 }, LeftShoulder = { 0.15, 0, -0.08 }, Waist = { -0.06, 0, 0 } } },
	} },
	-- round 6 (s57 "holds the bottle up to the window"; F24 wave pose put the hand IN FRONT of the face, z +0.4 turns
	-- the right arm in): the held prop raised up and a little OUT at the right of the head (hand ~1.75 right, at the
	-- top of the head, 0.8 forward), turned to and fro as if looked through. No Neck key.
	peer = { dur = 0.7, loop = true, keys = {
		{ 0, { RightShoulder = { 2.6, 0, -0.2 }, LeftShoulder = { 0.3, 0, -0.05 } } },
		{ 0.35, { RightShoulder = { 2.7, 0.3, -0.25 }, LeftShoulder = { 0.35, 0, -0.08 } } },
		{ 0.7, { RightShoulder = { 2.6, 0, -0.2 }, LeftShoulder = { 0.3, 0, -0.05 } } },
	} },
	-- arms folded, foot tapping impatience is not on R6: a head shake with arms crossed
	tsk = { dur = 0.8, keys = {
		{ 0, { RightShoulder = { 1.25, 0, -0.65 }, LeftShoulder = { 1.15, 0, 0.65 }, Neck = { 0, 0, 0 } } },
		{ 0.2, { RightShoulder = { 1.25, 0, -0.65 }, LeftShoulder = { 1.15, 0, 0.65 }, Neck = { 0, 0.35, 0 } } },
		{ 0.45, { RightShoulder = { 1.25, 0, -0.65 }, LeftShoulder = { 1.15, 0, 0.65 }, Neck = { 0, -0.35, 0 } } },
		{ 0.8, { RightShoulder = { 1.25, 0, -0.65 }, LeftShoulder = { 1.15, 0, 0.65 }, Neck = { 0, 0, 0 } } },
	} },
}
-- clipAt = the old key-to-key smoothstep (motion "linear"); the default runner plays clips with 06_motion's clipAtW
local function clipAt(c: any, u: number): { [string]: { number } }
	local keys = c.keys
	if c.loop then
		u = u % c.dur
	else
		u = math.clamp(u, 0, c.dur)
	end
	local a, b = keys[1], keys[#keys]
	for i = 1, #keys - 1 do
		if u >= keys[i][1] and u <= keys[i + 1][1] then
			a, b = keys[i], keys[i + 1]
			break
		end
	end
	local span = b[1] - a[1]
	local k = span > 0 and (u - a[1]) / span or 1
	k = k * k * (3 - 2 * k)
	local out = {}
	for jn, va in pairs(a[2]) do
		local vb = b[2][jn] or va
		out[jn] = { va[1] + (vb[1] - va[1]) * k, va[2] + (vb[2] - va[2]) * k, va[3] + (vb[3] - va[3]) * k }
	end
	for jn, vb in pairs(b[2]) do
		if not out[jn] then
			out[jn] = { vb[1] * k, vb[2] * k, vb[3] * k }
		end
	end
	return out
end
