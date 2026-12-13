-- KitCast  (Script)  -- NOT part of the game: kit, never synced by Rojo.
-- Builds the reel cast for ReelKit (Dec 12): OUR characters as classic R6 player avatars, the body the top story
-- reels use. Clothes, face and hair come from the game's own NPC art (ServerStorage.NPCModels/<id>: Shirt, Pants,
-- face decal, rigid accessories) or from NpcDress.Art + free Roblox catalog hair; skin is the reels' pale peach.
-- Nothing is bought or uploaded: CreateHumanoidModelFromDescription only reads public catalog items.
-- Output: ReplicatedStorage.ReelCast/<name>. Lane: put it in ServerScriptService with ReelKit, Play, delete after.
-- DO NOT SAVE.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local SKIN = Color3.fromRGB(238, 190, 152) -- reference reels' warm peach (234,196,164 washed to white under our sun)
local SKIN_OLD = Color3.fromRGB(226, 186, 156)

-- art ids for the people without a Studio rig (copied from src/ServerScriptService/NpcDress.lua, Dec 12)
local ART = {
	Wyn = { shirt = 135423932789790, pants = 107869419261901, face = 77273865086563 },
	Hazel = { shirt = 78047825640546, pants = 102900643075503, face = 118103776510412 },
}
-- free Roblox-made catalog items (price 0, checked Dec 11-12)
local HAIR = {
	charmer = "376548738", -- Brown Charmer Hair
	spiked = "376524487", -- Blonde Spiked Hair
	pal = "63690008", -- Pal Hair
	brown = "62234425", -- Brown Hair
	beanie = "1103003368", -- Orange Beanie with Black Hair
	red = "2956239660", -- Belle Of Belfast Long Red Hair
	blue = "451221329", -- True Blue Hair
	blonde = "376526888", -- Straight Blonde Hair
	updo = "451220849", -- Lavender Updo
	pony = "376527350",
	braidBlack = "7193454569",
}
local SHIRT = { moto = 144076358, denimHoodie = 398633584, plaid = 398635081, jersey = 382538059, teal = 382537702, guitar = 382538295, starburst = 398634295, purpleTeal = 4047886060, pizza = 382537085 }
local PANTS = { greenJeans = 144076760, youJeans = 398634487, blackWhite = 398633812, skater = 398635338, shorts = 382537806, blackSneak = 382538503, black = 382537569 }

-- name = { from = NPCModels id (copy its clothes/face/accessories), art = ART key, hair = HAIR (replaces the
-- rig's hair), keepAcc = keep the rig's accessories, shirt/pants = catalog ids, skin }
local CAST = {
	{ "Gus", from = "Gus", keepAcc = true, skin = SKIN_OLD }, -- Old Gus as players see him
	{ "YoungGus", from = "Gus", hair = HAIR.charmer }, -- same clothes, young hair, no cap
	{ "YoungWyn", art = "Wyn", hair = HAIR.beanie },
	{ "Mayor", from = "Puddle", keepAcc = true },
	{ "Bea", from = "Bea", keepAcc = true },
	{ "Finn", from = "Finn", keepAcc = true },
	{ "Narrator", shirt = SHIRT.denimHoodie, pants = PANTS.skater, hair = HAIR.spiked }, -- the new kid ("I")
	{ "Kid1", shirt = SHIRT.pizza, pants = PANTS.shorts, hair = HAIR.pal },
	{ "Kid2", shirt = SHIRT.starburst, pants = PANTS.youJeans, hair = HAIR.red },
	{ "Crowd1", shirt = SHIRT.plaid, pants = PANTS.black, hair = HAIR.updo }, -- braidBlack does not load on R6
	{ "Crowd2", shirt = SHIRT.jersey, pants = PANTS.youJeans, hair = HAIR.pal }, -- Brown Hair 62234425 texture 81504106 is gone
	{ "Crowd3", shirt = SHIRT.teal, pants = PANTS.blackSneak, hair = HAIR.pony },
	{ "Crowd4", shirt = SHIRT.guitar, pants = PANTS.blackWhite, hair = HAIR.charmer },
	{ "Crowd5", shirt = SHIRT.purpleTeal, pants = PANTS.greenJeans, hair = HAIR.blue },
	{ "Crowd6", shirt = SHIRT.moto, pants = PANTS.black, hair = HAIR.blonde },
}

local npcModels = ServerStorage:FindFirstChild("NPCModels")

local function build(c: any): Model?
	local d = Instance.new("HumanoidDescription")
	d.Shirt = c.shirt or 0
	d.Pants = c.pants or 0
	d.HairAccessory = c.hair or ""
	local skin = c.skin or SKIN
	for _, k in ipairs({ "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor" }) do
		(d :: any)[k] = skin
	end
	local ok, m = pcall(function()
		return Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R6)
	end)
	if not ok or not m then
		warn("[KitCast] " .. c[1] .. " failed: " .. tostring(m))
		return nil
	end
	local rig = m :: Model
	local hum = rig:FindFirstChildOfClass("Humanoid") :: Humanoid
	local head = rig:FindFirstChild("Head") :: BasePart
	local src = c.from and npcModels and npcModels:FindFirstChild(c.from)
	if c.from and not src then
		warn("[KitCast] no ServerStorage.NPCModels." .. c.from .. " for " .. c[1])
	end
	if src then
		for _, x in ipairs(src:GetDescendants()) do
			if x:IsA("Shirt") or x:IsA("Pants") then
				local old = rig:FindFirstChildOfClass(x.ClassName)
				if old then
					old:Destroy()
				end
				x:Clone().Parent = rig
			elseif x:IsA("Decal") and x.Parent and x.Parent.Name == "Head" and string.lower(x.Name) == "face" then
				for _, dd in ipairs(head:GetChildren()) do
					if dd:IsA("Decal") then
						dd:Destroy()
					end
				end
				x:Clone().Parent = head
			elseif x:IsA("Accessory") and c.keepAcc then
				local a = x:Clone()
				for _, p in ipairs(a:GetDescendants()) do
					if p:IsA("BasePart") then
						p.Anchored = false
						p.CanCollide = false
					end
				end
				hum:AddAccessory(a) -- seats it by its attachment (HairAttachment / HatAttachment), no free floating
			end
		end
	end
	local art = c.art and ART[c.art]
	if art then
		local s = Instance.new("Shirt")
		s.ShirtTemplate = "rbxassetid://" .. art.shirt
		s.Parent = rig
		local p = Instance.new("Pants")
		p.PantsTemplate = "rbxassetid://" .. art.pants
		p.Parent = rig
		for _, dd in ipairs(head:GetChildren()) do
			if dd:IsA("Decal") then
				dd:Destroy()
			end
		end
		local f = Instance.new("Decal")
		f.Name = "face"
		f.Texture = "rbxassetid://" .. art.face
		f.Transparency = 0
		f.Parent = head
	end
	-- count what we asked for against what arrived (R6 silently drops layered and some newer items)
	local acc = 0
	for _, a in ipairs(rig:GetChildren()) do
		if a:IsA("Accessory") then
			acc += 1
			local h = a:FindFirstChild("Handle") :: BasePart?
			if h then
				h.CanCollide = false
				h.CanQuery = false -- hair never blocks the lens check or the clip gate
			end
		end
	end
	if c.hair and c.hair ~= "" and acc == 0 then
		warn("[KitCast] " .. c[1] .. ": hair " .. c.hair .. " did not load on R6")
	end
	rig.Name = c[1]
	local hrp = rig:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hrp then
		hrp.Anchored = true
	end
	return rig
end

local folder = Instance.new("Folder")
folder.Name = "ReelCastBuilding"
local made = 0
for _, c in ipairs(CAST) do
	local r = build(c)
	if r then
		r.Parent = folder
		made += 1
	end
end
folder.Name = "ReelCast"
folder.Parent = ReplicatedStorage
print("[KitCast] ready", made, "of", #CAST)
