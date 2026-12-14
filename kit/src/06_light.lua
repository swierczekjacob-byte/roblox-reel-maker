
-- ============================================================ light: shadow contrast, face key, rim, depth of field, restore
-- Engine upgrade (Dec 14, LIGHT lane): the refs (@stickman.deadzone / @tsumazi) have a warm key with real shadow
-- sides, a soft cool fill, a bright edge on hair and shoulders that lifts people off the background, and a blurred
-- background behind the subject. Real-time only (Future or ShadowMap, no slow passes). Everything here is local to
-- this client and put back by LIGHT.restore() at CUT (or when the script is deleted).
-- A game's world.lua owns the LOOK numbers (its LOOKS table) and calls LIGHT.grade(L) every frame; frame() calls
-- LIGHT.rig() and LIGHT.dof() every frame. Per-shot opt-out, inside the shot function of a part file:
--   s.light = false                         -> no rim, flat (old) fill, old depth of field; the face key stays
--   s.light = { rim = false, key = false, dof = false, shade = false, fill = false, focus = 7, blur = 0.2 }   (any subset)
--     shade = false: the flatter fill of the old looks; focus: studs to focus at; blur: background blur 0..1
-- Global switch: attribute Light = false on this LocalScript turns the rim, the deeper shade and the new DoF off.
-- Engine pass 6 (Jacob Dec 14 1:10 PM CT on the Part 1 remake: "the lighting engine is way too strong compared to the
-- popular videos and is also making it lag"): LITE is the default. Flat, bright Roblox lighting like the refs: no rim, no
-- body fill / ground pool, the flatter fill, no depth of field, no bloom, low contrast. Only the cheap face key stays
-- (one PointLight per actor, so night faces still read). Attribute LightLite = false on this LocalScript = the full rig.
local LIGHT: any = { lite = script:GetAttribute("LightLite") ~= false, on = script:GetAttribute("Light") ~= false, made = {} :: { Instance }, rims = {} :: { [Model]: any }, keys = {} :: { [Light]: boolean } }
do
	-- the Lighting state before the reel, put back at CUT
	local PROPS = {
		"ClockTime", "Brightness", "Ambient", "OutdoorAmbient", "ExposureCompensation", "FogStart", "FogEnd", "FogColor",
		"ColorShift_Top", "ColorShift_Bottom", "GlobalShadows", "ShadowSoftness", "EnvironmentDiffuseScale",
		"EnvironmentSpecularScale", "GeographicLatitude",
	}
	-- Engine pass 2 (F27: in Play the snapshot was taken at load, before the game's own lighting script ran, so CUT
	-- put back Ambient .5 instead of the game's .22): in Play the snapshot is taken lazily, at the first reel frame
	-- (LIGHT.begin() at the top of frame(), after the intro wait), right before our first write. In Edit nothing else
	-- writes Lighting, so the load-time snapshot is exact and kept. Nothing writes Lighting before LIGHT.live
	-- (world.lua applyLook only records the look until then: checkShot runs setupShot before the intro wait).
	local saved: { [string]: any } = {}
	local snapped = false
	local function snap()
		if snapped then
			return
		end
		snapped = true
		for _, p in ipairs(PROPS) do
			pcall(function()
				saved[p] = (Lighting :: any)[p]
			end)
		end
	end
	if not RunService:IsRunning() then
		snap()
	end
	LIGHT.live = false
	function LIGHT.begin()
		if not LIGHT.live then
			snap()
			LIGHT.live = true
			log("light", "snapshot", string.format("Ambient %s Brightness %.2f Clock %.2f", tostring(saved.Ambient), saved.Brightness or -1, saved.ClockTime or -1))
		end
	end
	-- the game's own Sky (a painted skybox stays blue at any ClockTime: F27 s62 "blue midday, not sunset"): a look
	-- with sky = false parks it in nil-parent so the engine's procedural sky follows the sun; put back at restore
	local skyHome: { [Instance]: Instance } = {}
	function LIGHT.sky(show: boolean)
		if show then
			for sk, parent in pairs(skyHome) do
				sk.Parent = parent
			end
			table.clear(skyHome)
			return
		end
		for _, sk in ipairs(Lighting:GetChildren()) do
			if sk:IsA("Sky") and not skyHome[sk] then
				skyHome[sk] = sk.Parent :: Instance
				sk.Parent = nil
			end
		end
	end
	local savedFx: { [Instance]: boolean } = {} -- the game's own post effects we switch off, and how they were
	local savedAtmo: { [Instance]: { [string]: any } } = {}
	local techWas: any = nil
	-- Technology: Future gives per-pixel local lights (face key, rim) and sun shadows; ShadowMap is the fallback.
	-- Scripts may not be allowed to set it: then the lane sets Lighting.Technology = Future in Studio before Play.
	do
		local okR, tech = pcall(function()
			return Lighting.Technology
		end)
		if okR and tech ~= Enum.Technology.Future then
			local okW = pcall(function()
				Lighting.Technology = Enum.Technology.Future
			end)
			if okW then
				techWas = tech
			end
			log("light", "Technology", tostring(tech), okW and "-> Future" or "(scripts can't set it: set Lighting.Technology = Future in Studio before Play)")
		else
			log("light", "Technology", okR and tostring(tech) or "unreadable")
		end
	end
	-- a post effect that is not ours (stray blur / depth of field makes the characters soft): off for the reel
	function LIGHT.hideEffect(e: Instance)
		if savedFx[e] == nil then
			savedFx[e] = (e :: any).Enabled
		end
		(e :: any).Enabled = false
	end
	-- the game's Atmosphere / Clouds are written by the looks: keep their first state for restore
	function LIGHT.keep(inst: Instance, props: { string })
		if savedAtmo[inst] then
			return
		end
		local t = {}
		for _, p in ipairs(props) do
			pcall(function()
				t[p] = (inst :: any)[p]
			end)
		end
		savedAtmo[inst] = t
	end
	local restored = false
	function LIGHT.restore()
		if restored then
			return
		end
		restored = true
		LIGHT.sky(true)
		for p, v in pairs(saved) do
			pcall(function()
				(Lighting :: any)[p] = v
			end)
		end
		for inst, t in pairs(savedAtmo) do
			for p, v in pairs(t) do
				pcall(function()
					(inst :: any)[p] = v
				end)
			end
		end
		for e, was in pairs(savedFx) do
			pcall(function()
				(e :: any).Enabled = was
			end)
		end
		for e in pairs(ours) do
			if e:IsA("PostEffect") then
				e:Destroy()
			end
		end
		for _, m in ipairs(LIGHT.made) do
			m:Destroy()
		end
		for k in pairs(LIGHT.keys) do
			k.Enabled = false
		end
		if techWas then
			pcall(function()
				Lighting.Technology = techWas
			end)
		end
		log("light", "restored")
	end
	script.Destroying:Connect(LIGHT.restore)
end

-- per-shot options: s.light = false | { rim, key, dof, shade, focus, blur }
function LIGHT.opts(s: any): any
	local o = s and s.light
	if LIGHT.lite then
		return { rim = false, key = not (type(o) == "table" and o.key == false), dof = false, shade = false, fill = false, pool = false, lite = true }
	end
	if not LIGHT.on or o == false then
		return { rim = false, key = true, dof = false, shade = false, pool = false }
	end
	o = type(o) == "table" and o or {}
	return { rim = o.rim ~= false, key = o.key ~= false, dof = o.dof ~= false, shade = o.shade ~= false, fill = o.fill ~= false, pool = o.pool ~= false, focus = o.focus, blur = o.blur }
end

-- SKIN GUARD (engine pass 2; F27 s12b s28b s32 s54: skin went orange-brown under warm light). Measured on the stills:
-- the refs' faces sit at G/R 0.78-0.87 and R-B 50-85 (pale peach); F27's warm-lit faces at G/R 0.60-0.75 and R-B
-- 108-123. Three things pushed them: the grade's warm tint (gold 255,222,192 takes 25% off blue on EVERY pixel), a
-- warm shade fill (amb blue 0.79 of red) and saturation 0.32 that stretches the orange. The guard, once per look:
--  - tint: blue >= 0.86 x red, green >= 0.91 x red (warmth stays in sun, sky, rim and atmosphere, not in the grade)
--  - shade fill (amb / inAmb): blue >= 0.85 x red, green >= 0.90 x red
--  - saturation <= 0.25
--  - face key colour: 70% of the way to the inverse of what is left of the tint, so the light the key adds to a face
--    comes out of the grade near-white = skin's own colour (the key is the one light that only lands on faces)
-- A look can opt out with skinGuard = false.
-- Engine pass 3 (F28: cabin s28b lit skin 235,176,130 G/R 0.75 R-B 105, its shade 114,71,44 G/R 0.63, white sleeves
-- 198,144,87; gold sun-shade s12b 149,107,73 G/R 0.72 "brown"): the caps are tighter. Model (skin 238,190,152 through
-- ACES + the grade, calibrated on the F28 strips): shade G/R +0.08, R-B -25 -> s12b ~0.80 / ~52, in the refs' range.
--  - tint: green >= 0.93 x red, blue >= 0.88 x red;  shade fill: green >= 0.92 x red, blue >= 0.90 x red
--  - saturation <= 0.18 (it stretched every warm cast: the orange in the shade was mostly the grade's)
local function warmCap(c: Color3, gMin: number, bMin: number): Color3
	local r = c.R
	return Color3.new(r, math.max(c.G, r * gMin), math.max(c.B, r * bMin))
end
LIGHT.warmCap = warmCap
function LIGHT.skinSafe(L: any): any
	if L.skinGuard == false then
		return L
	end
	if L.tint then
		L.tint = warmCap(L.tint, 0.93, 0.88)
	end
	if L.amb then
		L.amb = warmCap(L.amb, 0.92, 0.9)
	end
	if L.inAmb then
		L.inAmb = warmCap(L.inAmb, 0.92, 0.9)
	end
	if L.outAmb then
		L.outAmb = warmCap(L.outAmb, 0.92, 0.9)
	end
	L.sat = math.min(L.sat or 0, 0.18)
	if L.key and L.tint then
		local tn = L.tint :: Color3
		local kc = (L.key.c or Color3.fromRGB(255, 236, 220)) :: Color3
		local cr, cg, cb = 1 / math.max(tn.R, 0.05), 1 / math.max(tn.G, 0.05), 1 / math.max(tn.B, 0.05)
		local m = math.max(cr, cg, cb)
		local key = table.clone(L.key)
		key.c = kc:Lerp(Color3.new(cr / m, cg / m, cb / m), 0.7)
		L.key = key
	end
	return L
end

-- the grade, every frame (the game's lake-look / weather scripts write Lighting too). L = one look of world.lua's LOOKS
-- (fields in world.lua); cc / bloom are our effects; o = LIGHT.opts(s)
function LIGHT.grade(L: any, cc: ColorCorrectionEffect, bloom: BloomEffect, o: any)
	local amb, bright = L.amb, L.bright
	if not o.shade then -- opt-out: the flatter fill of the Dec 13 looks (more ambient, weaker sun, same total on skin)
		amb = L.amb:Lerp(Color3.fromRGB(200, 185, 175), 0.35)
		bright = L.bright * 0.75
	end
	Lighting.ClockTime = L.clock
	Lighting.Brightness = bright
	-- L.outAmb (rooms, engine pass 3): the sky fill used inside closed rooms, near the room's own fill. F28 s05 (one
	-- blue frame) / s19 (one white-hair frame) / s28b (one dark-blue frame): the rooms float 600 studs up and the
	-- engine's light grid there is stale for the first frame(s) after a cut, so every voxel counts as open sky and gets
	-- OutdoorAmbient + the sky's diffuse. With the room's OutdoorAmbient ~ its Ambient and a low env, a stale frame
	-- looks like a settled one (model: first-frame fill 2.1x brighter and blue -> 1.15x, same colour).
	Lighting.OutdoorAmbient = L.outAmb or amb
	Lighting.Ambient = L.inAmb or L.amb:Lerp(Color3.new(0, 0, 0), 0.5)
	Lighting.ExposureCompensation = L.expo
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = L.soft or 0.2
	Lighting.EnvironmentDiffuseScale = o.shade and (L.env or 0.3) or 0
	Lighting.EnvironmentSpecularScale = L.spec or 0.4
	cc.Enabled = true
	cc.Saturation = L.sat
	cc.Contrast = L.con
	cc.TintColor = L.tint
	cc.Brightness = L.ccB or 0
	if o.lite then -- pass 6: flat and bright: soft shadows, low contrast, a touch more exposure, no bloom
		Lighting.ShadowSoftness = math.max(L.soft or 0.2, 0.5)
		Lighting.ExposureCompensation = L.expo + 0.15
		cc.Contrast = math.min(L.con or 0, 0.05)
		bloom.Enabled = false
		return
	end
	bloom.Enabled = true
	bloom.Intensity = L.bloomI or 0.35
	bloom.Size = L.bloomS or 30
	bloom.Threshold = L.bloomT or 1.95
end

-- face key + rim on every actor in the shot, every frame (after the actors are posed).
-- list = { { rig = Model, away = bool } }, camCF = this frame's camera, L = the look, o = LIGHT.opts(s)
-- KEY: a PointLight on an attachment in front of the face, moved off to the camera's side of the face so one cheek is
-- brighter than the other (modelling, not a flat front fill); the far cheek falls to the shade. Calibrated per look
-- (L.key = { c, b, r }). It takes over the ReelKey that applyActor makes (same names), so the two never double up.
-- RIM: a SpotLight behind the actor (away from the camera), above and to the side opposite the key, aimed at the head:
-- on block rigs it lights the top of the hair and the far side faces at a graze = a bright edge against the background.
-- It points toward the lens, so it never throws a pool on the wall behind the actor. No shadows (cheap, and the
-- actor's own body would block it).
function LIGHT.rig(list: { any }, camCF: CFrame, L: any, o: any)
	local cp = camCF.Position
	local seen: { [Model]: boolean } = {}
	for _, e in ipairs(list) do
		local rig = e.rig :: Model
		local head = rig:FindFirstChild("Head") :: BasePart?
		if not head then
			continue
		end
		local hp = head.Position
		local toCam = cp - hp
		-- engine pass 3, NEAR (F28 night closes s03b s52 s53: faces 208-217 luma, clipped white-lavender; wides s45 s50
		-- fine): a look's near = { d0, d1, lo, hi } scales key, rim and body fill by the lens distance, lo at d0 studs
		-- or closer, hi at d1 or farther (a close face fills the frame and needs less; a small far face needs more)
		local nk = 1
		local NR = L.near
		if NR then
			local u = math.clamp((toCam.Magnitude - NR[1]) / math.max(NR[2] - NR[1], 0.1), 0, 1)
			nk = NR[3] + (NR[4] - NR[3]) * u
		end
		local camSide = head.CFrame:PointToObjectSpace(cp).X >= 0 and 1 or -1
		-- key
		local att = head:FindFirstChild("ReelKeyAt") :: Attachment?
		if not att then
			local na = Instance.new("Attachment")
			na.Name = "ReelKeyAt"
			na.Parent = head
			att = na
		end
		local key = (att :: Attachment):FindFirstChild("ReelKey") :: PointLight?
		if not key then
			local k = Instance.new("PointLight")
			k.Name = "ReelKey"
			k.Shadows = false
			k.Parent = att
			key = k
		end
		local K = L.key or {}
		local kl = key :: PointLight
		LIGHT.keys[kl] = true
		-- 1.1 to the side, 0.5 up, 2.0 in front: the front face gets ~83% of the light, the camera-side face ~50%,
		-- the far side none. Without the rig upgrade (Light = false) it stays dead in front like before.
		;(att :: Attachment).Position = LIGHT.on and Vector3.new(1.1 * camSide, 0.5, -2.0) or Vector3.new(0, 0.4, -2.2)
		kl.Enabled = o.key and (K.b or 0) > 0 and not e.away
		kl.Color = K.c or Color3.fromRGB(255, 236, 220)
		kl.Brightness = (K.b or 0.25) * nk
		kl.Range = K.r or 4.5
		-- rim (world-space attachment under Terrain, placed by WorldCFrame each frame)
		local rim = LIGHT.rims[rig]
		if not rim then
			local na = Instance.new("Attachment")
			na.Name = "ReelRimAt"
			local nl = Instance.new("SpotLight")
			nl.Name = "ReelRim"
			nl.Face = Enum.NormalId.Front
			nl.Shadows = false
			nl.Angle = 70
			nl.Parent = na
			na.Parent = workspace.Terrain
			table.insert(LIGHT.made, na)
			rim = { at = na, sl = nl }
			LIGHT.rims[rig] = rim
		end
		seen[rig] = true
		local rimA, sl = rim.at, rim.sl
		local R = L.rim or {}
		do
			local back = Vector3.new(-toCam.X, 0, -toCam.Z)
			back = back.Magnitude > 0.01 and back.Unit or -head.CFrame.LookVector
			local side = back:Cross(Vector3.yAxis) -- right of the line camera -> actor (seen from the camera: right)
			-- 2.6 behind, 2.2 up, 1.2 to the side away from the key: ~3.6 studs from the head, aimed a little under
			-- it so the cone (70 deg) covers hair, shoulders and the arm edge; range 6.5 ends before the ground ahead
			local keyW = (att :: Attachment).WorldPosition - hp
			local keyScreen = keyW:Dot(side) >= 0 and 1 or -1 -- which side of the face the key is on, as the lens sees it
			local pos = hp + back * 2.6 + Vector3.yAxis * 2.2 - side * (1.2 * keyScreen)
			-- R.drop: how far under the head it aims (night 1.8: the edge runs down the coat and trousers too, F27
			-- "dark clothes vanish"); R.ang: cone angle
			rimA.WorldCFrame = CFrame.lookAt(pos, hp - Vector3.yAxis * (R.drop or 0.8))
			sl.Enabled = o.rim and (R.b or 0) > 0 and not e.away
			sl.Color = R.c or Color3.fromRGB(255, 240, 225)
			sl.Brightness = (R.b or 1.6) * nk
			sl.Range = R.r or 6.5
			sl.Angle = R.ang or 70
		end
		-- BODY FILL (engine pass 2, night: F27 s01 s45 s50 s51 "black coat / trousers merge into the dark"): lifts the
		-- clothes off the black. Only looks with a fill = { c, b, r } use it (night); per shot s.light = { fill = false }.
		-- Engine pass 3 (F28: night faces white-lavender; the pass-2 PointLight sat 3.2 in front at the neck and put
		-- ~1.7x the face key's light on the face, in blue 190,205,255): now a SpotLight 2.6 toward the lens at chest
		-- height (1.3 under the head centre), aimed down at the hips (2.6 under): cone 80 deg (40 each side), so the
		-- upper chest (~35 deg off the axis) is the top of the pool and the face (53-60 deg) is outside it. Model: the
		-- fill's light on the face ~0 (pass 2: ~1.7x the key); on the chest ~90% of pass 2 (night 0.4 at 2.1 of range 6
		-- = 0.17 vs 0.5 at 2.7 of 7 = 0.19), legs a little more. No shadows.
		local F = L.fill
		local fillL = rim.fill
		if type(F) == "table" and not fillL then
			local na = Instance.new("Attachment")
			na.Name = "ReelFillAt"
			local nl = Instance.new("SpotLight")
			nl.Name = "ReelFill"
			nl.Face = Enum.NormalId.Front
			nl.Angle = 80
			nl.Shadows = false
			nl.Parent = na
			na.Parent = workspace.Terrain
			table.insert(LIGHT.made, na)
			fillL = nl
			rim.fill = nl
			rim.fillAt = na
		end
		if fillL then
			local on = type(F) == "table" and o.fill and (F.b or 0) > 0 and not e.away
			fillL.Enabled = on
			if on then
				local flat = Vector3.new(toCam.X, 0, toCam.Z)
				flat = flat.Magnitude > 0.01 and flat.Unit or head.CFrame.LookVector
				local from = hp - Vector3.yAxis * 1.3 + flat * 2.6
				rim.fillAt.WorldCFrame = CFrame.lookAt(from, hp - Vector3.yAxis * 2.6)
				fillL.Color = F.c or Color3.fromRGB(205, 212, 240)
				fillL.Brightness = F.b * nk
				fillL.Range = F.r or 6
				fillL.Angle = F.ang or 80
			end
		end
		-- GROUND POOL (engine pass 4; F29 s45 night plaza mean luma 50 vs F28 75, measured: faces the same 178 vs 183
		-- and the roof 37 vs 41, but the floor round their feet 16 vs 109 and the trousers black). The pass-2 body fill
		-- (a PointLight at the neck) also lit the ground and the legs; pass 3's chest spot (right for the faces) leaves
		-- the floor black. A look's pool = { c, b, r } puts a dim PointLight 0.6 over the ground 2 studs in front of each
		-- actor (toward the lens): a lamp-lit patch of floor + legs. Model: the face is ~4.4 studs off it, lit from 63
		-- deg below its plane -> ~0.04 of the face key's light (no white-lavender); floor at 1-3 studs ~ the F28 level.
		-- Several actors share: b / sqrt(n). Per shot s.light = { pool = false }.
		local P = L.pool
		local poolL = rim.pool
		if type(P) == "table" and not poolL then
			local na = Instance.new("Attachment")
			na.Name = "ReelPoolAt"
			local nl = Instance.new("PointLight")
			nl.Name = "ReelPool"
			nl.Shadows = false
			nl.Parent = na
			na.Parent = workspace.Terrain
			table.insert(LIGHT.made, na)
			poolL = nl
			rim.pool = nl
			rim.poolAt = na
		end
		if poolL then
			local on = type(P) == "table" and o.pool and (P.b or 0) > 0 and not e.away
			poolL.Enabled = on
			if on then
				local root = rig:FindFirstChild("HumanoidRootPart") :: BasePart?
				local gy = root and (root.Position.Y - 3) or (hp.Y - 4.5)
				local flat = Vector3.new(toCam.X, 0, toCam.Z)
				flat = flat.Magnitude > 0.01 and flat.Unit or head.CFrame.LookVector
				rim.poolAt.WorldPosition = Vector3.new(hp.X, gy + 0.6, hp.Z) + flat * 2.0
				poolL.Color = P.c or Color3.fromRGB(255, 226, 196)
				poolL.Brightness = P.b * nk / math.sqrt(math.max(#list, 1))
				poolL.Range = P.r or 7
			end
		end
	end
	for rig, rim in pairs(LIGHT.rims) do -- actors parked out of this shot: their rim stays where it was, so off
		if not seen[rig] then
			rim.sl.Enabled = false
			if rim.fill then
				rim.fill.Enabled = false
			end
			if rim.pool then
				rim.pool.Enabled = false
			end
		end
	end
end

-- depth of field, every frame (engine pass 2; F27: blur too strong on wides s31c s32 s37-s40 s62, a face blurred
-- in s24). heads = world positions of the shot's actors' heads (away / over-the-shoulder actors left out: they are
-- near the lens and NearIntensity is 0, so they stay sharp anyway); focus = the camera's aim distance (camAt);
-- fov = this frame's vertical field of view.
-- FOCUS is locked on the NEAREST face on screen (not the aim point, not the middle of the group). The in-focus radius
-- reaches past the FARTHEST face on screen by a head-and-shoulders margin (1.6 studs + 10% of its distance), so no
-- face is ever in the blur (NearIntensity 0 keeps everything nearer than the focus sharp too).
-- BLUR by the subject's size on screen (head height / frame height = 1.2 / (2 d tan(fov/2))), not by distance:
-- a big close face (>= 0.20 of the frame) 0.45, a mid (0.10) ~0.24, a wide (<= 0.045) 0.02 (near zero: establishing
-- shots keep their place readable). 0.45 is the top: Roblox's half-resolution blur makes stair-steps on edges right
-- at the focus band above that (s24's "pixelated" face).
-- No face on screen: focus at the aim distance with the same size rule on a 1.2-stud subject there.
function LIGHT.dof(dof: DepthOfFieldEffect, camCF: CFrame, focus: number, heads: { Vector3 }, o: any, fov: number?)
	if o.lite then -- pass 6: no depth of field at all (the refs are sharp edge to edge)
		dof.Enabled = false
		return
	end
	dof.Enabled = true
	dof.NearIntensity = 0
	if not o.dof then -- opt-out: the Dec 13 setting
		dof.FocusDistance = focus
		dof.InFocusRadius = math.max(3.5, focus * 0.6)
		dof.FarIntensity = focus < 5 and 0.35 or 0.18
		return
	end
	local vf = math.rad(fov or 70)
	local tv = math.tan(vf / 2)
	local vp = (workspace.CurrentCamera :: Camera).ViewportSize
	local th = tv * ((vp.Y > 1) and (vp.X / vp.Y) or (9 / 16)) -- tan of the half horizontal angle
	local dmin, dmax = math.huge, -math.huge
	for _, h in ipairs(heads) do
		local v = camCF:PointToObjectSpace(h)
		local d = -v.Z
		-- on screen (with half a head of slack at the edges) and in front of the lens
		if d > 0.5 and math.abs(v.X) <= d * th + 0.6 and math.abs(v.Y) <= d * tv + 0.6 then
			dmin = math.min(dmin, d)
			dmax = math.max(dmax, d)
		end
	end
	if o.focus then
		dmax = math.max(o.focus, dmax)
		dmin = o.focus
	elseif dmin == math.huge then
		dmin, dmax = focus, focus
	end
	dof.FocusDistance = math.clamp(dmin, 0, 200) -- the effect's limits: focus 0..200, radius 0..50
	dof.InFocusRadius = math.clamp((dmax - dmin) + 1.6 + 0.1 * dmax, 0, 50)
	local size = 1.2 / (2 * math.max(dmin, 0.5) * tv) -- the nearest face's height as a share of the frame height
	local blur
	if size >= 0.2 then
		blur = 0.45
	elseif size >= 0.1 then
		blur = 0.24 + (size - 0.1) / 0.1 * 0.21
	elseif size > 0.045 then
		blur = 0.02 + (size - 0.045) / 0.055 * 0.22
	else
		blur = 0.02
	end
	dof.FarIntensity = o.blur or blur
end

-- SKY CARD (engine pass 3; F27 s62 "blue midday", F28 s62 "evening blue, not sunset"). The place has no Sky object, so
-- Roblox draws its default painted blue skybox at any ClockTime (parking a Sky, pass 2, had nothing to park) and the
-- Atmosphere's orange only tints the band at the horizon. A look with skyCard = { { pos 0..1 top->bottom, Color3 }, ... }
-- gets a painted gradient behind everything: one unlit card (SurfaceGui, LightInfluence 0) D studs out along the
-- lens's flat heading, its bottom edge 2% under eye level (the lake surface in front covers that strip, so the card
-- meets the water at the horizon, and land farther than D studs reads as warm haze), wide and tall enough for this
-- frame's field of view and tilt. CanQuery/CanTouch/CastShadow off: lens gates, rays and shadows never see it.
-- Client-only, built on first use, destroyed by LIGHT.restore (CUT). Every other look: hidden.
-- Engine pass 4 (F29 s62: no card in any frame, sky still the default teal): the card was parented to workspace
-- straight, outside the ReelSet folder and not in `ours`, so 01_head's hideWorld (workspace.DescendantAdded: every
-- SurfaceGui that is not the reel's gets Enabled = false) switched its gui off the moment it was added. Now every
-- piece is registered in `ours` before it is parented, and the gui is switched on again every frame. Also nearer
-- (800 -> 420 studs, D below): Atmosphere haze blends far geometry, guis included, into the default sky's colour, and
-- at the sunset look's density most of an 800-stud card would have been haze; a far shore beyond 420 studs is
-- covered by the card's warm bottom band (reads as sunset haze), the water in front still meets it at the horizon.
do
	local card: Part? = nil
	local gui: SurfaceGui? = nil
	local grad: UIGradient? = nil
	local gradFor: any = nil
	local D = 420
	function LIGHT.skyCard(L: any, camCF: CFrame, fov: number?)
		local G = L and L.skyCard
		if not G then
			if card then
				card.Parent = nil
			end
			return
		end
		if not card then
			local p = Instance.new("Part")
			p.Name = "ReelSkyCard"
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Transparency = 1
			p.Size = Vector3.new(100, 100, 0.2)
			local sg = Instance.new("SurfaceGui")
			sg.Face = Enum.NormalId.Front
			sg.LightInfluence = 0
			sg.MaxDistance = 100000 -- the card is D studs out (the default limit would hide it)
			sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
			sg.CanvasSize = Vector2.new(64, 512)
			local f = Instance.new("Frame")
			f.Size = UDim2.fromScale(1, 1)
			f.BorderSizePixel = 0
			f.BackgroundColor3 = Color3.new(1, 1, 1)
			local g = Instance.new("UIGradient")
			g.Rotation = 90 -- colour keypoints run top (0) -> bottom (1)
			for _, x in ipairs({ p, sg, f, g } :: { Instance }) do
				ours[x] = true -- hideWorld leaves the reel's own things alone (pass 4: it disabled this gui)
			end
			g.Parent = f
			f.Parent = sg
			-- engine pass 5 (Part 1/2 night shots: the top half of the frame was flat black): stars, shown only for a look
			-- with skyStars = true. 140 tiny frames on a 1024 canvas, fixed seed, the upper 70% of the card only
			local stars = Instance.new("Folder")
			stars.Name = "Stars"
			ours[stars] = true
			local rng = Random.new(38)
			for _ = 1, 140 do
				local st = Instance.new("Frame")
				local sz = rng:NextNumber() < 0.15 and 3 or 2
				st.Size = UDim2.fromOffset(sz, sz)
				st.Position = UDim2.fromScale(rng:NextNumber(), rng:NextNumber() * 0.7)
				st.BorderSizePixel = 0
				local b = 0.75 + rng:NextNumber() * 0.25
				st.BackgroundColor3 = Color3.new(b, b, math.min(1, b + 0.08))
				st.BackgroundTransparency = rng:NextNumber() * 0.35
				ours[st] = true
				st.Parent = stars
			end
			stars.Parent = f
			sg.Parent = p
			card, gui, grad = p, sg, g
			table.insert(LIGHT.made, p)
		end
		local c = card :: Part
		local wantStars = L.skyStars == true
		local starsF = (gui :: SurfaceGui):FindFirstChild("Frame") and (gui :: any).Frame:FindFirstChild("Stars")
		if starsF then
			for _, st in ipairs(starsF:GetChildren()) do
				if (st :: any).Visible ~= wantStars then
					(st :: any).Visible = wantStars
				end
			end
		end
		local canvas = wantStars and Vector2.new(1024, 1024) or Vector2.new(64, 512)
		if (gui :: SurfaceGui).CanvasSize ~= canvas then
			(gui :: SurfaceGui).CanvasSize = canvas
		end
		if gradFor ~= G then
			gradFor = G
			local kp = {}
			for _, k in ipairs(G) do
				table.insert(kp, ColorSequenceKeypoint.new(k[1], k[2]))
			end
			(grad :: UIGradient).Color = ColorSequence.new(kp)
		end
		local pos = camCF.Position
		local lv = camCF.LookVector
		local flat = Vector3.new(lv.X, 0, lv.Z)
		flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
		local vh = math.rad(fov or 70) / 2
		local vp = (workspace.CurrentCamera :: Camera).ViewportSize
		local aspect = (vp.Y > 1) and (vp.X / vp.Y) or (9 / 16)
		local pitch = math.asin(math.clamp(lv.Y, -1, 1))
		local topA = math.clamp(pitch + vh * 1.15, 0.05, math.rad(70))
		local bottom = -D * 0.02
		local top = math.max(D * math.tan(topA), 60)
		local w = math.min(2 * D * math.tan(vh) * aspect * 1.6 + 40, 2048)
		local h = math.min(top - bottom, 2048)
		c.Size = Vector3.new(w, h, 0.2)
		local mid = pos + flat * D + Vector3.yAxis * (bottom + h / 2)
		-- the card's Front (-Z, where the gui is) faces the lens
		c.CFrame = CFrame.lookAt(mid, mid - flat)
		if c.Parent ~= workspace then
			c.Parent = workspace
		end
		local sg = gui :: SurfaceGui
		if not sg.Enabled then
			sg.Enabled = true
		end
		if c.LocalTransparencyModifier ~= 0 then
			c.LocalTransparencyModifier = 0
		end
	end
end

-- CAMERA FOCUS (engine pass 3): a Scriptable camera's Focus is never moved by Roblox, so it stayed at the player on the
-- ground while the reel filmed rooms 600 studs up. The engine updates lighting (and detail) around Focus first, so the
-- first frames after a cut into a room were lit from a stale grid (F28 s05 blue frame, s19 white hair). Every frame
-- Focus goes to the lens's aim point (focus = aim distance). It moves nothing on screen.
function LIGHT.focus(cam: Camera, camCF: CFrame, focus: number?)
	cam.Focus = camCF * CFrame.new(0, 0, -math.clamp(focus or 8, 1, 200))
end
