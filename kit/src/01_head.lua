-- ReelKit  (LocalScript)  -- NOT part of the game: kit, never synced by Rojo.
-- The reel kit's shot runner (Dec 12, Jacob: "a direct rip of that guys style", @stickman.deadzone). Plays a part's
-- shot list (ModuleScript ReplicatedStorage.ReelShots = games/skip-a-rock/parts/<part>.lua) in our own Pond with the
-- R6 cast from KitCast (ReplicatedStorage.ReelCast). Every frame is frame(t): actors, poses, faces, props and the
-- camera all come from the shot list and the time, nothing is carried between frames, so a re-take is identical.
-- Gates before every shot (logged "[Reel] gate ..."): feet on the ground (never in water), no body inside another
-- body or a wall, lens not inside or behind anything. Everything is local to this client.
-- Lane: local copy of the place, DO NOT SAVE. KitCast Script in ServerScriptService, ReelShots ModuleScript in
-- ReplicatedStorage, this LocalScript in StarterPlayer.StarterPlayerScripts with attribute Segment (number, 1..N).
-- Play; start the capture at "[Reel] READY"; stop at "[Reel] CUT". Delete all three after.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
-- our own camera: the game's scripts keep writing to the camera they captured at join (the Intro cutscene drove it
-- from a RenderStepped connection for the first seconds of every take), so the reel renders through a fresh one
local cam = Instance.new("Camera")
cam.Name = "ReelCamera"
cam.CameraType = Enum.CameraType.Scriptable
cam.Parent = workspace
workspace.CurrentCamera = cam
local SEGMENT: number = script:GetAttribute("Segment") or 1
local MODE: string = script:GetAttribute("Mode") or "film" -- "film" or "stills" (each shot held STILL_HOLD s at its middle)
local SEG_MAX = 24.5 -- the Studio MCP video capture stops at 30 s: 1 s READY wait + LEAD_IN + segment must fit
local LEAD_IN = 4.5 -- the MCP capture call takes 2-3.5 s to start after READY
local STILL_HOLD = 1.0 -- stills mode: seconds per shot (1 s lead-in + 23 cast-sheet stills + 1 s tail fits one 30 s capture)

local function log(...: any)
	print("[Reel]", ...)
end


-- ============================================================ hide the game (HUD, boards, prompts, pickups)
local pg = player:WaitForChild("PlayerGui")
local function hideGui(g: Instance)
	if g:IsA("ScreenGui") and string.sub(g.Name, 1, 4) ~= "Reel" then
		g.Enabled = false
	end
end
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
end)
local HIDE_WORDS = {
	"board", "leader", "sign", "duel", "pennant", "marker", "flag", "spot", "zone", "golf", "fair", "booth",
	"prize", "goldenpebble", "clientpebbles", "clientletters", "clientpets", "nametag", "arrow", "notch",
	"guide", "goin", "week", "streak", "ghost", "trigger", "hitbox",
}
local KEEP_WORDS = { "boardwalk", "dock", "fairy", "reel" }
local function gameplayName(s: string): boolean
	s = string.lower(s)
	for _, w in ipairs(KEEP_WORDS) do
		if string.find(s, w, 1, true) then
			return false
		end
	end
	for _, w in ipairs(HIDE_WORDS) do
		if string.find(s, w, 1, true) then
			return true
		end
	end
	return false
end
local function isGameplay(d: Instance): boolean
	local a: Instance? = d
	local n = 0
	while a and a ~= workspace and n < 6 do
		if a.Name ~= "Map" and gameplayName(a.Name) then
			return true
		end
		a = a.Parent
		n += 1
	end
	return false
end
local ours: { [Instance]: boolean } = {}
local set = Instance.new("Folder")
set.Name = "ReelSet"
local function mine(d: Instance): boolean
	return d:IsDescendantOf(set) or ours[d] == true
end
local function hideWorld(d: Instance)
	if mine(d) then
		return
	end
	if d:IsA("BillboardGui") or d:IsA("SurfaceGui") or d:IsA("ProximityPrompt") or d:IsA("Beam") or d:IsA("Highlight") then
		pcall(function()
			(d :: any).Enabled = false
		end)
	elseif d:IsA("BasePart") then
		local tr = d.Transparency
		local gp = isGameplay(d)
		if gp or (tr > 0.25 and tr < 0.97 and not d:IsA("Terrain") and d.Material ~= Enum.Material.Glass) then
			d.LocalTransparencyModifier = 1
			d.CastShadow = false
			if gp or d.Material == Enum.Material.ForceField or d.Material == Enum.Material.Neon then
				task.defer(function()
					d.Parent = nil
				end)
			end
		end
	elseif d:IsA("ParticleEmitter") then
		d.Enabled = false
	end
end

local fade = Instance.new("ScreenGui")
fade.Name = "ReelFade"
fade.IgnoreGuiInset = true
fade.DisplayOrder = 100
local black = Instance.new("Frame")
black.Size = UDim2.fromScale(1, 1)
black.BackgroundColor3 = Color3.new(0, 0, 0)
black.Parent = fade
fade.Parent = pg

