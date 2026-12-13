-- recon.lua: run with the Studio MCP execute_luau (Edit mode) AFTER inserting the store models for a reel's sets.
-- The lane inserts each model, renames it to its set name and parents it to ReplicatedStorage.ReelSets first.
-- 1. Deletes every script inside them (store models are untrusted) and lists what it deleted.
-- 2. Prints one compact JSON line per model ("[Recon] {...}"): bounding box, how far the pivot sits above the box
--    bottom, part/mesh counts, and its 40 biggest children with their offset from the pivot, so the cloud thread can
--    place actors on its floors without seeing it.
-- Never save the place after this.
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local folder = RS:FindFirstChild("ReelSets")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "ReelSets"
	folder.Parent = RS
end
local function r1(n: number): number
	return math.floor(n * 10 + 0.5) / 10
end
local function v3(v: Vector3): { number }
	return { r1(v.X), r1(v.Y), r1(v.Z) }
end
local function boxOf(inst: Instance): (CFrame?, Vector3?)
	if inst:IsA("Model") then
		return inst:GetBoundingBox()
	elseif inst:IsA("BasePart") then
		return inst.CFrame, inst.Size
	end
	return nil, nil
end
local out = {}
for _, m in ipairs(folder:GetChildren()) do
	local scripts = {}
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("LuaSourceContainer") then
			table.insert(scripts, d:GetFullName():sub(#folder:GetFullName() + 2) .. " (" .. d.ClassName .. ")")
			d:Destroy()
		end
	end
	local nParts, nMesh, nLights = 0, 0, 0
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			nParts += 1
			if d:IsA("MeshPart") or d:FindFirstChildWhichIsA("SpecialMesh") then
				nMesh += 1
			end
		elseif d:IsA("Light") then
			nLights += 1
		end
	end
	local cf, size = boxOf(m)
	local pivot = m:IsA("Model") and m:GetPivot() or (m:IsA("BasePart") and m.CFrame or CFrame.new())
	local kids = {}
	for _, c in ipairs(m:GetChildren()) do
		local ccf, csz = boxOf(c)
		if ccf and csz then
			table.insert(kids, { n = c.Name, c = c.ClassName, size = v3(csz), at = v3(pivot:PointToObjectSpace(ccf.Position)), vol = csz.X * csz.Y * csz.Z })
		end
	end
	table.sort(kids, function(a, b)
		return a.vol > b.vol
	end)
	local top = {}
	for i = 1, math.min(40, #kids) do
		kids[i].vol = nil
		top[i] = kids[i]
	end
	local rec = {
		name = m.Name, class = m.ClassName, parts = nParts, meshes = nMesh, lights = nLights,
		size = size and v3(size) or nil,
		center = cf and v3(pivot:PointToObjectSpace(cf.Position)) or nil,
		pivotAboveBottom = (cf and size) and r1(pivot.Position.Y - (cf.Position.Y - size.Y / 2)) or nil,
		scriptsDeleted = scripts, children = #m:GetChildren(), top = top,
	}
	print("[Recon] " .. HttpService:JSONEncode(rec))
	table.insert(out, m.Name)
end
print("[Recon] done", #out, table.concat(out, ", "))
