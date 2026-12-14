-- motioncheck.luau (lune): the weighted-motion check (kit/src/06_motion.lua) on an R6 joint model, no Studio needed.
-- Usage (repo root): lune run kit/motioncheck.luau
-- For every pose -> pose move, every clip, and every pose -> clip blend, the arm paths are sampled at 240 Hz with the
-- real kit code (04_poses + 06_motion + 10_run's curPose) and the real R6 joint frames (Motor6D C0/C1 of a stock R6 rig,
-- R6MAP from 03_joints). An arm's lower 3/4 (shoulder top excluded: it sits on the torso by design) is a 0.45-radius
-- capsule; its depth into the torso box (2x2x1) and the head (0.62 ball) is measured. Fails if a weighted path goes
-- deeper than the old linear path AND than both of its end poses (+0.05 studs, a graze), if a settle does not land exactly on
-- its target, or if an anticipation/overshoot passes its cap.
local fs = require("@lune/fs")
local luau = require("@lune/luau")

-- ---------------------------------------------------------------- a small CFrame (rotation matrix + position)
type CF = { p: { number }, r: { { number } } }
local function mk(p: { number }, r: { { number } }): CF
	return { p = p, r = r }
end
local function rx(a: number)
	local c, s = math.cos(a), math.sin(a)
	return { { 1, 0, 0 }, { 0, c, -s }, { 0, s, c } }
end
local function ry(a: number)
	local c, s = math.cos(a), math.sin(a)
	return { { c, 0, s }, { 0, 1, 0 }, { -s, 0, c } }
end
local function rz(a: number)
	local c, s = math.cos(a), math.sin(a)
	return { { c, -s, 0 }, { s, c, 0 }, { 0, 0, 1 } }
end
local function mm(a, b)
	local o = { { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 } }
	for i = 1, 3 do
		for j = 1, 3 do
			o[i][j] = a[i][1] * b[1][j] + a[i][2] * b[2][j] + a[i][3] * b[3][j]
		end
	end
	return o
end
local function mv(a, v)
	return { a[1][1] * v[1] + a[1][2] * v[2] + a[1][3] * v[3], a[2][1] * v[1] + a[2][2] * v[2] + a[2][3] * v[3], a[3][1] * v[1] + a[3][2] * v[2] + a[3][3] * v[3] }
end
local function tr(a)
	return { { a[1][1], a[2][1], a[3][1] }, { a[1][2], a[2][2], a[3][2] }, { a[1][3], a[2][3], a[3][3] } }
end
local function mul(a: CF, b: CF): CF
	local q = mv(a.r, b.p)
	return mk({ a.p[1] + q[1], a.p[2] + q[2], a.p[3] + q[3] }, mm(a.r, b.r))
end
local function inv(a: CF): CF
	local t = tr(a.r)
	local q = mv(t, a.p)
	return mk({ -q[1], -q[2], -q[3] }, t)
end
local function angles(x: number, y: number, z: number): CF -- CFrame.Angles = Rx * Ry * Rz
	return mk({ 0, 0, 0 }, mm(mm(rx(x), ry(y)), rz(z)))
end
local function at(x: number, y: number, z: number): CF
	return mk({ x, y, z }, { { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } })
end
local function point(a: CF, v: { number }): { number }
	local q = mv(a.r, v)
	return { a.p[1] + q[1], a.p[2] + q[2], a.p[3] + q[3] }
end

-- ---------------------------------------------------------------- the kit code (pure parts only)
local src = ""
for _, f in ipairs({ "03_joints.lua", "04_poses.lua", "05_helpers.lua", "06_motion.lua" }) do
	src ..= fs.readFile("kit/src/" .. f) .. "\n"
end
local run = fs.readFile("kit/src/10_run.lua")
local cp0 = string.find(run, "local function lastKey", 1, true)
local cp1 = string.find(run, "-- position (set x, z)", 1, true)
local c0 = string.find(run, "local function curPose", 1, true)
local c1 = string.find(run, "-- actor's world frame", 1, true)
assert(cp0 and cp1 and c0 and c1, "10_run.lua: lastKey/curPose not found")
src ..= string.sub(run, cp0, cp1 - 1) .. string.sub(run, c0, c1 - 1)
src ..= "\nreturn { P = P, CLIPS = CLIPS, clipAt = clipAt, clipAtW = clipAtW, jointMove = jointMove, poseJoint = poseJoint,"
	.. " curPose = curPose, smooth = smooth, secondary = secondary, MOTION = MOTION, R6MAP = R6MAP,"
	.. " ACC_KINDS = ACC_KINDS, accentAt = accentAt, idleExtra = idleExtra, talkHead = talkHead, emoteW = emoteW,"
	.. " emoteClock = emoteClock, ACC_NECK_SCALE = ACC_NECK_SCALE, idleBoost = idleBoost }\n"
local K = luau.load(src, {
	debugName = "kit",
	environment = setmetatable({
		CFrame = { Angles = function(x, y, z)
			return angles(x, y, z)
		end },
		log = function() end,
	}, { __index = getfenv() }),
})()
local P, CLIPS, MOTION = K.P, K.CLIPS, K.MOTION

-- ---------------------------------------------------------------- R6 rig (stock Motor6D frames)
local HP = math.pi / 2
local RS_C0, RS_C1 = mul(at(1, 0.5, 0), angles(0, HP, 0)), mul(at(-0.5, 0.5, 0), angles(0, HP, 0))
local LS_C0, LS_C1 = mul(at(-1, 0.5, 0), angles(0, -HP, 0)), mul(at(0.5, 0.5, 0), angles(0, -HP, 0))
local NK_C0, NK_C1 = mul(at(0, 1, 0), angles(-HP, 0, math.pi)), mul(at(0, -0.5, 0), angles(-HP, 0, math.pi))
local TORSO = at(0, 0, 0)
local function armCF(side: string, v: { number }): CF
	local c0, c1 = side == "R" and RS_C0 or LS_C0, side == "R" and RS_C1 or LS_C1
	local m = K.R6MAP[side == "R" and "RightShoulder" or "LeftShoulder"](v[1], v[2], v[3])
	return mul(mul(TORSO, mul(c0, m)), inv(c1))
end
local function headCF(v: { number }): CF
	return mul(mul(TORSO, mul(NK_C0, K.R6MAP.Neck(v[1], v[2], v[3]))), inv(NK_C1))
end
-- depth of a ball (centre p, radius r) into an axis box (centre cf, half sizes h)
local function depth(cf: CF, h: { number }, p: { number }, r: number): number
	local l = point(inv(cf), p)
	local dx, dy, dz = math.abs(l[1]) - h[1], math.abs(l[2]) - h[2], math.abs(l[3]) - h[3]
	local outside = math.sqrt(math.max(dx, 0) ^ 2 + math.max(dy, 0) ^ 2 + math.max(dz, 0) ^ 2)
	local inside = math.min(math.max(dx, dy, dz), 0)
	return math.max(0, r - (outside + inside))
end
local R = 0.45
local function pen(j: { [string]: { number } }): (number, string)
	local worst, what = 0, ""
	local head = headCF(j.Neck or { 0, 0, 0 })
	for _, side in ipairs({ "R", "L" }) do
		local v = j[side == "R" and "RightShoulder" or "LeftShoulder"] or { 0, 0, 0 }
		local a = armCF(side, v)
		for s = 0, 6 do
			local y = 0.1 - s * (1.0 / 6) * 1.1 -- arm axis from just under the shoulder top to the hand end
			local p = point(a, { 0, y - 0.0, 0 })
			local dt = depth(TORSO, { 1, 1, 0.5 }, p, R)
			-- the R6 head mesh is a rounded 1.2-stud drum: a ball of 0.62 about the Head part's centre
			local hd = math.sqrt((p[1] - head.p[1]) ^ 2 + (p[2] - head.p[2]) ^ 2 + (p[3] - head.p[3]) ^ 2)
			local dh = math.max(0, R + 0.62 - hd)
			if dt > worst then
				worst, what = dt, side .. " arm in torso"
			end
			if dh > worst then
				worst, what = dh, side .. " arm in head"
			end
		end
	end
	return worst, what
end

local JN = { "RightShoulder", "LeftShoulder", "Neck", "Waist", "RightHip", "LeftHip" }
local function poseV(name: string): { [string]: { number } }
	local o = {}
	for _, jn in ipairs(JN) do
		o[jn] = (P[name] or P.rest)[jn] or { 0, 0, 0 }
	end
	return o
end
local TOL = 0.05 -- studs: a graze (the capsule is 0.45 round, the R6 arm block 0.5 thick); deeper = a real cut-through
local fails, checks = 0, 0
-- pops: the most any joint channel moves between two 240 Hz samples (a flip in a move's shape would jump)
local STEP_MAX = 0.25 -- rad per 1/240 s = 60 rad/s (a full 3 rad swing peaks near 40 on the cubic ease)
local stepWorst, stepWhat, stepFails = 0, "", 0
local function stepCheck(label: string, prev: any, cur: any)
	if not prev then
		return
	end
	for jn, v in pairs(cur) do
		local p0 = prev[jn]
		if p0 then
			for ch = 1, 3 do
				local d = math.abs(v[ch] - p0[ch])
				if d > stepWorst then
					stepWorst, stepWhat = d, label .. " " .. jn
				end
				if d > STEP_MAX then
					stepFails += 1
					if stepFails <= 10 then
						print(string.format("POP %s %s ch%d jumps %.3f rad in one 1/240 s step", label, jn, ch, d))
					end
				end
			end
		end
	end
end
local worstGain, worstWhat = 0, ""
local function judge(label: string, newMax: number, oldMax: number, ends: number, what: string)
	checks += 1
	local allowed = math.max(oldMax, ends) + TOL
	local gain = newMax - math.max(oldMax, ends)
	if gain > worstGain then
		worstGain, worstWhat = gain, label .. " (" .. what .. ")"
	end
	if newMax > allowed then
		fails += 1
		print(string.format("FAIL %s: new path %.3f deep vs old %.3f / ends %.3f  (%s)", label, newMax, oldMax, ends, what))
	end
end

-- 1. every pose -> pose move (each joint through curPose/poseJoint exactly as applyActor runs it)
local names = {}
for n in pairs(P) do
	table.insert(names, n)
end
table.sort(names)
local DT = 1 / 240
local capFails = 0
for _, a in ipairs(names) do
	for _, b in ipairs(names) do
		if a ~= b then
			local A = { key = "x", poses = { { t = -1, v = a }, { t = 0, v = b } } }
			local va, vb = poseV(a), poseV(b)
			local newMax, oldMax, what = 0, 0, ""
			local ends = math.max((pen(va)), (pen(vb)))
			local last = nil
			for t = 0, 1.0, DT do
				local j, o = {}, {}
				local k = K.smooth(t / 0.18)
				for _, jn in ipairs(JN) do
					local x, y, z = K.poseJoint(A, K.curPose, P, jn, t)
					j[jn] = { x, y, z }
					o[jn] = { va[jn][1] + (vb[jn][1] - va[jn][1]) * k, va[jn][2] + (vb[jn][2] - va[jn][2]) * k, va[jn][3] + (vb[jn][3] - va[jn][3]) * k }
					-- caps: never more than ANT_MAX before / OVER_MAX past the move on any channel, x never past X_MAX
					for ch = 1, 3 do
						local lo, hi = math.min(va[jn][ch], vb[jn][ch]), math.max(va[jn][ch], vb[jn][ch])
						local v = j[jn][ch]
						local cap = math.max(MOTION.OVER_MAX, MOTION.ANT_MAX) + MOTION.ARC_OUT + 1e-6
						if v < lo - cap or v > hi + cap then
							capFails += 1
							print(string.format("CAP %s->%s %s ch%d %.3f outside [%.3f, %.3f]", a, b, jn, ch, v, lo, hi))
						end
						if (jn == "RightShoulder" or jn == "LeftShoulder") and ch == 1 and v > math.max(MOTION.X_MAX, vb[jn][1]) + 1e-6 then
							capFails += 1
							print(string.format("CAP %s->%s %s x %.3f past straight up", a, b, jn, v))
						end
					end
				end
				stepCheck(a .. "->" .. b, last, j)
				last = j
				local pn, w = pen(j)
				if pn > newMax then
					newMax, what = pn, w .. string.format(" t=%.2f", t)
				end
				oldMax = math.max(oldMax, (pen(o)))
			end
			-- settled: exactly on the target
			for _, jn in ipairs(JN) do
				local x, y, z = K.poseJoint(A, K.curPose, P, jn, 1.0)
				if math.abs(x - vb[jn][1]) + math.abs(y - vb[jn][2]) + math.abs(z - vb[jn][3]) > 1e-9 then
					capFails += 1
					print(string.format("SETTLE %s->%s %s not on target at 1 s", a, b, jn))
				end
			end
			judge(a .. "->" .. b, newMax, oldMax, ends, what)
		end
	end
end

-- 2. every clip: the new curve (monotone cubic, per-joint lead/lag, end overshoot) vs the old smoothstep keys
local clipNames = {}
for n in pairs(CLIPS) do
	table.insert(clipNames, n)
end
table.sort(clipNames)
local rest = poseV("rest")
local function withRest(v: { [string]: { number } }): { [string]: { number } }
	local o = table.clone(rest)
	for k, x in pairs(v) do
		o[k] = x
	end
	return o
end
for _, cn in ipairs(clipNames) do
	local c = CLIPS[cn]
	local newMax, oldMax, what = 0, 0, ""
	local span = c.dur + (c.loop and 0 or 0.4)
	for u = 0, span, DT do
		local pn, w = pen(withRest(K.clipAtW(c, u)))
		if pn > newMax then
			newMax, what = pn, w .. string.format(" u=%.2f", u)
		end
		oldMax = math.max(oldMax, (pen(withRest(K.clipAt(c, u)))))
	end
	judge("clip " .. cn, newMax, oldMax, 0, what)
	-- 3. into this clip from every pose and back out (jointMove blends vs the old 0.15 s crossfade)
	for _, pn0 in ipairs(names) do
		local under = poseV(pn0)
		local nMax, oMax, w2 = 0, 0, ""
		local ends = 0
		local c0 = K.clipAtW(c, 0)
		local last = nil
		for u = 0, 0.9, DT do
			local cv = K.clipAtW(c, u)
			local cvo = K.clipAt(c, u)
			local j, o = table.clone(under), table.clone(under)
			local kw = K.smooth(u / 0.15)
			for jn, v in pairs(cv) do
				local x, y, z = K.jointMove(jn, under[jn] or { 0, 0, 0 }, v, u, under[jn] or { 0, 0, 0 }, c0[jn])
				j[jn] = { x, y, z }
			end
			for jn, v in pairs(cvo) do
				local f = under[jn] or { 0, 0, 0 }
				o[jn] = { f[1] + (v[1] - f[1]) * kw, f[2] + (v[2] - f[2]) * kw, f[3] + (v[3] - f[3]) * kw }
			end
			stepCheck("clip " .. cn .. " from " .. pn0, last, j)
			last = j
			local p1, ww = pen(j)
			if p1 > nMax then
				nMax, w2 = p1, ww .. string.format(" u=%.2f", u)
			end
			oMax = math.max(oMax, (pen(o)))
			ends = math.max(ends, (pen(withRest(cv))))
		end
		judge("clip " .. cn .. " from " .. pn0, nMax, oMax, math.max(ends, (pen(under))), w2)
		-- and back out of it (clip(t, name, { dur }) ends: the clip plays on under the blend)
		local cd = c.loop and c.dur * 0.5 or c.dur
		local cEnd = K.clipAtW(c, cd)
		nMax, oMax, w2, ends = 0, 0, "", 0
		local lastO = nil
		for e = 0, 0.6, DT do
			local cv = K.clipAtW(c, cd + e)
			local cvo = K.clipAt(c, cd + e)
			local j, o = table.clone(under), table.clone(under)
			local kw = 1 - K.smooth(e / 0.15)
			for jn, v in pairs(cv) do
				local x, y, z = K.jointMove(jn, v, under[jn] or { 0, 0, 0 }, e, cEnd[jn], under[jn] or { 0, 0, 0 })
				j[jn] = { x, y, z }
			end
			for jn, v in pairs(cvo) do
				local f = under[jn] or { 0, 0, 0 }
				o[jn] = { f[1] + (v[1] - f[1]) * kw, f[2] + (v[2] - f[2]) * kw, f[3] + (v[3] - f[3]) * kw }
			end
			stepCheck("clip " .. cn .. " out to " .. pn0, lastO, j)
			lastO = j
			local p1, ww = pen(j)
			if p1 > nMax then
				nMax, w2 = p1, ww .. string.format(" e=%.2f", e)
			end
			oMax = math.max(oMax, (pen(o)))
			ends = math.max(ends, (pen(withRest(cv))))
		end
		judge("clip " .. cn .. " out to " .. pn0, nMax, oMax, math.max(ends, (pen(under))), w2)
	end
end

-- 4. fast pose chains (a new pose before the last one settled starts from where the arm had got to): no pops, no
-- cut-through deeper than the old tweens of the same chain
local seed = 7
local function rnd(n: number): number
	seed = (seed * 1103515245 + 12345) % 2147483648
	return (seed % n) + 1
end
for run = 1, 300 do
	local list = { { t = -1, v = names[rnd(#names)] } }
	local t = 0
	for _ = 1, 4 do
		t += 0.08 + 0.05 * rnd(5)
		if rnd(3) == 1 then
			table.insert(list, { t = t, v = names[rnd(#names)], act = 0.2 + 0.1 * rnd(4) })
		else
			table.insert(list, { t = t, v = names[rnd(#names)] })
		end
	end
	local A = { key = "c", poses = list }
	local last, newMax, oldMax, what = nil, 0, 0, ""
	local endsMax = 0
	for tt = 0, t + 1.2, DT do
		local j, o = {}, {}
		local pose, prev, since = K.curPose(A, tt)
		local k = K.smooth((tt - since) / 0.18)
		local pa, pb = poseV(prev), poseV(pose)
		for _, jn in ipairs(JN) do
			local x, y, z = K.poseJoint(A, K.curPose, P, jn, tt)
			j[jn] = { x, y, z }
			o[jn] = { pa[jn][1] + (pb[jn][1] - pa[jn][1]) * k, pa[jn][2] + (pb[jn][2] - pa[jn][2]) * k, pa[jn][3] + (pb[jn][3] - pa[jn][3]) * k }
		end
		endsMax = math.max(endsMax, (pen(pb)))
		stepCheck("chain " .. run, last, j)
		last = j
		local pn, w = pen(j)
		if pn > newMax then
			newMax, what = pn, w .. string.format(" t=%.2f", tt)
		end
		oldMax = math.max(oldMax, (pen(o)))
	end
	local names2 = {}
	for _, k in ipairs(list) do
		table.insert(names2, k.v .. (k.act and "*" or ""))
	end
	judge("chain " .. table.concat(names2, ">"), newMax, oldMax, endsMax, what)
end

-- 5. secondary motion stays small
local sMax = 0
for t = 0, 20, 0.01 do
	for _, jn in ipairs(JN) do
		local x, y, z = K.secondary(jn, t, 3.7, 1)
		sMax = math.max(sMax, math.abs(x), math.abs(y), math.abs(z))
	end
end
if sMax > 0.1 then
	capFails += 1
	print(string.format("SECONDARY too big: %.3f rad", sMax))
end

-- 6. acting beats (engine pass 2): a beat, the talking head and the body-follow never put the head into an arm deeper
-- than the pose alone (+TOL); the idle boost stays modest; beats, emote weights and clocks never pop
local accFails = 0
local function neckWith(base: { number }, ax: number, ay: number, az: number): { number }
	local x = base[1] + ax -- the same clamp as applyActor
	if ax < 0 then
		x = math.max(x, math.min(base[1], -0.6))
	else
		x = math.min(x, math.max(base[1], 0.55))
	end
	return { x, base[2] + ay, base[3] + az }
end
local held = {}
for name in pairs(P) do
	table.insert(held, { "pose " .. name, poseV(name), name })
end
for cname, c in pairs(CLIPS) do
	for _, k in ipairs(c.keys) do
		local v = withRest(k[2])
		table.insert(held, { "clip " .. cname .. "@" .. k[1], v })
	end
end
for _, h in ipairs(held) do
	local base = h[2]
	local own = pen(base)
	local neck = base.Neck or { 0, 0, 0 }
	for kind, kv in pairs(K.ACC_KINDS) do
		for _, sg in ipairs({ 1, -1 }) do
			-- peak beat + the biggest talking bob, both ways
			for _, tb in ipairs({ 0.08, -0.08 }) do
				local j = table.clone(base)
				local room = h[3] and K.ACC_NECK_SCALE[h[3]] or 1
				j.Neck = neckWith(neck, (kv.Neck[1] + tb) * room, (kv.Neck[2] * sg + 0.05 * sg) * room, (kv.Neck[3] * sg + 0.06 * sg) * room)
				local d, what = pen(j)
				checks += 1
				if d > own + TOL then
					accFails += 1
					print(string.format("ACCENT %s %s%s: %.3f deep vs pose %.3f (%s)", h[1], kind, sg > 0 and "+" or "-", d, own, what))
				end
			end
		end
	end
end
local iMax = 0
for t = 0, 20, 0.01 do
	for _, jn in ipairs(JN) do
		local x, y, z = K.secondary(jn, t, 3.7, 1)
		local ex, ey, ez = K.idleExtra(jn, t, 3.7, 1)
		iMax = math.max(iMax, math.abs(x + ex), math.abs(y + ey), math.abs(z + ez))
	end
end
if iMax > 0.25 then
	accFails += 1
	print(string.format("IDLE BOOST too big: %.3f rad", iMax))
end
do -- a beat run: faces and poses landing close together and far apart (hand-overs must not pop)
	local A = { key = "Chk", poses = { { t = -1, v = "rest" }, { t = 0.3, v = "shrug" }, { t = 0.9, v = "rest" } },
		faces = { { t = -1, v = "neutral" }, { t = 0.05, v = "shock" }, { t = 0.25, v = "sad" }, { t = 0.6, v = "angry" }, { t = 0.68, v = "happy" } },
		anims = { { t = 1.2, v = "cheer" } } }
	local prev
	local bMax = 0
	for i = 0, 2 * 240 do
		local t = i / 240
		local cur = {}
		for _, jn in ipairs({ "Neck", "Waist" }) do
			local x, y, z = K.accentAt(A, K.curPose, jn, t)
			cur[jn] = { x, y, z }
			if prev then
				for ch = 1, 3 do
					bMax = math.max(bMax, math.abs(cur[jn][ch] - prev[jn][ch]))
				end
			end
		end
		prev = cur
	end
	-- the idle boost fades in and out (never switches) round beats, a one-shot clip, a looping emote, a talk, a move
	A.looks, A.nods, A.shakes, A.jumps = { { t = 2.6, yaw = 30, pitch = 0 } }, {}, {}, {}
	A.talks, A.moves = { { t = 4.0, t1 = 4.6 } }, { { t = 6.0, t1 = 6.5 } }
	A.clips = { { t = 3.0, v = "pickup", speed = 1 }, { t = 7.5, v = "talk", speed = 1, dur = 0.8 } }
	A.anims = { { t = 1.2, v = "cheer", speed = 1, at = 0 }, { t = 5.0, v = "laugh", speed = 1, at = 0, dur = 0.6 } }
	A._acc, A._segs = nil, nil
	local b0, iStep, iSeen = nil, 0, 0
	for i = 0, 10 * 240 do
		local b = K.idleBoost(A, K.curPose, i / 240, { laugh = true })
		if b0 then
			iStep = math.max(iStep, math.abs(b - b0))
		end
		iSeen = math.max(iSeen, b)
		b0 = b
	end
	if iStep > 0.04 or iSeen < 1 then -- (0.25 s smoothstep peaks at 0.025 a step)
		accFails += 1
		print(string.format("IDLE BOOST switches (%.3f in one step) or never reaches 1 (%.2f)", iStep, iSeen))
	end
	if bMax > 0.03 then -- 7 rad/s: a beat is quick, never a pop
		accFails += 1
		print(string.format("BEAT pops: %.3f rad in one 1/240 s step", bMax))
	end
	local w0, c0 = K.emoteW(-0.1, true), K.emoteClock(-0.1, true)
	for i = 1, 240 do
		local t = i / 240 - 0.1
		local w, c = K.emoteW(t, true), K.emoteClock(t, true)
		local slope = (c - c0) * 240
		if w < w0 - 1e-9 or w - w0 > 0.015 or slope < -1e-6 or slope > 1 + 1e-6 or (t > 0.36 and math.abs(slope - 1) > 1e-6) then
			accFails += 1
			print(string.format("EMOTE blend/clock jumps at %.3f s (w %.3f -> %.3f, clock slope %.3f)", t, w0, w, slope))
			break
		end
		w0, c0 = w, c
	end
	print(string.format("beats: biggest step %.4f rad / (1/240 s); idle boost <= %.3f rad", bMax, iMax))
end
capFails += accFails

print(string.format("motioncheck: %d paths, %d deeper than old/ends, %d cap/settle faults, %d pops; worst added depth %.3f studs at %s; biggest step %.3f rad (%s); secondary <= %.3f rad",
	checks, fails, capFails, stepFails, worstGain, worstWhat, stepWorst, stepWhat, sMax))
if fails + capFails + stepFails > 0 then
	error("motioncheck failed")
end
