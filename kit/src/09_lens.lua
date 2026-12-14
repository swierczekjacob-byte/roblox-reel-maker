
-- ============================================================ lens line check
-- is a part see-through for the lens gates? Camera pass 2 (F27 s05 s19 s43): the game hides its rooms from outdoor
-- lenses with LocalTransparencyModifier (only drawn while the lens is near), so while the solver checked the first room
-- shot after an outdoor one every wall and bed read as see-through and the lens was put behind them. Parts in
-- workspace.ReelInteriors count as solid whatever their LocalTransparencyModifier.
local function seeThru(h: Instance): boolean
	if not h:IsA("BasePart") then
		return false
	end
	if h.Transparency > 0.5 then
		return true
	end
	if h.LocalTransparencyModifier > 0.5 then
		local rooms = workspace:FindFirstChild("ReelInteriors")
		return not (rooms and h:IsDescendantOf(rooms))
	end
	return false
end
local lensP = RaycastParams.new()
lensP.FilterType = Enum.RaycastFilterType.Exclude
lensP.IgnoreWater = true
-- is the lens's line to the subject clear (walls, houses, hills; leaves and glass don't count)?
local function clearLine(from: Vector3, to: Vector3, allow: { Instance }): boolean
	local ex = ignoreList()
	for _, x in ipairs(allow) do
		table.insert(ex, x)
	end
	lensP.FilterDescendantsInstances = ex
	local r = workspace:Raycast(to, from - to, lensP)
	if not r then
		return true
	end
	local h = r.Instance
	if h:IsA("Terrain") then
		return false
	end
	if seeThru(h) or h.Material == Enum.Material.Glass then
		return true
	end
	return h.Material == Enum.Material.Grass or h.Material == Enum.Material.LeafyGrass
end
