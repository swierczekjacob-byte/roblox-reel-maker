-- ============================================================ the Pond: sets from the game's own lake maths
local Worlds = require(ReplicatedStorage:WaitForChild("Worlds"))
local LakeLayout = require(ReplicatedStorage:WaitForChild("LakeLayout"))
local Towns = require(ReplicatedStorage:WaitForChild("Towns"))
local GameConfig = require(ReplicatedStorage:WaitForChild("GameConfig"))
local pond = Worlds.List[1]
-- face decals drawn by maker/faces.py, uploaded under Jacob's account (name -> image asset id; "name+" = mouth open).
-- Empty = the kit's own drawn face cards.
FACE.decals = { -- uploaded Dec 13 2026 (lane run H1, Jacob OK'd)
	["angry"] = 114611016480683,
	["angry+"] = 136908756470602,
	["bored"] = 83451607403343,
	["bored+"] = 118182739117847,
	["confused"] = 97896876669178,
	["confused+"] = 76141674573763,
	["cry"] = 87677912851326,
	["cry+"] = 139087527496924,
	["determined"] = 77435186227396,
	["determined+"] = 123587512642436,
	["dizzy"] = 138600822782335,
	["dizzy+"] = 79780474337222,
	["embarrassed"] = 96085864099031,
	["embarrassed+"] = 87924491243653,
	["gasp"] = 132694451481577,
	["gasp+"] = 106525579018444,
	["grin"] = 136612003778079,
	["grin+"] = 131984297806880,
	["happy"] = 118378258660190,
	["happy+"] = 104954496687064,
	["joy"] = 115577892543695,
	["joy+"] = 94113904455768,
	["laugh"] = 124240857147729,
	["laugh+"] = 80708980816318,
	["lookup"] = 121545900797648,
	["lookup+"] = 89086630014289,
	["love"] = 137002230995243,
	["love+"] = 125051231324396,
	["neutral"] = 135796342646480,
	["neutral+"] = 81570660868710,
	["oops"] = 121692520182899,
	["oops+"] = 114759840064653,
	["proud"] = 115753017006405,
	["proud+"] = 112271512691372,
	["sad"] = 106910367988700,
	["sad+"] = 105603899974597,
	["scared"] = 104056730759572,
	["scared+"] = 92022403720512,
	["shock"] = 97130178892134,
	["shock+"] = 100527974444979,
	["sleepy"] = 95625101251250,
	["sleepy+"] = 140079352727374,
	["sly"] = 95126910031174,
	["sly+"] = 102488864619369,
	["smug"] = 100673499954837,
	["smug+"] = 124020817199548,
	["suspicious"] = 122886495992042,
	["suspicious+"] = 121251019286623,
	["talk"] = 71543621880474,
	["talk+"] = 103014284743310,
	["wink"] = 109854247762836,
	["wink+"] = 125753349045658,
	["worried"] = 114803723976281,
	["worried+"] = 102136565287755,
	["yell"] = 100522345470511,
	["yell+"] = 136754457622978,
}
local char = player.Character or player.CharacterAdded:Wait()
local castFolder = ReplicatedStorage:WaitForChild("ReelCast", 120) :: Folder
if not castFolder then
	warn("[Reel] no ReelCast folder: is KitCast in ServerScriptService?")
	return
end
task.wait(3) -- let the lake and town stream in

for _, g in ipairs(pg:GetChildren()) do
	hideGui(g)
end
pg.ChildAdded:Connect(hideGui)
for _, d in ipairs(workspace:GetDescendants()) do
	hideWorld(d)
end
workspace.DescendantAdded:Connect(hideWorld)
for _, p in ipairs(char:GetDescendants()) do
	if p:IsA("BasePart") or p:IsA("Decal") then
		(p :: any).LocalTransparencyModifier = 1
	end
end
local myRoot = char:FindFirstChild("HumanoidRootPart") :: BasePart?
if myRoot then
	myRoot.Anchored = true
end
set.Parent = workspace

local W = GameConfig.WaterLevel
local DOCK = LakeLayout.dockOrigin(pond, 1) + Vector3.new(0, W, 0)
local OUT = LakeLayout.dir(pond, 1)
local SIDE = LakeLayout.right(pond, 1)
local UP = Vector3.new(0, 1, 0)
local rayP = RaycastParams.new()
rayP.FilterType = Enum.RaycastFilterType.Exclude
rayP.IgnoreWater = false
local actorsByName: { [string]: Model } = {}
local function ignoreList(): { Instance }
	local l: { Instance } = { char, set }
	for _, r in pairs(actorsByName) do
		table.insert(l, r)
	end
	local npcs = workspace:FindFirstChild("NPCs", true)
	if npcs then
		table.insert(l, npcs)
	end
	return l
end
-- interiors placed later register their boxes here: a point inside one is grounded from just above it (from 40 up
-- the ray hit the roof: lane run R, actors on the cabin shingles)
local INTERIOR_BOXES: { { cf: CFrame, size: Vector3 } } = {}
local function insideInterior(p: Vector3): boolean
	for _, b in ipairs(INTERIOR_BOXES) do
		local l = b.cf:PointToObjectSpace(p)
		if math.abs(l.X) <= b.size.X / 2 and math.abs(l.Z) <= b.size.Z / 2 and l.Y >= -b.size.Y / 2 - 2 and l.Y <= b.size.Y / 2 then
			return true
		end
	end
	return false
end
-- ground under p: (point, isWater)
local function ground(p: Vector3): (Vector3, boolean)
	rayP.FilterDescendantsInstances = ignoreList()
	if insideInterior(p) then
		local ri = workspace:Raycast(Vector3.new(p.X, p.Y + 3, p.Z), Vector3.new(0, -8, 0), rayP)
		if ri then
			return ri.Position, false
		end
	end
	local r = workspace:Raycast(Vector3.new(p.X, p.Y + 40, p.Z), Vector3.new(0, -120, 0), rayP)
	if not r then
		return Vector3.new(p.X, W, p.Z), true
	end
	-- a roof, sign or lamp top is not a floor (lane run 9: the Mayor stood on the well roof): when there is a dry
	-- surface 4.5+ studs under the hit, with room for a person between, stand on that instead
	for _ = 1, 4 do
		if r.Material == Enum.Material.Water then
			break
		end
		local r2 = workspace:Raycast(r.Position - Vector3.new(0, 0.05, 0), Vector3.new(0, -14, 0), rayP)
		if not r2 or r2.Material == Enum.Material.Water or r.Position.Y - r2.Position.Y < 4.5 then
			break
		end
		r = r2
	end
	return r.Position, r.Material == Enum.Material.Water
end
local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return f.Magnitude > 1e-4 and f.Unit or Vector3.new(0, 0, -1)
end
-- the dock's far end: walk out along the lane while there are planks under us
local dockEnd = DOCK
for i = 2, 60 do
	local g, wet = ground(DOCK + OUT * (i * 2) + UP * 3)
	if wet or g.Y < W + 0.3 then
		break
	end
	dockEnd = g
end
local function findBeach(): Vector3
	for _, dist in ipairs({ 22, 28, 34, 16, 42 }) do
		for _, sg in ipairs({ -1, 1 }) do
			for along = 16, -30, -2 do
				local g, wet = ground(DOCK + SIDE * sg * dist + OUT * along)
				if not wet and g.Y > W + 0.2 then
					return g - OUT * 2
				end
			end
		end
	end
	return (ground(DOCK - OUT * 10 + SIDE * 24))
end
local BEACH = findBeach()
local WELL = (ground(Towns.plazaPoint(pond)))
local toDock = flat(DOCK - WELL)
-- the plaza point is the well: stand 8 studs toward the docks (open paving), the well and houses behind the actors
local PLAZA = (ground(WELL + toDock * 8 + UP * 2))
local SETS: { [string]: CFrame } = {
	-- each set: origin on the ground, LookVector = the way the actors face by default (toward the camera)
	dock = CFrame.lookAt(dockEnd - OUT * 3, dockEnd - OUT * 4), -- on the planks, backs to the lake
	dockout = CFrame.lookAt(dockEnd - OUT * 3, dockEnd - OUT * 2), -- on the planks, facing the lake
	beach = CFrame.lookAt(BEACH, BEACH - OUT), -- backs to the lake
	beachland = CFrame.lookAt(BEACH, BEACH + OUT), -- facing the lake (town behind)
	plaza = CFrame.lookAt(PLAZA, PLAZA + toDock),
	street = CFrame.lookAt(PLAZA:Lerp(DOCK, 0.55), PLAZA:Lerp(DOCK, 0.55) + flat(SIDE)),
	underdock = CFrame.lookAt(DOCK + OUT * 3 + SIDE * 3, DOCK + OUT * 3), -- beside the dock, facing it
}
-- interiors and dressing models: free Creator Store packs the lane inserts into ReplicatedStorage.ReelSets before Play
-- (never saved). Each interior used is cloned once, client-only, into its own spot high over the Pond (no streaming,
-- no neighbours in the lens). The folder is NOT in the ground-ray ignore list, so actors stand on its floors.
local reelSets = ReplicatedStorage:FindFirstChild("ReelSets")
-- a lane run that just uploaded the faces can hand the ids over without a code change: ReelSets.ReelFaces holds one
-- IntValue per face (Name = face, "name+" = mouth open; Value = image asset id). Ids in FACE.decals above win.
do
	local rf = reelSets and reelSets:FindFirstChild("ReelFaces")
	if rf then
		local n = 0
		for _, v in ipairs(rf:GetChildren()) do
			if (v:IsA("IntValue") or v:IsA("NumberValue")) and FACE.decals[v.Name] == nil and v.Value > 0 then
				FACE.decals[v.Name] = v.Value
				n += 1
			end
		end
		print("[Reel] face decals from ReelSets.ReelFaces: " .. n)
	end
end
local interiors = Instance.new("Folder")
interiors.Name = "ReelInteriors"
interiors.Parent = workspace
local function cleanClone(src: Instance): Instance
	local m = src:Clone()
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("LuaSourceContainer") then
			d:Destroy() -- store models are untrusted: no scripts ever run from them
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = true
			if d.Material == Enum.Material.Neon then -- neon reads as a white blowout under bloom at night
				d.Material = Enum.Material.SmoothPlastic
			end
		elseif d:IsA("Light") then
			local lt = d :: any
			lt.Brightness = math.min(lt.Brightness, 0.6)
			lt.Range = math.min(lt.Range, 10)
		end
	end
	return m
end
local INTERIOR_AT: { [string]: CFrame } = {}
local INTERIOR_MODEL: { [string]: any } = {}
local nInterior = 0
local function interiorFrame(name: string): CFrame?
	if INTERIOR_AT[name] then
		return INTERIOR_AT[name]
	end
	local src = reelSets and reelSets:FindFirstChild(name)
	if not src then
		warn("[Reel] interior missing in ReplicatedStorage.ReelSets: " .. name)
		return nil
	end
	nInterior += 1
	local m = cleanClone(src) :: any
	local at = CFrame.new(DOCK + Vector3.new(nInterior * 700, 600, 0))
	if m:IsA("Model") then
		m:PivotTo(at)
	elseif m:IsA("BasePart") then
		m.CFrame = at
	end
	m.Parent = interiors
	INTERIOR_AT[name] = at
	INTERIOR_MODEL[name] = m
	local bcf, bsize = (m :: any):GetBoundingBox()
	table.insert(INTERIOR_BOXES, { cf = bcf, size = bsize })
	log("interior", name, at.Position)
	return at
end
-- find an open floor spot in a store room on its own (the recon can't see furniture inside the models): the actors'
-- strip (7 x 5.5 x 2.5) and a lens corridor in front (4.5 x 3.5 x 8) must be empty of the room's parts, and the more
-- furniture behind them the better (a busy background). Returns the n-th best (`pick`) as a set frame.
local function autoSpot(name: string, o: any): CFrame?
	local m = INTERIOR_MODEL[name]
	if not m then
		return nil
	end
	local bcf, bsize = m:GetBoundingBox()
	local bottom = bcf.Position.Y - bsize.Y / 2
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { m }
	local ov = OverlapParams.new()
	ov.FilterType = Enum.RaycastFilterType.Include
	ov.FilterDescendantsInstances = { m }
	local hits = {}
	local counts: { [number]: number } = {}
	-- the floor: the most common height a short ray from just over the floor hint lands on. Hints tried in turn
	-- (run R2: Bedroom2's floor was not at 2.8 and it found no spot)
	for _, hint in ipairs({ o.floor or 2.5, 1, 2, 3, 4, 5, 6 }) do
		table.clear(hits)
		table.clear(counts)
		local startY = bottom + hint + 1.5
		for gx = -bsize.X / 2 + 3, bsize.X / 2 - 3, 2 do
			for gz = -bsize.Z / 2 + 3, bsize.Z / 2 - 3, 2 do
				local wp = bcf * Vector3.new(gx, 0, gz)
				local from = Vector3.new(wp.X, startY, wp.Z)
				local r = workspace:Raycast(from, Vector3.new(0, -3, 0), rp)
				for _ = 1, 4 do -- see through invisible boxes (run R3: Bedroom2 found no floor)
					if not r or (r.Instance :: BasePart).Transparency < 0.95 then
						break
					end
					local left = 3 - (from.Y - r.Position.Y) - 0.05
					if left <= 0 then
						r = nil
						break
					end
					from = r.Position - Vector3.new(0, 0.05, 0)
					r = workspace:Raycast(from, Vector3.new(0, -left, 0), rp)
				end
				if r then
					local key = math.floor(r.Position.Y * 4 + 0.5)
					counts[key] = (counts[key] or 0) + 1
					table.insert(hits, { p = r.Position, key = key, gx = gx, gz = gz })
				end
			end
		end
		local nMax = 0
		for _, n in pairs(counts) do
			nMax = math.max(nMax, n)
		end
		if nMax >= 12 then
			break
		end
	end
	local best, bestN = nil, 0
	for k, n in pairs(counts) do
		if n > bestN then
			best, bestN = k, n
		end
	end
	if not best then
		warn("[Reel] autoSpot: no floor in " .. name)
		return nil
	end
	local function empty(cf: CFrame, size: Vector3, floorY: number): boolean
		for _, pt in ipairs(workspace:GetPartBoundsInBox(cf, size, ov)) do
			if pt.Transparency < 0.95 and pt.Position.Y + pt.Size.Y / 2 > floorY + 0.35 then
				return false
			end
		end
		return true
	end
	local cands = {}
	for _, fit in ipairs({ { 7, 2.5, 4.5, 8 }, { 6, 2, 3.5, 6.5 } }) do -- full fit, then a tighter one
		if #cands > 0 then
			break
		end
		for _, h in ipairs(hits) do
		if math.abs(h.key - best) <= 1 then
			for _, yawDeg in ipairs({ 0, 90, 180, 270 }) do
				local f = CFrame.new(h.p) * (bcf - bcf.Position) * CFrame.Angles(0, math.rad(yawDeg), 0)
				if empty(f * CFrame.new(0, 3.2, 0), Vector3.new(fit[1], 5.2, fit[2]), h.p.Y)
					and empty(f * CFrame.new(0, 3.6, -(fit[4] / 2 + 1.5)), Vector3.new(fit[3], 3.5, fit[4]), h.p.Y) then
					local busy = #workspace:GetPartBoundsInBox(f * CFrame.new(0, 3, 4.5), Vector3.new(10, 6, 5), ov)
					local score = math.min(busy, 40) - (math.abs(h.gx) + math.abs(h.gz)) * 0.15
					table.insert(cands, { f = f, score = score })
				end
			end
		end
		end
	end
	table.sort(cands, function(a, b)
		return a.score > b.score
	end)
	local c = cands[o.pick or 1] or cands[1]
	log("autoSpot", name, #cands, "spots", c and string.format("score %.1f", c.score) or "NONE")
	-- f already looks down the lens corridor: the way the actors face (toward the camera)
	return c and c.f or nil
end
local unresolved: { string } = {}
for k, v in pairs(REC.sets) do -- interior sets: { interior = "<ReelSets name>", x, y, z (studs in its pivot frame), yaw, lamps }
	if v.interior then
		local at = interiorFrame(v.interior)
		local spot = at and v.spot == "auto" and autoSpot(v.interior, v) or nil
		if at and (spot or v.spot ~= "auto") then
			if spot then
				SETS[k] = spot * CFrame.Angles(0, math.rad(v.yaw or 0), 0)
			else
				local p = at * CFrame.new(v.x or 0, (v.y or 0) + 3, -(v.z or 0))
				local g = ground(p.Position)
				SETS[k] = CFrame.new(g) * (at - at.Position) * CFrame.Angles(0, math.rad(v.yaw or 0), 0)
			end
			for _, l in ipairs(v.lamps or {}) do -- warm practical lights: { x, y, z, brightness, range } in the set frame
				local a = Instance.new("Part")
				a.Anchored, a.CanCollide, a.CanQuery, a.CanTouch, a.Transparency = true, false, false, false, 1
				a.Size = Vector3.new(0.2, 0.2, 0.2)
				a.CFrame = SETS[k] * CFrame.new(l[1], l[2], -l[3])
				local pl = Instance.new("PointLight")
				pl.Color = Color3.fromRGB(255, 200, 150)
				pl.Brightness = l[4] or 1.2
				pl.Range = l[5] or 16
				pl.Shadows = true
				pl.Parent = a
				a.Parent = interiors
			end
		else
			table.insert(unresolved, k)
		end
	end
end
for _, k in ipairs(unresolved) do -- a missing room borrows another set (after all rooms exist: fallback may be one)
	local v = REC.sets[k]
	SETS[k] = SETS[v.fallback or "plaza"] or SETS.plaza
	log("set", k, "falls back to", v.fallback or "plaza")
end
for k, v in pairs(REC.sets) do -- a part may add sets as offsets from these: { from = "beach", x, z, yaw }
	local base = SETS[v.from]
	if base then
		local p = base * CFrame.new(v.x or 0, 0, -(v.z or 0))
		SETS[k] = CFrame.new((ground(p.Position))) * (base - base.Position) * CFrame.Angles(0, math.rad(v.yaw or 0), 0)
	end
end
log("sets", "dockEnd", dockEnd, "beach", BEACH, "plaza", PLAZA)

-- ============================================================ look (light presets) + post effects
local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "ReelCC"
cc.Parent = Lighting
local bloom = Instance.new("BloomEffect")
bloom.Name = "ReelBloom"
bloom.Parent = Lighting
local dof = Instance.new("DepthOfFieldEffect")
dof.Name = "ReelDof"
dof.Parent = Lighting
for _, e in ipairs({ cc, bloom, dof }) do
	ours[e] = true
end
local LOOKS = { -- warm, soft, high-key like the reference reels; skin must stay peach (lane run 7: faces washed white)
	day = { clock = 15.8, bright = 2.2, amb = Color3.fromRGB(180, 155, 135), sat = 0.34, con = 0.14, tint = Color3.fromRGB(255, 228, 205), expo = -0.15, dens = 0.26, haze = 1.4, atmoC = Color3.fromRGB(230, 220, 215) },
	gold = { clock = 17.0, bright = 2.2, amb = Color3.fromRGB(180, 145, 125), sat = 0.36, con = 0.14, tint = Color3.fromRGB(255, 218, 185), expo = -0.05, dens = 0.3, haze = 1.8, atmoC = Color3.fromRGB(255, 210, 175) },
	-- gate 3: night read "dim purple, muddy": brighter, less blue, a touch more contrast
	night = { clock = 0.3, bright = 2.2, amb = Color3.fromRGB(150, 150, 180), sat = 0.26, con = 0.17, tint = Color3.fromRGB(228, 230, 255), expo = 1.15, dens = 0.3, haze = 1, atmoC = Color3.fromRGB(50, 60, 95) },
	morning = { clock = 8.2, bright = 2.0, amb = Color3.fromRGB(165, 160, 165), sat = 0.32, con = 0.12, tint = Color3.fromRGB(255, 232, 215), expo = -0.1, dens = 0.3, haze = 1.6, atmoC = Color3.fromRGB(230, 228, 240) },
	flash = { clock = 15.0, bright = 2.1, amb = Color3.fromRGB(180, 160, 140), sat = 0.08, con = 0.14, tint = Color3.fromRGB(255, 222, 182), expo = -0.1, dens = 0.3, haze = 1.6, atmoC = Color3.fromRGB(240, 222, 200) },
}
local curLook = ""
-- called every frame: the game's own lake-look / weather scripts write Lighting too (lane 5 run 3: plaza shots of
-- the throw night came out in daylight), so the look is re-asserted each frame; the post-effect sweep runs on change
local function applyLook(name: string)
	local changed = name ~= curLook
	curLook = name
	local L = LOOKS[name] or LOOKS.day
	Lighting.ClockTime = L.clock
	Lighting.Brightness = L.bright
	Lighting.OutdoorAmbient = L.amb
	Lighting.Ambient = L.amb:Lerp(Color3.new(0, 0, 0), 0.5)
	Lighting.ExposureCompensation = L.expo
	if changed then
		for _, root in ipairs({ Lighting, cam } :: { Instance }) do
			for _, e in ipairs(root:GetDescendants()) do
				if e:IsA("PostEffect") and not ours[e] then
					e.Enabled = false -- stray blur / depth of field makes the characters soft
				end
			end
		end
	end
	cc.Saturation = L.sat
	cc.Contrast = L.con
	cc.TintColor = L.tint
	bloom.Intensity = name == "night" and 0.7 or 0.35
	bloom.Size = 30
	bloom.Threshold = name == "night" and 1.4 or 1.95
	-- the game's weather windows (WeatherClient) fade fog/colour shift/clouds in and out mid-shot: hold them still
	Lighting.FogStart = 0
	Lighting.FogEnd = 100000
	Lighting.ColorShift_Top = Color3.new(0, 0, 0)
	Lighting.ColorShift_Bottom = Color3.new(0, 0, 0)
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
	if clouds then
		clouds.Cover = name == "night" and 0.45 or 0.55
		clouds.Density = 0.6
	end
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmo then
		atmo.Density = L.dens
		atmo.Haze = L.haze
		atmo.Color = L.atmoC
	end
end

-- ============================================================ props (built here, local; queryable so the lens and clip gates see them)
local function part(props: { [string]: any }): BasePart
	local p = Instance.new(props.Class or "Part") :: any
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = true -- lane 5 run 2: the lens gate missed our own trophy table / sign; ground rays exclude the set
	p.CanTouch = false
	p.CastShadow = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		if k ~= "Class" and k ~= "Parent" then
			p[k] = v
		end
	end
	p.Parent = props.Parent or set
	return p
end
local function signGui(p: BasePart, text: string, color: Color3?, size: number?)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 80
	g.LightInfluence = 1
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Text = text
	l.TextScaled = size == nil
	l.TextSize = size or 40
	l.Font = Enum.Font.FredokaOne
	l.TextColor3 = color or Color3.fromRGB(40, 30, 25)
	l.TextWrapped = true
	l.Parent = g
	g.Parent = p
end
local PROPS: { [string]: Model } = {}
local function propModel(kind: string): Model
	local m = Instance.new("Model")
	m.Name = "ReelProp_" .. kind
	local main: BasePart
	if kind == "stone" then
		-- a real skipping stone: a flat rounded pebble, not a disc (gate review: the cylinder read as a sticker)
		main = part({ Class = "Part", Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), Color = Color3.fromRGB(112, 118, 122), Material = Enum.Material.Slate, Parent = m })
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Scale = Vector3.new(0.8, 0.3, 0.62)
		mesh.Parent = main
	elseif kind == "rod" then
		main = part({ Size = Vector3.new(0.12, 0.12, 6), Color = Color3.fromRGB(110, 75, 45), Material = Enum.Material.Wood, Parent = m })
	elseif kind == "bottle" then
		main = part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.3, 0.55, 0.55), Color = Color3.fromRGB(120, 200, 170), Material = Enum.Material.Glass, Transparency = 0.25, Parent = m })
		part({ Size = Vector3.new(0.2, 0.25, 0.25), CFrame = CFrame.new(0.75, 0, 0), Color = Color3.fromRGB(160, 120, 80), Parent = m })
	elseif kind == "phone" then
		main = part({ Size = Vector3.new(0.5, 0.9, 0.08), Color = Color3.fromRGB(25, 25, 30), Material = Enum.Material.SmoothPlastic, Parent = m })
	elseif kind == "letter" then
		main = part({ Size = Vector3.new(1.4, 1.8, 0.05), Color = Color3.fromRGB(245, 235, 210), Material = Enum.Material.SmoothPlastic, Parent = m })
		signGui(main, "Keep throwing.\n\n- W.M.", Color3.fromRGB(30, 40, 90))
	elseif kind == "box" then -- a moving box carried in both hands
		main = part({ Size = Vector3.new(1.9, 1.4, 1.5), Color = Color3.fromRGB(196, 158, 108), Material = Enum.Material.Cardboard, Parent = m })
		part({ Size = Vector3.new(1.92, 0.25, 1.52), CFrame = CFrame.new(0, 0.5, 0), Color = Color3.fromRGB(205, 190, 150), Material = Enum.Material.SmoothPlastic, Parent = m })
	elseif kind == "lantern" and ReplicatedStorage:FindFirstChild("ReelSets") and (ReplicatedStorage :: any).ReelSets:FindFirstChild("Lantern") then
		-- the store lantern (run R2: the built neon block blew the frame out), shrunk to hand size, one soft light
		local src = (ReplicatedStorage :: any).ReelSets.Lantern:Clone()
		for _, d in ipairs(src:GetDescendants()) do
			if d:IsA("LuaSourceContainer") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanTouch, d.CanQuery = true, false, false, true
			elseif d:IsA("Light") then
				d.Enabled = false
			end
		end
		if src:IsA("Model") then
			src:ScaleTo(0.6)
		end
		for _, d in ipairs(src:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Parent = m
			end
		end
		src:Destroy()
		main = m:FindFirstChildWhichIsA("BasePart") :: BasePart
		local l = Instance.new("PointLight")
		l.Color = Color3.fromRGB(255, 185, 115)
		l.Brightness = 1.0
		l.Range = 9
		l.Shadows = true
		l.Parent = main
	elseif kind == "lantern" then -- a warm hand lantern (motivated light on the face at night)
		main = part({ Size = Vector3.new(0.45, 0.6, 0.45), Color = Color3.fromRGB(240, 190, 110), Material = Enum.Material.Glass, Transparency = 0.3, Parent = m })
		part({ Size = Vector3.new(0.7, 0.12, 0.7), CFrame = CFrame.new(0, 0.43, 0), Color = Color3.fromRGB(45, 40, 38), Material = Enum.Material.Metal, Parent = m })
		part({ Size = Vector3.new(0.7, 0.12, 0.7), CFrame = CFrame.new(0, -0.43, 0), Color = Color3.fromRGB(45, 40, 38), Material = Enum.Material.Metal, Parent = m })
		local l = Instance.new("PointLight")
		l.Color = Color3.fromRGB(255, 190, 120)
		l.Brightness = 1.0
		l.Range = 9
		l.Shadows = true
		l.Parent = main
	elseif kind == "bench" then -- a plain wooden bench, seat top 1.5 studs up (sit with drop 0.5)
		part({ Size = Vector3.new(5, 0.3, 1.6), CFrame = CFrame.new(0, 1.35, 0), Color = Color3.fromRGB(120, 85, 55), Material = Enum.Material.Wood, Parent = m })
		for _, x in ipairs({ -2.1, 2.1 }) do
			part({ Size = Vector3.new(0.3, 1.2, 1.4), CFrame = CFrame.new(x, 0.6, 0), Color = Color3.fromRGB(95, 65, 45), Material = Enum.Material.Wood, Parent = m })
		end
		main = part({ Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(0, -0.3, 0), Transparency = 1, CanQuery = false, Parent = m })
	elseif kind == "rope" then -- two posts and a sagging red rope across (the roped-off dock); origin at the ground
		main = part({ Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(0, -0.3, 0), Transparency = 1, CanQuery = false, Parent = m })
		part({ Size = Vector3.new(0.35, 3.2, 0.35), CFrame = CFrame.new(-2.2, 1.6, 0), Color = Color3.fromRGB(90, 65, 45), Material = Enum.Material.Wood, Parent = m })
		part({ Size = Vector3.new(0.35, 3.2, 0.35), CFrame = CFrame.new(2.2, 1.6, 0), Color = Color3.fromRGB(90, 65, 45), Material = Enum.Material.Wood, Parent = m })
		for i = 0, 9 do
			local u = (i + 0.5) / 10
			part({ Size = Vector3.new(0.5, 0.16, 0.16), CFrame = CFrame.new(-2.2 + u * 4.4, 2.9 - math.sin(u * math.pi) * 0.5, 0), Color = Color3.fromRGB(200, 40, 35), Material = Enum.Material.Fabric, Parent = m })
		end
	else -- unknown: a small box so the shot still frames
		main = part({ Size = Vector3.new(0.8, 0.8, 0.8), Color = Color3.fromRGB(200, 60, 60), Parent = m })
	end
	m.PrimaryPart = main
	m.Parent = set
	return m
end
local function _prop(kind: string): Model -- a shared prop by kind (kept for part fx hooks)
	local m = PROPS[kind]
	if not m then
		m = propModel(kind)
		PROPS[kind] = m
	end
	return m
end
local FAR = CFrame.new(0, 5000, 0)
-- fixed set dressing from the part file: { kind = "sign"/"pebbles"/"trophies"/"text", set, x, z, yaw, text }
local DRESS: { [string]: BasePart } = {}
for name, d in pairs(REC.dress) do
	local base = SETS[d.set] or SETS.beach
	local at = base * CFrame.new(d.x or 0, 0, -(d.z or 0)) * CFrame.Angles(0, math.rad(d.yaw or 0), 0)
	local g = ground(at.Position)
	at = CFrame.new(g) * (at - at.Position)
	if d.kind == "sign" then
		part({ Size = Vector3.new(0.35, 5, 0.35), CFrame = at * CFrame.new(0, 2.5, 0), Color = Color3.fromRGB(95, 70, 45), Material = Enum.Material.Wood })
		local board = part({ Size = Vector3.new(4.2, 2.2, 0.2), CFrame = at * CFrame.new(0, 4.4, -0.25), Color = Color3.fromRGB(235, 225, 200), Material = Enum.Material.Wood })
		signGui(board, d.text or "NO SKIPPING", Color3.fromRGB(190, 30, 30))
		DRESS[name] = board
	elseif d.kind == "pebbles" then
		local first: BasePart? = nil
		for i = 1, 40 do
			local a = i * 2.4
			local r = 0.4 + (i % 7) * 0.32
			local s = 0.45 + (i % 3) * 0.18
			local p = part({ Class = "Part", Shape = Enum.PartType.Ball, Size = Vector3.new(s, s, s), CFrame = at * CFrame.new(math.cos(a) * r, s * 0.35 + (i > 25 and 0.3 or 0), math.sin(a) * r), Color = Color3.fromRGB(150 + (i % 4) * 12, 148 + (i % 4) * 10, 140 + (i % 4) * 8), Material = Enum.Material.Slate })
			first = first or p
		end
		DRESS[name] = first :: BasePart
	elseif d.kind == "rope" then -- two posts and a sagging rope across (the roped-off dock): { width }
		local wdt = d.width or 4
		for _, x in ipairs({ -wdt / 2, wdt / 2 }) do
			part({ Size = Vector3.new(0.35, 3.2, 0.35), CFrame = at * CFrame.new(x, 1.6, 0), Color = Color3.fromRGB(90, 65, 45), Material = Enum.Material.Wood })
		end
		local first: BasePart? = nil
		for i = 0, 9 do
			local u = i / 9
			local p = part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(wdt / 9 + 0.05, 0.16, 0.16), CFrame = at * CFrame.new(-wdt / 2 + (i + 0.5) * wdt / 10, 2.9 - math.sin(u * math.pi) * 0.5, 0), Color = Color3.fromRGB(200, 40, 35), Material = Enum.Material.Fabric })
			first = first or p
		end
		DRESS[name] = first :: BasePart
	elseif d.kind == "model" then -- a store model from ReplicatedStorage.ReelSets: { model = name, scale, y, child = path }
		local src = reelSets and reelSets:FindFirstChild(d.model)
		if src and d.child then
			for seg in string.gmatch(d.child, "[^/]+") do
				src = src and src:FindFirstChild(seg)
			end
		end
		if src then
			local m = cleanClone(src) :: any
			if m:IsA("Model") then
				if d.scale then
					m:ScaleTo(d.scale)
				end
				-- stand it on the ground: its box bottom on the hit point
				local cf, size = m:GetBoundingBox()
				local pivotUp = m:GetPivot().Position.Y - (cf.Position.Y - size.Y / 2)
				m:PivotTo(at * CFrame.new(0, pivotUp + (d.y or 0), 0))
				DRESS[name] = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
			elseif m:IsA("BasePart") then
				m.CFrame = at * CFrame.new(0, m.Size.Y / 2 + (d.y or 0), 0)
				DRESS[name] = m
			end
			m.Parent = interiors -- actors may stand on dressing (crates, benches)
		else
			warn("[Reel] dressing model missing in ReplicatedStorage.ReelSets: " .. tostring(d.model) .. " " .. tostring(d.child))
		end
	elseif d.kind == "trophies" then
		local table_ = part({ Size = Vector3.new(5, 0.3, 2.4), CFrame = at * CFrame.new(0, 2.6, 0), Color = Color3.fromRGB(110, 80, 55), Material = Enum.Material.Wood })
		for _, x in ipairs({ -1.6, 0, 1.6 }) do
			part({ Size = Vector3.new(0.35, 2.5, 0.35), CFrame = at * CFrame.new(x * 1.3, 1.25, 0), Color = Color3.fromRGB(90, 65, 45), Material = Enum.Material.Wood })
			part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 0.8, 0.8), CFrame = at * CFrame.new(x, 3.35, 0) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(230, 180, 60), Material = Enum.Material.Metal, Reflectance = 0.2 })
		end
		for i = 0, 12 do -- the chain across the cups
			part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 0.35, 0.35), CFrame = at * CFrame.new(-2.4 + i * 0.4, 3.5 + math.sin(i / 12 * math.pi) * -0.25, -0.45) * CFrame.Angles(0, (i % 2) * math.rad(90), 0), Color = Color3.fromRGB(120, 120, 125), Material = Enum.Material.Metal })
		end
		DRESS[name] = table_
	end
end

-- ============================================================ cast
local CAST: { [string]: any } = {}
for key, castName in pairs(REC.cast) do
	local src = castFolder:FindFirstChild(castName)
	if src then
		local r = src:Clone()
		r.Name = "Reel_" .. key
		local hum = r:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			local animate = r:FindFirstChild("Animate")
			if animate then
				animate:Destroy()
			end
		end
		for _, p in ipairs(r:GetDescendants()) do
			if p:IsA("BasePart") then
				p.CanCollide = false
				p.CanQuery = true -- the gates find bodies by query
				p.CanTouch = false
			end
		end
		local hrp = r:FindFirstChild("HumanoidRootPart") :: BasePart
		hrp.Anchored = true
		r.Parent = set
		r:PivotTo(FAR)
		-- how far the HumanoidRootPart sits above the soles, measured once at rest
		local low = math.huge
		for _, p in ipairs(r:GetChildren()) do
			if p:IsA("BasePart") and string.find(p.Name, "Leg") then
				low = math.min(low, p.Position.Y - p.Size.Y / 2)
			end
		end
		CAST[key] = { rig = r, hrp = hrp, lift = (low < math.huge) and (hrp.Position.Y - low) or 3 }
		actorsByName[key] = r
	else
		warn("[Reel] cast missing in ReelCast: " .. key .. " -> " .. tostring(castName))
	end
end
-- the game's own people with the same names (Gus, the Mayor...) step out of the picture while we film
local DOUBLES = REC.hideNpcs
local function hideDoubles()
	local npcs = workspace:FindFirstChild("NPCs", true)
	if not npcs then
		return
	end
	for _, m in ipairs(npcs:GetChildren()) do
		if table.find(DOUBLES, m.Name) and m:IsA("Model") then
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") or d:IsA("Decal") then
					(d :: any).LocalTransparencyModifier = 1
				end
			end
		end
	end
end
hideDoubles()

