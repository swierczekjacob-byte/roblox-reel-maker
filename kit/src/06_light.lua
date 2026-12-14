
-- ============================================================ light: shadow contrast, face key, rim, depth of field, restore
-- Engine upgrade (Dec 14, LIGHT lane): the refs (@stickman.deadzone / @tsumazi) have a warm key with real shadow
-- sides, a soft cool fill, a bright edge on hair and shoulders that lifts people off the background, and a blurred
-- background behind the subject. Real-time only (Future or ShadowMap, no slow passes). Everything here is local to
-- this client and put back by LIGHT.restore() at CUT (or when the script is deleted).
-- A game's world.lua owns the LOOK numbers (its LOOKS table) and calls LIGHT.grade(L) every frame; frame() calls
-- LIGHT.rig() and LIGHT.dof() every frame. Per-shot opt-out, inside the shot function of a part file:
--   s.light = false                         -> no rim, flat (old) fill, old depth of field; the face key stays
--   s.light = { rim = false, key = false, dof = false, shade = false, focus = 7, blur = 0.2 }   (any subset)
--     shade = false: the flatter fill of the old looks; focus: studs to focus at; blur: background blur 0..1
-- Global switch: attribute Light = false on this LocalScript turns the rim, the deeper shade and the new DoF off.
local LIGHT: any = { on = script:GetAttribute("Light") ~= false, made = {} :: { Instance }, rims = {} :: { [Model]: any }, keys = {} :: { [Light]: boolean } }
do
	-- the Lighting state before the reel, put back at CUT
	local PROPS = {
		"ClockTime", "Brightness", "Ambient", "OutdoorAmbient", "ExposureCompensation", "FogStart", "FogEnd", "FogColor",
		"ColorShift_Top", "ColorShift_Bottom", "GlobalShadows", "ShadowSoftness", "EnvironmentDiffuseScale",
		"EnvironmentSpecularScale", "GeographicLatitude",
	}
	local saved: { [string]: any } = {}
	for _, p in ipairs(PROPS) do
		pcall(function()
			saved[p] = (Lighting :: any)[p]
		end)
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
	if not LIGHT.on or o == false then
		return { rim = false, key = true, dof = false, shade = false }
	end
	o = type(o) == "table" and o or {}
	return { rim = o.rim ~= false, key = o.key ~= false, dof = o.dof ~= false, shade = o.shade ~= false, focus = o.focus, blur = o.blur }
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
	Lighting.OutdoorAmbient = amb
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
		kl.Brightness = K.b or 0.25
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
			rimA.WorldCFrame = CFrame.lookAt(pos, hp - Vector3.yAxis * 0.8)
			sl.Enabled = o.rim and (R.b or 0) > 0 and not e.away
			sl.Color = R.c or Color3.fromRGB(255, 240, 225)
			sl.Brightness = R.b or 1.6
			sl.Range = R.r or 6.5
		end
	end
	for rig, rim in pairs(LIGHT.rims) do -- actors parked out of this shot: their rim stays where it was, so off
		if not seen[rig] then
			rim.sl.Enabled = false
		end
	end
end

-- depth of field, every frame: focus on the subject, in-focus band sized to the people in the shot.
-- heads = world positions of the shot's actors' heads (away / over-the-shoulder actors left out: they are near the
-- lens and NearIntensity is 0, so they stay sharp anyway); focus = the camera's aim distance (camAt).
-- In-focus band = the nearest to the farthest head in front of the lens (heads nearer than 60% of the aim distance are
-- foreground and left out), plus a body margin (1.2 studs + 8% of the distance: arms and held props reach forward).
-- Background blur by shot size: a close face (centre <= 4 studs) 0.6 like the refs' big close-ups, a mid (9) 0.35,
-- a wide (18+) 0.12 so establishing shots keep their place readable.
function LIGHT.dof(dof: DepthOfFieldEffect, camCF: CFrame, focus: number, heads: { Vector3 }, o: any)
	dof.Enabled = true
	dof.NearIntensity = 0
	if not o.dof then -- opt-out: the Dec 13 setting
		dof.FocusDistance = focus
		dof.InFocusRadius = math.max(3.5, focus * 0.6)
		dof.FarIntensity = focus < 5 and 0.35 or 0.18
		return
	end
	local p, f = camCF.Position, camCF.LookVector
	local dmin, dmax = math.huge, -math.huge
	for _, h in ipairs(heads) do
		local d = (h - p):Dot(f)
		if d > math.max(0.8, focus * 0.6) and d < focus * 3 then
			dmin = math.min(dmin, d)
			dmax = math.max(dmax, d)
		end
	end
	if o.focus then
		dmin, dmax = o.focus, o.focus
	elseif dmin == math.huge then
		dmin, dmax = focus, focus
	end
	local c = (dmin + dmax) / 2
	dof.FocusDistance = math.clamp(c, 0, 200) -- the effect's limits: focus 0..200, radius 0..50
	dof.InFocusRadius = math.clamp((dmax - dmin) / 2 + 1.2 + 0.08 * c, 0, 50)
	local blur
	if c <= 4 then
		blur = 0.6
	elseif c <= 9 then
		blur = 0.6 - (c - 4) / 5 * 0.25
	else
		blur = math.max(0.12, 0.35 - (c - 9) / 9 * 0.23)
	end
	dof.FarIntensity = o.blur or blur
end
