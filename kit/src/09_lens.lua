
-- ============================================================ lens line check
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
	if h.Transparency > 0.5 or h.LocalTransparencyModifier > 0.5 or h.Material == Enum.Material.Glass then
		return true
	end
	return h.Material == Enum.Material.Grass or h.Material == Enum.Material.LeafyGrass
end
