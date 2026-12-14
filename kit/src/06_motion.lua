
-- ============================================================ weighted motion (engine upgrade Dec 14, ACTING lane)
-- Fable (best4): pose-to-pose tweens with no weight or arcs score 0-1 on acting. Pose changes, clip blends and look turns
-- were one 0.18 s smoothstep between two angle sets. Now, by default, every joint move
--  1. starts on a stagger: the head leads, the torso follows, the hips, then the arms trail (STAGGER, 0-0.065 s);
--  2. on a big move (>= BIG rad) first dips the other way: anticipation, <= ANT_MAX rad over ANT_T s;
--  3. eases in-out cubic to a point a little past the target: overshoot <= OVER_MAX rad;
--  4. settles back onto the target over SETTLE s (ease in-out), then holds exactly on it.
-- Arms (R6 maths: CFrame.Angles = Rx*Ry*Rz; on a forward-horizontal arm z only twists it; crossing needs y): only the
-- raise (x) gets anticipation/overshoot. A y or z overshoot on folded or raised arms pushes the hand into the body, and
-- a y/z anticipation on an uncrossing arm would swing it in, so y and z only ease. The arm moves on an arc: turning IN
-- across the body (y in, or z in) waits ARC_LAG for the arm to come forward first; turning OUT leads and the raise
-- trails (uncross, then drop), and a big raise bows out to the side on the way (ARC_OUT). kit/motioncheck.luau runs
-- every pose pair and every clip through the R6 joint model: no new path goes into the head or torso.
-- Opt out (old linear tweens and breathing, exactly): s.motion("linear") for a shot, s.add(key, { motion = "linear" })
-- or A.motion("linear") for one actor.
local MOTION = {
	STAGGER = { Neck = 0, Waist = 0.025, RightHip = 0.035, LeftHip = 0.035, RightShoulder = 0.05, LeftShoulder = 0.065 },
	BIG = 0.5, -- rad: moves at least this big anticipate
	ANT_T = 0.08, -- s
	ANT_MAX = 0.1, -- rad
	ANT_FRAC = 0.12, -- of the move
	SMALL = 0.15, -- rad: moves under this neither anticipate nor overshoot
	OVER_MAX = 0.12, -- rad
	OVER_FRAC = 0.1, -- of the move
	SETTLE = 0.15, -- s
	ARC_LAG = 0.07, -- s
	ARC_OUT = 0.14, -- rad of sideways bow at the middle of a full raise
	X_MAX = 3.08, -- an overshoot never takes a raise past straight up
	-- clips: per-joint time offsets (s) inside a clip (head ahead of the keys, arms behind) and the overshoot at a
	-- one-shot clip's last key
	CLIP_LEAD = { Neck = 0.035, Waist = 0.01, RightHip = 0, LeftHip = 0, RightShoulder = -0.03, LeftShoulder = -0.04 },
	CLIP_OVER = 0.08, -- of the last segment's move, <= OVER_MAX
}
local ZERO3 = { 0, 0, 0 }
local function easeIO3(u: number): number
	u = math.clamp(u, 0, 1)
	if u < 0.5 then
		return 4 * u * u * u
	end
	local v = -2 * u + 2
	return 1 - v * v * v / 2
end
local function moveMain(mag: number): number
	return math.clamp(0.1 + 0.06 * mag, 0.12, 0.28) -- shots run ~1 s (Part 1 median 0.98): a full raise lands by ~0.35 s
end
-- the share of a move of size mag (rad) done el s after it started; dips below 0 (anticipation) and passes 1
-- (overshoot) when allowed, then sits on exactly 1
local function moveFrac(el: number, mag: number, ant: boolean, over: boolean): number
	if el <= 0 then
		return 0
	end
	local a = (ant and mag >= MOTION.BIG) and math.min(MOTION.ANT_FRAC, MOTION.ANT_MAX / mag) or 0
	local antT = a > 0 and MOTION.ANT_T or 0
	local o = (over and mag >= MOTION.SMALL) and math.min(MOTION.OVER_FRAC, MOTION.OVER_MAX / mag) or 0
	local main = moveMain(mag)
	if el < antT then
		return -a * math.sin(el / antT * math.pi / 2)
	end
	el -= antT
	if el < main then
		return -a + (1 + o + a) * easeIO3(el / main)
	end
	el -= main
	if el < MOTION.SETTLE then
		return 1 + o * (1 - easeIO3(el / MOTION.SETTLE))
	end
	return 1
end
local function isArm(name: string): boolean
	return name == "RightShoulder" or name == "LeftShoulder"
end
-- one joint from a to b ({x, y, z} radians, the pose list's values) el s after the move began. ra/rb (default a/b):
-- fixed ends the move's shape is chosen from (timing, which channel leads, anticipation/overshoot on or off), for a
-- blend whose ends keep moving (a clip playing under it), so the shape never flips mid-move
local function jointMove(name: string, a: { number }, b: { number }, el: number, ra: { number }?, rb: { number }?): (number, number, number)
	el -= MOTION.STAGGER[name] or 0.04
	local dx, dy, dz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
	if dx * dx + dy * dy + dz * dz < 1e-8 then
		return b[1], b[2], b[3]
	end
	local fa, fb = ra or a, rb or b
	local mag = math.max(0.02, math.sqrt((fb[1] - fa[1]) ^ 2 + (fb[2] - fa[2]) ^ 2 + (fb[3] - fa[3]) ^ 2))
	if not isArm(name) then
		local p = moveFrac(el, mag, true, true)
		return a[1] + dx * p, a[2] + dy * p, a[3] + dz * p
	end
	-- which way is "in": +y turns the right arm in across the body (-y the left) at any raise; z swings the arm about
	-- the torso's forward axis, so it carries a hanging arm OUT for +z (right) but a raised one (x past 90 deg) IN, over
	-- the head (04_poses: wave's z +0.4 puts the hand in front of the face). zOut(x) = the out direction of z at raise x,
	-- smooth through 0 at horizontal (where z only twists the arm).
	local inS = name == "RightShoulder" and 1 or -1
	local function zOut(xx: number): number
		return inS * math.cos(xx)
	end
	local ry, rz = fb[2] - fa[2], fb[3] - fa[3]
	local yIn = ry * inS > 0.05
	-- uncrossing leads only for a real cross (a forward arm turned in by y), else a tilt of y on a raised arm would
	-- hold the raise back while z swings it over the head
	local yOut = ry * inS < -0.3 and fa[1] > 0.5 and fa[1] < 2.4
	-- z moving in keeps pace with the raise (lagging it leaves a big z on a near-horizontal arm, which swings the block
	-- about its off-axis R6 pivot into the torso), and then y keeps pace too (folding by both at once, as authored)
	local zIn = rz * zOut(fb[1]) < -0.05
	-- z moving out leads only where z really swings the arm (hanging or overhead, not near horizontal)
	local zLead = rz * zOut(fa[1]) > 0.05 and math.abs(math.cos(fa[1])) > 0.5
	if zIn then
		yIn = false
	end
	local lag = MOTION.ARC_LAG
	local elX = (yOut or zLead) and not (yIn or zIn) and el - lag or el
	-- a folded start (turned in by y, or by z for where the arm is) is already against the body: no dip back into it;
	-- a folded end gets no overshoot past it
	local function folded(v: { number }): boolean
		return v[2] * inS > 0.3 or v[3] * zOut(v[1]) < -0.2
	end
	local antOn = not folded(fa)
	local px = moveFrac(elX, mag, antOn, not folded(fb))
	local x = a[1] + dx * px
	-- y and z wait out the raise's anticipation (else they lead it by ANT_T and the arm twists about its off-axis R6
	-- pivot into the torso before it moves); z keeps time with the raise unless it leads
	local antT = (antOn and mag >= MOTION.BIG) and MOTION.ANT_T or 0
	local py = moveFrac((yIn and el - lag or el) - antT, mag, false, false)
	local pz = moveFrac((zLead and el or elX) - antT, mag, false, false)
	local z = a[3] + dz * pz
	-- overhead (x > 2.2) the head is right there: an anticipation or overshoot never lifts the arm past the higher of its
	-- two poses; the extra goes into a swing outward instead (same size, then settles)
	local top = math.max(a[1], b[1])
	if top > 2.2 and x > top then
		z += math.sign(zOut(top)) * (x - top)
		x = top
	end
	if x > MOTION.X_MAX and b[1] <= MOTION.X_MAX and a[1] <= MOTION.X_MAX then
		x = MOTION.X_MAX
	end
	-- a big raise bows out to the side on the way (an arc, not a straight lerp between two angle sets)
	local bow = MOTION.ARC_OUT * math.clamp(math.abs(fb[1] - fa[1]) / 1.5, 0, 1)
	if bow > 0 then
		z += zOut(x) * bow * math.sin(math.pi * math.clamp(px, 0, 1))
	end
	return x, a[2] + dy * py, z
end
-- held-pose segments (each time the held pose changes: pose keys, act() returns), worked out once per actor from
-- curPose so they match it exactly
local function poseSegs(A: any, curPose: any): { any }
	if A._segs then
		return A._segs
	end
	local times = {}
	for _, k in ipairs(A.poses) do
		if k.t >= 0 then
			table.insert(times, k.t)
		end
		if k.act then
			table.insert(times, k.t + k.act)
		end
	end
	table.sort(times)
	local segs = { { t = -math.huge, v = (curPose(A, -0.5)) } }
	for _, t in ipairs(times) do
		local v = (curPose(A, t))
		if t > segs[#segs].t and v ~= segs[#segs].v then
			table.insert(segs, { t = t, v = v })
		end
	end
	A._segs = segs
	return segs
end
-- where joint `name` stands when segment i starts: the previous move evaluated at that moment, worked out in order from
-- the first segment and kept (a new pose starts from wherever the last move had got to: no pop when keys come fast)
local function segFrom(segs: { any }, i: number, P: any, name: string): { number }
	local seg = segs[i]
	seg.from = seg.from or {}
	local f = seg.from[name]
	if f then
		return f
	end
	local prevSeg = segs[i - 1]
	local tgt = (P[prevSeg.v] or P.rest)[name] or ZERO3
	if i == 2 then
		f = tgt
	else
		local x, y, z = jointMove(name, segFrom(segs, i - 1, P, name), tgt, seg.t - prevSeg.t)
		f = { x, y, z }
	end
	seg.from[name] = f
	return f
end
-- this joint's pose value at lt with weight (anticipation, stagger, overshoot, settle, arcs)
local function poseJoint(A: any, curPose: any, P: any, name: string, lt: number): (number, number, number)
	local segs = poseSegs(A, curPose)
	local i = 1
	for n = 2, #segs do
		if segs[n].t <= lt then
			i = n
		else
			break
		end
	end
	local tgt = (P[segs[i].v] or P.rest)[name] or ZERO3
	if i == 1 then
		return tgt[1], tgt[2], tgt[3]
	end
	return jointMove(name, segFrom(segs, i, P, name), tgt, lt - segs[i].t)
end
-- secondary motion on a standing actor (added after clips, so nobody is frozen under a held clip or pose): breathing
-- in the chest and shoulders, small held head turns that change every ~1.5-2.3 s, a slow weight shift at the hips
-- with the waist leaning against it. ph = the actor's own phase. Returns dx, dy, dz for the joint.
local function hash01(n: number): number
	local v = math.sin(n * 12.9898 + 78.233) * 43758.5453
	return v - math.floor(v)
end
local function secondary(name: string, t: number, ph: number, w: number): (number, number, number)
	if w <= 0 then
		return 0, 0, 0
	end
	local breath = math.sin((t + ph) * 2 * math.pi / 3.6) -- one breath every 3.6 s
	local sway = math.sin((t + ph) * 2 * math.pi / 6.5) -- weight from foot to foot every 6.5 s
	if name == "Waist" then
		return 0.022 * breath * w, 0, -0.03 * sway * w
	elseif name == "RightShoulder" or name == "LeftShoulder" then
		return 0.02 * breath * w, 0, 0
	elseif name == "RightHip" or name == "LeftHip" then
		return 0, 0, 0.03 * sway * w -- both legs lean one way: the hips slide over the standing foot
	elseif name == "Neck" then
		-- micro-turns: a new small aim each beat, reached in 0.18 s and held (eyes-led, like a person listening)
		local beat = 1.5 + 0.8 * hash01(math.floor(ph * 7))
		local u = (t + ph) / beat
		local n = math.floor(u)
		local k = easeIO3((u - n) * beat / 0.18)
		local y0, y1 = (hash01(n) - 0.5) * 0.14, (hash01(n + 1) - 0.5) * 0.14
		local x0, x1 = (hash01(n + 0.5) - 0.5) * 0.06, (hash01(n + 1.5) - 0.5) * 0.06
		return (x0 + (x1 - x0) * k - 0.012 * breath) * w, (y0 + (y1 - y0) * k) * w, 0
	end
	return 0, 0, 0
end
-- clip keys as a smooth curve (monotone cubic per channel: the joint flows through the keys without stopping at each
-- one, and never goes past the values on either side, so no new reach); u per joint is shifted by CLIP_LEAD
local function hermite(p0: number, p1: number, m0: number, m1: number, h: number, s: number): number
	local s2, s3 = s * s, s * s * s
	return (2 * s3 - 3 * s2 + 1) * p0 + (s3 - 2 * s2 + s) * h * m0 + (-2 * s3 + 3 * s2) * p1 + (s3 - s2) * h * m1
end
local function slope(keys: { any }, i: number, jn: string, ch: number, loop: boolean, dur: number): number
	-- Fritsch-Carlson style: zero at a turning point, else the harmonic mean of the two side slopes
	local n = #keys
	local function val(j: number): number
		local v = keys[j][2][jn]
		return v and v[ch] or 0
	end
	local ip, inn = i - 1, i + 1
	local tp, tn
	if loop then
		-- the last key repeats the first on a loop
		if i == 1 or i == n then
			ip, inn = n - 1, 2
			tp, tn = keys[n - 1][1] - dur, keys[2][1]
		end
	elseif i == 1 or i == n then
		return 0
	end
	tp = tp or keys[ip][1]
	tn = tn or keys[inn][1]
	local t0 = keys[i][1]
	if i == n and loop then
		t0 = 0
	end
	local hp, hn = t0 - tp, tn - t0
	if hp <= 0 or hn <= 0 then
		return 0
	end
	local dp, dn = (val(i) - val(ip)) / hp, (val(inn) - val(i)) / hn
	if dp * dn <= 0 then
		return 0
	end
	return 2 / (1 / dp + 1 / dn) * 0.5 * (hp + hn) / math.max(hp, hn) -- harmonic mean, eased on uneven spacing
end
local function clipCurve(c: any, jn: string, u: number): { number }?
	local keys = c.keys
	local n = #keys
	if c.loop then
		u = u % c.dur
	end
	-- one-shot: past the end the last key holds, after a small overshoot along the last move
	local over = 0
	if not c.loop and u > c.dur then
		over = u - c.dur
		u = c.dur
	end
	u = math.max(u, 0)
	local i = n - 1
	for j = 1, n - 1 do
		if u <= keys[j + 1][1] then
			i = j
			break
		end
	end
	local a, b = keys[i], keys[i + 1]
	local va, vb = a[2][jn], b[2][jn]
	if not va and not vb then
		return nil
	end
	va = va or ZERO3 -- as clipAt: a joint new in b comes from 0, one missing from b holds a's value
	vb = vb or va
	local h = b[1] - a[1]
	local s = h > 0 and math.clamp((u - a[1]) / h, 0, 1) or 1
	local out = {}
	for ch = 1, 3 do
		if a[2][jn] == nil or b[2][jn] == nil then
			out[ch] = va[ch] + (vb[ch] - va[ch]) * easeIO3(s)
		else
			out[ch] = hermite(va[ch], vb[ch], slope(keys, i, jn, ch, c.loop, c.dur), slope(keys, i + 1, jn, ch, c.loop, c.dur), h, s)
		end
	end
	if over > 0 and not c.loop and n >= 2 then
		local lp = keys[n - 1][2][jn] or ZERO3
		local d = { vb[1] - lp[1], vb[2] - lp[2], vb[3] - lp[3] }
		if isArm(jn) then
			d[2], d[3] = 0, 0 -- arms overshoot on the raise only (see jointMove)
		end
		local mag = math.sqrt(d[1] * d[1] + d[2] * d[2] + d[3] * d[3])
		if mag >= MOTION.SMALL then
			local amt = math.min(MOTION.CLIP_OVER, MOTION.OVER_MAX / mag)
			local e = over / (MOTION.SETTLE + 0.1)
			local bump = e < 1 and math.sin(math.pi * e) * (1 - e) * 1.54 or 0 -- peaks at 1 near e = 0.35
			for ch = 1, 3 do
				out[ch] += d[ch] * amt * bump
			end
			if isArm(jn) and out[1] > MOTION.X_MAX and vb[1] <= MOTION.X_MAX then
				out[1] = MOTION.X_MAX
			end
		end
	end
	return out
end
local function clipAtW(c: any, u: number): { [string]: { number } }
	local out = {}
	local names = {}
	for _, k in ipairs(c.keys) do
		for jn in pairs(k[2]) do
			names[jn] = true
		end
	end
	for jn in pairs(names) do
		local v = clipCurve(c, jn, u + (MOTION.CLIP_LEAD[jn] or 0))
		if v then
			out[jn] = v
		end
	end
	return out
end

-- ============================================================ acting that reads on camera (engine pass 2, Dec 14)
-- Fable (F27): acting only +0.2, "most poses read unchanged": the weighted moves were right but small, and an actor
-- with no new key stood nearly still for the whole shot. Three defaults (off with motion "linear", like the rest):
--  1. ACCENT: on the word a face, pose or stock emote changes, the head and torso make a beat that fits the new
--     feeling (shock = chin up + lean back, sad = head drops + lean in, angry = lean in, sly = head tilt, happy =
--     chin up + tilt, else a nod), peaking at ACC_RISE s and settling to ACC_HOLD of it (a new attitude that holds
--     until the next beat, so the first and last frames of a shot differ).
--  2. IDLE BOOST: a stretch of more than IDLE_AFTER s with nothing going on (no key, clip, talk, emote or move) gets a
--     bigger, faster breath/weight shift and wider head turns (idleExtra(), boost 0..1). Busy actors keep the small one.
--  3. HEAD: talking bobs and tilts the head on the syllables; a look() turns the body a share of the way after the head
--     (the neck takes the same share back, so the gaze lands where it was keyed).
MOTION.ACC_RISE = 0.14
MOTION.ACC_SETTLE = 0.32
MOTION.ACC_HOLD = 0.45
MOTION.ACC_HANDOVER = 0.2 -- s: the last beat's held part hands over to a new one
MOTION.ACC_MERGE = 0.15 -- s: a face and a pose key this close are one beat
MOTION.IDLE_AFTER = 0.4
MOTION.IDLE_RAMP = 0.25
MOTION.LOOK_BODY = 0.5 -- share of a look() the body turns (RootJoint, half strength: ~25% of the turn in the world)
MOTION.LOOK_LAG = 0.12
MOTION.EMOTE_IN = 0.45 -- s: a stock emote's weight comes in/out over this (was 0.2 s: s29's cheer threw YWyn's arms
-- from his sides to straight up in ~0.1 s; peak blend speed now 3.3/s instead of 7.5/s)
MOTION.EMOTE_WARP = 0.35 -- s: an emote's own clock starts at rest and reaches full speed after this
-- Neck / Waist peaks per beat kind ({ x, y, z }: x = chin up / lean back, z = tilt). Waist runs at half strength on R6.
local ACC_KINDS: { [string]: { Neck: { number }, Waist: { number } } } = {
	back = { Neck = { 0.22, 0, 0.04 }, Waist = { 0.24, 0, 0 } },
	down = { Neck = { -0.26, 0, 0.05 }, Waist = { -0.2, 0, 0 } },
	fwd = { Neck = { -0.1, 0, 0 }, Waist = { -0.26, 0, 0 } },
	tilt = { Neck = { -0.04, 0.06, 0.2 }, Waist = { -0.06, 0, 0.06 } },
	up = { Neck = { 0.18, 0, 0.1 }, Waist = { 0.12, 0, 0 } },
	nod = { Neck = { -0.2, 0, 0.07 }, Waist = { -0.1, 0, 0 } },
}
local ACC_FACE: { [string]: string } = {
	shock = "back", gasp = "back", scared = "back", oops = "back", lookup = "back",
	sad = "down", cry = "down", sleepy = "down", bored = "down", worried = "down",
	angry = "fwd", yell = "fwd", determined = "fwd",
	suspicious = "tilt", confused = "tilt", sly = "tilt", smug = "tilt",
	happy = "up", joy = "up", laugh = "up", grin = "up", proud = "up",
}
local ACC_POSE: { [string]: string } = {
	shock = "back", recoil = "back", hands_head = "back", slump = "down", facepalm = "down", hold = "down", phone = "down",
	fists = "fwd", reach = "fwd", give = "fwd", point = "fwd", point_l = "fwd", think = "tilt", shrug = "tilt",
	cheer = "up", wave = "up",
}
local ACC_EMOTE: { [string]: string } = { cheer = "up", wave = "up", laugh = "up", point = "fwd" }
-- poses with the hands on the head: the head's beat shrinks to this share (motioncheck: else the head nods into the hands)
local ACC_NECK_SCALE: { [string]: number } = { hands_head = 0.2 }
-- the actor's beats, worked out once: { t, kind, sgn }
local function accentEvents(A: any, curPose: any): { any }
	if A._acc then
		return A._acc
	end
	local ev = {}
	for i, f in ipairs(A.faces) do
		if f.t >= 0 and i > 1 and f.v ~= A.faces[i - 1].v then
			table.insert(ev, { t = f.t, kind = ACC_FACE[f.v] or "nod", face = true })
		end
	end
	local segs = poseSegs(A, curPose)
	for i = 2, #segs do
		if segs[i].t >= 0 then
			table.insert(ev, { t = segs[i].t, kind = ACC_POSE[segs[i].v] or "nod" })
		end
	end
	for _, k in ipairs(A.anims or {}) do
		if k.t >= 0 and k.v and k.v ~= "sit" then
			table.insert(ev, { t = k.t, kind = ACC_EMOTE[k.v] or "nod" })
		end
	end
	table.sort(ev, function(a, b)
		return a.t < b.t
	end)
	-- merge beats that land together (the face says what it means: it wins)
	local out = {}
	for _, e in ipairs(ev) do
		local last = out[#out]
		if last and e.t - last.t < MOTION.ACC_MERGE then
			if e.face and not last.face then
				last.kind, last.face = e.kind, true
			end
		else
			table.insert(out, e)
		end
	end
	local h = #A.key
	for i, e in ipairs(out) do
		e.sgn = (i + h) % 2 == 0 and 1 or -1
	end
	A._acc = out
	return out
end
-- the beat envelope el s after it: up to 1 at ACC_RISE, then down to ACC_HOLD
local function accEnv(el: number): number
	if el <= 0 then
		return 0
	end
	if el < MOTION.ACC_RISE then
		return smooth(el / MOTION.ACC_RISE)
	end
	el -= MOTION.ACC_RISE
	return 1 - (1 - MOTION.ACC_HOLD) * easeIO3(el / MOTION.ACC_SETTLE)
end
local function accVec(e: any, name: string): { number }?
	local v = ACC_KINDS[e.kind] and ACC_KINDS[e.kind][name]
	if not v then
		return nil
	end
	return { v[1], v[2] * e.sgn, v[3] * e.sgn }
end
-- Neck / Waist offset from the beats at lt (the last beat over the held part of the one before, handed over smoothly)
local function accentAt(A: any, curPose: any, name: string, lt: number): (number, number, number)
	if name ~= "Neck" and name ~= "Waist" then
		return 0, 0, 0
	end
	local ev = accentEvents(A, curPose)
	local i = 0
	for n, e in ipairs(ev) do
		if e.t <= lt then
			i = n
		else
			break
		end
	end
	if i == 0 then
		return 0, 0, 0
	end
	local e = ev[i]
	local el = lt - e.t
	local x, y, z = 0, 0, 0
	local v = accVec(e, name)
	if v then
		local k = accEnv(el)
		x, y, z = v[1] * k, v[2] * k, v[3] * k
	end
	if i > 1 then
		local pv = accVec(ev[i - 1], name)
		if pv then
			local k = accEnv(e.t - ev[i - 1].t) * (1 - smooth(el / MOTION.ACC_HANDOVER))
			x, y, z = x + pv[1] * k, y + pv[2] * k, z + pv[3] * k
		end
	end
	return x, y, z
end
-- 0..1: the actor is in a stretch of more than IDLE_AFTER s with nothing going on (no beat, look, nod, jump, talk,
-- move, timed clip or emote): the whole stretch gets the boost, faded over IDLE_RAMP at its ends (a shot with no keys
-- for this actor is boosted from its first frame). animLoops = which stock emotes loop (kit ANIMS).
local function idleBoost(A: any, curPose: any, lt: number, animLoops: { [string]: boolean }): number
	local last, nxt = -math.huge, math.huge
	local function upd(t0: number, t1: number) -- something went on from t0 to t1
		if t0 <= lt then
			last = math.max(last, math.min(t1, lt))
		end
		if t0 > lt then
			nxt = math.min(nxt, t0)
		end
	end
	for _, e in ipairs(accentEvents(A, curPose)) do
		upd(e.t, e.t + MOTION.ACC_RISE + MOTION.ACC_SETTLE)
	end
	for _, k in ipairs(A.looks) do
		if k.t >= 0 then
			upd(k.t, k.t + 0.35)
		end
	end
	for _, k in ipairs(A.nods) do
		upd(k.t, k.t + 0.35)
	end
	for _, k in ipairs(A.shakes) do
		upd(k.t, k.t + 0.5)
	end
	for _, k in ipairs(A.jumps) do
		upd(k.t, k.t + 0.45)
	end
	for _, k in ipairs(A.talks) do
		upd(k.t, k.t1)
	end
	for _, k in ipairs(A.moves) do
		upd(k.t, k.t1)
	end
	-- a clip or emote is busy for its dur, else until it has played through (a loop: until the next key)
	local function keyed(list: { any }, len: (any) -> number)
		for i, k in ipairs(list) do
			if k.v then
				local nk = list[i + 1]
				local e = k.t + (k.dur or len(k))
				if nk then
					e = math.min(e, nk.t)
				end
				upd(math.max(k.t, -10), e)
			end
		end
	end
	keyed(A.clips, function(k: any): number
		local c = CLIPS[k.v]
		if not c then
			return 0
		end
		return c.loop and math.huge or c.dur / math.max(k.speed or 1, 0.05) + 0.2
	end)
	keyed(A.anims or {}, function(k: any): number
		return (animLoops[k.v] or k.v == "sit") and math.huge or 2.0
	end)
	if nxt - last <= MOTION.IDLE_AFTER then
		return 0
	end
	return smooth((lt - last) / MOTION.IDLE_RAMP) * smooth((nxt - lt) / MOTION.IDLE_RAMP)
end
-- extra secondary motion for an idle actor (boost 0..1), on top of secondary()
local function idleExtra(name: string, t: number, ph: number, b: number): (number, number, number)
	if b <= 0 then
		return 0, 0, 0
	end
	local br = math.sin((t + ph) * 2 * math.pi / 2.2) -- a fuller, quicker breath
	local sh = math.sin((t + ph) * 2 * math.pi / 3.0 + 1.1) -- weight from foot to foot
	if name == "Waist" then
		return 0.04 * br * b, 0.05 * math.sin((t + ph) * 2 * math.pi / 4.1) * b, -0.06 * sh * b
	elseif name == "RightShoulder" or name == "LeftShoulder" then
		return 0.035 * br * b, 0, 0
	elseif name == "RightHip" or name == "LeftHip" then
		return 0, 0, 0.06 * sh * b
	elseif name == "Neck" then
		-- wider held head turns (a new aim each ~1.1-1.6 s, reached in 0.22 s) and a tilt that drifts
		local beat = 1.1 + 0.5 * hash01(math.floor(ph * 5) + 3)
		local u = (t + ph) / beat
		local n = math.floor(u)
		local k = easeIO3((u - n) * beat / 0.22)
		local y0, y1 = (hash01(n + 7) - 0.5) * 0.3, (hash01(n + 8) - 0.5) * 0.3
		return -0.02 * br * b, (y0 + (y1 - y0) * k) * b, 0.06 * math.sin((t + ph) * 2 * math.pi / 3.3) * b
	end
	return 0, 0, 0
end
-- talking: the head bobs on the syllables and tilts, the chest leans with it (w = how much they are talking, 0..1)
local function talkHead(name: string, t: number, ph: number, w: number): (number, number, number)
	if w <= 0 then
		return 0, 0, 0
	end
	if name == "Neck" then
		return 0.08 * math.sin((t + ph) * 2 * math.pi / 0.52) * w, 0.05 * math.sin((t + ph) * 2 * math.pi / 1.7) * w,
			0.06 * math.sin((t + ph) * 2 * math.pi / 1.3 + 0.6) * w
	elseif name == "Waist" then
		return -0.04 * (0.5 + 0.5 * math.sin((t + ph) * 2 * math.pi / 1.04)) * w, 0, 0
	end
	return 0, 0, 0
end
-- stock emote weight el s after its key (weighted = eased over EMOTE_IN, else the old 0.2 s smoothstep)
local function emoteW(el: number, weighted: boolean): number
	if weighted then
		return smooth(el / MOTION.EMOTE_IN)
	end
	return smooth(el / 0.2)
end
-- an emote's clock el s after its key: starts at speed 0, full speed from EMOTE_WARP (so a clip whose first frames
-- throw the arms up plays them slowly while its weight comes in)
local function emoteClock(el: number, weighted: boolean): number
	local B = MOTION.EMOTE_WARP
	if not weighted or el <= 0 then
		return el
	end
	if el < B then
		return el * el / (2 * B)
	end
	return el - B / 2
end
