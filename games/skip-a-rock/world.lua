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
			-- round 3 (F22 s45/s47: lamps blew skin to white/pink under the night exposure): softer and shorter still
			lt.Brightness = math.min(lt.Brightness, 0.35)
			lt.Range = math.min(lt.Range, 7)
		end
	end
	return m
end
-- code-built rooms: a set with interior = "@<name>" is built here instead of cloned from ReelSets (F19: the basement
-- was the furnished Cabin and read as a warm wooden lounge with a bright window, no cellar, no chains). Origin =
-- the floor top at the actors' spot; x right, y up, z toward the camera (as every set). Returns the room Model.
local ROOMS: { [string]: (CFrame) -> Model } = {}
ROOMS.cellar = function(at: CFrame): Model
	local m = Instance.new("Model")
	m.Name = "ReelRoom_cellar"
	local function mk(size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material, shape: Enum.PartType?): Part
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, true
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if shape then
			p.Shape = shape
		end
		p.Size, p.CFrame, p.Color, p.Material = size, cf, color, mat
		p.Parent = m
		return p
	end
	local function L(x: number, y: number, z: number): CFrame
		return at * CFrame.new(x, y, -z)
	end
	local UPRIGHT = CFrame.Angles(0, 0, math.rad(90)) -- a cylinder's axis is X: stand it up
	local BRICK, STONE, BEAM = Color3.fromRGB(118, 90, 72), Color3.fromRGB(70, 64, 60), Color3.fromRGB(72, 52, 38)
	local IRON = Color3.fromRGB(58, 58, 64)
	-- shell: stone floor, brick walls on all four sides, plank ceiling on heavy beams (high enough for every lens)
	mk(Vector3.new(21, 1, 28), L(0, -0.5, 4.5), STONE, Enum.Material.Slate)
	mk(Vector3.new(21, 14, 1), L(0, 7, -5), BRICK, Enum.Material.Brick)
	mk(Vector3.new(21, 14, 1), L(0, 7, 18.5), BRICK, Enum.Material.Brick)
	for _, sx in ipairs({ -10, 10 }) do
		mk(Vector3.new(1, 14, 28), L(sx, 7, 4.5), BRICK, Enum.Material.Brick)
	end
	mk(Vector3.new(21, 1, 28), L(0, 13.5, 4.5), Color3.fromRGB(60, 45, 34), Enum.Material.WoodPlanks)
	for _, bz in ipairs({ -3.2, 1, 5, 9, 13 }) do
		mk(Vector3.new(19, 0.8, 0.9), L(0, 12.6, bz), BEAM, Enum.Material.Wood)
	end
	mk(Vector3.new(19, 0.7, 0.25), L(0, 0.35, -4.4), Color3.fromRGB(50, 44, 40), Enum.Material.Concrete) -- damp skirting
	-- two wooden props holding the beams, just inside the frame edges of the trophy shots
	for _, px in ipairs({ -3.7, 3.7 }) do
		mk(Vector3.new(0.8, 12.2, 0.8), L(px, 6.1, -3.4), BEAM, Enum.Material.Wood)
		mk(Vector3.new(2.4, 0.5, 0.6), L(px, 11.95, -3.4), BEAM, Enum.Material.Wood)
	end
	-- old pipes along the back wall
	mk(Vector3.new(19, 0.45, 0.45), L(0, 11.3, -4.1), Color3.fromRGB(150, 92, 58), Enum.Material.Metal, Enum.PartType.Cylinder)
	mk(Vector3.new(19, 0.3, 0.3), L(0, 10.7, -4.05), Color3.fromRGB(110, 110, 116), Enum.Material.Metal, Enum.PartType.Cylinder)
	-- a small barred window high on the back wall, moonlight slanting in (blue rim light; reads "below ground, night")
	mk(Vector3.new(3.1, 1.7, 0.3), L(-1.6, 9.6, -4.4), BEAM, Enum.Material.Wood)
	mk(Vector3.new(2.6, 1.2, 0.12), L(-1.6, 9.6, -4.22), Color3.fromRGB(120, 150, 210), Enum.Material.SmoothPlastic)
	for _, bx in ipairs({ -2.3, -1.6, -0.9 }) do
		mk(Vector3.new(0.12, 1.3, 0.12), L(bx, 9.6, -4.1), IRON, Enum.Material.Metal)
	end
	do
		local src = mk(Vector3.new(0.2, 0.2, 0.2), CFrame.lookAt(L(-1.6, 9.4, -3.8).Position, L(0.5, 0, 1).Position), IRON, Enum.Material.Metal)
		src.Transparency, src.CanQuery = 1, false
		local sl = Instance.new("SpotLight")
		sl.Face = Enum.NormalId.Front
		sl.Color = Color3.fromRGB(150, 170, 255)
		sl.Brightness = 2.2
		sl.Range = 20
		sl.Angle = 55
		sl.Shadows = true
		sl.Parent = src
	end
	-- an old coal furnace in the left corner, a little orange glow in its door
	mk(Vector3.new(4.4, 2.8, 2.8), L(-7.4, 2.2, -3.0) * UPRIGHT, Color3.fromRGB(48, 48, 52), Enum.Material.Metal, Enum.PartType.Cylinder)
	mk(Vector3.new(1.1, 1.0, 0.2), L(-7.4, 1.6, -1.55), Color3.fromRGB(30, 30, 32), Enum.Material.Metal)
	do
		local glow = mk(Vector3.new(0.7, 0.32, 0.1), L(-7.4, 1.75, -1.42), Color3.fromRGB(255, 120, 40), Enum.Material.Neon)
		local pl = Instance.new("PointLight")
		pl.Color = Color3.fromRGB(255, 140, 60)
		pl.Brightness = 1.2
		pl.Range = 9
		pl.Parent = glow
	end
	mk(Vector3.new(8.8, 0.6, 0.6), L(-7.4, 8.8, -3.0) * UPRIGHT, IRON, Enum.Material.Metal, Enum.PartType.Cylinder)
	-- a barrel and a stack of crates against the back wall
	mk(Vector3.new(2.2, 1.8, 1.8), L(-5.0, 1.1, -3.6) * UPRIGHT, Color3.fromRGB(112, 78, 50), Enum.Material.Wood, Enum.PartType.Cylinder)
	for _, by in ipairs({ 0.45, 1.75 }) do
		mk(Vector3.new(0.15, 1.86, 1.86), L(-5.0, by, -3.6) * UPRIGHT, IRON, Enum.Material.Metal, Enum.PartType.Cylinder)
	end
	mk(Vector3.new(2, 2, 2), L(5.4, 1, -3.5), Color3.fromRGB(138, 104, 68), Enum.Material.WoodPlanks)
	mk(Vector3.new(1.5, 1.5, 1.5), L(5.5, 2.75, -3.6) * CFrame.Angles(0, math.rad(18), 0), Color3.fromRGB(150, 114, 74), Enum.Material.WoodPlanks)
	-- wooden stairs up the right wall to a closed door, warm light under it (the house above)
	for i = 1, 8 do
		mk(Vector3.new(2.5, 0.9 * i, 0.85), L(7.75, 0.45 * i, 4 - (i - 0.5) * 0.85), Color3.fromRGB(104, 76, 52), Enum.Material.WoodPlanks)
	end
	mk(Vector3.new(2.5, 0.3, 1.4), L(7.75, 7.05, -3.6), Color3.fromRGB(104, 76, 52), Enum.Material.WoodPlanks)
	mk(Vector3.new(2.3, 4.3, 0.2), L(7.75, 9.4, -4.4), Color3.fromRGB(86, 60, 42), Enum.Material.Wood)
	do
		local strip = mk(Vector3.new(2.1, 0.1, 0.1), L(7.75, 7.27, -4.25), Color3.fromRGB(255, 226, 160), Enum.Material.SmoothPlastic)
		local pl = Instance.new("PointLight")
		pl.Color = Color3.fromRGB(255, 210, 150)
		pl.Brightness = 0.8
		pl.Range = 6
		pl.Parent = strip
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
	local build = string.sub(name, 1, 1) == "@" and ROOMS[string.sub(name, 2)]
	if build then -- a code-built room, no store model needed
		nInterior += 1
		local at = CFrame.new(DOCK + Vector3.new(nInterior * 700, 600, 0))
		local m = build(at)
		m.Parent = interiors
		INTERIOR_AT[name] = at
		INTERIOR_MODEL[name] = m
		local bcf, bsize = m:GetBoundingBox()
		table.insert(INTERIOR_BOXES, { cf = bcf, size = bsize })
		log("interior", name, at.Position)
		return at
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
				pl.Name = "ReelLamp" -- recoloured per look (L.lamp) by applyLook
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
-- round 3 (F22 s62, F21 too: "dark specks floating in the sky under the end card"): the rooms are built 600 studs over
-- the Pond, 700 apart, so from an outdoor set the far ones showed in the sky as dark specks. Every frame, after the reel
-- camera has moved (ReelCam binds at Last + 50), the rooms are drawn only while the lens is in or near one of them.
-- (LocalTransparencyModifier only: rays, the lens gates and autoSpot still see them.)
do
	local shown = true
	RunService:BindToRenderStep("ReelRooms", Enum.RenderPriority.Last.Value + 60, function()
		local p = cam.CFrame.Position
		local near = false
		for _, b in ipairs(INTERIOR_BOXES) do
			local lp = b.cf:PointToObjectSpace(p)
			local h = b.size / 2 + Vector3.new(80, 80, 80)
			if math.abs(lp.X) <= h.X and math.abs(lp.Y) <= h.Y and math.abs(lp.Z) <= h.Z then
				near = true
				break
			end
		end
		if near ~= shown then
			shown = near
			for _, d in ipairs(interiors:GetDescendants()) do
				if d:IsA("BasePart") or d:IsA("Decal") then
					(d :: any).LocalTransparencyModifier = near and 0 or 1
				end
			end
		end
	end)
end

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
-- Dec 14 engine upgrade (LIGHT lane): the looks moved from "flat ambient + one grade" to key / fill / rim like the refs.
-- Fields: clock (sun/moon time), bright (sun), amb (OutdoorAmbient = the fill in the shade outdoors), inAmb (Ambient
-- = the fill inside closed rooms), env (sky fill, EnvironmentDiffuseScale: cool light into the shade), spec (sheen),
-- soft (ShadowSoftness), expo, sat/con/tint/ccB (ColorCorrection), bloomI/bloomT, dens/haze/atmoC/decay/glare/offset
-- (Atmosphere), key = the face key { c colour, b brightness, r range } (kit 06_light), rim = the back light { c, b, r },
-- inside = overrides used when the shot's set is an interior room.
-- How the outdoor numbers were picked (no filming in the cloud: a two-term model, lit = sun + fill, shade = fill,
-- times 2^expo, run with the sun counting 0.5x and 1x per Brightness unit since the true scale is unknown): the lit
-- side of skin stays within 94-105% of the Dec 13 looks (they were near the top already: s62 skin ~ 251,198,146, so
-- never brighter), while the shade side drops from ~0.36 to ~0.26 of the lit side (0.22 -> 0.15 at 1x): real
-- shadow sides. More sun (bright up ~0.8), less fill (amb down ~35%), a little sky fill (env 0.3), expo down ~0.3.
-- Night: half the old level (it read as daylight), blue fill, warm face key, cool moon rim.
local W_SKIN = Color3.fromRGB(245, 242, 250) -- near-white key: keeps skin its own peach under warm sky / store lamps
-- rooms (bedroom, kidroom, cabin, basement): the Dec 13 indoor exposures (look expo - 0.45, night -0.1) and the
-- near-white key 1.0 / 7 (run F6) and the old sun brightness (window light) are kept as they were calibrated; the indoor fill is 10% lower for a bit more shape
-- from the lamps and windows, and a warm rim from behind like a practical lamp
local IN_KEY = { c = W_SKIN, b = 1.0, r = 7 }
-- engine pass 2: the rooms' practical lamps (set spec `lamps`) were 255,200,150: F27 s28b cabin skin 253,191,130
-- (G/R 0.75, R-B 123). Still warm, less orange; a look may set its own `lamp`
-- engine pass 3 (F28 s28b cabin: white sleeves 198,144,87, lit skin G/R 0.75 R-B 105): 255,216,186 -> 255,226,204
local LAMP_C = Color3.fromRGB(255, 226, 204)
local IN_RIM = { c = Color3.fromRGB(255, 214, 170), b = 1.2, r = 6 }
local LOOKS = {
	-- plain afternoon: the sun is the key; face key only a touch (0.22) so faces in the sun's shade still read
	day = { clock = 15.8, bright = 3.0, amb = Color3.fromRGB(118, 108, 104), env = 0.3, spec = 0.4, soft = 0.18,
		sat = 0.3, con = 0.18, tint = Color3.fromRGB(255, 230, 210), expo = -0.45,
		dens = 0.26, haze = 1.4, atmoC = Color3.fromRGB(230, 220, 215),
		key = { c = Color3.fromRGB(255, 238, 222), b = 0.3, r = 5 }, rim = { c = Color3.fromRGB(255, 245, 230), b = 1.6 },
		inside = { bright = 2.2, inAmb = Color3.fromRGB(81, 70, 61), expo = -0.6, key = IN_KEY, rim = IN_RIM } },
	-- golden afternoon (the reel's default look): warm sun key, warm-peach shade, a sun-coloured rim on hair/shoulders
	gold = { clock = 17.0, bright = 3.1, amb = Color3.fromRGB(122, 104, 96), env = 0.3, spec = 0.4, soft = 0.18,
		sat = 0.32, con = 0.18, tint = Color3.fromRGB(255, 222, 192), expo = -0.4,
		dens = 0.3, haze = 1.8, atmoC = Color3.fromRGB(255, 210, 175),
		key = { c = Color3.fromRGB(255, 230, 208), b = 0.32, r = 5 }, rim = { c = Color3.fromRGB(255, 205, 150), b = 2.0 },
		inside = { bright = 2.2, inAmb = Color3.fromRGB(80, 75, 75), expo = -0.5, key = IN_KEY, rim = IN_RIM } }, -- pass 3: neutral shade fill (F28 cabin shade 114,71,44 brown)
	-- gate 3 (night "dim purple, muddy") and F21 (night read as daylight): darker than Dec 13 but not muddy: a blue
	-- fill at ~45% of the old level, the moon rim (cool, strong) cuts people off the dark, warm face key 0.42 at expo
	-- 0.75 = the same light on faces as the old 0.32 at 1.15 (round 3 calibration: no white/pink skin)
	-- engine pass 2 (F27: ~20 night shots at mean luma 18-50 on the strips, p90 57-148, "dark clothes vanish"; the
	-- refs' night/dusk frames measure mean 37-95, p90 59-200 with the people the brightest thing in frame; best4's
	-- Dec 13 night 58-125 read as daylight). Aim: mean ~55-65, people bright, background dark blue. Fill (amb) up to
	-- ~140% of F27 (74% of Dec 13), sky fill env 0.15 -> 0.3, expo 0.75 -> 1.1 (= ~2.9x linear on the shade side ->
	-- luma 32 -> ~52 before the new lights). The moon rim stronger and longer (2.4, range 8, aimed 1.8 under the head,
	-- cone 80): an edge down the coat and trousers. A cool body fill (kit 06_light, 0.5 / 7) lifts dark clothes off
	-- the black. Face key 0.42 -> 0.34 at +0.35 expo = the same light on faces (round 3 calibration, no pink), colour
	-- near-white (F27 night faces G/R 0.70: orange under the 255,214,180 key)
	-- engine pass 3 (F28: night went over-lit: skin 208-217 luma, G/R 0.93-0.97, R-B -10..+19 = white-lavender, whites
	-- clipped; s01/s45 faces lavender even unclipped (R-B -24..-26). Refs' night skin G/R 0.78-0.87, R-B 50-85). The
	-- face's light was mostly BLUE: the body fill (now a spot under the face, kit 06_light) put ~1.7x the key's light
	-- on it, plus a blue ambient, tint and saturation 0.22. Now: fill off the face (spot on the chest, less blue), the
	-- key carries the face (0.34 -> 0.40, near-white turned warm by the skin guard), ambient 95% as bright but less
	-- blue, tint and saturation gentler, expo 1.1 -> 1.0, bloom threshold 1.7 -> 2.1 (the white-lavender halos), rim
	-- 2.4 -> 1.9 and less blue (the white hat edge), near = key/rim/fill x0.8 at 4 studs .. x1.1 at 11 studs.
	-- Model (calibrated on the F28 strips): close face 219,205,220 (G/R 0.94, R-B -1, luma 211) -> ~197,161,129
	-- (G/R 0.82, R-B 68, luma 168); MED ~208,176,145 (0.85, 63, 182); s45-like 200,177,185 -> ~181,142,112 (0.78,
	-- 70, 151); white shirt blue channel 254 (clipped) -> ~234; background about -5%.
	-- engine pass 5: a painted night sky (deep navy to a dusky blue band at the horizon) with stars, like the refs'
	-- night shots; the place has no Sky object, so the default skybox at 0.3 rendered flat black above the horizon
	night = { clock = 0.3, skyStars = true, skyCard = { { 0, Color3.fromRGB(10, 14, 38) }, { 0.55, Color3.fromRGB(22, 34, 78) },
		{ 0.85, Color3.fromRGB(46, 62, 118) }, { 1, Color3.fromRGB(70, 86, 140) } }, bright = 1.8, amb = Color3.fromRGB(108, 114, 146), env = 0.22, spec = 0.25, soft = 0.3,
		sat = 0.12, con = 0.18, tint = Color3.fromRGB(234, 237, 255), expo = 1.0, bloomI = 0.35, bloomT = 2.1,
		dens = 0.3, haze = 1, atmoC = Color3.fromRGB(50, 60, 95),
		key = { c = Color3.fromRGB(250, 238, 230), b = 0.4, r = 4.5 },
		rim = { c = Color3.fromRGB(165, 190, 255), b = 1.9, r = 8, drop = 1.8, ang = 80 },
		fill = { c = Color3.fromRGB(205, 212, 240), b = 0.4, r = 6 },
		-- engine pass 4 (F29 s45 luma 50 vs F28 75: faces unchanged, the floor round their feet 16 vs 109): a warm
		-- lamp-coloured ground pool in front of each actor (kit 06_light), off the face; rooms: none (inside below)
		pool = { c = Color3.fromRGB(255, 222, 190), b = 0.6, r = 7.5 },
		near = { 4, 11, 0.8, 1.1 },
		-- night rooms: the Dec 13 final -0.1 (1.15 - 1.25) and the store lamps' warm light; rim a dim lamp glow.
		-- Pass 2 (F27 s16 basement mean 48): expo -0.1 -> 0.05, a weaker body fill
		inside = { bright = 2.2, inAmb = Color3.fromRGB(68, 68, 81), expo = 0.05, key = IN_KEY, pool = false,
			fill = { c = Color3.fromRGB(205, 212, 240), b = 0.3, r = 6 },
			rim = { c = Color3.fromRGB(255, 200, 150), b = 0.8, r = 6 } },
		-- engine pass 3, the bedroom at night (s05 "every night ... jolted awake in the dark", s43; F28 s05 "reads as a
		-- daylit pink room, not night"): the ceiling lamp (0.8 / 16 lit the whole room) down to 35%, less moon through
		-- the window, a cool dim fill; the face key stays (0.85) so his face reads against a dark blue room. The
		-- basement keeps the night `inside` numbers above.
		rooms = { bedroom = { bright = 1.5, inAmb = Color3.fromRGB(54, 58, 76), expo = -0.1, lampK = 0.35,
			key = { c = W_SKIN, b = 0.85, r = 7 }, rim = { c = Color3.fromRGB(170, 190, 255), b = 1.0, r = 6 } } } },
	-- morning outdoors: low cool-white sun, softer shadows (0.25), clean neutral fill
	morning = { clock = 8.2, bright = 2.7, amb = Color3.fromRGB(112, 110, 118), env = 0.3, spec = 0.4, soft = 0.25,
		sat = 0.28, con = 0.15, tint = Color3.fromRGB(255, 234, 218), expo = -0.35,
		dens = 0.3, haze = 1.6, atmoC = Color3.fromRGB(230, 228, 240),
		key = { c = Color3.fromRGB(250, 240, 235), b = 0.3, r = 5 }, rim = { c = Color3.fromRGB(255, 235, 210), b = 1.5 },
		-- interior morning (bedroom wake-ups): sun through the windows does the key; warm tint and a bit more bloom so
		-- the windows glow; skin keeps the calibrated near-white key
		inside = { bright = 2.0, inAmb = Color3.fromRGB(74, 72, 74), expo = -0.55, tint = Color3.fromRGB(255, 232, 210), bloomI = 0.45,
			bloomT = 1.8, key = IN_KEY, rim = { c = Color3.fromRGB(255, 236, 200), b = 1.3, r = 6 } } },
	-- fix round (F21 s62 "reads as daylight, not sunset") + round 3 (F22 s62 "skin reads orange and dark"): the warm
	-- sky stays in the atmosphere (colour, decay, glare), the light ON people stays near-neutral (sun 17.55, grey-peach
	-- fill, almost no tint, low saturation, near-white face key 0.55 ~ the old 0.5 at +0.1). The orange goes into the
	-- rim (hair, shoulders) and the long hard shadows (soft 0.12), never the face.
	-- engine pass 2 (F27 s62 on gold: "blue midday, not sunset"; the game's painted skybox is blue at any clock):
	-- sky = false parks the game's Sky for this look, so the procedural sky goes orange with the sun at 17.7 (low,
	-- under the old 17.75 that turned skin orange only with the old warm tint/fill; the skin guard holds the face)
	-- engine pass 3 (F28 s62 still "evening blue": the place has no Sky object, so Roblox's default blue skybox shows
	-- at any clock): skyCard paints an orange sunset gradient behind the set (kit 06_light LIGHT.skyCard), top coral
	-- to gold at the horizon; the clouds go peach
	-- engine pass 4 (F29 s62: the card never showed, see kit 06_light SKY CARD): density 0.42 -> 0.32 so the haze
	-- over the card (420 studs out now) stays thin and the painted orange reads
	sunset = { clock = 17.7, sky = false, cloudC = Color3.fromRGB(255, 196, 160), cover = 0.4,
		skyCard = { { 0, Color3.fromRGB(222, 116, 98) }, { 0.45, Color3.fromRGB(248, 146, 84) }, { 0.8, Color3.fromRGB(255, 188, 110) },
			{ 1, Color3.fromRGB(255, 214, 150) } }, bright = 2.8, amb = Color3.fromRGB(120, 108, 110), env = 0.25, spec = 0.45, soft = 0.12,
		sat = 0.2, con = 0.17, tint = Color3.fromRGB(255, 240, 228), expo = -0.1,
		dens = 0.32, haze = 2.6, atmoC = Color3.fromRGB(255, 172, 120), decay = Color3.fromRGB(235, 120, 86), glare = 1.1, offset = 0.15,
		key = { c = W_SKIN, b = 0.55, r = 5 }, rim = { c = Color3.fromRGB(255, 170, 110), b = 2.2 },
		inside = { bright = 2.3, inAmb = Color3.fromRGB(77, 71, 68), expo = -0.35, key = IN_KEY, rim = IN_RIM } },
	-- flashback: a faded warm memory: low saturation, warm tint, low contrast (0.1), soft shadows (0.4), a dreamy
	-- bloom (threshold down to 1.7) and more haze; the face key keeps faces readable through the fade
	flash = { clock = 15.0, bright = 2.6, amb = Color3.fromRGB(140, 125, 112), env = 0.2, spec = 0.3, soft = 0.4,
		sat = -0.12, con = 0.1, tint = Color3.fromRGB(255, 226, 192), expo = -0.25, bloomI = 0.55, bloomT = 1.7,
		dens = 0.34, haze = 2.2, atmoC = Color3.fromRGB(240, 222, 200),
		key = { c = Color3.fromRGB(255, 235, 215), b = 0.3, r = 5 }, rim = { c = Color3.fromRGB(255, 225, 190), b = 1.5 },
		inside = { bright = 2.1, inAmb = Color3.fromRGB(81, 72, 63), expo = -0.55, key = IN_KEY, rim = IN_RIM } },
}
local curLook = ""
local atmoBase: any = nil
local lookCache: { [string]: any } = {}
-- a look with its interior overrides merged in (cached)
-- engine pass 3: base.rooms[setName] = overrides for one room on top of `inside`; every room gets outAmb (its sky
-- fill ~ its own fill, see LIGHT.grade) and env 0.08 unless the look sets them (F28 one-frame pops after cuts in)
local function lookFor(name: string, indoor: boolean, setName: string?): any
	local base = LOOKS[name] or LOOKS.day
	local room = indoor and base.rooms and setName and base.rooms[setName] or nil
	local id = name .. (indoor and "/in" or "") .. (room and ("/" .. (setName :: string)) or "")
	local L = lookCache[id]
	if not L then
		L = table.clone(base)
		if indoor and base.inside then
			for k, v in pairs(base.inside) do
				L[k] = v
			end
		end
		if room then
			for k, v in pairs(room) do
				L[k] = v
			end
		end
		if indoor then
			local ia = L.inAmb or L.amb:Lerp(Color3.new(0, 0, 0), 0.5)
			L.outAmb = L.outAmb or ia:Lerp(L.amb, 0.25)
			L.env = (room and room.env) or (base.inside and base.inside.env) or 0.08
		end
		L = LIGHT.skinSafe(L) -- kit 06_light: caps warm tint / fill / saturation, near-white face key on the skin
		lookCache[id] = L
	end
	return L
end
local curL: any = LOOKS.day
local curOpts: any = { rim = true, key = true, dof = true, shade = true }
-- called every frame: the game's own lake-look / weather scripts write Lighting too (lane 5 run 3: plaza shots of
-- the throw night came out in daylight), so the look is re-asserted each frame; the post-effect sweep runs on change.
-- indoor = the shot's set is an interior room; s = the shot (for its s.light opt-outs)
local sweptL: any = nil
local lampBase: { [Light]: number } = {}
local function applyLook(name: string, indoor: boolean?, s: any?)
	curLook = name
	local L = lookFor(name, indoor == true, s and s.setName)
	curL = L
	curOpts = LIGHT.opts(s)
	-- engine pass 2: nothing is written before the first reel frame (checkShot sets every shot up before the intro
	-- wait; the Lighting snapshot for CUT is taken at the first frame, after the game's lighting script ran)
	if not LIGHT.live then
		return
	end
	local changed = L ~= sweptL
	sweptL = L
	if changed then
		LIGHT.sky(L.sky ~= false) -- sunset: the painted skybox stays blue, the procedural sky follows the sun
		-- the rooms' practical lamps (F27 s28b cabin: skin 253,191,130 under 255,200,150 lamps): per-look colour
		-- engine pass 3: L.lampK dims them (night bedroom); the store rooms' own lights (F28 cabin: white sleeves lit
		-- 198,144,87) are kept no warmer than the lamp colour (green >= 0.86 x red, blue >= 0.76 x red), once
		for _, d in ipairs(interiors:GetDescendants()) do
			if d:IsA("Light") then
				local lt = d :: Light
				local b0 = lampBase[lt]
				if not b0 then
					b0 = lt.Brightness
					lampBase[lt] = b0
					if lt.Name ~= "ReelLamp" then
						lt.Color = LIGHT.warmCap(lt.Color, 0.86, 0.76)
					end
				end
				if lt.Name == "ReelLamp" then
					lt.Color = L.lamp or LAMP_C
				end
				lt.Brightness = b0 * (L.lampK or 1)
			end
		end
		for _, root in ipairs({ Lighting, cam } :: { Instance }) do
			for _, e in ipairs(root:GetDescendants()) do
				if e:IsA("PostEffect") and not ours[e] then
					LIGHT.hideEffect(e) -- stray blur / depth of field makes the characters soft
				end
			end
		end
	end
	LIGHT.grade(L, cc, bloom, curOpts)
	-- the game's weather windows (WeatherClient) fade fog/colour shift/clouds in and out mid-shot: hold them still
	Lighting.FogStart = 0
	Lighting.FogEnd = 100000
	Lighting.ColorShift_Top = Color3.new(0, 0, 0)
	Lighting.ColorShift_Bottom = Color3.new(0, 0, 0)
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds")
	if clouds then
		LIGHT.keep(clouds, { "Cover", "Density", "Color" })
		clouds.Cover = L.cover or (name == "night" and 0.45 or 0.55)
		clouds.Density = 0.6
		clouds.Color = L.cloudC or Color3.new(1, 1, 1)
	end
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmo then
		LIGHT.keep(atmo, { "Density", "Haze", "Color", "Decay", "Glare", "Offset" })
		if not atmoBase then -- the game's own decay/glare/offset, put back for looks that don't set them
			atmoBase = { decay = atmo.Decay, glare = atmo.Glare, offset = atmo.Offset }
		end
		local base = atmoBase :: any
		atmo.Density = L.dens
		atmo.Haze = L.haze
		atmo.Color = L.atmoC
		atmo.Decay = L.decay or base.decay
		atmo.Glare = L.glare or base.glare
		atmo.Offset = L.offset or base.offset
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
		-- round 3 (F22 s18 "skin goes orange under the lantern", s03b/s06d/s45 "blown white"): half the light, less
		-- orange; a small glowing wick inside so the lantern itself reads as lit (F22 s16: "no lantern reads")
		local bb = m:GetBoundingBox()
		part({ Class = "Part", Shape = Enum.PartType.Ball, Size = Vector3.new(0.28, 0.28, 0.28), CFrame = CFrame.new(bb.Position), Color = Color3.fromRGB(255, 196, 120), Material = Enum.Material.Neon, Transparency = 0.2, CanQuery = false, CastShadow = false, Parent = m })
		local l = Instance.new("PointLight")
		l.Color = Color3.fromRGB(255, 212, 168)
		l.Brightness = 0.5
		l.Range = 6
		l.Shadows = true
		l.Parent = main
	elseif kind == "lantern" then -- a warm hand lantern (motivated light on the face at night)
		main = part({ Size = Vector3.new(0.45, 0.6, 0.45), Color = Color3.fromRGB(240, 190, 110), Material = Enum.Material.Glass, Transparency = 0.3, Parent = m })
		part({ Size = Vector3.new(0.7, 0.12, 0.7), CFrame = CFrame.new(0, 0.43, 0), Color = Color3.fromRGB(45, 40, 38), Material = Enum.Material.Metal, Parent = m })
		part({ Size = Vector3.new(0.7, 0.12, 0.7), CFrame = CFrame.new(0, -0.43, 0), Color = Color3.fromRGB(45, 40, 38), Material = Enum.Material.Metal, Parent = m })
		part({ Class = "Part", Shape = Enum.PartType.Ball, Size = Vector3.new(0.24, 0.24, 0.24), Color = Color3.fromRGB(255, 196, 120), Material = Enum.Material.Neon, Transparency = 0.2, CanQuery = false, CastShadow = false, Parent = m })
		local l = Instance.new("PointLight")
		l.Color = Color3.fromRGB(255, 212, 168) -- round 3: half the light, less orange (as the store lantern)
		l.Brightness = 0.5
		l.Range = 6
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
	elseif kind == "page" or kind == "map" or kind == "halfL" or kind == "halfR" then
		-- Part 2: the soggy logbook page (front: the last entry), its back (the map), and the two halves the mayor tears
		local half = kind == "halfL" or kind == "halfR"
		local w = half and 0.8 or 1.6
		main = part({ Size = Vector3.new(w, 2.0, 0.05), Color = Color3.fromRGB(226, 214, 180), Material = Enum.Material.SmoothPlastic, Parent = m })
		local g = Instance.new("SurfaceGui")
		g.Face = Enum.NormalId.Front
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 100
		g.LightInfluence = 1
		g.Parent = main
		local INK = Color3.fromRGB(40, 48, 92)
		local function label(text: string, x: number, y: number, sw: number, sh: number, font: Enum.Font?, xa: Enum.TextXAlignment?)
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency = 1
			l.Position = UDim2.fromScale(x, y)
			l.Size = UDim2.fromScale(sw, sh)
			l.Text = text
			l.TextScaled = true
			l.TextWrapped = true
			l.Font = font or Enum.Font.Kalam
			l.TextColor3 = INK
			l.TextXAlignment = xa or Enum.TextXAlignment.Left
			l.Parent = g
			return l
		end
		local function box(x: number, y: number, sw: number, sh: number, c: Color3, round: boolean?, rot: number?)
			local f = Instance.new("Frame")
			f.BorderSizePixel = 0
			f.BackgroundColor3 = c
			f.Position = UDim2.fromScale(x, y)
			f.Size = UDim2.fromScale(sw, sh)
			f.Rotation = rot or 0
			if round then
				local cr = Instance.new("UICorner")
				cr.CornerRadius = UDim.new(1, 0)
				cr.Parent = f
			end
			f.Parent = g
			return f
		end
		-- water stains on every side (it came out of the lake)
		box(0.55, 0.05, 0.4, 0.3, Color3.fromRGB(205, 190, 150), true)
		box(0.05, 0.62, 0.35, 0.28, Color3.fromRGB(210, 196, 158), true)
		if kind == "map" then
			-- our lake (a blob), the river winding up from it, then a line running off the top edge; 7 circles along it,
			-- the first (ours) crossed out
			box(0.18, 0.7, 0.42, 0.2, Color3.fromRGB(120, 170, 210), true)
			for i, p in ipairs({ { 0.42, 0.62 }, { 0.5, 0.54 }, { 0.46, 0.46 }, { 0.55, 0.38 }, { 0.6, 0.3 }, { 0.56, 0.2 }, { 0.62, 0.1 }, { 0.6, 0.0 } }) do
				box(p[1], p[2], 0.04, 0.1, i <= 4 and Color3.fromRGB(110, 160, 205) or INK, false, i * 13)
			end
			for i, p in ipairs({ { 0.3, 0.74 }, { 0.5, 0.5 }, { 0.62, 0.36 }, { 0.5, 0.26 }, { 0.68, 0.18 }, { 0.54, 0.08 }, { 0.72, 0.02 } }) do
				local c = box(p[1] - 0.06, p[2] - 0.03, 0.12, 0.09, Color3.fromRGB(226, 214, 180), true)
				local st = Instance.new("UIStroke")
				st.Color = Color3.fromRGB(190, 40, 40)
				st.Thickness = 4
				st.Parent = c
				if i == 1 then
					label("X", p[1] - 0.06, p[2] - 0.05, 0.12, 0.13, Enum.Font.FredokaOne, Enum.TextXAlignment.Center).TextColor3 = Color3.fromRGB(190, 40, 40)
				end
			end
			label("Pond", 0.22, 0.9, 0.3, 0.07)
			label("river", 0.62, 0.5, 0.3, 0.06)
		else
			label("Night of the Last Skip", 0.08, 0.06, 0.84, 0.1)
			for i = 0, 4 do -- old entries, faded by the water
				label("throw " .. (31 + i) .. " ....... " .. (10 + i * 5) .. " skips", 0.08, 0.2 + i * 0.09, 0.84, 0.07).TextTransparency = 0.45
			end
			label("38 skips.\nIt's still going.", 0.08, 0.68, 0.84, 0.22)
			if half then -- torn: show only this half of the sheet (the gui is laid out for a full page)
				for _, c in ipairs(g:GetChildren()) do
					if c:IsA("GuiObject") then
						c.Size = UDim2.fromScale(c.Size.X.Scale * 2, c.Size.Y.Scale)
						c.Position = UDim2.fromScale(c.Position.X.Scale * 2 - (kind == "halfR" and 1 or 0), c.Position.Y.Scale)
					end
				end
				g.ClipsDescendants = true
			end
		end
	elseif kind == "megaphone" then -- the mayor's megaphone: a red cone, mouth forward (-Z), with a handle
		main = part({ Size = Vector3.new(0.3, 0.7, 0.3), CFrame = CFrame.new(0, 0, 0), Color = Color3.fromRGB(40, 40, 44), Parent = m })
		part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.4, 1.0, 1.0), CFrame = CFrame.new(0, 0.5, -0.4) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(210, 50, 45), Material = Enum.Material.SmoothPlastic, Parent = m })
		part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 1.3, 1.3), CFrame = CFrame.new(0, 0.5, -1.12) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(240, 240, 240), Parent = m })
	elseif kind == "bag" then -- Gus's old canvas throwing bag, flap open
		main = part({ Size = Vector3.new(1.4, 1.1, 0.7), Color = Color3.fromRGB(150, 120, 80), Material = Enum.Material.Fabric, Parent = m })
		part({ Size = Vector3.new(1.42, 0.12, 0.72), CFrame = CFrame.new(0, 0.5, 0), Color = Color3.fromRGB(110, 82, 52), Material = Enum.Material.Leather, Parent = m })
		part({ Size = Vector3.new(0.12, 1.6, 0.1), CFrame = CFrame.new(-0.6, 1.2, 0) * CFrame.Angles(0, 0, math.rad(-20)), Color = Color3.fromRGB(110, 82, 52), Material = Enum.Material.Leather, Parent = m })
	elseif kind == "wmstone" then -- the second stone in the bag: W.M. scratched into its face, a faint warm glow
		main = part({ Class = "Part", Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), Color = Color3.fromRGB(150, 128, 104), Material = Enum.Material.Slate, Parent = m })
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Scale = Vector3.new(0.9, 0.36, 0.72)
		mesh.Parent = main
		-- P2F3: the billboard never drew in any take (the patch was done in post). Now the letters are SurfaceGuis on a
		-- clear shell just round the stone, on every side and the top, so whichever side faces the lens reads W.M.
		local shell = part({ Size = Vector3.new(0.94, 0.4, 0.76), Transparency = 1, CanQuery = false, CastShadow = false, Parent = m })
		for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right, Enum.NormalId.Top }) do
			local sg = Instance.new("SurfaceGui")
			sg.Face = face
			sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			sg.PixelsPerStud = 200
			sg.LightInfluence = 0
			sg.Brightness = 1.6
			sg.Parent = shell
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency = 1
			l.Size = UDim2.fromScale(1, 1)
			l.Text = "W.M."
			l.TextScaled = true
			l.Font = Enum.Font.FredokaOne
			l.TextColor3 = Color3.fromRGB(255, 214, 150)
			l.TextStrokeTransparency = 0.3
			l.TextStrokeColor3 = Color3.fromRGB(80, 50, 20)
			l.Parent = sg
		end
		local l = Instance.new("PointLight")
		l.Color = Color3.fromRGB(255, 205, 150)
		l.Brightness = 0.5
		l.Range = 4
		l.Parent = main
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
-- code-built dressing kinds (Dec 14 set pass: "plaza half bare stone, basement a plain wall, beach and dock bare").
-- Each takes the placed frame `at` (origin on the ground; local -Z = toward the camera, as the old kinds) and the
-- entry `d`, builds plain parts into the set folder and returns the part a camera may aim at.
local DRESSFN: { [string]: (CFrame, any) -> BasePart } = {}
do
	local function F(at: CFrame, x: number, y: number, z: number): CFrame -- z toward the camera (the part file's way)
		return at * CFrame.new(x, y, -z)
	end
	local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))
	local IRON = Color3.fromRGB(70, 70, 78)
	local STEEL = Color3.fromRGB(150, 150, 160) -- chain links: the dark iron vanished on the dark brick (F22 s16 "no chains read")
	local GOLD = Color3.fromRGB(240, 188, 52)
	local WOOD = Color3.fromRGB(120, 86, 56)
	local function chain(a: Vector3, b: Vector3, sag: number, k: number?)
		-- links along a sagging curve from a to b (world points), alternate links turned 90 degrees
		local s = k or 1
		local n = math.max(2, math.floor((b - a).Magnitude / (0.36 * s)))
		for i = 0, n - 1 do
			local u = (i + 0.5) / n
			local p = a:Lerp(b, u) - Vector3.new(0, sag * 4 * u * (1 - u), 0)
			local dir = (b - a) - Vector3.new(0, sag * 4 * (1 - 2 * u), 0)
			if math.abs(dir.Unit.Y) > 0.98 then
				dir += Vector3.new(0.05, 0, 0.05)
			end
			part({ Size = Vector3.new(0.3 * s, 0.1 * s, 0.5 * s), CFrame = CFrame.lookAt(p, p + dir) * CFrame.Angles(0, 0, (i % 2) * math.pi / 2), Color = STEEL, Material = Enum.Material.Metal, Reflectance = 0.15, CastShadow = false })
		end
	end
	local function padlock(cf: CFrame, k: number)
		part({ Size = Vector3.new(0.6, 0.5, 0.25) * k, CFrame = cf, Color = Color3.fromRGB(205, 160, 60), Material = Enum.Material.Metal, Reflectance = 0.15 })
		for _, sx in ipairs({ -0.2, 0.2 }) do
			part({ Size = Vector3.new(0.08, 0.35, 0.08) * k, CFrame = cf * CFrame.new(sx * k, 0.4 * k, 0), Color = IRON, Material = Enum.Material.Metal })
		end
		part({ Size = Vector3.new(0.48, 0.08, 0.08) * k, CFrame = cf * CFrame.new(0, 0.56 * k, 0), Color = IRON, Material = Enum.Material.Metal })
	end
	local function cup(cf: CFrame, k: number) -- cf = bottom centre of the base
		part({ Size = Vector3.new(0.75, 0.25, 0.75) * k, CFrame = cf * CFrame.new(0, 0.125 * k, 0), Color = Color3.fromRGB(45, 34, 30), Material = Enum.Material.Wood })
		part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.35, 0.22, 0.22) * k, CFrame = cf * CFrame.new(0, 0.42 * k, 0) * UPRIGHT, Color = GOLD, Material = Enum.Material.Metal, Reflectance = 0.2 })
		local bowl = part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.75, 0.8, 0.8) * k, CFrame = cf * CFrame.new(0, 0.95 * k, 0) * UPRIGHT, Color = GOLD, Material = Enum.Material.Metal, Reflectance = 0.2 })
		for _, sx in ipairs({ -1, 1 }) do
			part({ Size = Vector3.new(0.12, 0.45, 0.16) * k, CFrame = cf * CFrame.new(sx * 0.5 * k, 1.0 * k, 0), Color = GOLD, Material = Enum.Material.Metal, Reflectance = 0.2 })
		end
		return bowl
	end
	local function flat(cf: CFrame, sx: number, sz: number, color: Color3, mat: Enum.Material?): BasePart -- a thin thing lying on the ground
		return part({ Size = Vector3.new(sx, 0.05, sz), CFrame = cf * CFrame.new(0, 0.03, 0), Color = color, Material = mat or Enum.Material.SmoothPlastic, CastShadow = false })
	end
	local function light(p: BasePart, color: Color3, bright: number, range: number)
		local l = Instance.new("PointLight")
		l.Color, l.Brightness, l.Range, l.Shadows = color, bright, range, true
		l.Parent = p
	end
	local function blob(size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): BasePart -- a stretched ball
		local b = part({ Size = size, CFrame = cf, Color = color, Material = mat or Enum.Material.SmoothPlastic, CastShadow = false })
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = b
		return b
	end
	-- the trophy table: three gold cups wrapped in a heavy chain with a padlock, more chain spilling to the floor;
	-- bulb = a bare bulb hanging over it (the key light on the gold)
	DRESSFN.trophies = function(at: CFrame, d: any): BasePart
		local w = d.width or 3.0
		local top = part({ Size = Vector3.new(w, 0.3, 1.8), CFrame = F(at, 0, 2.6, 0), Color = Color3.fromRGB(96, 68, 46), Material = Enum.Material.Wood })
		for _, lx in ipairs({ -w / 2 + 0.2, w / 2 - 0.2 }) do
			for _, lz in ipairs({ -0.7, 0.7 }) do
				part({ Size = Vector3.new(0.3, 2.45, 0.3), CFrame = F(at, lx, 1.225, lz), Color = Color3.fromRGB(80, 56, 38), Material = Enum.Material.Wood })
			end
		end
		local xs = { -w * 0.3, 0, w * 0.3 }
		for i, x in ipairs(xs) do
			cup(F(at, x, 2.75, -0.1), i == 2 and 1.35 or 1.0)
		end
		-- chain wrapped across the front of the cups, a second one higher, the padlock in the middle
		chain(F(at, -w / 2, 2.9, 0.75).Position, F(at, w / 2, 2.9, 0.75).Position, 0.15, 1.1)
		chain(F(at, -w / 2 + 0.2, 3.7, 0.5).Position, F(at, w / 2 - 0.2, 3.7, 0.5).Position, 0.35, 1.0)
		padlock(F(at, 0, 3.05, 0.85), 1.3)
		-- loose ends hanging off both table corners to the floor
		chain(F(at, -w / 2, 2.85, 0.8).Position, F(at, -w / 2 - 0.35, 0.1, 1.0).Position, 0, 1.1)
		chain(F(at, w / 2, 2.85, 0.8).Position, F(at, w / 2 + 0.3, 0.1, 0.9).Position, 0, 1.1)
		for i = 0, 5 do -- a coil of spare chain on the floor
			local a = i * 1.05
			part({ Size = Vector3.new(0.33, 0.11, 0.55), CFrame = F(at, w / 2 + 0.6 + math.cos(a) * 0.35, 0.06, 1.1 + math.sin(a) * 0.35) * CFrame.Angles(0, a, 0), Color = IRON, Material = Enum.Material.Metal })
		end
		if d.bulb then
			part({ Size = Vector3.new(0.06, 5, 0.06), CFrame = F(at, 0, 10.6, 0.2), Color = Color3.fromRGB(25, 25, 25), Material = Enum.Material.SmoothPlastic, CastShadow = false })
			part({ Size = Vector3.new(0.8, 0.22, 0.8), CFrame = F(at, 0, 8.15, 0.2), Color = Color3.fromRGB(40, 40, 44), Material = Enum.Material.Metal })
			local bulb = part({ Class = "Part", Shape = Enum.PartType.Ball, Size = Vector3.new(0.45, 0.45, 0.45), CFrame = F(at, 0, 7.85, 0.2), Color = Color3.fromRGB(255, 236, 190), Material = Enum.Material.SmoothPlastic, CastShadow = false })
			light(bulb, Color3.fromRGB(255, 222, 182), 1.0, 10) -- round 3 (F22 s18: skin orange): softer, whiter
		end
		return top
	end
	-- trophies on the wall behind: two plank shelves of cups and a "CHAMP" plaque, chained shut in a big X
	DRESSFN.trophyshelf = function(at: CFrame, d: any): BasePart
		local w = d.width or 5.6
		local main: BasePart? = nil
		for row, y in ipairs({ 5.0, 6.7 }) do
			local sh = part({ Size = Vector3.new(w, 0.22, 0.9), CFrame = F(at, 0, y, 0), Color = Color3.fromRGB(100, 72, 48), Material = Enum.Material.Wood })
			main = main or sh
			for _, bx in ipairs({ -w / 2 + 0.4, w / 2 - 0.4 }) do
				part({ Size = Vector3.new(0.15, 0.6, 0.7), CFrame = F(at, bx, y - 0.4, 0.05), Color = IRON, Material = Enum.Material.Metal })
			end
			for i, x in ipairs({ -w * 0.36, -w * 0.12, w * 0.12, w * 0.36 }) do
				if row == 2 and i == 2 then -- the plaque
					local pq = part({ Size = Vector3.new(1.1, 0.8, 0.1), CFrame = F(at, x, y + 0.52, -0.2) * CFrame.Angles(math.rad(-8), 0, 0), Color = Color3.fromRGB(70, 45, 30), Material = Enum.Material.Wood })
					signGui(pq, "SKIP\nCHAMP", Color3.fromRGB(240, 196, 80))
				else
					cup(F(at, x, y + 0.11, 0), (row + i) % 2 == 0 and 0.8 or 0.65)
				end
			end
			-- a chain along the front of each shelf
			chain(F(at, -w / 2, y + 0.6, 0.55).Position, F(at, w / 2, y + 0.6, 0.55).Position, 0.3, 0.9)
		end
		-- the big X of chain across both shelves from four wall rings, a padlock where they cross
		local rings = { { -w / 2 - 0.2, 7.9 }, { w / 2 + 0.2, 7.9 }, { -w / 2 - 0.2, 4.4 }, { w / 2 + 0.2, 4.4 } }
		for _, r in ipairs(rings) do -- an iron ring on a bracket bolted to the wall
			part({ Size = Vector3.new(0.14, 0.14, 1.1), CFrame = F(at, r[1], r[2], 0.1), Color = IRON, Material = Enum.Material.Metal })
			part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 0.5, 0.5), CFrame = F(at, r[1], r[2], 0.68) * CFrame.Angles(0, math.rad(90), 0), Color = IRON, Material = Enum.Material.Metal })
		end
		chain(F(at, rings[1][1], rings[1][2], 0.75).Position, F(at, rings[4][1], rings[4][2], 0.75).Position, 0.15, 1.35)
		chain(F(at, rings[2][1], rings[2][2], 0.85).Position, F(at, rings[3][1], rings[3][2], 0.85).Position, 0.15, 1.35)
		padlock(F(at, 0, 6.05, 0.95), 1.4)
		return main :: BasePart
	end
	-- a framed painting hung on the first wall straight behind the actors (fix round: covers the blank white panel in the
	-- Cabin store model, F21 s28b/s28c): a ray from the set spot at `height` goes back (away from the camera) up to
	-- `reach` studs and the picture is hung flat on what it hits, facing out; no hit = nothing hung.
	-- { height (centre over the floor), width, tall, reach, fish = a fish plaque beside it }
	DRESSFN.wallart = function(at: CFrame, d: any): BasePart
		local h = d.height or 5
		local w, tall = d.width or 5, d.tall or 3.5
		local reach = d.reach or 14
		local from = (at * CFrame.new(0, h, 0)).Position
		local back = at:VectorToWorldSpace(Vector3.new(0, 0, 1)) -- behind the actors (the camera is on -Z)
		local skip = ignoreList()
		rayP.FilterDescendantsInstances = skip
		local r = workspace:Raycast(from, back * reach, rayP)
		for _ = 1, 6 do -- see through the store model's invisible boxes
			if not r or (r.Instance :: BasePart).Transparency < 0.95 then
				break
			end
			table.insert(skip, r.Instance)
			rayP.FilterDescendantsInstances = skip
			r = workspace:Raycast(from, back * reach, rayP)
		end
		if not r then -- no wall behind (a room that fell back to an outdoor set): hang nothing
			return part({ Size = Vector3.new(0.2, 0.2, 0.2), CFrame = CFrame.new(from), Transparency = 1, CanQuery = false })
		end
		local c: CFrame
		if math.abs(r.Normal.Y) < 0.4 then
			local n = Vector3.new(r.Normal.X, 0, r.Normal.Z).Unit
			c = CFrame.lookAt(r.Position + n * 0.06, r.Position + n * 2) -- -Z (Front) points out of the wall
		else
			c = CFrame.lookAt(from + back * (r.Distance - 0.1), from)
		end
		local function bit(sx: number, sy: number, x: number, y: number, out: number, color: Color3, mat: Enum.Material?): BasePart
			return part({ Size = Vector3.new(sx, sy, 0.08), CFrame = c * CFrame.new(x, y, -out), Color = color, Material = mat or Enum.Material.SmoothPlastic, CastShadow = false })
		end
		local frameC = Color3.fromRGB(92, 60, 36)
		bit(w + 0.3, tall + 0.3, 0, 0, 0.04, Color3.fromRGB(60, 40, 26), Enum.Material.Wood) -- backing
		-- the painting: sunset sky in bands, the sun on the horizon, a dark far shore, the lake with a stone's rings
		local sky = { Color3.fromRGB(255, 196, 120), Color3.fromRGB(250, 150, 95), Color3.fromRGB(225, 110, 105) }
		local skyH = tall * 0.55
		for i, col in ipairs(sky) do
			bit(w, skyH / 3, 0, tall / 2 - skyH / 6 - (i - 1) * skyH / 3, 0.1, col)
		end
		part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.06, tall * 0.28, tall * 0.28), CFrame = c * CFrame.new(w * 0.18, tall / 2 - skyH + 0.12, -0.15) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(255, 236, 140), Material = Enum.Material.SmoothPlastic, CastShadow = false })
		local shoreY = tall / 2 - skyH - tall * 0.05
		bit(w, tall * 0.1, 0, shoreY, 0.17, Color3.fromRGB(52, 78, 56))
		local lakeH = tall / 2 + shoreY - tall * 0.05
		local canvas = bit(w, lakeH, 0, -tall / 2 + lakeH / 2, 0.12, Color3.fromRGB(70, 130, 175))
		for i, k in ipairs({ 0.55, 0.38, 0.24 }) do -- three skip rings getting smaller into the distance
			local rx = -w * 0.3 + (i - 1) * w * 0.16
			local ry = -tall / 2 + lakeH * (0.3 + (i - 1) * 0.2)
			for _, sgn in ipairs({ -1, 1 }) do
				bit(k, 0.06, rx, ry + sgn * k * 0.18, 0.15, Color3.fromRGB(230, 242, 250))
			end
		end
		-- the frame: four chunky bars standing out from the wall
		for _, b in ipairs({ { w + 0.6, 0.3, 0, tall / 2 + 0.15 }, { w + 0.6, 0.3, 0, -tall / 2 - 0.15 }, { 0.3, tall, -w / 2 - 0.15, 0 }, { 0.3, tall, w / 2 + 0.15, 0 } }) do
			part({ Size = Vector3.new(b[1], b[2], 0.3), CFrame = c * CFrame.new(b[3], b[4], -0.15), Color = frameC, Material = Enum.Material.Wood })
		end
		if d.fish then -- a mounted fish on a little plank, right of the painting (screen side away from the lamp)
			local fx = -(w / 2 + 1.4)
			part({ Size = Vector3.new(1.9, 0.9, 0.12), CFrame = c * CFrame.new(fx, 0.2, -0.08), Color = Color3.fromRGB(120, 86, 56), Material = Enum.Material.Wood })
			blob(Vector3.new(1.4, 0.55, 0.25), c * CFrame.new(fx + 0.1, 0.2, -0.25), Color3.fromRGB(110, 150, 120))
			part({ Class = "WedgePart", Size = Vector3.new(0.1, 0.5, 0.35), CFrame = c * CFrame.new(fx - 0.75, 0.2, -0.25) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(95, 130, 100), CastShadow = false })
		end
		return canvas
	end
	-- a street lamp: dark post, a glass lantern head, warm light (lights the plaza at night)
	DRESSFN.lamp = function(at: CFrame, d: any): BasePart
		local h = d.height or 7.5
		local POST = Color3.fromRGB(38, 40, 44)
		part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 1.1, 1.1), CFrame = F(at, 0, 0.2, 0) * UPRIGHT, Color = POST, Material = Enum.Material.Metal })
		part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 0.32, 0.32), CFrame = F(at, 0, h / 2, 0) * UPRIGHT, Color = POST, Material = Enum.Material.Metal })
		local glass = part({ Size = Vector3.new(0.75, 0.95, 0.75), CFrame = F(at, 0, h + 0.5, 0), Color = Color3.fromRGB(255, 214, 140), Material = Enum.Material.SmoothPlastic, CastShadow = false })
		part({ Size = Vector3.new(1.05, 0.18, 1.05), CFrame = F(at, 0, h + 1.05, 0), Color = POST, Material = Enum.Material.Metal })
		part({ Class = "Part", Shape = Enum.PartType.Ball, Size = Vector3.new(0.3, 0.3, 0.3), CFrame = F(at, 0, h + 1.25, 0), Color = POST, Material = Enum.Material.Metal })
		light(glass, Color3.fromRGB(255, 208, 150), 0.55, 10) -- round 3 (F22 s06d/s45: skin blown white/pink)
		return glass
	end
	-- bunting: two poles and a sagging line of bright triangle flags (above head height, behind the actors)
	DRESSFN.bunting = function(at: CFrame, d: any): BasePart
		local w, h, sag = d.width or 12, d.height or 7.5, d.sag or 1.0
		local COLS = { Color3.fromRGB(235, 70, 60), Color3.fromRGB(255, 200, 50), Color3.fromRGB(70, 170, 235), Color3.fromRGB(110, 205, 90), Color3.fromRGB(245, 130, 190) }
		for _, px in ipairs({ -w / 2, w / 2 }) do
			part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h + 0.4, 0.3, 0.3), CFrame = F(at, px, (h + 0.4) / 2, 0) * UPRIGHT, Color = Color3.fromRGB(110, 80, 52), Material = Enum.Material.Wood })
		end
		local n = math.max(4, math.floor(w / 0.9))
		local first: BasePart? = nil
		for i = 0, n do
			local u = i / n
			local x, y = -w / 2 + u * w, h - sag * 4 * u * (1 - u)
			if i < n then -- the string to the next flag
				local u2 = (i + 1) / n
				local p0, p1 = F(at, x, y, 0).Position, F(at, -w / 2 + u2 * w, h - sag * 4 * u2 * (1 - u2), 0).Position
				part({ Size = Vector3.new(0.05, 0.05, (p1 - p0).Magnitude), CFrame = CFrame.lookAt((p0 + p1) / 2, p1), Color = Color3.fromRGB(240, 240, 235), Material = Enum.Material.SmoothPlastic, CastShadow = false })
			end
			if i > 0 and i < n then -- a triangle (two wedges) hanging under the string, point down
				local c = COLS[(i % #COLS) + 1]
				local base = F(at, x, y - 0.02, 0) * CFrame.Angles(0, math.rad(90), 0)
				local fw, fh = 0.36, 0.85
				local a = part({ Class = "WedgePart", Size = Vector3.new(0.05, fh, fw), CFrame = base * CFrame.new(0, -fh / 2, fw / 2) * CFrame.Angles(math.pi, 0, 0), Color = c, Material = Enum.Material.Fabric, CastShadow = false })
				part({ Class = "WedgePart", Size = Vector3.new(0.05, fh, fw), CFrame = base * CFrame.new(0, -fh / 2, -fw / 2) * CFrame.Angles(0, math.pi, 0) * CFrame.Angles(math.pi, 0, 0), Color = c, Material = Enum.Material.Fabric, CastShadow = false })
				first = first or a
			end
		end
		return first :: BasePart
	end
	-- a stack of wooden crates (one turned), a sack leaning on them
	DRESSFN.crates = function(at: CFrame, _d: any): BasePart
		local c = Color3.fromRGB(150, 112, 70)
		local main = part({ Size = Vector3.new(1.9, 1.9, 1.9), CFrame = F(at, 0, 0.95, 0), Color = c, Material = Enum.Material.WoodPlanks })
		part({ Size = Vector3.new(1.7, 1.7, 1.7), CFrame = F(at, 1.95, 0.85, 0.2) * CFrame.Angles(0, math.rad(12), 0), Color = Color3.fromRGB(138, 100, 62), Material = Enum.Material.WoodPlanks })
		part({ Size = Vector3.new(1.5, 1.5, 1.5), CFrame = F(at, 0.3, 2.65, 0) * CFrame.Angles(0, math.rad(-20), 0), Color = Color3.fromRGB(160, 122, 78), Material = Enum.Material.WoodPlanks })
		blob(Vector3.new(1.2, 1.5, 1.1), F(at, -1.25, 0.7, 0.5), Color3.fromRGB(196, 170, 120), Enum.Material.Fabric)
		return main
	end
	-- an apple cart: box on two wheels, a heap of red and green apples, the handles out to one side
	DRESSFN.cart = function(at: CFrame, _d: any): BasePart
		local box = part({ Size = Vector3.new(3.2, 1.1, 1.9), CFrame = F(at, 0, 1.55, 0), Color = Color3.fromRGB(150, 96, 56), Material = Enum.Material.WoodPlanks })
		for _, wz in ipairs({ -1.05, 1.05 }) do
			part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 1.6, 1.6), CFrame = F(at, 0.2, 0.8, wz) * CFrame.Angles(0, math.rad(90), 0), Color = Color3.fromRGB(90, 60, 38), Material = Enum.Material.Wood })
		end
		part({ Size = Vector3.new(0.3, 0.9, 0.3), CFrame = F(at, -1.3, 0.55, 0), Color = Color3.fromRGB(90, 60, 38), Material = Enum.Material.Wood })
		for _, hz in ipairs({ -0.7, 0.7 }) do
			part({ Size = Vector3.new(1.6, 0.16, 0.16), CFrame = F(at, 2.3, 1.3, hz) * CFrame.Angles(0, 0, math.rad(-12)), Color = Color3.fromRGB(110, 74, 46), Material = Enum.Material.Wood })
		end
		for i = 0, 17 do
			local ax, az = -1.25 + (i % 6) * 0.5, -0.55 + math.floor(i / 6) * 0.55
			local up = (i % 6 >= 1 and i % 6 <= 4 and math.floor(i / 6) == 1) and 0.3 or 0
			part({ Class = "Part", Shape = Enum.PartType.Ball, Size = Vector3.new(0.48, 0.48, 0.48), CFrame = F(at, ax, 2.25 + up, az), Color = (i % 5 == 2) and Color3.fromRGB(140, 200, 70) or Color3.fromRGB(205, 40, 40), Material = Enum.Material.SmoothPlastic })
		end
		-- a striped awning on two poles
		for _, px in ipairs({ -1.5, 1.5 }) do
			part({ Size = Vector3.new(0.15, 2.3, 0.15), CFrame = F(at, px, 3.25, -0.85), Color = Color3.fromRGB(110, 74, 46), Material = Enum.Material.Wood })
		end
		for i = 0, 5 do
			part({ Size = Vector3.new(0.6, 0.08, 2.3), CFrame = F(at, -1.5 + 0.3 + i * 0.6, 4.45, 0.15) * CFrame.Angles(math.rad(-14), 0, 0), Color = (i % 2 == 0) and Color3.fromRGB(225, 55, 55) or Color3.fromRGB(250, 245, 235), Material = Enum.Material.Fabric })
		end
		return box
	end
	-- a long wooden planter of bright flowers (low: fills a lower corner without covering anyone)
	DRESSFN.flowers = function(at: CFrame, d: any): BasePart
		local w = d.width or 3.2
		local box = part({ Size = Vector3.new(w, 0.8, 1.1), CFrame = F(at, 0, 0.4, 0), Color = Color3.fromRGB(130, 90, 58), Material = Enum.Material.WoodPlanks })
		part({ Size = Vector3.new(w - 0.2, 0.1, 0.9), CFrame = F(at, 0, 0.82, 0), Color = Color3.fromRGB(70, 50, 35), Material = Enum.Material.Ground })
		local COLS = { Color3.fromRGB(240, 80, 120), Color3.fromRGB(255, 210, 60), Color3.fromRGB(250, 250, 250), Color3.fromRGB(170, 100, 230), Color3.fromRGB(255, 140, 50) }
		local n = math.floor(w / 0.32)
		for i = 0, n - 1 do
			local x = -w / 2 + 0.2 + i * (w - 0.4) / math.max(n - 1, 1)
			local z = (i % 2 == 0) and -0.2 or 0.22
			local hgt = 1.05 + (i % 3) * 0.12
			blob(Vector3.new(0.5, 0.42, 0.5), F(at, x, hgt - 0.2, z), Color3.fromRGB(70, 140, 60), Enum.Material.Grass)
			part({ Class = "Part", Shape = Enum.PartType.Ball, Size = Vector3.new(0.3, 0.3, 0.3), CFrame = F(at, x, hgt, z), Color = COLS[(i % #COLS) + 1], Material = Enum.Material.SmoothPlastic, CastShadow = false })
		end
		return box
	end
	-- chalk hopscotch on the paving (flat: never blocks a lens), a chalk sun beside it
	DRESSFN.hopscotch = function(at: CFrame, _d: any): BasePart
		local CH = { Color3.fromRGB(255, 170, 200), Color3.fromRGB(160, 215, 255), Color3.fromRGB(255, 236, 140), Color3.fromRGB(180, 240, 170) }
		local rows = { { 0 }, { -0.75, 0.75 }, { 0 }, { -0.75, 0.75 }, { 0 }, { 0 } }
		local first: BasePart? = nil
		local num = 0
		for r, xs in ipairs(rows) do
			for _, x in ipairs(xs) do
				num += 1
				local sq = flat(F(at, x, 0, (r - 1) * 1.45), 1.35, 1.35, CH[(num % #CH) + 1])
				sq.Transparency = 0.15
				local g = Instance.new("SurfaceGui")
				g.Face = Enum.NormalId.Top
				g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
				g.PixelsPerStud = 60
				local l = Instance.new("TextLabel")
				l.BackgroundTransparency = 1
				l.Size = UDim2.fromScale(1, 1)
				l.Text = tostring(num)
				l.TextScaled = true
				l.Font = Enum.Font.FredokaOne
				l.TextColor3 = Color3.fromRGB(250, 250, 250)
				l.TextTransparency = 0.1
				l.Rotation = 180
				l.Parent = g
				g.Parent = sq
				first = first or sq
			end
		end
		local sun = part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.05, 1.3, 1.3), CFrame = F(at, -2.2, 0.03, -2.4) * UPRIGHT, Color = Color3.fromRGB(255, 220, 90), Material = Enum.Material.SmoothPlastic, CastShadow = false })
		sun.Transparency = 0.15
		for i = 0, 7 do
			local a = i * math.pi / 4
			local ray = flat(F(at, -2.2 + math.cos(a) * 1.05, 0, -2.4 + math.sin(a) * 1.05) * CFrame.Angles(0, a, 0), 0.6, 0.12, Color3.fromRGB(255, 220, 90))
			ray.Transparency = 0.15
		end
		return first :: BasePart
	end
	-- a sandcastle with towers and a little flag, a bucket and spade beside it
	DRESSFN.sandcastle = function(at: CFrame, _d: any): BasePart
		local SAND, WET = Color3.fromRGB(214, 186, 132), Color3.fromRGB(190, 160, 110)
		local keep = part({ Size = Vector3.new(1.8, 0.8, 1.8), CFrame = F(at, 0, 0.4, 0), Color = WET, Material = Enum.Material.Sand })
		part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.9, 0.9, 0.9), CFrame = F(at, 0, 1.25, 0) * UPRIGHT, Color = SAND, Material = Enum.Material.Sand })
		for _, c in ipairs({ { -0.9, -0.9 }, { 0.9, -0.9 }, { -0.9, 0.9 }, { 0.9, 0.9 } }) do
			part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.2, 0.7, 0.7), CFrame = F(at, c[1], 0.6, c[2]) * UPRIGHT, Color = SAND, Material = Enum.Material.Sand })
			part({ Size = Vector3.new(0.25, 0.22, 0.25), CFrame = F(at, c[1], 1.3, c[2]), Color = SAND, Material = Enum.Material.Sand })
		end
		part({ Size = Vector3.new(0.05, 1.0, 0.05), CFrame = F(at, 0, 2.15, 0), Color = Color3.fromRGB(120, 90, 60), Material = Enum.Material.Wood })
		part({ Size = Vector3.new(0.5, 0.32, 0.03), CFrame = F(at, 0.27, 2.45, 0), Color = Color3.fromRGB(235, 60, 60), Material = Enum.Material.Fabric })
		-- bucket (on its side) and spade
		part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 0.75, 0.75), CFrame = F(at, -1.9, 0.37, 0.6) * CFrame.Angles(0, math.rad(30), 0), Color = Color3.fromRGB(60, 150, 235), Material = Enum.Material.SmoothPlastic })
		part({ Size = Vector3.new(0.12, 0.08, 1.2), CFrame = F(at, -1.5, 0.06, 1.5) * CFrame.Angles(0, math.rad(40), 0), Color = Color3.fromRGB(250, 200, 40), Material = Enum.Material.SmoothPlastic })
		part({ Size = Vector3.new(0.45, 0.06, 0.45), CFrame = F(at, -1.85, 0.05, 1.9) * CFrame.Angles(0, math.rad(40), 0), Color = Color3.fromRGB(250, 200, 40), Material = Enum.Material.SmoothPlastic })
		return keep
	end
	-- a striped beach towel with flip-flops (flat)
	DRESSFN.towel = function(at: CFrame, _d: any): BasePart
		local first: BasePart? = nil
		for i = 0, 5 do
			local s = flat(F(at, 0, 0, -1.5 + 0.25 + i * 0.5), 1.8, 0.5, (i % 2 == 0) and Color3.fromRGB(240, 90, 90) or Color3.fromRGB(250, 245, 230), Enum.Material.Fabric)
			first = first or s
		end
		for _, fx in ipairs({ -0.25, 0.2 }) do
			part({ Size = Vector3.new(0.35, 0.08, 0.8), CFrame = F(at, 1.4 + fx, 0.05, 1.7) * CFrame.Angles(0, math.rad(15), 0), Color = Color3.fromRGB(60, 190, 200), Material = Enum.Material.SmoothPlastic })
		end
		return first :: BasePart
	end
	-- a striped beach umbrella (canopy well above head height)
	DRESSFN.umbrella = function(at: CFrame, d: any): BasePart
		local h, r = d.height or 6.6, d.radius or 2.3
		part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h + 0.3, 0.15, 0.15), CFrame = F(at, 0, (h + 0.3) / 2, 0) * UPRIGHT, Color = Color3.fromRGB(240, 240, 235), Material = Enum.Material.SmoothPlastic })
		local top: BasePart? = nil
		for i = 0, 11 do
			local a = i * math.pi / 6
			local slat = part({ Size = Vector3.new(r, 0.08, r * 0.55), CFrame = F(at, 0, h, 0) * CFrame.Angles(0, a, 0) * CFrame.new(r / 2, 0, 0) * CFrame.Angles(0, 0, math.rad(-16)), Color = (i % 2 == 0) and Color3.fromRGB(240, 70, 70) or Color3.fromRGB(250, 248, 240), Material = Enum.Material.Fabric })
			top = top or slat
		end
		return top :: BasePart
	end
	-- a weathered driftwood log lying along the set's x
	DRESSFN.log = function(at: CFrame, d: any): BasePart
		local main = part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(d.length or 3.2, 0.7, 0.7), CFrame = F(at, 0, 0.3, 0) * CFrame.Angles(0, math.rad(8), math.rad(3)), Color = Color3.fromRGB(150, 132, 112), Material = Enum.Material.Wood })
		part({ Size = Vector3.new(0.9, 0.18, 0.18), CFrame = F(at, 0.6, 0.55, 0.3) * CFrame.Angles(0, math.rad(-40), math.rad(25)), Color = Color3.fromRGB(140, 122, 104), Material = Enum.Material.Wood })
		return main
	end
	-- shells and starfish scattered on the sand (flat)
	DRESSFN.shells = function(at: CFrame, d: any): BasePart
		local r = d.radius or 3.5
		local first: BasePart? = nil
		for i = 1, 16 do
			local a, rr = i * 2.39, r * math.sqrt(i / 16)
			local x, z = math.cos(a) * rr, math.sin(a) * rr
			if i % 4 == 0 then -- a starfish: five flat arms
				for k = 0, 4 do
					flat(F(at, x, 0, z) * CFrame.Angles(0, k * math.pi * 2 / 5, 0) * CFrame.new(0.17, 0, 0), 0.36, 0.13, Color3.fromRGB(245, 120, 70))
				end
			else
				local sc = 0.22 + (i % 3) * 0.06
				local sh = blob(Vector3.new(sc * 1.3, sc * 0.6, sc), F(at, x, sc * 0.2, z) * CFrame.Angles(0, a, 0), (i % 3 == 0) and Color3.fromRGB(250, 205, 200) or Color3.fromRGB(245, 238, 222))
				first = first or sh
			end
		end
		return first :: BasePart
	end
	-- a clump of reeds and cattails at the water's edge
	DRESSFN.reeds = function(at: CFrame, _d: any): BasePart
		local first: BasePart? = nil
		for i = 1, 11 do
			local a, rr = i * 2.1, 0.15 + (i % 4) * 0.16
			local h = 1.6 + (i % 5) * 0.32
			local lean = CFrame.Angles(math.rad((i % 3 - 1) * 7), 0, math.rad((i % 4 - 1.5) * 5))
			local base = F(at, math.cos(a) * rr, 0, math.sin(a) * rr) * lean
			local st = part({ Size = Vector3.new(0.08, h, 0.08), CFrame = base * CFrame.new(0, h / 2, 0), Color = Color3.fromRGB(96, 140, 62), Material = Enum.Material.Grass, CastShadow = false })
			if i % 3 == 0 then
				part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.45, 0.16, 0.16), CFrame = base * CFrame.new(0, h - 0.3, 0) * UPRIGHT, Color = Color3.fromRGB(100, 66, 40), Material = Enum.Material.Fabric })
			end
			first = first or st
		end
		return first :: BasePart
	end
	-- a family of ducks floating (white mum, yellow ducklings in a line behind)
	DRESSFN.ducks = function(at: CFrame, d: any): BasePart
		local main: BasePart? = nil
		for i = 0, (d.n or 3) - 1 do
			local k = i == 0 and 1 or 0.6
			local base = F(at, i * 0.9, 0, i * 0.55) * CFrame.Angles(0, math.rad(d.heading or 30), 0)
			local col = i == 0 and Color3.fromRGB(248, 248, 244) or Color3.fromRGB(255, 214, 60)
			local body = blob(Vector3.new(0.75, 0.55, 1.05) * k, base * CFrame.new(0, 0.18 * k, 0), col)
			part({ Class = "Part", Shape = Enum.PartType.Ball, Size = Vector3.new(0.45, 0.45, 0.45) * k, CFrame = base * CFrame.new(0, 0.58 * k, -0.38 * k), Color = col, Material = Enum.Material.SmoothPlastic })
			part({ Size = Vector3.new(0.2, 0.08, 0.22) * k, CFrame = base * CFrame.new(0, 0.55 * k, -0.66 * k), Color = Color3.fromRGB(250, 150, 40), Material = Enum.Material.SmoothPlastic })
			main = main or body
		end
		return main :: BasePart
	end
	-- lily pads (flat green discs, a pink flower on one)
	DRESSFN.lilypads = function(at: CFrame, _d: any): BasePart
		local first: BasePart? = nil
		for i = 0, 5 do
			local a, rr = i * 2.4, 0.4 + i * 0.35
			local sz = 0.8 + (i % 3) * 0.3
			local pad = part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.06, sz, sz), CFrame = F(at, math.cos(a) * rr, 0.05, math.sin(a) * rr) * UPRIGHT, Color = Color3.fromRGB(70, 150, 70), Material = Enum.Material.SmoothPlastic, CastShadow = false })
			first = first or pad
		end
		blob(Vector3.new(0.4, 0.3, 0.4), F(at, 0.4, 0.2, 0), Color3.fromRGB(250, 160, 200))
		return first :: BasePart
	end
	-- a red and white buoy bobbing on the water
	DRESSFN.buoy = function(at: CFrame, _d: any): BasePart
		local b = part({ Class = "Part", Shape = Enum.PartType.Ball, Size = Vector3.new(1.2, 1.2, 1.2), CFrame = F(at, 0, 0.2, 0), Color = Color3.fromRGB(225, 50, 45), Material = Enum.Material.SmoothPlastic })
		part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 1.25, 1.25), CFrame = F(at, 0, 0.35, 0) * UPRIGHT, Color = Color3.fromRGB(250, 250, 250), Material = Enum.Material.SmoothPlastic })
		part({ Size = Vector3.new(0.12, 1.3, 0.12), CFrame = F(at, 0, 1.3, 0), Color = Color3.fromRGB(60, 60, 64), Material = Enum.Material.Metal })
		return b
	end
	-- fishing gear on the planks: a bucket, a tackle box, a coil of rope (all low)
	DRESSFN.dockgear = function(at: CFrame, _d: any): BasePart
		local bucket = part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.9, 0.85, 0.85), CFrame = F(at, 0, 0.45, 0) * UPRIGHT, Color = Color3.fromRGB(140, 150, 160), Material = Enum.Material.Metal })
		part({ Size = Vector3.new(1.0, 0.5, 0.6), CFrame = F(at, 0.1, 0.25, 1.0) * CFrame.Angles(0, math.rad(20), 0), Color = Color3.fromRGB(40, 120, 70), Material = Enum.Material.SmoothPlastic })
		for i = 0, 9 do
			local a = i * math.pi / 5
			part({ Size = Vector3.new(0.18, 0.16, 0.45), CFrame = F(at, -0.2 + math.cos(a) * 0.5, 0.09, -1.0 + math.sin(a) * 0.5) * CFrame.Angles(0, -a, 0), Color = Color3.fromRGB(200, 170, 120), Material = Enum.Material.Fabric })
		end
		return bucket
	end
end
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
	elseif DRESSFN[d.kind] then
		DRESS[name] = DRESSFN[d.kind](at, d)
	else
		warn("[Reel] unknown dressing kind: " .. tostring(d.kind))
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

