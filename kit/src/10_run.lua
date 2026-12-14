
-- ============================================================ evaluating the recorded keys at a shot's local time
local DIST = { ECU = 2.4, CU = 3.3, MCU = 4.6, MED = 6.5, FULL = 9, WIDE = 14 }
local function distOf(d: any): number
	if type(d) == "number" then
		return d
	end
	return DIST[d] or 6.5
end
local function lerpN(a: number, b: number, k: number): number
	return a + (b - a) * k
end
local function lastKey(list: { any }, lt: number): (any, any)
	local cur, prev = nil, nil
	for _, k in ipairs(list) do
		if k.t <= lt then
			prev = cur
			cur = k
		else
			break
		end
	end
	return cur, prev
end
-- position (set x, z), moving?, move kind, travel direction (set x, z)
local function actorXZ(A: any, lt: number): ({ number }, boolean, string?, { number }?)
	local p = A.pos
	for _, m in ipairs(A.moves) do
		if lt >= m.t1 then
			p = m.to
		elseif lt > m.t then
			local k = (lt - m.t) / (m.t1 - m.t)
			local from = p
			return { lerpN(from[1], m.to[1], k), lerpN(from[2], m.to[2], k) }, m.kind ~= "move", m.kind, { m.to[1] - from[1], m.to[2] - from[2] }
		else
			break
		end
	end
	return p, false, nil, nil
end
local function setCF(s: any): CFrame
	return SETS[s.setName] or SETS.beach
end
local function xzWorld(s: any, xz: { number }): Vector3
	return (setCF(s) * CFrame.new(xz[1], 0, -xz[2])).Position
end
local function yawToDir(s: any, yaw: any, A: any?): Vector3
	local base = setCF(s)
	if type(yaw) == "string" then
		if yaw == "back" then
			return -base.LookVector
		elseif yaw == "left" then
			return -base.RightVector
		elseif yaw == "right" then
			return base.RightVector
		end
		for _, B in ipairs(s.actors) do -- another actor's key: face them (at their start spot)
			if B.key == yaw and B ~= A and A then
				return flat(xzWorld(s, B.pos) - xzWorld(s, A.pos))
			end
		end
		return base.LookVector
	elseif type(yaw) == "number" then
		return CFrame.Angles(0, math.rad(yaw), 0) * base.LookVector
	end
	return base.LookVector
end
local groundCache: { [string]: { any } } = {}
local function groundAt(s: any, A: any, w: Vector3, moving: boolean): Vector3
	local key = s.id .. "/" .. A.key
	if not moving then
		local c = groundCache[key]
		if c and (c[1] - w).Magnitude < 0.01 then
			return c[2]
		end
	end
	local g, wet = ground(w)
	if wet then -- never stand in the lake: walk back toward the set's middle until dry
		local base = setCF(s).Position
		for k = 1, 12 do
			local g2, wet2 = ground(w:Lerp(base, k / 12))
			if not wet2 then
				g = g2
				if not moving then
					log("gate FEET", s.id, A.key, "was in water, moved", string.format("%.1f", (g2 - w).Magnitude))
				end
				break
			end
		end
	end
	if not moving then
		groundCache[key] = { w, g }
	end
	return g
end
local function curPose(A: any, lt: number): (string, string, number, number?)
	-- returns pose, previous pose, time it started, act hold
	local cur, prev, since = A.poses[1].v, A.poses[1].v, -1
	local base = cur
	for _, k in ipairs(A.poses) do
		if k.t > lt then
			break
		end
		if k.act then
			if lt < k.t + k.act then
				prev, cur, since = cur, k.v, k.t
			else
				prev, cur, since = k.v, base, k.t + k.act
			end
		elseif k.t >= 0 then
			prev, cur, since = cur, k.v, k.t
			base = k.v
		end
	end
	return cur, prev, since
end
-- actor's world frame (feet on the ground) at local time lt
local function actorCF(s: any, A: any, lt: number): (CFrame, boolean, string?)
	local xz, moving, kind, dir = actorXZ(A, lt)
	local w = xzWorld(s, xz)
	local g = groundAt(s, A, w, moving)
	local look = yawToDir(s, A.yaw, A)
	local tk, tp = lastKey(A.turns, lt)
	if moving and dir and (not tk or tk.t < (A.moves[1] and A.moves[1].t or 0)) then
		local base = setCF(s)
		look = flat(base.RightVector * dir[1] + base.LookVector * dir[2])
	elseif tk then
		local a0 = tp and yawToDir(s, tp.v, A) or yawToDir(s, A.yaw, A)
		local a1 = yawToDir(s, tk.v, A)
		local k = smooth((lt - tk.t) / 0.2)
		look = flat(a0:Lerp(a1, k))
	end
	return CFrame.lookAt(g, g + look), moving, kind
end
local HEAD_UP = 1.5 -- R6 head centre above the HumanoidRootPart
local function actorPoint(s: any, A: any, part: string, lt: number): Vector3
	local cf = actorCF(s, A, lt)
	local c = CAST[A.key]
	local pose = curPose(A, lt)
	local head = cf.Position + UP * ((c and c.lift or 3) + HEAD_UP - (DROP[pose] or 0))
	if part == "chest" then
		return head - UP * 1.4
	elseif part == "feet" then
		return cf.Position
	end
	return head
end

-- ============================================================ camera
-- the reference reels shoot on a wide lens close to the actors (strong perspective, big foreground):
-- wider FOV than a plain camera, and the camera moved in so the framing (head+shoulders, waist-up, full) is kept
local OLD_FOV = function(d: number): number
	return d <= 4.2 and 45 or (d <= 8 and 55 or 64)
end
local function fovFor(d: number): number
	-- gate 3 (Dec 13): the close wide lens splayed R6 arms into an "A-pose" and read as a showroom; the refs sit near a
	-- normal lens, so the camera stands further back on a longer lens (framing kept by lensK)
	return d <= 4.2 and 48 or (d <= 8 and 54 or 62)
end
-- F15 vs refs: an R6 body is 4 studs across the arms, wider than a 9:16 frame at our MED distance, so the arms ran
-- off both edges and read as a T-pose; the refs frame people knees-up with the whole silhouette and set around them
local function frameK(d: number): number
	return d <= 4.2 and 1.0 or (d <= 8 and 1.32 or 1.1)
end
local function lensK(d: number): number -- distance factor that keeps the framing at the wider FOV, a touch tighter
	return math.tan(math.rad(OLD_FOV(d) / 2)) / math.tan(math.rad(fovFor(d) / 2)) * frameK(d)
end
-- portrait frames are narrow (vertical FOV 45 at close range shows only 2 x d x 0.41 studs): close distances are
-- pushed out so a CU holds head + shoulders and a chest insert never fills the frame with a shirt. ECU (under 3
-- studs, engine pass Dec 14) is the refs' face-filling close-up: no floor, the face fills ~3/4 of the width.
local function lensDist(d: number): number
	if d < 3 then
		return d * 1.5
	elseif d <= 4.2 then
		return math.max(d * 1.5, 5.2) -- gate review: CUs cut foreheads at 4.6; lane 5 run 2: CU at 4.0 still read as a face filling the frame
	end
	return d
end
-- lens distance from the aim point for a push size (studs)
local function pushReach(d: number): number
	return lensDist(d) * lensK(d)
end
-- how far below the head centre an actor target aims: ~19% of the framed height, so the face sits on the upper
-- third line (refs: head centres at 0.25-0.32 of the height) and body, water and set fill the rest instead of sky
-- over the head; wides aim at the waist so feet and ground are in
local function aimDrop(d: number): number
	local H = 2 * pushReach(d) * math.tan(math.rad(fovFor(d) / 2))
	if d > 8 then
		return math.min(H * 0.2, 2.6)
	end
	return H * 0.19
end
-- where the lens is PLACED from (below the head centre): the pre-Dec 14 aim points (CU 0.1, MED chest + 0.5, wide
-- chest), kept so a written o.h puts the lens exactly where it was (solved and filmed positions stay valid); only
-- the look moves down to aimDrop
local function anchorDrop(d: number): number
	return d <= 4.2 and 0.1 or (d <= 8 and 0.9 or 1.4)
end
-- lens height over the anchor for a wanted elevation (deg) of the lens seen from the face (+ = looking down on it)
local function hForElev(d: number, elev: number): number
	return anchorDrop(d) + math.tan(math.rad(elev)) * pushReach(d)
end
local function heightFor(d: number): number
	if d <= 8 then
		return hForElev(d, 3) -- eye level, a touch above
	end
	return 3 + (d - 8) * 0.35 -- wide = the player camera: high, looking down at the place
end
local function resolveTarget(s: any, x: any, lt: number, dist: number): (Vector3, Vector3, Vector3)
	-- returns aim point, the "front" direction the camera is placed from, and the point the lens is placed from
	if type(x) == "table" and x.faces then -- an actor
		-- engine pass (Dec 14): the aim sits below the head by a share of the framed height, so the face lands in the
		-- upper third (refs) and the frame fills with body, water and set instead of sky over the head
		local cf = actorCF(s, x, 0)
		local hd = actorPoint(s, x, "head", lt)
		local o = s.camMove and s.camMove.o
		if o and o.third == false then -- opt-out: the old centred aim
			return hd - UP * anchorDrop(dist), cf.LookVector, hd - UP * anchorDrop(dist)
		end
		-- a crash zoom narrows the lens round the aim: the drop shrinks with it so the head stays put in the frame
		local ck = 1
		for _, a in ipairs(s.accents) do
			if a.kind == "crash" and lt >= a.t then
				ck *= lerpN(1, a.v, smooth((lt - a.t) / 0.1))
			end
		end
		return hd - UP * (aimDrop(dist) * (s._armK or 1) * ck), cf.LookVector, hd - UP * anchorDrop(dist)
	elseif type(x) == "table" and x.actor then -- a.head(t) / chest / feet
		local cf = actorCF(s, x.actor, 0)
		local lift = (x.part == "chest" and dist <= 4.2) and UP * 0.6 or Vector3.zero -- inserts keep the chin in frame
		return actorPoint(s, x.actor, x.part, x.t or lt) + lift, cf.LookVector
	elseif type(x) == "table" and x.kind and x.moves then -- a prop
		local m = s._propModels and s._propModels[x.n]
		local p = m and m.PrimaryPart and m.PrimaryPart.Position or xzWorld(s, x.pos)
		return p, setCF(s).LookVector
	elseif type(x) == "string" and DRESS[x] then
		return DRESS[x].Position, setCF(s).LookVector
	elseif type(x) == "table" and type(x[1]) == "number" then -- {x, y, z} in the set frame
		local b = setCF(s)
		return (b * CFrame.new(x[1], x[2] or 0, -(x[3] or 0))).Position, b.LookVector
	end
	return setCF(s).Position + UP * 4, setCF(s).LookVector
end
-- ============================================================ camera grammar (engine pass, Dec 14)
-- Measured on the 3 refs (30 frames, /tmp/board/ref_*.jpg): sizes ECU/BCU 23%, MCU 20%, MED (knees/waist up) 33%,
-- wide 10%, inserts/overhead 13%; heights low 30%, high 30%, eye 40%; a strong dutch on ~15%. Where a shot leaves
-- them out the kit picks size (no camera written), lens height (no o.h) and roll (no o.roll) to reproduce that mix,
-- never repeating the previous shot's size + height. Written values always win.
local ELEV = { low = -14, eye = 3, high = 24 } -- lens elevation seen from the face, degrees
local H_CYCLE = { "eye", "low", "high", "eye", "low", "eye", "high" }
local SIZE_CYCLE = { "MED", "CU", "MCU", "MED", "ECU", "FULL", "MED", "MCU", "CU", "WIDE" }
local function autoH(s: any, d: number): number
	local g = s._gramH or "eye"
	if d > 8 then
		return g == "low" and hForElev(d, -8) or heightFor(d) -- wides: the high player camera, or a low ground-level wide
	end
	return hForElev(d, ELEV[g])
end
-- lens reach (flat, from the anchor) and height over the anchor for push / orbit (camera pass 2, after F27: "bolder came
-- out WIDER, smaller faces"). Auto heights put a low or high lens on the same sphere round the face as eye level (the
-- F27 high lens at +24 deg sat ~9% further off: smaller faces); a guard distance (_armK, in to a close-up) keeps the
-- elevation a written o.h gives, so a low hero lens stays low when it moves in.
-- a guard move in (_armK < 1) on a point / body-part target zooms round the nearest face, not round the chest point:
-- the aim is pulled toward that head by the same factor, so the face keeps its place in the frame (upper third)
local function aimIn(s: any, x: any, aim: Vector3, lt: number): Vector3
	local k = s._armK or 1
	if k >= 1 or (type(x) == "table" and x.faces) then
		return aim
	end
	local hd, best = nil, math.huge
	for _, A in ipairs(s.actors) do
		if not A.away then
			local h = actorPoint(s, A, "head", lt)
			local dd = (h - aim).Magnitude
			if dd < best then
				hd, best = h, dd
			end
		end
	end
	return hd and hd + (aim - hd) * k or aim
end
local function lensPlace(s: any, d: number, R: number, oh: number?): (number, number)
	local k = s._armK or 1
	if oh ~= nil then
		return R, anchorDrop(d) + (oh - anchorDrop(d)) * k
	end
	if d > 8 then
		return R, autoH(s, d)
	end
	local e = math.rad(ELEV[s._gramH or "eye"])
	return R * math.cos(e), anchorDrop(d) + R * math.sin(e)
end
-- shot size by the framed height at the subject (pure: written numbers only, the same in Studio and the cloud)
local function shotSize(s: any): string
	local c = s.camMove
	if not c then
		return "WIDE"
	end
	local o = c.o or {}
	local D, fov
	if c.kind == "push" then
		local d = (distOf(c.d0) + distOf(c.d1 or c.d0)) / 2
		D, fov = pushReach(d), o.fov or fovFor(d)
	elseif c.kind == "orbit" then
		local d = o.dist or 6.5
		D, fov = d * lensK(d), o.fov or fovFor(d)
	elseif c.kind == "track" then
		local d = c.dist or 8
		D, fov = d * lensK(d), o.fov or fovFor(d)
	elseif c.kind == "glide" then
		local function v(t: { number }): Vector3
			return Vector3.new(t[1], t[2] or 0, t[3] or 0)
		end
		D, fov = ((v(c.p0) + v(c.p1)) / 2 - (v(c.aim0) + v(c.aim1)) / 2).Magnitude, o.fov or 60
	elseif c.kind == "ots" then
		return "MCU"
	else
		return "WIDE"
	end
	for _, a in ipairs(s.accents) do
		if a.kind == "crash" and a.t < s.dur * 0.5 then
			fov *= a.v
		end
	end
	local H = 2 * D * math.tan(math.rad(fov / 2))
	return H < 3.2 and "ECU" or (H < 5.2 and "CU" or (H < 7.5 and "MCU" or (H < 11 and "MED" or (H < 16 and "FULL" or "WIDE"))))
end
-- lens height class of a written camera (low / eye / high by the elevation seen from the subject)
local function shotHeight(s: any): string?
	local c = s.camMove
	local o = c and c.o or {}
	local elev
	if not c then
		return nil
	elseif c.kind == "push" or c.kind == "orbit" then
		if o.h == nil then
			return nil
		end
		local d = c.kind == "orbit" and (o.dist or 6.5) or (distOf(c.d0) + distOf(c.d1 or c.d0)) / 2
		elev = math.deg(math.atan2(o.h - anchorDrop(d), pushReach(d)))
	elseif c.kind == "track" then
		if o.h == nil then
			return nil
		end
		elev = math.deg(math.atan2(o.h, (c.dist or 8) * lensK(c.dist or 8)))
	elseif c.kind == "glide" then
		local p = (Vector3.new(c.p0[1], c.p0[2] or 0, c.p0[3] or 0) + Vector3.new(c.p1[1], c.p1[2] or 0, c.p1[3] or 0)) / 2
		local a = (Vector3.new(c.aim0[1], c.aim0[2] or 0, c.aim0[3] or 0) + Vector3.new(c.aim1[1], c.aim1[2] or 0, c.aim1[3] or 0)) / 2
		elev = math.deg(math.atan2(p.Y - a.Y, flat(p - a).Magnitude))
	elseif c.kind == "drone" then
		return "high"
	else
		return "eye"
	end
	return elev < -6 and "low" or (elev > 12 and "high" or "eye")
end
do
	local prevSize, prevH = nil, nil
	local repeats = {}
	for i, s in ipairs(SHOTS) do
		local c = s.camMove
		if c and c.auto then -- no camera written: the size comes from the cycle, never the previous shot's size
			for j = 0, #SIZE_CYCLE - 1 do
				local sz = SIZE_CYCLE[(i + j - 1) % #SIZE_CYCLE + 1]
				if sz ~= prevSize then
					c.d0, c.d1 = sz, sz
					break
				end
			end
		end
		local size = shotSize(s)
		local h = shotHeight(s)
		if h == nil and c and (c.kind == "push" or c.kind == "orbit" or c.kind == "track") then
			for j = 0, #H_CYCLE - 1 do
				local g = H_CYCLE[(i + j - 1) % #H_CYCLE + 1]
				if not (size == prevSize and g == prevH) then
					s._gramH = g
					break
				end
			end
			h = s._gramH
		end
		h = h or "eye"
		s._size, s._height = size, h
		if size == prevSize and h == prevH then
			table.insert(repeats, s.id .. " " .. size .. "/" .. h)
		end
		prevSize, prevH = size, h
	end
	if #repeats > 0 then
		log("gate VARIETY", "same size + height as the shot before:", table.concat(repeats, ", "))
	end
	-- dutch (camera pass 2, after F27: the +-8 tilts slid faces out of frame on s01b and s19): at most +-4 deg, written
	-- rolls too; never on two shots in a row; never on a shot that opens a scene (new set) or a wide/full (the
	-- establishing shots), written or not. Auto: every other low or high angle, never a glide (Part 1: 4 of 65).
	local prevRoll, prevSet = 0, nil
	for i, s in ipairs(SHOTS) do
		local c = s.camMove
		local roll = c and c.o and c.o.roll
		if roll == nil then
			roll = 0
			if c and c.kind ~= "glide" and s._height ~= "eye" and i % 2 == 0 then
				roll = (i // 2) % 2 == 0 and 4 or -4
			end
		end
		roll = math.clamp(roll, -4, 4)
		if prevRoll ~= 0 or s.setName ~= prevSet or s._size == "WIDE" or s._size == "FULL" then
			roll = 0
		end
		s._roll = roll
		prevRoll, prevSet = roll, s.setName
	end
end
local function camRaw(s: any, lt: number, yawFix: number): (Vector3, Vector3, number)
	local c = s.camMove
	local u = smooth(lt / math.max(s.dur, 0.01))
	if not c then
		local b = setCF(s)
		return b.Position + b.LookVector * 10 + UP * 5, b.Position + UP * 2, 60
	end
	local o = c.o or {}
	local side = o.side or 1
	if c.kind == "push" then
		local d0, d1 = distOf(c.d0), distOf(c.d1)
		if d1 == d0 and not o.still then
			d1 = d0 * 0.8 -- gate 3: in-shot motion was 2/3 of the refs': a held size still creeps in (0.86 -> 0.8, Dec 14)
		end
		local d = lerpN(d0, d1, u)
		local aim, front, anchor = resolveTarget(s, c.target, lt, d)
		aim = aimIn(s, c.target, aim, lt)
		-- engine pass 7 (Jacob Dec 14 2:05 PM CT, ref reel Dg09Y9-i-aq: "the camera never sits still"): every push also
		-- arcs round its subject, 10 degrees over the shot by default (o.arc = degrees, o.still = none), alternating
		-- direction shot to shot so cuts don't all swing the same way
		local arc = o.still and 0 or (o.arc or 10) * (((s.i or 0) % 2 == 0) and 1 or -1)
		local yaw = math.rad((o.yaw or 25) * side + yawFix + arc * (u - 0.5))
		local dir = CFrame.Angles(0, yaw, 0) * front
		local reach, h = lensPlace(s, d, pushReach(d) * (s._distFix or 1) * (s._armK or 1), o.h)
		return (anchor or aim) + dir * reach + UP * h, aim, o.fov or fovFor(d)
	elseif c.kind == "ots" then
		-- over the near actor's shoulder onto the far actor's face: the lens sits behind the near head, out to one side
		-- far enough that the line to the far face passes clear of the near hair (lateral ~1.5 at head height)
		local fa = actorPoint(s, c.a, "head", lt)
		local nb = actorPoint(s, c.b, "head", lt)
		local ab = flat(fa - nb)
		local fwd = ab.Magnitude > 0.1 and ab.Unit or setCF(s).LookVector
		local perp = Vector3.new(-fwd.Z, 0, fwd.X) * side
		local back = (o.back or 2.4) * (s._distFix or 1) -- gate 6: the near shoulder filled 40% of the frame at 1.9/1.5
		local pos = nb - fwd * back + perp * (o.out or 1.9) + UP * (o.h or 0.15)
		local aim = fa - UP * 0.3 + perp * 0.2
		if yawFix ~= 0 then
			pos = aim + CFrame.Angles(0, math.rad(yawFix * 0.3), 0) * (pos - aim)
		end
		return pos:Lerp(pos + fwd * 0.35, u), aim, o.fov or 50
	elseif c.kind == "orbit" then
		local d = o.dist or 6.5
		local aim, front, anchor = resolveTarget(s, c.target, lt, d)
		aim = aimIn(s, c.target, aim, lt)
		local yaw = math.rad(lerpN(o.yaw0 or -30, o.yaw1 or 30, u) + yawFix)
		local reach, h = lensPlace(s, d, d * lensK(d) * (s._distFix or 1) * (s._armK or 1), o.h)
		return (anchor or aim) + (CFrame.Angles(0, yaw, 0) * front) * reach + UP * h, aim, o.fov or fovFor(d)
	elseif c.kind == "drone" then
		local d = o.dist or 16
		local aim, front = resolveTarget(s, c.target, lt, d)
		local yaw = math.rad(lerpN(o.yaw0 or -20, o.yaw1 or 20, u) + yawFix)
		return aim + (CFrame.Angles(0, yaw, 0) * front) * d + UP * (o.height or 9), aim, o.fov or 62
	elseif c.kind == "track" then
		local a = actorPoint(s, c.a, "head", lt)
		local b = actorPoint(s, c.b, "head", lt)
		local mid = (a + b) / 2 - UP * 0.9
		local ab = flat(b - a)
		local perp = Vector3.new(-ab.Z, 0, ab.X)
		local facing = actorCF(s, c.a, lt).LookVector + actorCF(s, c.b, lt).LookVector
		if facing.Magnitude < 0.2 then
			facing = setCF(s).LookVector
		end
		if perp:Dot(facing) < 0 then
			perp = -perp
		end
		perp = CFrame.Angles(0, math.rad(side < 0 and -20 or 0), 0) * perp
		perp = CFrame.Angles(0, math.rad(yawFix), 0) * perp
		local d0 = c.dist or math.max(6, (a - b).Magnitude * 1.8 + 3)
		local d = d0 * lensK(d0) * (s._distFix or 1) * (s._armK or 1)
		return mid + perp * d + UP * (o.h or autoH(s, d0)), mid, o.fov or fovFor(d0)
	elseif c.kind == "glide" then
		local b = setCF(s)
		-- heights are from the floor the actors stand on (the set origin can sit on a dock lamp or a slope:
		-- lane 5 run 5, the dock-end shots came out 12 studs above the narrator, who was out of frame)
		local floorY = b.Position.Y
		if s.actors[1] then
			floorY = actorPoint(s, s.actors[1], "feet", 0).Y
		end
		local function at(t3: { number }): Vector3
			local p = (b * CFrame.new(t3[1], 0, -(t3[3] or 0))).Position
			return Vector3.new(p.X, floorY + (t3[2] or 0), p.Z)
		end
		return at(c.p0):Lerp(at(c.p1), u), at(c.aim0):Lerp(at(c.aim1), u), o.fov or 60
	end
	return setCF(s).Position + UP * 6, setCF(s).Position, 60
end
-- the camera solver's changes on top of the written move: glides and drones are turned/pulled round their aim
-- point (push/orbit/track take yaw and distance inside camRaw), every kind can be raised (_hFix)
local function camPos(s: any, lt: number, yawFix: number): (Vector3, Vector3, number)
	local pos, aim, fov = camRaw(s, lt, yawFix)
	local k = s.camMove and s.camMove.kind
	if k == "glide" or k == "drone" then
		local off = pos - aim
		if k == "glide" and yawFix ~= 0 then
			off = CFrame.Angles(0, math.rad(yawFix), 0) * off
		end
		pos = aim + off * (s._distFix or 1) * (s._armK or 1)
	end
	pos += UP * (s._hFix or 0)
	-- camera pass 4 (F29 HIDDEN s31x s42 s45 s53 s61b s61c: fixed lenses were never checked): a fixed path may be
	-- slid sideways (_truck, studs along the frame's right) or up (_ped) as a whole, lens AND aim together, so the
	-- look keeps its direction and a staged effect keeps its place in the frame (it never swings round the aim)
	if (s._truck or 0) ~= 0 or (s._ped or 0) ~= 0 then
		local off = flat(aim - pos):Cross(UP) * (s._truck or 0) + UP * (s._ped or 0)
		pos += off
		aim += off
	end
	-- solver tilt (camera pass 3, F28 s11 s32 s52: a hat over the top edge was fixed by pulling the lens back x1.35-1.9,
	-- so closes came out wide): the look turns up/down a few degrees about the lens, the size stays the written one
	local tilt = s._tiltFix or 0
	if tilt ~= 0 then
		aim += UP * ((aim - pos).Magnitude * math.tan(math.rad(tilt)))
	end
	return pos, aim, fov
end
local function camAt(s: any, lt: number): (CFrame, number, number)
	local pos, aim, fov = camPos(s, lt, s._yawFix or 0)
	if s._fovK then -- arm-span guard on a written lens path: open the lens instead of moving it (never into a wall)
		fov = math.min(fov * s._fovK, math.max(fov, 76))
	end
	-- dutch: worked out once for the whole part (grammar pass above: +-4 cap, never twice in a row, never on an opener)
	local roll = s._roll or 0
	for _, a in ipairs(s.accents) do
		if a.kind == "crash" and lt >= a.t then
			fov *= lerpN(1, a.v, smooth((lt - a.t) / 0.1))
		elseif a.kind == "whip" and math.abs(lt - a.t) < 0.14 then
			local k = (lt - a.t) / 0.14 -- -1..1: swing through
			local off = flat(aim - pos):Cross(UP) * (k * 6)
			aim += off
		elseif a.kind == "shake" and lt >= a.t and lt <= a.t1 then
			local n = a.v
			pos += Vector3.new(math.sin(lt * 37.1) * n, math.sin(lt * 41.7 + 1) * n * 0.6, math.cos(lt * 33.3) * n)
		end
	end
	-- handheld drift (gate 3: the refs' camera always breathes): ~0.06 stud sway, slow, different per shot
	local ph = (s.i or 0) * 1.7
	local tt = s.t0 + lt
	pos += Vector3.new(math.sin(tt * 1.3 + ph) * 0.06, math.sin(tt * 1.7 + ph * 0.6) * 0.04, math.cos(tt * 1.1 + ph) * 0.06)
	return CFrame.lookAt(pos, aim) * CFrame.Angles(0, 0, math.rad(roll)), fov, (aim - pos).Magnitude
end

-- ============================================================ applying a frame
local curShot = 0
local function propKind(Pr: any): Model
	local m = propModel(Pr.kind)
	return m
end
local function setupShot(s: any)
	for _, c in pairs(CAST) do
		c.hrp.CFrame = FAR -- everyone not in this shot is parked out of sight
	end
	for _, m in pairs(PROPS) do
		m:PivotTo(FAR)
	end
	for _, prev in ipairs(SHOTS) do
		if prev._propModels and prev ~= s then
			for _, m in pairs(prev._propModels) do
				m:PivotTo(FAR)
			end
		end
		if prev._poofParts and prev ~= s then
			for _, p in ipairs(prev._poofParts) do
				p.Transparency = 1
			end
		end
	end
	if not s._propModels then
		s._propModels = {}
		for _, Pr in ipairs(s.props) do
			s._propModels[Pr.n] = propKind(Pr)
		end
	end
	do -- the same look frame() applies (engine pass 3: this used to apply the outdoor variant first on a cut into a room)
		local spec = REC.sets and s.setName and REC.sets[s.setName]
		applyLook(s.look or REC.look, spec ~= nil and spec.interior ~= nil, s)
	end
end
local cardGui = Instance.new("ScreenGui")
cardGui.Name = "ReelCard"
cardGui.IgnoreGuiInset = true
cardGui.DisplayOrder = 50
local cardLabel = Instance.new("TextLabel")
cardLabel.AnchorPoint = Vector2.new(0.5, 0.5)
cardLabel.Position = UDim2.fromScale(0.5, 0.42)
cardLabel.Size = UDim2.fromScale(0.85, 0.2)
cardLabel.BackgroundTransparency = 1
cardLabel.Font = Enum.Font.FredokaOne
cardLabel.TextScaled = true
cardLabel.TextColor3 = Color3.new(1, 1, 1)
cardLabel.TextStrokeTransparency = 0
cardLabel.Visible = false
cardLabel.Parent = cardGui
cardGui.Parent = pg

-- ============================================================ animation layer
-- Real Roblox R6 animations (Roblox-made ids, so they play in any place) layered on top of the C0 poses: a Motor6D
-- ends up at C0 * Transform and the Animator writes Transform. Tracks run at speed 0 and are scrubbed from the shot
-- clock every frame, so a take is the same every time. Idle always runs underneath (people never stand frozen).
local ANIMS: { [string]: { id: number, loop: boolean, pri: Enum.AnimationPriority } } = {
	idle = { id = 180435571, loop = true, pri = Enum.AnimationPriority.Idle },
	walk = { id = 180426354, loop = true, pri = Enum.AnimationPriority.Movement },
	tool = { id = 182393478, loop = true, pri = Enum.AnimationPriority.Action },
	wave = { id = 128777973, loop = false, pri = Enum.AnimationPriority.Action2 },
	point = { id = 128853357, loop = false, pri = Enum.AnimationPriority.Action2 },
	cheer = { id = 129423030, loop = false, pri = Enum.AnimationPriority.Action2 },
	laugh = { id = 129423131, loop = true, pri = Enum.AnimationPriority.Action2 },
	dance = { id = 182435998, loop = true, pri = Enum.AnimationPriority.Action2 },
	dance2 = { id = 182436842, loop = true, pri = Enum.AnimationPriority.Action2 },
	dance3 = { id = 182436935, loop = true, pri = Enum.AnimationPriority.Action2 },
	sit = { id = 178130996, loop = true, pri = Enum.AnimationPriority.Action2 },
	jump = { id = 125750702, loop = false, pri = Enum.AnimationPriority.Action2 },
	fall = { id = 180436148, loop = true, pri = Enum.AnimationPriority.Action2 },
	climb = { id = 180436334, loop = true, pri = Enum.AnimationPriority.Action2 },
	slash = { id = 129967390, loop = false, pri = Enum.AnimationPriority.Action3 },
}
local ANIM_LOOPS: { [string]: boolean } = {} -- (06_motion idleBoost: a looping emote keeps the actor busy)
for name, a in pairs(ANIMS) do
	ANIM_LOOPS[name] = a.loop
end
local ANIM_OBJ: { [string]: Animation } = {}
for name, a in pairs(ANIMS) do
	local o = Instance.new("Animation")
	o.Name = "Reel_" .. name
	o.AnimationId = "rbxassetid://" .. a.id
	ANIM_OBJ[name] = o
end
local ANIM_ON = false
task.spawn(function()
	local ok, err = pcall(function()
		local list = {}
		for _, o in pairs(ANIM_OBJ) do
			table.insert(list, o)
		end
		game:GetService("ContentProvider"):PreloadAsync(list)
	end)
	ANIM_ON = true
	log("anims", ok and "loaded" or ("preload failed " .. tostring(err)))
end)
local OUR_TRACK: { [AnimationTrack]: boolean } = {}
local function rigTracks(c: any): { [string]: AnimationTrack }?
	if c.tracks then
		return c.tracks
	end
	local hum = c.rig:FindFirstChildOfClass("Humanoid")
	if not hum or not ANIM_ON then
		return nil
	end
	local an = hum:FindFirstChildOfClass("Animator")
	if not an then
		an = Instance.new("Animator")
		an.Parent = hum
	end
	local out = {}
	for name, o in pairs(ANIM_OBJ) do
		local ok, tr = pcall(function()
			return (an :: Animator):LoadAnimation(o)
		end)
		if ok and tr then
			tr.Priority = ANIMS[name].pri
			tr.Looped = ANIMS[name].loop
			OUR_TRACK[tr] = true
			out[name] = tr
		else
			warn("[Reel] anim load failed", name, tr)
		end
	end
	c.tracks = out
	return out
end
-- desired weight + clip time per track this frame; returns how much an action clip owns the arms (0..1)
local function applyAnims(s: any, c: any, A: any, lt: number, moving: boolean, kind: string?, holding: boolean, poseArm: boolean): number
	local tracks = rigTracks(c)
	if not tracks then
		return 0
	end
	local want: { [string]: { number } } = {}
	local abs = lt + s.t0 + #A.key * 0.61
	want.idle = { 1, abs }
	if moving then
		want.walk = { 1, abs * (kind == "run" and 1.7 or 1.0) }
	end
	if holding and not poseArm then
		want.tool = { 1, abs }
	end
	local action = 0
	-- weighted (06_motion): emotes come in and out over EMOTE_IN, eased, their clock starting slow (s29: a 0.2 s
	-- smoothstep into the stock cheer threw the arms from the sides to straight up in ~0.1 s)
	local weighted = s.motionMode ~= "linear" and A.motionMode ~= "linear"
	local k, p = lastKey(A.anims, lt)
	local function addKey(key: any, w: number)
		if not key or not key.v or not ANIMS[key.v] or w <= 0.001 then
			return
		end
		local u = emoteClock(lt - key.t, weighted) * key.speed + key.at
		if key.dur then
			w *= 1 - emoteW(lt - key.t - key.dur, weighted)
		end
		if w <= 0.001 then
			return
		end
		local prevW = want[key.v] and want[key.v][1] or 0
		want[key.v] = { math.max(prevW, w), u }
		if key.v ~= "sit" then
			action = math.max(action, w)
		end
		if key.v == "sit" then
			want.sit = { w, 0 }
		end
	end
	if k then
		local kin = emoteW(lt - k.t, weighted)
		addKey(k, kin)
		addKey(p, 1 - kin)
	end
	-- sitting is drawn on the hips (the R6 sit clip throws both arms straight out): the joint loop reads A.sitW
	A.sitW = want.sit and want.sit[1] or 0
	want.sit = nil
	for name, tr in pairs(tracks) do
		local wv = want[name]
		if wv then
			if not tr.IsPlaying then
				tr:Play(0, wv[1], 0)
			end
			tr:AdjustSpeed(0)
			tr:AdjustWeight(wv[1], 0)
			local len = tr.Length
			if len > 0 then
				local u = wv[2]
				if ANIMS[name].loop then
					u = u % len
				else
					u = math.clamp(u, 0, len - 0.02)
				end
				tr.TimePosition = u
			end
		elseif tr.IsPlaying then
			tr:Stop(0)
		end
	end
	return action
end

local function idx0(s: any): number
	return math.floor((s.t0 or 0) * 3)
end
local function applyActor(s: any, A: any, lt: number)
	local c = CAST[A.key]
	if not c then
		return
	end
	-- (the face key light is LIGHT.rig's, kit 06_light: it sets it on every actor every frame, after this)
	local cf, moving, kind = actorCF(s, A, lt)
	local pose, prev, since = curPose(A, lt)
	local jumpY = 0
	for _, j in ipairs(A.jumps) do
		local u = (lt - j.t) / 0.45
		if u >= 0 and u <= 1 then
			jumpY = j.h * 4 * u * (1 - u)
		end
	end
	local animDrop = 0
	do
		local ak, ap = lastKey(A.anims, lt)
		if ak then
			local wtd = s.motionMode ~= "linear" and A.motionMode ~= "linear"
			local kin = emoteW(lt - ak.t, wtd)
			local out = ak.dur and (1 - emoteW(lt - ak.t - ak.dur, wtd)) or 1
			animDrop = (ak.drop or 0) * kin * out + ((ap and ap.drop) or 0) * (1 - kin)
		end
	end
	c.hrp.CFrame = cf + Vector3.new(0, c.lift - (DROP[pose] or 0) - animDrop + jumpY, 0)
	-- joints
	local hum = c.rig:FindFirstChildOfClass("Humanoid")
	local an = hum and hum:FindFirstChildOfClass("Animator")
	if an then -- stop anything that is not ours (the rig's own Animate script)
		for _, tr in ipairs(an:GetPlayingAnimationTracks()) do
			if not OUR_TRACK[tr] then
				tr:Stop(0)
			end
		end
	end
	local pa, pb = P[prev] or P.rest, P[pose] or P.rest
	local k = smooth((lt - since) / 0.18)
	-- weighted motion (06_motion) unless this shot or actor opted out with motion "linear"
	local weighted = s.motionMode ~= "linear" and A.motionMode ~= "linear"
	local holdingNow = false
	do
		local hk0 = lastKey(A.holds, lt)
		holdingNow = hk0 ~= nil and hk0.v ~= nil
	end
	local poseArm = pb.RightShoulder ~= nil and pose ~= "rest"
	local action = applyAnims(s, c, A, lt, moving, kind, holdingNow, poseArm)
	local animOn = c.tracks ~= nil
	if action > 0 then -- an action clip owns the arms and head: ease the pose back to rest under it
		local rest = P.rest
		local function toward(tbl: any): any
			local o = {}
			for _, jn in ipairs({ "RightShoulder", "LeftShoulder", "Neck", "Waist", "RightHip", "LeftHip" }) do
				local v = tbl[jn] or { 0, 0, 0 }
				local r = rest[jn] or { 0, 0, 0 }
				o[jn] = { lerpN(v[1], r[1], action), lerpN(v[2], r[2], action), lerpN(v[3], r[3], action) }
			end
			return o
		end
		pa, pb = toward(pa), toward(pb)
	end
	-- the walk clip replaces the drawn leg swing once animations are on
	local amp = (moving and not animOn) and (kind == "run" and 1.0 or 0.45) or 0
	local ph = lt * (kind == "run" and 11 or 6.5)
	local function lookAt(tt: number): (number, number)
		local lk, lp = lastKey(A.looks, tt)
		if not lk then
			return 0, 0
		end
		local kk = smooth((tt - lk.t) / 0.2)
		local y0, p0 = lp and lp.yaw or 0, lp and lp.pitch or 0
		if weighted then -- the head turns with weight: a dip back on a big turn, a little past, then settles
			kk = moveFrac(tt - lk.t, math.rad(math.sqrt((lk.yaw - y0) ^ 2 + ((lk.pitch or 0) - p0) ^ 2)), true, true)
		end
		return lerpN(y0, lk.yaw, kk), lerpN(p0, lk.pitch or 0, kk)
	end
	local lookYaw, lookPitch = lookAt(lt)
	-- weighted: the body follows the head a beat later, a share of the way (06_motion LOOK_BODY); the neck gives the
	-- same back, so the gaze stays where it was keyed
	local bodyYaw, bodyPitch = 0, 0
	if weighted and not moving and not ACC_NECK_SCALE[pose] then -- (hands on the head: the head stays put in them)
		local by, bp = lookAt(lt - MOTION.LOOK_LAG)
		bodyYaw = math.clamp(math.rad(by) * MOTION.LOOK_BODY, -0.4, 0.4)
		bodyPitch = math.clamp(math.rad(bp) * MOTION.LOOK_BODY * 0.6, -0.15, 0.15)
	end
	-- acting clip this frame (eased in/out over 0.15 s)
	local clipV: { [string]: { number } }? = nil
	local clipW = 0
	local clipIn, clipOut, clipFrom = 0, nil :: number?, nil :: { [string]: { number } }?
	local clipRef: any = nil -- fixed ends of this clip's blends: { inA, inB, outA, outB } per joint (see jointMove ra/rb)
	do
		local ck, cp = lastKey(A.clips, lt)
		if ck and ck.v and CLIPS[ck.v] then
			local u = (lt - ck.t) * ck.speed
			clipW = smooth((lt - ck.t) / 0.15)
			if ck.dur then
				clipW *= 1 - smooth((lt - ck.t - ck.dur) / 0.15)
			end
			if weighted then
				clipIn = lt - ck.t
				clipOut = ck.dur and (lt - ck.t - ck.dur) or nil
				-- weighted blends run longer than 0.15 s: keep the clip on until its blend-out has settled
				if clipOut == nil or clipOut < 1.0 then
					clipW = math.max(clipW, 0.002)
				end
				-- straight from one clip into the next: start from where the last one was, still playing
				local chain = cp and cp.v and CLIPS[cp.v] and (not cp.dur or cp.t + cp.dur > ck.t)
				if chain and clipIn < 1.0 then
					clipFrom = clipAtW(CLIPS[cp.v], (lt - cp.t) * cp.speed)
				end
				if not ck._ref then
					local c0 = chain and clipAtW(CLIPS[cp.v], (ck.t - cp.t) * cp.speed) or nil
					local cIn = clipAtW(CLIPS[ck.v], 0)
					local cOut = ck.dur and clipAtW(CLIPS[ck.v], ck.dur * ck.speed) or nil
					local ref = {}
					for jn in pairs(cIn) do
						local px, py, pz = poseJoint(A, curPose, P, jn, ck.t)
						local qx, qy, qz = poseJoint(A, curPose, P, jn, ck.t + (ck.dur or 0))
						ref[jn] = { (c0 and c0[jn]) or { px, py, pz }, cIn[jn], cOut and cOut[jn] or cIn[jn], { qx, qy, qz } }
					end
					ck._ref = ref
				end
				clipRef = ck._ref
			end
			if clipW > 0.001 then
				clipV = weighted and clipAtW(CLIPS[ck.v], u) or clipAt(CLIPS[ck.v], u)
			end
		elseif weighted and ck and not ck.v and cp and cp.v and CLIPS[cp.v] and lt - ck.t < 1.0 then
			-- clip(t, nil): ease out of the last clip (it plays on under the blend) instead of snapping
			clipIn, clipOut = math.huge, lt - ck.t
			clipW = 1 - smooth((lt - ck.t) / 0.15)
			clipV = clipAtW(CLIPS[cp.v], (lt - cp.t) * cp.speed)
			if not ck._ref then
				local cOut = clipAtW(CLIPS[cp.v], (ck.t - cp.t) * cp.speed)
				local ref = {}
				for jn, v in pairs(cOut) do
					local qx, qy, qz = poseJoint(A, curPose, P, jn, ck.t)
					ref[jn] = { v, v, v, { qx, qy, qz } }
				end
				ck._ref = ref
			end
			clipRef = ck._ref
		end
	end
	A.talkNow = 0
	for _, tw in ipairs(A.talks) do
		if lt >= tw.t and lt <= tw.t1 then
			A.talkNow = math.min(smooth((lt - tw.t) / 0.25), smooth((tw.t1 - lt) / 0.25))
		end
	end
	-- weighted: how long this actor has had nothing going on (06_motion idleBoost: bigger breath/weight shift after
	-- IDLE_AFTER s of stillness)
	local boost = 0
	if weighted and not A.still and not moving then
		boost = idleBoost(A, curPose, lt, ANIM_LOOPS)
	end
	-- arms toward the lens fold down (blind gate 7: on a camera in front, an R6 arm raised 20-90 deg forward points
	-- at the lens, and the close lens throws it out to the frame edge: "T-pose" at 1.5-4, 43-48, 56-59 s). With the
	-- camera within ~65 deg of the actor's front and close, forward raises below overhead are cut to a hang with a
	-- small swing; pointing, overhead poses and throws are kept.
	local fold = 0
	do
		local torso = c.rig:FindFirstChild("Torso") :: BasePart?
		local ck = lastKey(A.clips, lt)
		local clipName = ck and ck.v
		if s._lens and torso and pose ~= "point" and pose ~= "point_l" and clipName ~= "throw" and clipName ~= "pickup" then
			local to = s._lens - torso.Position
			local tf = Vector3.new(to.X, 0, to.Z)
			local lk3 = torso.CFrame.LookVector
			local lf = Vector3.new(lk3.X, 0, lk3.Z)
			if tf.Magnitude > 0.1 and lf.Magnitude > 0.1 then
				local front = lf.Unit:Dot(tf.Unit)
				fold = math.clamp((front - 0.4) / 0.35, 0, 1) * math.clamp((6.5 - tf.Magnitude) / 1.5, 0, 1)
			end
		end
	end
	for name, j in pairs(joints(c.rig)) do
		local va = pa[name] or { 0, 0, 0 }
		local vb = pb[name] or { 0, 0, 0 }
		local x = lerpN(va[1], vb[1], k)
		local y = lerpN(va[2], vb[2], k)
		local z = lerpN(va[3], vb[3], k)
		if weighted then
			x, y, z = poseJoint(A, curPose, P, name, lt)
			if action > 0 and (isArm(name) or name == "Neck" or name == "Waist" or name == "RightHip" or name == "LeftHip") then
				local r = P.rest[name] or { 0, 0, 0 }
				x, y, z = lerpN(x, r[1], action), lerpN(y, r[2], action), lerpN(z, r[3], action)
			end
		end
		if amp > 0 then
			if name == "RightHip" then
				x += math.sin(ph) * amp
			elseif name == "LeftHip" then
				x -= math.sin(ph) * amp
			elseif name == "RightShoulder" and not pb.RightShoulder then
				x -= math.sin(ph) * amp * 0.8
			elseif name == "LeftShoulder" and not pb.LeftShoulder then
				x += math.sin(ph) * amp * 0.8
			elseif name == "Waist" and kind == "run" then
				x -= 0.25
			end
		elseif name == "Waist" and not weighted then
			x += math.sin(lt * 2.1 + #A.key) * 0.02 -- breathing (weighted motion breathes after the clips, below)
		end
		if amp == 0 and not moving then -- life: people shift their weight and glance about (lane run R: idle alone read frozen)
			-- engine pass 7: "everyone is always moving" (ref Dg09Y9-i-aq): the idle life layer 1.7x bigger
			local life = (1 - action) * (A.still and 0 or 1.7)
			local ph0 = s.t0 + #A.key * 1.37
			if name == "Waist" then
				y += math.sin((lt + ph0) * 0.9) * 0.08 * life
				z += math.sin((lt + ph0) * 0.7) * 0.04 * life
			elseif name == "Neck" then
				y += math.sin((lt + ph0) * 1.1) * (weighted and 0.1 or 0.16) * life -- weighted: the held micro-turns add the rest
				x += math.sin((lt + ph0) * 1.6 + 0.7) * 0.06 * life
			elseif name == "RightShoulder" then
				x += math.sin((lt + ph0) * 1.4) * 0.12 * life
			elseif name == "LeftShoulder" then
				x += math.sin((lt + ph0) * 1.25 + 2.1) * 0.12 * life
			end
		end
		if (A.sitW or 0) > 0 and (name == "RightHip" or name == "LeftHip") then
			x += 1.57 * A.sitW
		end
		-- never an A-pose (blind gate F1: arms hanging still read as a T/A-pose on R6): a resting actor always has
		-- a hand up and moving, like the reference's people mid-sentence; talking makes it bigger
		local gest = 0
		if not weighted then
			if action < 0.5 and not moving and pose == "rest" and not holdingNow and not A.still and (clipW < 0.5 or not (clipV and (clipV.RightShoulder or clipV.LeftShoulder))) then -- head-only clips (lookaround) keep the arms acting
				gest = math.max(0.75, A.talkNow or 0) * (1 - action * 2)
			end
		elseif action < 0.5 and not moving and not holdingNow and not A.still then
			-- weighted: the gesture fades with the rest pose and with an arm clip instead of switching (no pop under the
			-- clip's blend, which starts from here)
			local restK = pose == "rest" and smooth((lt - since) / 0.3) or (prev == "rest" and 1 - smooth((lt - since) / 0.2) or 0)
			if clipV and (clipV.RightShoulder or clipV.LeftShoulder) then
				restK *= 1 - smooth(clipIn / 0.2)
				if clipOut then
					restK = math.max(restK, (pose == "rest" and 1 or 0) * smooth(clipOut / 0.3))
				end
			end
			gest = math.max(0.75, A.talkNow or 0) * (1 - action * 2) * restK
		end
		if gest > 0 then
			-- gate 8: hanging arms on a whole-body frame still read as an A-pose. Resting people either fold their arms
			-- or explain with one hand in front of the chest (turned in by y, so it never points at the lens)
			local folded = (string.byte(A.key, 1) + #A.key + idx0(s)) % 2 == 0
			local lead = (#A.key % 2 == 0) and "RightShoulder" or "LeftShoulder"
			local sgn = (name == "RightShoulder") and 1 or -1
			if folded and (name == "RightShoulder" or name == "LeftShoulder") then
				x += (name == "RightShoulder" and 1.0 or 0.9) * gest
				y += 0.65 * sgn * gest
			elseif name == lead then
				x += (0.85 + 0.25 * math.sin(lt * 4.6 + #A.key)) * gest
				y += (0.45 + 0.15 * math.sin(lt * 3.1)) * sgn * gest
			elseif name == "RightShoulder" or name == "LeftShoulder" then
				x += (0.12 + 0.08 * math.sin(lt * 3.7 + 1.3)) * gest
			elseif name == "Neck" then
				z += 0.06 * math.sin(lt * 2.3 + #A.key) * gest -- head tilt while "talking"
			end
		end
		if name == "RightShoulder" and pose == "wave" then
			z += math.sin(lt * 9) * 0.35
		end
		if name == "Neck" then
			y += math.rad(lookYaw)
			x += math.rad(lookPitch)
			for _, n in ipairs(A.nods) do
				local u = (lt - n.t) / 0.35
				if u >= 0 and u <= 1 then
					x -= math.sin(math.pi * u) * 0.35
				end
			end
			for _, n in ipairs(A.shakes) do
				local u = (lt - n.t) / 0.5
				if u >= 0 and u <= 1 then
					y += math.sin(u * math.pi * 4) * 0.35
				end
			end
		end
		if clipV and clipV[name] and not weighted then
			local cv = clipV[name]
			x = lerpN(x, cv[1], clipW)
			y = lerpN(y, cv[2], clipW)
			z = lerpN(z, cv[3], clipW)
		elseif clipV and clipV[name] then
			-- into the clip and back out with weight (anticipation, stagger, overshoot, arcs), not a 0.15 s crossfade
			local cv = clipV[name]
			local under = { x, y, z }
			local from = (clipFrom and clipFrom[name]) or under
			local rf = clipRef and clipRef[name]
			x, y, z = jointMove(name, from, cv, clipIn, rf and rf[1], rf and rf[2])
			if clipOut and clipOut > 0 then
				x, y, z = jointMove(name, { x, y, z }, under, clipOut, rf and rf[3], rf and rf[4])
			end
		end
		if weighted and not moving and not A.still then -- breathing, head micro-turns, weight shift: never frozen
			local sx, sy, sz = secondary(name, lt, s.t0 + #A.key * 1.37, 1 - 0.6 * action)
			x, y, z = x + sx, y + sy, z + sz
		end
		if weighted and not A.still then -- acting that reads on camera (06_motion): idle boost, beats, talking head, body follows look
			local ph1 = s.t0 + #A.key * 1.37
			if not moving then
				local ex, ey, ez = idleExtra(name, lt, ph1, boost)
				x, y, z = x + ex, y + ey, z + ez
			end
			if name == "Neck" or (name == "Waist" and not moving) then
				local ax, ay, az = accentAt(A, curPose, name, lt)
				local tx, ty, tz = talkHead(name, lt, ph1, (A.talkNow or 0) * (1 - action))
				ax, ay, az = ax + tx, ay + ty, az + tz
				if name == "Neck" then
					local room = ACC_NECK_SCALE[pose] or 1
					ax, ay, az = ax * room - bodyPitch * 0.5, ay * room - bodyYaw * 0.5, az * room
					-- a beat never takes the chin past 0.6 down / 0.55 up beyond what the pose already has (head into torso)
					local x0 = x
					x += ax
					if ax < 0 then
						x = math.max(x, math.min(x0, -0.6))
					else
						x = math.min(x, math.max(x0, 0.55))
					end
				else
					ax, ay = ax + bodyPitch, ay + bodyYaw
					x += ax
				end
				y, z = y + ay, z + az
			end
		end
		if fold > 0 and (name == "RightShoulder" or name == "LeftShoulder") and x > 0.3 then
			local taper = 1 - smooth((x - 1.8) / 0.5) -- overhead (wave, cheer, hands on head) stays
			x = lerpN(x, 0.3 + (x - 0.3) * 0.2, fold * taper)
		end
		setJoint(j, x, y, z)
	end
	-- measured arm angles once per actor per shot (lane run R2: arms read flared; this says how much is real)
	if lt >= s.dur * 0.5 then
		s._armLog = s._armLog or {}
		if not s._armLog[A.key] then
			s._armLog[A.key] = true
			local torso = c.rig:FindFirstChild("Torso") :: BasePart?
			local ra = c.rig:FindFirstChild("Right Arm") :: BasePart?
			local la = c.rig:FindFirstChild("Left Arm") :: BasePart?
			if torso and ra and la then
				local function deg(v: number): number
					return math.floor(math.deg(math.asin(math.clamp(v, -1, 1))) + 0.5)
				end
				local rd, ld = -ra.CFrame.UpVector, -la.CFrame.UpVector
				log("ARMS", s.id, A.key, "pose", curPose(A, lt), "R out", deg(rd:Dot(torso.CFrame.RightVector)), "fwd", deg(rd:Dot(torso.CFrame.LookVector)),
					"L out", deg(-ld:Dot(torso.CFrame.RightVector)), "fwd", deg(ld:Dot(torso.CFrame.LookVector)))
			end
		end
	end
	-- face (+ talking mouth, automatic blink)
	local fk = lastKey(A.faces, lt)
	local e = fk and fk.v or "neutral"
	local open = false
	local talking = false
	for _, tw in ipairs(A.talks) do
		if lt >= tw.t and lt <= tw.t1 then
			talking = true
			open = math.floor((lt - tw.t) / 0.12) % 2 == 0
		end
	end
	if not talking then
		local bp = (lt + s.t0 + #A.key * 0.77) % 3.3
		if bp < 0.12 and (e == "neutral" or e == "determined" or e == "worried" or e == "sad" or e == "angry" or e == "bored" or e == "suspicious" or e == "confused") then
			e = "blink"
		end
	end
	FACE.set(c.rig, e, open)
	-- held prop
	local hk = lastKey(A.holds, lt)
	local held = PROPS["held_" .. A.key]
	if hk and hk.v then
		if not held or held.Name ~= "ReelProp_" .. hk.v then
			if held then
				held:Destroy()
			end
			held = propModel(hk.v)
			PROPS["held_" .. A.key] = held
		end
		local arm = c.rig:FindFirstChild("Right Arm") :: BasePart?
		if arm then
			local grip = arm.CFrame * CFrame.new(0, -1.05, -0.15)
			if hk.v == "rod" then
				grip = grip * CFrame.Angles(math.rad(-35), 0, 0) * CFrame.new(0, 0, -2.6)
			elseif hk.v == "letter" or hk.v == "bottle" or hk.v == "phone" or hk.v == "page" or hk.v == "map" or hk.v == "halfL" or hk.v == "halfR" or hk.v == "megaphone" then
				grip = grip * CFrame.new(0, 0, -0.5) * CFrame.Angles(0, math.rad(180), 0)
			end
			if hk.v == "box" then -- carried in both hands in front of the chest
				local torso = c.rig:FindFirstChild("Torso") or c.rig:FindFirstChild("UpperTorso")
				if torso then
					grip = (torso :: BasePart).CFrame * CFrame.new(0, -0.25, -1.45)
				end
			elseif hk.v == "lantern" then
				grip = grip * CFrame.new(0, -0.45, 0)
			end
			if hk.v == "page" or hk.v == "map" or hk.v == "halfL" or hk.v == "halfR" or hk.v == "letter" then
				-- Part 2 P2F3: paper turned with the arm, so a raised arm held it upside down. Paper stays upright in the
				-- hand, faced the way the body faces (as at rest), whatever the arm is doing
				local torso = c.rig:FindFirstChild("Torso") or c.rig:FindFirstChild("UpperTorso")
				if torso then
					local tc = (torso :: BasePart).CFrame
					grip = CFrame.new(grip.Position) * (tc - tc.Position) * CFrame.Angles(0, math.rad(180), 0)
				end
			end
			held:PivotTo(grip)
		end
	elseif held then
		held:PivotTo(FAR)
	end
end
local function applyProp(s: any, Pr: any, lt: number)
	local m = s._propModels[Pr.n]
	if not m then
		return
	end
	local vis = Pr.visible0
	for _, sh in ipairs(Pr.shows) do
		if sh.t <= lt then
			vis = sh.v
		end
	end
	if not vis then
		m:PivotTo(FAR)
		return
	end
	local xz, y = Pr.pos, Pr.y
	for _, mv in ipairs(Pr.moves) do
		if lt >= mv.t1 then
			xz, y = mv.to, mv.y or y
		elseif lt > mv.t then
			local k = smooth((lt - mv.t) / (mv.t1 - mv.t))
			xz = { lerpN(xz[1], mv.to[1], k), lerpN(xz[2], mv.to[2], k) }
			y = lerpN(y, mv.y or y, k)
			break
		end
	end
	local yaw = Pr.yaw
	for _, tn in ipairs(Pr.turns) do
		if lt >= tn.t1 then
			yaw = tn.v
		elseif lt > tn.t then
			yaw = lerpN(yaw, tn.v, smooth((lt - tn.t) / (tn.t1 - tn.t)))
		end
	end
	local sc = Pr.scale
	for _, g in ipairs(Pr.grows) do
		if lt >= g.t1 then
			sc = g.v
		elseif lt > g.t then
			sc = lerpN(sc, g.v, smooth((lt - g.t) / (g.t1 - g.t)))
		end
	end
	if math.abs(m:GetScale() - sc) > 0.001 then
		m:ScaleTo(math.max(sc, 0.01))
	end
	local g = ground(xzWorld(s, xz))
	m:PivotTo(CFrame.new(g + UP * (y + 0.3)) * (setCF(s) - setCF(s).Position) * CFrame.Angles(0, math.rad(yaw), 0))
end
local function applyPoofs(s: any, lt: number)
	if #s.poofs == 0 then
		return
	end
	if not s._poofParts then
		s._poofParts = {}
		for _ = 1, #s.poofs * 6 do
			table.insert(s._poofParts, part({ Class = "Part", Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), Color = Color3.new(1, 1, 1), Material = Enum.Material.SmoothPlastic, Transparency = 1, CastShadow = false }))
		end
	end
	for i, pf in ipairs(s.poofs) do
		local u = (lt - pf.t) / 0.45
		local at = ground(xzWorld(s, pf.pos)) + UP * 2
		for j = 1, 6 do
			local p = s._poofParts[(i - 1) * 6 + j]
			if u >= 0 and u <= 1 then
				local a = j / 6 * math.pi * 2
				local r = 0.4 + u * 2.2
				p.Size = Vector3.one * (1.2 + u * 1.4)
				p.CFrame = CFrame.new(at + Vector3.new(math.cos(a) * r, math.sin(j * 1.7) * r * 0.5, math.sin(a) * r))
				p.Transparency = 0.1 + u * 0.9
			else
				p.Transparency = 1
			end
		end
	end
end
local function shotAt(t: number): number
	for i, s in ipairs(SHOTS) do
		if t < s.t1 then
			return i
		end
	end
	return #SHOTS
end
local camWant: any = nil
RunService:BindToRenderStep("ReelCam", Enum.RenderPriority.Last.Value + 50, function()
	for _, g in ipairs(pg:GetChildren()) do
		if g:IsA("ScreenGui") and g.Enabled and string.sub(g.Name, 1, 4) ~= "Reel" then
			g.Enabled = false
		end
	end
	if workspace.CurrentCamera ~= cam then
		workspace.CurrentCamera = cam
	end
	local c = cam
	if camWant then
		c.CameraType = Enum.CameraType.Scriptable
		c.FieldOfView = camWant.fov
		c.CFrame = camWant.cf
		if camWant.focus then
			c.Focus = camWant.focus
		end
	end
end)
local WARMING = false -- engine pass 4: the warm-up pass before ROLL (no shot log lines)
local function frame(t: number)
	LIGHT.begin() -- first reel frame: Lighting snapshot (Play: after the game's lighting script ran), looks go live
	local idx = shotAt(t)
	local s = SHOTS[idx]
	if idx ~= curShot then
		curShot = idx
		setupShot(s)
		if not WARMING then
			log("shot", s.id, string.format("%.2f", s.t0))
		end
	end
	local lt = math.max(0, t - s.t0)
	-- rooms: the outdoor exposure blew bedrooms and the basement white (gate 8), so interior sets use their look's
	-- `inside` numbers (world.lua LOOKS: the Dec 13 indoor exposures, kept)
	do
		local spec = REC.sets and s.setName and REC.sets[s.setName]
		applyLook(s.look or REC.look, spec ~= nil and spec.interior ~= nil, s)
	end
	-- the arm fold needs this frame's lens before the actors are posed (camera pass 3, F28 first-frame pops s31b s31c:
	-- the first frame of a shot folded the arms against the lens the shot checks left behind, then snapped)
	s._lens = camAt(s, lt).Position
	for _, A in ipairs(s.actors) do
		applyActor(s, A, lt)
	end
	for _, Pr in ipairs(s.props) do
		applyProp(s, Pr, lt)
	end
	applyPoofs(s, lt)
	local env = { set = setCF(s), sets = SETS, cast = CAST, part = part, setFolder = set, ground = ground, OUT = OUT, W = W, look = curLook }
	-- camera pass 3: an effect may report the thing the shot is about (env.key("stone", position)) so the lens checks
	-- keep it in frame (a CanQuery = false effect part is invisible to every ray)
	s._fxKeys = nil
	env.key = function(name: string, p: Vector3)
		s._fxKeys = s._fxKeys or {}
		table.insert(s._fxKeys, { name = name, p = p })
	end
	local fxFn = s.fxName and REC.fx[s.fxName] or REC.fx.none
	if fxFn then
		fxFn(s, lt, s.fxParams or {}, env)
	end
	local card = nil
	for _, cd in ipairs(s.cards) do
		if lt >= cd.t and lt <= cd.t1 then
			card = cd.text
		end
	end
	cardLabel.Visible = card ~= nil
	cardLabel.Text = card or ""
	local cf, fov, focus = camAt(s, lt)
	s._lens = cf.Position
	camWant = { cf = cf, fov = fov, focus = cf * CFrame.new(0, 0, -focus) }
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = fov
	cam.CFrame = cf
	-- camera pass 3 (F28 first-frame pops s19 s31b s31c): a Scriptable camera keeps its old Focus, and the engine
	-- streams detail and refreshes lighting round Camera.Focus, so the first frame after a cut was lit for the last
	-- place; Focus now sits on the subject every frame
	cam.Focus = camWant.focus
	-- light (kit 06_light): face key + rim per actor, then depth of field on the people in the shot
	do
		local list, heads = {}, {}
		for _, A in ipairs(s.actors) do
			local c = CAST[A.key]
			if c then
				table.insert(list, { rig = c.rig, away = A.away })
				local h = c.rig:FindFirstChild("Head") :: BasePart?
				if h and not A.away then
					table.insert(heads, h.Position)
				end
			end
		end
		LIGHT.rig(list, cf, curL, curOpts)
		LIGHT.dof(dof, cf, focus, heads, curOpts, fov)
		LIGHT.skyCard(curL, cf, fov) -- sunset: painted sky behind the set (engine pass 3)
		LIGHT.focus(cam, cf, focus) -- the engine lights around Focus first (engine pass 3: first-frame pops)
	end
end

-- ============================================================ code checks before filming
local lensO = OverlapParams.new()
lensO.FilterType = Enum.RaycastFilterType.Exclude
local function lensIgnore(): { Instance }
	local l: { Instance } = { char }
	local npcs = workspace:FindFirstChild("NPCs", true)
	if npcs then
		table.insert(l, npcs)
	end
	return l
end
local lineP = RaycastParams.new()
lineP.FilterType = Enum.RaycastFilterType.Exclude
lineP.IgnoreWater = true
local function lensBad(s: any, lt: number, yawFix: number): string?
	local pos, aim = camPos(s, lt, yawFix)
	local g = ground(pos)
	if pos.Y < g.Y + 1.2 then
		return "low"
	end
	-- lens inside or touching anything solid, our own actors and dressing included (a shirt filling the frame)
	lensO.FilterDescendantsInstances = lensIgnore()
	for _, p in ipairs(workspace:GetPartBoundsInRadius(pos, 0.7, lensO)) do
		if not seeThru(p) and not p:IsA("Terrain") then
			return "inside " .. p:GetFullName()
		end
	end
	-- anything solid right in front of the lens, actors included (a coat or a hat brim filling the frame)
	lineP.FilterDescendantsInstances = lensIgnore()
	local near = workspace:Raycast(pos, (aim - pos).Unit * math.min(1.8, (aim - pos).Magnitude - 0.8), lineP)
	if near and near.Instance:IsA("BasePart") and not seeThru(near.Instance) then
		return "close to " .. near.Instance:GetFullName()
	end
	-- line to the subject: walls, houses, hills and our dressing/props block it (actors are the HIDDEN gate's job)
	local ex = lensIgnore()
	for _, c in pairs(CAST) do
		table.insert(ex, c.rig)
	end
	lineP.FilterDescendantsInstances = ex
	local r = workspace:Raycast(aim, pos - aim, lineP)
	if r then
		local h = r.Instance
		local soft = h:IsA("BasePart") and (seeThru(h) or h.Material == Enum.Material.Glass or h.Material == Enum.Material.Grass or h.Material == Enum.Material.LeafyGrass)
		if h:IsA("Terrain") or not soft then
			return "blocked by " .. h:GetFullName()
		end
	end
	return nil
end
local overlapP = OverlapParams.new()
overlapP.FilterType = Enum.RaycastFilterType.Exclude
-- ============================================================ camera solver (lane run 9: piecemeal CAM/FRAME gates left
-- heads cut, faces behind other actors or props, and the lens on a sign). Every shot is solved in one search: the
-- written camera first, then turned / pulled back / raised in small steps, cheapest change first, until at start,
-- middle and end (1) the lens is clear (not low, not inside or touching anything, line to the aim open) and (2) every
-- actor meant to be seen has the face inside the 9:16 crop and not covered (other actors and props count), with the
-- whole head and hat inside on anything wider than a close-up. Crowd extras (C1..) count half.
local SOLVE_YAW = { 0, 20, -20, 40, -40, 60, -60, 90, -90, 120, -120, 180 }
local SOLVE_DIST = { 1, 0.85, 1.15, 1.35, 1.6, 1.9 }
local SOLVE_H = { 0, 0.8, -0.4, 1.6 }
-- camera pass 3: a tilt (deg, + looks up so the heads drop in the frame) is tried before any pull-back, and a written
-- close or MED never moves back past x1.15 (F28 s11 s32 s52 s62: "too wide, not a close"); FULL / WIDE are free
local SOLVE_TILT = { 0, 5, -4 }
local SOLVE_CANDS: { { number } } = {}
for _, y in ipairs(SOLVE_YAW) do
	for _, d in ipairs(SOLVE_DIST) do
		for _, h in ipairs(SOLVE_H) do
			for _, tl in ipairs(SOLVE_TILT) do
				table.insert(SOLVE_CANDS, { y, d, h, math.abs(y) / 90 + math.abs(math.log(d)) * 2.2 + math.abs(h) * 0.35 + math.abs(tl) * 0.05, tl })
			end
		end
	end
end
local function solveDistCap(s: any): number
	local o = s.camMove and s.camMove.o
	if s._size == "WIDE" or s._size == "FULL" or (o and o.wide == true) then
		return math.huge
	end
	return 1.16
end
table.sort(SOLVE_CANDS, function(p, q)
	return p[4] < q[4]
end)
-- camera pass 4: a fixed path (o.fixed) is never turned, pulled or tilted; it may only slide as a whole a little
-- (camPos _truck / _ped), cheapest first: { yaw 0, x1, h 0, cost, tilt 0, truck, pedestal }
local FIXED_CANDS: { { number } } = {}
for _, tr in ipairs({ 0, 0.35, -0.35, 0.7, -0.7 }) do
	for _, pd in ipairs({ 0, 0.4, -0.3, 0.8 }) do
		table.insert(FIXED_CANDS, { 0, 1, 0, math.abs(tr) + math.abs(pd) * 0.8, 0, tr, pd })
	end
end
table.sort(FIXED_CANDS, function(p, q)
	return p[4] < q[4]
end)
local faceRay = RaycastParams.new()
faceRay.FilterType = Enum.RaycastFilterType.Exclude
faceRay.IgnoreWater = true
local headPartsCache: { [Model]: { BasePart } } = {}
local function headParts(rig: Model): { BasePart }
	local l = headPartsCache[rig]
	if l then
		return l
	end
	l = {}
	local head = rig:FindFirstChild("Head") :: BasePart?
	if head then
		table.insert(l, head)
	end
	for _, acc in ipairs(rig:GetChildren()) do
		if acc:IsA("Accessory") then
			local h = acc:FindFirstChild("Handle") :: BasePart?
			if h and head and (h.Position - head.Position).Magnitude < 3 then
				table.insert(l, h)
			end
		end
	end
	headPartsCache[rig] = l
	return l
end
local function boxCorners(p: BasePart, size: Vector3?): { Vector3 }
	local out = {}
	local h = (size or p.Size) / 2
	for _, sx in ipairs({ -1, 1 }) do
		for _, sy in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				table.insert(out, (p.CFrame * CFrame.new(h.X * sx, h.Y * sy, h.Z * sz)).Position)
			end
		end
	end
	return out
end
-- camera pass 3 (F28 s11 s28c s31b s32 s52: "head cut" pulled closes back x1.35-1.9): an R6 Head PART is 2 x 1 x 1
-- but the head drawn (SpecialMesh Head, scale 1.25) is a ~1.25 stud ball; at a close-up the 2-stud box was wider
-- than the 9:16 crop, so every close read as a cut head. The checks use the drawn size.
local function headShown(head: BasePart): Vector3
	local m = head:FindFirstChildOfClass("SpecialMesh")
	if m and m.MeshType == Enum.MeshType.Head then
		local k = head.Size.Y * m.Scale.Y
		return Vector3.new(math.min(head.Size.X * m.Scale.X, k), k, math.min(head.Size.Z * m.Scale.Z, k))
	end
	return head.Size
end
-- where a point lands in the delivered 9:16 crop: (x 0..1, y 0..1, in front of the lens)
local function cropXY(cf: CFrame, fov: number, p: Vector3): (number, number, boolean)
	local vp = cam.ViewportSize
	local aspect = vp.X / math.max(vp.Y, 1)
	local cropW = math.min(1, (vp.Y * 9 / 16) / math.max(vp.X, 1))
	local l = cf:PointToObjectSpace(p)
	if l.Z > -0.05 then
		return 0, 0, false
	end
	local th = math.tan(math.rad(fov / 2))
	local nx = (l.X / -l.Z) / (th * aspect)
	local ny = (l.Y / -l.Z) / th
	local fx = 0.5 + nx / 2
	return 0.5 + (fx - 0.5) / cropW, 0.5 - ny / 2, true
end
-- the shot's subject (camera pass 3, F28 s28c: the back of Gus's hat for the whole shot): the actor a push / orbit /
-- drone aims at, the far actor of an over-the-shoulder, or the only actor meant to be seen
local function subjectKey(s: any): string?
	if s._subject ~= nil then
		return s._subject or nil
	end
	local c = s.camMove
	local k = nil
	if c and type(c.target) == "table" and c.target.faces then
		k = c.target.key
	elseif c and c.kind == "ots" and type(c.a) == "table" then
		k = c.a.key
	else
		local seen = {}
		for _, A in ipairs(s.actors) do
			if not A.away then
				table.insert(seen, A.key)
			end
		end
		k = #seen == 1 and seen[1] or nil
	end
	s._subject = k or false
	return k
end
-- ============================================================ key props (camera pass 3)
-- F28: the stone was out of frame on s03 s25 s25b s34 and the note text cropped on s58: the lens checks only knew
-- faces. A key prop (a held or placed stone, bottle, letter, phone, sign, or what an effect reports by env.key) must be
-- in the crop and not hidden behind a body wherever it is out: the solver scores it, the arm guard never moves in past
-- it, and a shot whose prop never reaches the frame is logged (gate PROP). Opt out per shot with o.prop = false.
local KEY_KINDS = { stone = true, bottle = true, letter = true, note = true, phone = true, sign = true }
local function keyProps(s: any, lt: number): { any }
	local out = {}
	local o = s.camMove and s.camMove.o
	if o and o.prop == false then
		return out
	end
	local function addModel(name: string, m: Model?, hand: Instance?)
		if not m or not m.Parent then
			return
		end
		local cf, size = m:GetBoundingBox()
		if (cf.Position - FAR.Position).Magnitude < 500 then
			return -- parked: not in this shot (hidden or not shown yet)
		end
		local pts = { cf.Position }
		if math.max(size.X, size.Y, size.Z) > 1.5 then -- a big flat thing (a note): its corners, pulled in 15%
			local h = size * 0.425
			pts = {}
			for _, sx in ipairs({ -1, 1 }) do
				for _, sy in ipairs({ -1, 1 }) do
					for _, sz in ipairs({ -1, 1 }) do
						table.insert(pts, (cf * CFrame.new(h.X * sx, h.Y * sy, h.Z * sz)).Position)
					end
				end
			end
		end
		table.insert(out, { name = name, pts = pts, model = m, hand = hand })
	end
	for _, Pr in ipairs(s.props) do
		if KEY_KINDS[Pr.kind] and s._propModels then
			addModel(Pr.kind, s._propModels[Pr.n])
		end
	end
	for _, A in ipairs(s.actors) do
		local hk = lastKey(A.holds, lt)
		if not A.away and hk and hk.v and KEY_KINDS[hk.v] then
			local c = CAST[A.key]
			addModel(hk.v, PROPS["held_" .. A.key], c and c.rig:FindFirstChild("Right Arm") or nil) -- the gripping hand never hides it
		end
	end
	for _, k in ipairs(s._fxKeys or {}) do
		table.insert(out, { name = k.name, pts = { k.p } })
	end
	-- camera pass 4 (F29 s33): one name is one thing: the held stone, the stone prop thrown from the hand and the skip
	-- effect's stone are the same stone, so the name counts as seen when any of them is (alts)
	local groups, byName = {}, {}
	for _, P in ipairs(out) do
		local g = byName[P.name]
		if not g then
			g = { name = P.name, alts = {} }
			byName[P.name] = g
			table.insert(groups, g)
		end
		table.insert(g.alts, P)
	end
	return groups
end
-- is the key prop in the crop (every point) and, when rays may be cast, not behind someone?
local propRay = RaycastParams.new()
propRay.FilterType = Enum.RaycastFilterType.Exclude
propRay.IgnoreWater = true
local function propSeen1(cf: CFrame, fov: number, P: any, rays: boolean): boolean
	for _, q in ipairs(P.pts) do
		local x, y, front = cropXY(cf, fov, q)
		if not front or x < 0.02 or x > 0.98 or y < 0.02 or y > 0.97 then
			return false
		end
	end
	if not rays then
		return true
	end
	local c = Vector3.zero
	for _, q in ipairs(P.pts) do
		c += q
	end
	c /= #P.pts
	local ex = lensIgnore()
	if P.model then
		table.insert(ex, P.model)
	end
	if P.hand then
		table.insert(ex, P.hand)
	end
	propRay.FilterDescendantsInstances = ex
	local r = workspace:Raycast(cf.Position, (c - cf.Position) * 0.97, propRay)
	local h = r and r.Instance
	if h and h:IsA("BasePart") and not seeThru(h) then
		local m = h:FindFirstAncestorOfClass("Model")
		if m and m:FindFirstChildOfClass("Humanoid") then
			return false -- behind a body or an arm (F28 s03: the stone ran behind the two arms)
		end
	end
	return true
end
-- a key prop group (keyProps) is seen when any of its alts is
local function propSeen(cf: CFrame, fov: number, G: any, rays: boolean): boolean
	for _, P in ipairs(G.alts) do
		if propSeen1(cf, fov, P, rays) then
			return true
		end
	end
	return false
end
-- ============================================================ arm-span guard (engine pass, Dec 14)
-- An R6 body is 4 studs across the arms. In a 9:16 crop a MED-ish framing (torso under ~80% of the width, most of
-- the arm length in frame) puts the arms on the frame edges as two bars once the span passes ~85% of the width.
-- Close-ups are fine (torso fills the width, arms off the sides) and so are framings with the whole silhouette in
-- with margin. Every shot with people is checked at start, middle and end on the rest silhouette (arms down);
-- push/orbit/track move the lens out (or in, to a close-up, when that is the smaller change and the head stays in),
-- free glides/drones pull back along their aim line (the solver then checks the lens), fixed glides open the lens a
-- little instead (their path is exact; a wider lens can't put it in a wall).
-- Opt out per shot with o.arms = false.
local ARM_LIM = 0.85
-- dir "wide" / "tight" measures how far an in-zone actor is from leaving it that way (span / torso), nil the nearer
local function armsBar(s: any, lt: number, dir: string?): (number, string?)
	local cf, fov = camAt(s, lt)
	local worst, who = 0, nil
	for _, A in ipairs(s.actors) do
		if not A.away and not string.match(A.key, "^C%d") and CAST[A.key] then
			local acf = actorCF(s, A, lt)
			local hd = actorPoint(s, A, "head", lt)
			local r, f = acf.RightVector, acf.LookVector
			local ax0, ax1, tx0, tx1, y0, y1 = math.huge, -math.huge, math.huge, -math.huge, math.huge, -math.huge
			local ok = true
			for _, sy in ipairs({ 0.5, 2.5 }) do -- shoulder top, hand
				for _, sz in ipairs({ -0.5, 0.5 }) do
					for _, sx in ipairs({ -1, 1 }) do
						local base = hd - UP * sy + f * sz
						local x, y, front = cropXY(cf, fov, base + r * (2 * sx))
						local xt, _, front2 = cropXY(cf, fov, base + r * sx)
						ok = ok and front and front2
						ax0, ax1 = math.min(ax0, x), math.max(ax1, x)
						tx0, tx1 = math.min(tx0, xt), math.max(tx1, xt)
						y0, y1 = math.min(y0, y), math.max(y1, y)
					end
				end
			end
			local hx, _, hf = cropXY(cf, fov, hd)
			if ok and hf and hx > -0.05 and hx < 1.05 then
				local vis = math.clamp((1 - y0) / math.max(y1 - y0, 0.001), 0, 1)
				local span, torso = ax1 - ax0, tx1 - tx0
				if vis > 0.5 and span > ARM_LIM and torso < 0.8 then
					local sr, tr = span / ARM_LIM, 0.8 / math.max(torso, 0.01)
					local bad = dir == "wide" and sr or (dir == "tight" and tr or math.min(sr, tr))
					if bad > worst then
						worst, who = bad, A.key
					end
				end
			end
		end
	end
	return worst, who
end
-- every face-on head (and hat room) inside the crop
local function headsIn(s: any, lt: number): boolean
	local cf, fov = camAt(s, lt)
	for _, A in ipairs(s.actors) do
		if not A.away and CAST[A.key] then
			local hd = actorPoint(s, A, "head", lt)
			local _, yt, ft = cropXY(cf, fov, hd + UP * 0.75)
			local _, yb, fb = cropXY(cf, fov, hd - UP * 0.5)
			if not (ft and fb) or yt < 0.03 or yb > 0.9 then
				return false
			end
		end
	end
	return true
end
-- camera pass 2 (after F27: the guard pulled s15 s28c s31c s52 s60 s62 wide and every face shrank): the guard goes IN
-- first, to a close-up (torso fills the width, arms off the sides and below the frame), while every head stays in with
-- hat room and the lens stays 2.6+ studs off every face; it pulls back (or opens a written lens) only on a declared wide
-- (written size FULL / WIDE, or o.wide = true). Anything else keeps its written size when going in can't fix it.
-- A written close (ECU..MCU) may go in to x0.44, a MED only to x0.72 (its body acting stays), a fixed lens to x0.8.
local ARM_IN = { 0.9, 0.8, 0.72, 0.64, 0.56, 0.5, 0.44 }
local ARM_OUT = { 1.08, 1.16, 1.25, 1.35, 1.5 }
local ARM_FOV_IN = { 0.9, 0.8, 0.72, 0.64, 0.56 }
local function armFix(s: any, times: { number })
	s._armK, s._fovK = nil, nil
	local c = s.camMove
	if not c or (c.o and c.o.arms == false) or c.kind == "ots" or #s.actors == 0 then
		return
	end
	local function worstAt(dir: string?): (number, string?)
		local w, who = 0, nil
		for _, tm in ipairs(times) do
			local b, k = armsBar(s, tm, dir)
			if b > w then
				w, who = b, k
			end
		end
		return w, who
	end
	local w0, who0 = worstAt()
	if w0 <= 1 then
		return
	end
	local path = c.kind == "glide" or c.kind == "drone"
	local useFov = path and c.o and c.o.fixed -- fixed: the lens stays put, the lens narrows (or opens on a wide)
	-- declared wide: a written wide / full on a moving lens, or o.wide; a fixed lens path is staged exact and never opens
	-- (its face size stays the written one)
	local wide = not useFov and (s._size == "WIDE" or s._size == "FULL" or (c.o and c.o.wide == true))
	local function set(k: number?)
		if useFov then
			s._fovK = k
		else
			s._armK = k
		end
	end
	-- key props seen with the written lens stay seen (camera pass 3, F28 s25 s25b: the move in lost the stone at the
	-- chest; s58: the narrowed lens cropped the note's text)
	local function propsIn(): { [string]: boolean }
		local seen = {}
		for _, tm in ipairs(times) do
			local cf, fov = camAt(s, tm)
			for j, P in ipairs(s._propsAt and s._propsAt[tm] or {}) do
				if propSeen(cf, fov, P, false) then
					seen[tm .. ":" .. j] = true
				end
			end
		end
		return seen
	end
	local propBase = propsIn()
	local function closeOk(): boolean -- every head in with hat room, in the top half, the lens not in anyone's face
		local now = propsIn()
		for k in pairs(propBase) do
			if not now[k] then
				return false
			end
		end
		for _, tm in ipairs(times) do
			if not headsIn(s, tm) then
				return false
			end
			local cf, fov = camAt(s, tm)
			for _, A in ipairs(s.actors) do
				if not A.away and CAST[A.key] then
					local hd = actorPoint(s, A, "head", tm)
					local _, y = cropXY(cf, fov, hd)
					if (hd - cf.Position).Magnitude < 2.6 or y > 0.45 then
						return false
					end
				end
			end
		end
		return true
	end
	local span0 = worstAt("wide") * ARM_LIM
	local best, bestW, how = nil, w0, "in"
	-- a fixed lens with an effect staged in front of it (stone, rings) is never narrowed: the effect is the point (F27 s34)
	local staged = useFov and s.fxName ~= nil and s.fxName ~= "none"
	-- how far in: a written close shot (ECU..MCU) may become a real close-up; a MED keeps its body acting and moves in
	-- at most to ~3/4 (else its size is kept)
	local closeSize = s._size == "ECU" or s._size == "CU" or s._size == "MCU"
	local minK = useFov and 0.8 or (closeSize and 0.44 or 0.72) -- a fixed lens path keeps its set: at most x0.8
	for _, k in ipairs((wide or staged) and {} or (useFov and ARM_FOV_IN or ARM_IN)) do
		if k < minK - 1e-6 then
			break
		end
		set(k)
		if not closeOk() then
			break -- further in only cuts more
		end
		local w = worstAt()
		if w <= 1 then
			best, bestW = k, w
			break
		end
	end
	if not best and wide then
		how = "out"
		set(nil)
		local wideW = worstAt("wide")
		for _, k in ipairs(ARM_OUT) do
			set(k)
			local w = worstAt()
			if w <= 1 then
				best, bestW = k, w
				break
			end
			local prog = worstAt("wide")
			if prog < wideW - 0.02 then -- partial: keep the widest that still helps
				best, bestW, wideW = k, w, prog
			end
		end
	end
	set(best)
	log("gate ARMS", s.id, who0 or "?", string.format("arms %.0f%% of the width", span0 * 100), best and string.format("-> %s %s x%.2f%s", how, useFov and "lens" or "distance", best, bestW > 1 and " (partly)" or "") or (wide and "-> no fix found" or "-> size kept (not a declared wide, no clean close-up)"))
end
-- the face rays skip the actor's own body but NOT the own arms (camera pass 2, F27 s03 s16 s20 s26 s30: R6 arms
-- raised in front of the face at MED passed the cover check because the whole own rig was skipped)
local ownIgnoreCache: { [Model]: { Instance } } = {}
local function ownIgnore(rig: Model): { Instance }
	local l = ownIgnoreCache[rig]
	if l then
		return l
	end
	l = { char }
	for _, d in ipairs(rig:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "Left Arm" and d.Name ~= "Right Arm" and d.Name ~= "LeftUpperArm" and d.Name ~= "RightUpperArm" and d.Name ~= "LeftLowerArm" and d.Name ~= "RightLowerArm" and d.Name ~= "LeftHand" and d.Name ~= "RightHand" then
			table.insert(l, d)
		end
	end
	ownIgnoreCache[rig] = l
	return l
end
-- the faces and heads the solver must keep, at the current frame
local function subjectsNow(s: any, lt: number): { any }
	local out = {}
	for _, A in ipairs(s.actors) do
		local c = CAST[A.key]
		local head = c and c.rig:FindFirstChild("Head") :: BasePart?
		if c and head and not A.away then
			local hc = head.Position
			local r, u, f = head.CFrame.RightVector, head.CFrame.UpVector, head.CFrame.LookVector
			local corners = {}
			local headCorners = boxCorners(head, headShown(head))
			for _, hp in ipairs(headParts(c.rig)) do
				for _, q in ipairs(boxCorners(hp, hp == head and headShown(head) or nil)) do
					table.insert(corners, q)
				end
			end
			table.insert(out, {
				key = A.key,
				rig = c.rig,
				ownIgnore = ownIgnore(c.rig),
				w = string.match(A.key, "^C%d") and 0.5 or 1,
				look = actorCF(s, A, lt).LookVector,
				headLook = f,
				subject = subjectKey(s) == A.key,
				pos = hc,
				face = { hc + f * 0.55, hc + f * 0.5 + r * 0.38 + u * 0.15, hc + f * 0.5 - r * 0.38 + u * 0.15, hc + f * 0.5 - u * 0.5 },
				corners = corners,
				headCorners = headCorners,
			})
		end
	end
	return out
end
-- share of the 9:16 crop covered by something solid right in front of the lens (an arm, a shoulder, a box) that is
-- much nearer than the subject (blind gate 7: limbs and boxes filled a third to two thirds of the frame at 2.0, 26.5,
-- 28.5, 34.0 and 60.5 s). Floors at the bottom of a low shot do not count.
local nearP = RaycastParams.new()
nearP.FilterType = Enum.RaycastFilterType.Exclude
nearP.IgnoreWater = true
local function nearCover(cf: CFrame, fov: number, subDist: number): number
	local vp = cam.ViewportSize
	local aspect = vp.X / math.max(vp.Y, 1)
	local cropW = math.min(1, (vp.Y * 9 / 16) / math.max(vp.X, 1))
	local th = math.tan(math.rad(fov / 2))
	local reach = math.clamp(subDist * 0.6, 1.2, 3.2)
	nearP.FilterDescendantsInstances = lensIgnore()
	local hit, n = 0, 0
	for i = 0, 5 do
		for j = 0, 8 do
			local cx, cy = 0.08 + i * 0.168, 0.05 + j * 0.1125
			local nx = ((0.5 + (cx - 0.5) * cropW) - 0.5) * 2
			local ny = (0.5 - cy) * 2
			local dir = cf:VectorToWorldSpace(Vector3.new(nx * th * aspect, ny * th, -1)).Unit
			n += 1
			local r = workspace:Raycast(cf.Position, dir * reach, nearP)
			local h = r and r.Instance
			if h and h:IsA("BasePart") and not h:IsA("Terrain") and not seeThru(h) and r.Normal.Y < 0.7 then
				hit += 1
			end
		end
	end
	return hit / math.max(n, 1)
end
local function solveScore(s: any, lt: number, subs: { any }, close: boolean): (number, string?)
	local cf, fov = camAt(s, lt)
	local pen, why = 0, nil
	do
		local sd = math.huge
		for _, sb in ipairs(subs) do
			sd = math.min(sd, (sb.pos - cf.Position).Magnitude)
		end
		local cover = nearCover(cf, fov, sd < math.huge and sd or 5)
		local lim = (s.camMove and s.camMove.kind == "ots") and 0.3 or 0.15
		if cover > lim then
			pen += 6
			why = why or string.format("near block %d%%", math.floor(cover * 100 + 0.5))
		end
	end
	-- arms only count against a pulled-back candidate (camera pass 2: x1.6-1.9 pull-backs "for the arms" shrank s01b
	-- s06b s31c s60): the guard fixes arms by going in; the solver never trades face size for them
	if s._armsOn and (s._distFix or 1) > 1 and armsBar(s, lt) > 1 then
		pen += 3
		why = why or "arms bar the frame"
	end
	for _, sb in ipairs(subs) do
		local camP = cf.Position
		local toCam = flat(camP - sb.pos)
		-- the face must turn toward the lens (within ~65 deg), not a profile or the back of the head (lane run 10)
		if sb.look:Dot(toCam) < (sb.w < 1 and 0.1 or 0.42) then
			pen += 8 * sb.w
			why = why or (sb.key .. " faces away")
		end
		local inside, clear = 0, 0
		faceRay.FilterDescendantsInstances = sb.ownIgnore
		for _, q in ipairs(sb.face) do
			local x, y, front = cropXY(cf, fov, q)
			if front and x > 0.04 and x < 0.96 and y > 0.04 and y < 0.9 then
				inside += 1
			end
			local r = workspace:Raycast(camP, q - camP, faceRay)
			local h = r and r.Instance
			if not h or seeThru(h) then
				clear += 1
			end
		end
		if inside < #sb.face then
			pen += 10 * sb.w
			why = why or (sb.key .. " face out of frame")
		end
		if clear < (sb.w < 1 and 3 or #sb.face) then
			pen += 10 * sb.w
			why = why or (sb.key .. " face covered")
		end
		-- the subject's face itself (head turn and tilt in) toward the lens within ~75 deg, so a high lens over a lowered
		-- head never films the hat top (camera pass 3, F28 s28c)
		if sb.subject then
			local to = camP - sb.pos
			if to.Magnitude > 0.1 and sb.headLook:Dot(to.Unit) < 0.26 then
				pen += 8
				why = why or (sb.key .. " face turned from the lens")
			end
		end
		-- whole head and hat in the crop; a close-up may lose the hat, never the head itself
		do
			for _, q in ipairs(close and sb.headCorners or sb.corners) do
				local x, y, front = cropXY(cf, fov, q)
				if not front or x < 0.01 or x > 0.99 or y < 0.015 or y > 0.985 then
					pen += 4 * sb.w
					why = why or (sb.key .. " head cut")
					break
				end
			end
		end
	end
	for _, P in ipairs(keyProps(s, lt)) do
		if not propSeen(cf, fov, P, true) then
			pen += 5
			why = why or (P.name .. " out of frame or hidden")
		end
	end
	return pen, why
end
local function checkShot(s: any)
	setupShot(s)
	local kind = s.camMove and s.camMove.kind
	local endT = math.max(s.dur - 0.02, 0)
	-- camera pass 2 (F27 s05 s19 s43 broken first frames): the very first frame (0) and the opening fifth are checked too,
	-- so the frame a cut lands on is already a solved, clean lens
	local times = { 0, math.min(s.dur * 0.2, endT), s.dur * 0.5, endT }
	-- poses and subjects per time do not depend on the camera: pose once per time, try every candidate there
	local subsAt = {}
	s._propsAt = {}
	for i, tm in ipairs(times) do
		frame(s.t0 + tm)
		subsAt[i] = subjectsNow(s, tm)
		s._propsAt[tm] = keyProps(s, tm)
	end
	-- o.fixed: the move is exact (an effect is staged in front of it); the solver may not swing it round its far
	-- aim point (run F10: a 40-stud lake glide swung ~15 studs sideways and lost the hook stone)
	local fixed = s.camMove and s.camMove.o and s.camMove.o.fixed
	-- arm-span guard first (pure maths, no lens move for glides), then the solver keeps it (arms count 3 in its score)
	s._yawFix, s._distFix, s._hFix, s._tiltFix = 0, 1, 0, 0
	s._truck, s._ped = 0, 0
	do -- the guard skips the opening frame of a crash zoom (a wide first frame that snaps in is meant)
		local gt = { times[3], times[4] }
		local early = false
		for _, a in ipairs(s.accents) do
			early = early or (a.kind == "crash" and a.t < 0.25)
		end
		if not early then
			table.insert(gt, 1, times[2])
			table.insert(gt, 1, times[1])
		end
		armFix(s, gt)
	end
	-- a close-up (written, or the guard's way in) may lose the hat, never the head
	local close = (s._armK or 1) < 1 or (s._fovK or 1) < 1
	if s.camMove and (kind == "push" or kind == "orbit") then
		close = close or math.min(distOf(s.camMove.d0 or 6.5), distOf(s.camMove.d1 or s.camMove.d0 or 6.5)) <= 4.2
	end
	s._armsOn = not fixed and s.camMove ~= nil and not (s.camMove.o and s.camMove.o.arms == false) and s.camMove.kind ~= "ots"
	local function solve(): (any, number, string?, string?)
		local best, bestPen, bestWhy, firstWhy = nil, math.huge, nil, nil
		local cap = solveDistCap(s)
		local firstPen = nil
		for ci, cnd in ipairs(fixed and FIXED_CANDS or SOLVE_CANDS) do
			if cnd[2] > cap then
				continue
			end
			s._yawFix, s._distFix, s._hFix, s._tiltFix = cnd[1], cnd[2], cnd[3], cnd[5]
			s._truck, s._ped = cnd[6] or 0, cnd[7] or 0
			local pen, why = 0, nil
			for i, tm in ipairs(times) do
				frame(s.t0 + tm)
				local lb = lensBad(s, tm, cnd[1])
				if lb then
					pen += 100
					why = why or lb
					break
				end
				local p, w = solveScore(s, tm, subsAt[i], close)
				pen += p
				why = why or w
				if pen >= bestPen then
					break
				end
			end
			if ci == 1 then
				firstWhy, firstPen = why, pen
			end
			if pen < bestPen then
				best, bestPen, bestWhy = cnd, pen, why
			end
			if pen == 0 then
				break
			end
		end
		-- a fixed path moves only for a real gain (a face or a key prop back, the lens out of something): 4+ points
		if fixed and best and best ~= FIXED_CANDS[1] and firstPen and bestPen > firstPen - 4 then
			best, bestPen, bestWhy = FIXED_CANDS[1], firstPen, firstWhy
		end
		return best, bestPen, bestWhy, firstWhy
	end
	local best, bestPen, bestWhy, firstWhy = solve()
	if bestPen >= 100 and s._armK then -- the guard's distance put every candidate's lens in something: drop it (s57)
		log("gate ARMS", s.id, "distance fix dropped: the lens would sit in or behind something")
		s._armK = nil
		best, bestPen, bestWhy, firstWhy = solve()
	end
	if best then
		s._yawFix, s._distFix, s._hFix, s._tiltFix = best[1], best[2], best[3], best[5]
		s._truck, s._ped = best[6] or 0, best[7] or 0
	end
	if fixed then
		if best and best ~= FIXED_CANDS[1] then
			log("gate SOLVE", s.id, "fixed lens", firstWhy or "?", string.format("-> slid %+.2f sideways, %+.2f up%s", best[6], best[7], bestPen > 0 and string.format(" (still %s, score %d)", bestWhy or "?", bestPen) or ""))
		elseif bestPen > 0 and bestPen < math.huge then
			log("gate SOLVE", s.id, "fixed lens kept:", bestWhy or "?", string.format("(score %d)", bestPen))
		end
	elseif bestPen == 0 and best and best[4] > 0 then
		log("gate SOLVE", s.id, firstWhy or "?", string.format("-> yaw %d, distance x%.2f, height %+.1f, tilt %+d", best[1], best[2], best[3], best[5]))
	elseif bestPen > 0 then
		log("gate SOLVE", s.id, "NOT CLEAN", bestWhy or "?", string.format("(best: yaw %d, distance x%.2f, height %+.1f, tilt %+d, score %d)", best and best[1] or 0, best and best[2] or 1, best and best[3] or 0, best and best[5] or 0, bestPen))
	end
	-- key props with the lens as solved (fixed lenses too), camera pass 4: sampled every 0.1 s, a prop must be seen
	-- (in the crop, not behind a body) for 0.3 s, or for most of its time when it is out for less (a stone thrown out
	-- of frame is fine once it was seen); logged as gate PROP with the seen time and the times it was out
	do
		local seen, tot, outAt = {}, {}, {}
		local step = 0.1
		local n = math.max(1, math.floor(s.dur / step + 0.5))
		local any = false
		for _, tm in ipairs(times) do
			any = any or #(s._propsAt[tm] or {}) > 0
		end
		if not any then
			n = -1 -- no key prop at the checked times: nothing to sample
		end
		for k = 0, n do
			local tm = math.min(k * step, endT)
			frame(s.t0 + tm)
			local cf, fov = camAt(s, tm)
			for _, P in ipairs(keyProps(s, tm)) do
				tot[P.name] = (tot[P.name] or 0) + 1
				if propSeen(cf, fov, P, true) then
					seen[P.name] = (seen[P.name] or 0) + 1
				else
					outAt[P.name] = (outAt[P.name] and outAt[P.name] .. ", " or "") .. string.format("%.1f", tm)
				end
			end
		end
		for name, cnt in pairs(tot) do
			local sn = seen[name] or 0
			local need = math.min(3, math.ceil(cnt * 0.6))
			if sn == 0 then
				log("gate PROP", s.id, name, "never in frame (or always behind someone) at the", cnt, "checked times")
			elseif sn < need then
				log("gate PROP", s.id, name, string.format("seen only %.1f s of %.1f s, out at", sn * step, cnt * step), outAt[name], "s")
			end
		end
	end
	-- actors at the middle of the shot: facing the camera side, not hidden, not inside anything
	local mid = s.dur * 0.5
	frame(s.t0 + mid)
	task.wait()
	local cf = camAt(s, mid)
	for _, A in ipairs(s.actors) do
		local c = CAST[A.key]
		if c then
			local acf = actorCF(s, A, mid)
			local toCam = flat(cf.Position - acf.Position)
			if not A.away and acf.LookVector:Dot(toCam) < -0.15 then
				log("gate FACE", s.id, A.key, "faces away from the camera (add away = true if meant)")
			end
			local head = actorPoint(s, A, "head", mid)
			rayP.FilterDescendantsInstances = { char, c.rig }
			local r = workspace:Raycast(cf.Position, head - cf.Position, rayP)
			if r and r.Instance and r.Instance:IsDescendantOf(set) then
				local m = r.Instance:FindFirstAncestorOfClass("Model")
				if m and m:FindFirstChildOfClass("Humanoid") then
					log("gate HIDDEN", s.id, A.key, "behind", m.Name)
				end
			end
			for _, pn in ipairs({ "Torso", "Head" }) do
				local bp = c.rig:FindFirstChild(pn) :: BasePart?
				if bp then
					overlapP.FilterDescendantsInstances = { char, c.rig }
					for _, hit in ipairs(workspace:GetPartsInPart(bp, overlapP)) do
						local hm = hit:FindFirstAncestorOfClass("Model")
						local isBody = hm ~= nil and hm:FindFirstChildOfClass("Humanoid") ~= nil
						if not seeThru(hit) and not hit:IsA("Terrain") and (hit.CanCollide or isBody) then
							log("gate CLIP", s.id, A.key, pn, "in", hit:GetFullName())
							break
						end
					end
				end
			end
		end
	end
end

-- ============================================================ run
local SEGS: { { number } } = {}
do
	local a, len = 1, 0
	for i, s in ipairs(SHOTS) do
		local d = (MODE == "stills") and STILL_HOLD or s.dur
		if len + d > SEG_MAX - (MODE == "stills" and 1 or 0) and i > a then
			table.insert(SEGS, { a, i - 1 })
			a, len = i, 0
		end
		len += d
	end
	table.insert(SEGS, { a, #SHOTS })
end
local HttpService = game:GetService("HttpService")
local shotsJ, cuesJ = ReelRec.exports(REC)
log(string.format("part %s: %d shots, %.2f s, %d words, %d segments", REC.name, #SHOTS, SHOTS[#SHOTS].t1, #REC.words, #SEGS))
for i, sg in ipairs(SEGS) do
	log(string.format("  segment %d = shots %s..%s (%.2f-%.2f s)", i, SHOTS[sg[1]].id, SHOTS[sg[2]].id, SHOTS[sg[1]].t0, SHOTS[sg[2]].t1))
end
log("SHOTS_JSON " .. HttpService:JSONEncode(shotsJ))
log("CUES_JSON " .. HttpService:JSONEncode(cuesJ))
local seg = SEGS[math.clamp(SEGMENT, 1, #SEGS)]
local a, b = seg[1], seg[2]
for i = a, b do
	checkShot(SHOTS[i])
end
log("checks done")
do
	local w0 = os.clock()
	task.wait(2) -- the join cutscene starts a moment after spawn
	while (player:GetAttribute("Cutscene") or player:GetAttribute("LoadingScene") or player:GetAttribute("Loading")) and os.clock() - w0 < 12 do
		task.wait(0.2)
	end
	log("game intro clear after", string.format("%.1f s", os.clock() - w0))
	task.wait(0.5)
end
local t0, t1 = SHOTS[a].t0, SHOTS[b].t1
-- WARM-UP (engine pass 4, LIGHT lane; F29 s20: Bea's hair drawn flat white for the first 2 frames of the shot, face
-- and clothes normal = her hair mesh's texture was not loaded yet, not a light: a rig parked out of sight is never
-- drawn, so its textures are only fetched when it first comes on screen). Behind the black cover, before READY: the
-- cast's rigs are preloaded (8 s at most), then every shot of the segment is shown for 3 rendered frames at its
-- first frame, so every rig, prop and set has been on screen once (textures fetched, lighting round each place
-- warmed through Camera.Focus) before the capture starts. No log lines, no sound; the segment then starts clean.
do
	local w0 = os.clock()
	local rigs: { Instance } = {}
	for _, c in pairs(CAST) do
		table.insert(rigs, c.rig)
	end
	local done = false
	task.spawn(function()
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(rigs)
		end)
		done = true
	end)
	while not done and os.clock() - w0 < 8 do
		task.wait(0.1)
	end
	WARMING = true
	for i = a, b do
		pcall(frame, SHOTS[i].t0)
		for _ = 1, 3 do
			RunService.RenderStepped:Wait()
		end
	end
	WARMING = false
	log("warm-up", string.format("%d shots, %.1f s", b - a + 1, os.clock() - w0))
end
curShot = 0
frame(t0)
task.wait(1)
log("READY", "segment", SEGMENT, MODE, "start capture now")
task.wait(LEAD_IN)
log("ROLL")
black.Visible = false
if MODE == "stills" then -- each shot held STILL_HOLD s at its middle (the cloud pulls one frame per shot)
	for i = a, b do
		local s = SHOTS[i]
		frame(s.t0 + s.dur * 0.5)
		log("STILL", s.id)
		local h0 = os.clock()
		while os.clock() - h0 < STILL_HOLD do
			frame(s.t0 + s.dur * 0.5)
			RunService.RenderStepped:Wait()
		end
	end
	black.Visible = true
	LIGHT.restore()
	task.wait(1)
	log("CUT", "segment", SEGMENT, "stills", b - a + 1)
	return
end
local start = os.clock()
local done = false
-- camera pass 2 (F27 s43: the first frame of a room shot showed the dark outdoors): the take runs bound to the render
-- step BEFORE ReelCam (Last + 50) and the game's room show/hide pass (Last + 60), so those see this frame's lens and the
-- frame a cut lands on is drawn with its own set (a RenderStepped connection has no order against bound steps)
RunService:BindToRenderStep("ReelFrame", Enum.RenderPriority.Last.Value + 40, function()
	local t = t0 + (os.clock() - start)
	if t >= t1 then
		if not done then
			done = true
			black.Visible = true
			RunService:UnbindFromRenderStep("ReelFrame")
			LIGHT.restore()
			task.delay(1, function()
				log("CUT", "segment", SEGMENT, string.format("%.2f s", t1 - t0))
			end)
		end
		return
	end
	frame(t)
end)
