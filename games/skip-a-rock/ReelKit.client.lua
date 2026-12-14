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

-- ============================================================ faces (drawn by us on a card in front of the head)
-- 28 faces + "blink"; any face can talk (the mouth opens and closes while the actor talks).
-- Look (Dec 13, matched to the reference reels): thin ink "meme" faces. Big round white eyes with a thin outline,
-- a heavier upper lid and small plain pupils; thin brows; small line mouths; open mouths are dark red with a top
-- row of teeth. Extras only where the reference uses them: blue tear streams, a sweat drop, cheek blush.
-- Rules learned the hard way: a UIStroke sits OUTSIDE its frame and is clipped by ClipsDescendants, so every
-- clipped ring is inset by its stroke; clipping is ignored under rotation, so nothing clipped is ever rotated.
local FACES = {
	"neutral", "happy", "grin", "laugh", "joy", "shock", "gasp", "scared", "worried", "sad", "cry", "angry", "yell",
	"smug", "sly", "wink", "determined", "oops", "embarrassed", "love", "sleepy", "bored", "confused", "suspicious",
	"proud", "dizzy", "lookup", "talk",
}
local FACE = { guis = {} :: { [Model]: any }, decals = {} :: { [string]: number } }
do
	local INK = Color3.fromRGB(22, 18, 18)
	local WHITE = Color3.new(1, 1, 1)
	local SCLERA = Color3.fromRGB(228, 228, 226) -- the reference's tired eyes are a soft grey-white
	local BLUSH = Color3.fromRGB(255, 140, 150)
	local TEAR = Color3.fromRGB(120, 195, 255)
	local RED = Color3.fromRGB(225, 50, 65)
	local MOUTH = Color3.fromRGB(110, 24, 34)
	local TONGUE = Color3.fromRGB(230, 100, 115)
	local LINE = 2.5 -- outline px on the 200 canvas (about 1.4% of the face, like the reference)
	local EY = 0.43 -- eye row
	local MY = 0.72 -- mouth row
	local LX, RX = 0.285, 0.715 -- eye centres

	local function box(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, round: number?, rot: number?): Frame
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(x, y)
		f.Size = UDim2.fromScale(w, h)
		f.BackgroundColor3 = color
		f.BorderSizePixel = 0
		f.Rotation = rot or 0
		if round then
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(round, 0)
			c.Parent = f
		end
		f.Parent = parent
		return f
	end
	local function outline(fr: Frame, t: number)
		local st = Instance.new("UIStroke")
		st.Thickness = t
		st.Color = INK
		st.Parent = fr
	end
	-- an empty clipping window centred on (x, y)
	local function window(parent: Instance, x: number, y: number, w: number, h: number): Frame
		local c = Instance.new("Frame")
		c.AnchorPoint = Vector2.new(0.5, 0.5)
		c.Position = UDim2.fromScale(x, y)
		c.Size = UDim2.fromScale(w, h)
		c.BackgroundTransparency = 1
		c.BorderSizePixel = 0
		c.ClipsDescendants = true
		c.Parent = parent
		return c
	end
	-- a curved line: part of an ellipse ring (w x h), the bottom `part` of it (cup, down = true) or the top (cap).
	-- (x, y) is the centre of the visible strip. The ring is inset by its stroke so the clip never eats the line.
	local function arc(parent: Instance, x: number, y: number, w: number, h: number, down: boolean, thick: number, part: number?)
		local p = part or 0.5
		local clip = window(parent, x, y, w, h * p)
		local ring = Instance.new("Frame")
		ring.BackgroundTransparency = 1
		ring.BorderSizePixel = 0
		ring.Size = UDim2.new(1, -2 * thick, 1 / p, -2 * thick)
		ring.Position = down and UDim2.new(0, thick, 1 - 1 / p, thick) or UDim2.new(0, thick, 0, thick)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = ring
		outline(ring, thick)
		ring.Parent = clip
	end
	-- a curve cut from a circle of diameter d (the face card is square, so scale d is round): `part` of its height
	local function curve(parent: Instance, x: number, y: number, d: number, part: number, down: boolean, thick: number)
		arc(parent, x, y, d, d, down, thick, part)
	end
	local function bar(parent: Instance, x: number, y: number, w: number, t: number, rot: number?): Frame
		return box(parent, x, y, w, t, INK, 1, rot)
	end
	local function drop(parent: Instance, x: number, y: number, s: number) -- sweat drop: a ball with a point on top
		local tip = box(parent, x, y - s * 0.42, s * 0.62, s * 0.62, TEAR, 0.15, 45)
		outline(tip, 1.5)
		local ball = box(parent, x, y, s, s * 1.0, TEAR, 1)
		outline(ball, 1.5)
		box(parent, x, y - s * 0.32, s * 0.56, s * 0.5, TEAR, 1) -- hides the tip's lower outline
		box(parent, x - s * 0.18, y - s * 0.05, s * 0.22, s * 0.3, WHITE, 1)
	end
	local function tears(parent: Instance, y0: number)
		for _, x in ipairs({ LX, RX }) do
			local t = box(parent, x - (x < 0.5 and 0.05 or -0.05), y0 + 0.15, 0.045, 0.24, TEAR, 1)
			outline(t, 1)
		end
	end
	local function blush(parent: Instance)
		box(parent, 0.2, 0.59, 0.13, 0.06, BLUSH, 1)
		box(parent, 0.8, 0.59, 0.13, 0.06, BLUSH, 1)
	end

	-- ---------------------------------------------------------------- eyes
	-- sclera (w x h) in a window that shows rows top..bot of it (0..1 from the top), plus the upper lid
	local function lidEye(f: Instance, x: number, w: number, h: number, top: number, bot: number, color: Color3)
		local wh = bot - top
		local cy = EY - h * 0.5 + h * (top + bot) * 0.5
		local win = window(f, x, cy, w + 0.04, h * wh)
		local sc = Instance.new("Frame")
		sc.AnchorPoint = Vector2.new(0.5, 0)
		sc.BackgroundColor3 = color
		sc.BorderSizePixel = 0
		sc.Size = UDim2.new(w / (w + 0.04), -2 * LINE, 1 / wh, -2 * LINE)
		sc.Position = UDim2.new(0.5, 0, -top / wh, LINE)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = sc
		outline(sc, LINE)
		sc.Parent = win
		return cy - h * wh * 0.5, win
	end
	local function pupil(f: Instance, x: number, y: number, s: number)
		box(f, x, y, s, s * 1.12, INK, 1)
	end
	-- side: -1 left eye, 1 right eye (lids and lashes mirror)
	local function eye(f: Instance, x: number, side: number, kind: string, dx: number?, dy: number?)
		local ox, oy = dx or 0, dy or 0
		if kind == "wide" then -- shocked: big whites, small pupils, a thin lid line
			local sc = box(f, x, EY, 0.268, 0.317, WHITE, 1)
			outline(sc, LINE)
			arc(f, x, EY - 0.104, 0.287, 0.336, false, 3.5, 0.35)
			pupil(f, x + ox, EY + 0.012 + oy, 0.073)
		elseif kind == "tiny" then -- the meme shock: ringed whites, pin pupils
			local sc = box(f, x, EY, 0.268, 0.317, WHITE, 1)
			outline(sc, LINE)
			local ring = box(f, x, EY, 0.183, 0.22, WHITE, 1)
			outline(ring, 1.5)
			pupil(f, x + ox, EY + oy, 0.061)
			curve(f, x, EY - 0.201, 0.317, 0.14, false, 2) -- wrinkle above the eye
		elseif kind == "chill" then -- the reference's unimpressed eye: grey-white, flat heavy lid, pupil low
			local top = lidEye(f, x, 0.293, 0.268, 0.32, 1, SCLERA)
			bar(f, x, top, 0.342, 0.045)
			pupil(f, x + ox, EY + 0.067 + oy, 0.073)
		elseif kind == "half" then -- smug / sly: lid down to the middle
			local top = lidEye(f, x, 0.256, 0.232, 0.45, 1, SCLERA)
			bar(f, x, top, 0.305, 0.04)
			pupil(f, x + ox, EY + 0.067 + oy, 0.067)
		elseif kind == "droop" then -- sad: lid slopes down to the outside
			local top = lidEye(f, x, 0.244, 0.256, 0.3, 1, WHITE)
			bar(f, x, top + 0.005, 0.293, 0.035, side * 12)
			pupil(f, x + ox, EY + 0.049 + oy, 0.079)
		elseif kind == "mad" then -- angry: lid slopes down to the nose
			local top = lidEye(f, x, 0.256, 0.244, 0.36, 1, WHITE)
			bar(f, x, top + 0.005, 0.305, 0.04, -side * 16)
			pupil(f, x + ox, EY + 0.049 + oy, 0.073)
		elseif kind == "bruh" then -- narrow squint with a bag under it
			local top = lidEye(f, x, 0.244, 0.22, 0.4, 0.85, WHITE)
			bar(f, x, top, 0.293, 0.035, -side * 6)
			pupil(f, x + ox, EY + 0.03 + oy, 0.061)
			curve(f, x, EY + 0.098, 0.268, 0.16, true, 1.5)
		elseif kind == "closed" then -- happy ^
			curve(f, x, EY, 0.207, 0.42, false, 4)
		elseif kind == "cup" then -- relieved / crying shut
			curve(f, x, EY + 0.01, 0.207, 0.35, true, 4)
		elseif kind == "squeeze" then -- > <
			bar(f, x - side * 0.01, EY - 0.03, 0.15, 0.036, side * 25)
			bar(f, x - side * 0.01, EY + 0.03, 0.15, 0.036, -side * 25)
		elseif kind == "line" then -- content = =
			bar(f, x, EY, 0.18, 0.033)
			bar(f, x + side * 0.078, EY - 0.02, 0.033, 0.055, 0)
		elseif kind == "shut" then -- blink / sleepy: a soft lid line
			curve(f, x, EY + 0.02, 0.293, 0.2, true, 3.5)
		elseif kind == "heart" then
			box(f, x - 0.032, EY - 0.015, 0.085, 0.085, RED, 1)
			box(f, x + 0.032, EY - 0.015, 0.085, 0.085, RED, 1)
			box(f, x, EY + 0.022, 0.085, 0.085, RED, 0.12, 45)
			box(f, x - 0.035, EY - 0.03, 0.025, 0.03, WHITE, 1)
		elseif kind == "x" then
			bar(f, x, EY, 0.19, 0.035, 45)
			bar(f, x, EY, 0.19, 0.035, -45)
		else -- the open eye (default): round whites, thin outline, heavier upper lid, plain pupil
			local sc = box(f, x, EY, 0.244, 0.268, WHITE, 1)
			outline(sc, LINE)
			arc(f, x, EY - 0.085, 0.262, 0.287, false, 4, 0.36)
			pupil(f, x + ox, EY + 0.015 + oy, 0.091)
		end
	end
	local function eyes(f: Instance, kind: string, dx: number?, dy: number?)
		eye(f, LX, -1, kind, dx, dy)
		eye(f, RX, 1, kind, dx, dy)
	end

	-- ---------------------------------------------------------------- brows (thin lines, like the reference)
	local function brows(f: Instance, kind: string)
		local y = 0.2
		if kind == "angry" then
			bar(f, LX + 0.01, y + 0.02, 0.23, 0.04, 20)
			bar(f, RX - 0.01, y + 0.02, 0.23, 0.04, -20)
		elseif kind == "sad" then -- inner ends up
			bar(f, LX, y, 0.21, 0.032, -16)
			bar(f, RX, y, 0.21, 0.032, 16)
		elseif kind == "worry" then -- sad brows + a crease
			bar(f, LX, y - 0.01, 0.21, 0.032, -18)
			bar(f, RX, y - 0.01, 0.21, 0.032, 18)
			curve(f, 0.5, y - 0.06, 0.1, 0.3, false, 1.5)
		elseif kind == "up" then -- raised arches
			curve(f, LX, y - 0.04, 0.28, 0.24, false, 3.5)
			curve(f, RX, y - 0.04, 0.28, 0.24, false, 3.5)
		elseif kind == "high" then -- way up, with forehead wrinkles
			curve(f, LX, y - 0.07, 0.26, 0.3, false, 3.5)
			curve(f, RX, y - 0.07, 0.26, 0.3, false, 3.5)
			curve(f, 0.5, y - 0.16, 0.5, 0.06, false, 1.5)
		elseif kind == "one" then -- one raised (sly, suspicious, confused)
			bar(f, LX, y + 0.025, 0.21, 0.035, 6)
			curve(f, RX, y - 0.05, 0.28, 0.26, false, 3.5)
		elseif kind == "block" then -- thick worried blocks (the reference's sweaty grin)
			box(f, LX, y, 0.2, 0.06, INK, 0.2, -10)
			box(f, RX, y, 0.2, 0.06, INK, 0.2, 10)
		elseif kind == "firm" then -- thick, angled a little (determined)
			box(f, LX, y + 0.02, 0.22, 0.055, INK, 0.3, 14)
			box(f, RX, y + 0.02, 0.22, 0.055, INK, 0.3, -14)
		elseif kind == "none" then
			return
		else -- flat: soft arches
			curve(f, LX, y, 0.34, 0.16, false, 3.5)
			curve(f, RX, y, 0.34, 0.16, false, 3.5)
		end
	end

	-- ---------------------------------------------------------------- mouths
	-- an open D mouth: flat top, round bottom, dark inside, top teeth, maybe a tongue
	local function dmouth(f: Instance, x: number, y: number, w: number, h: number, teeth: boolean, tongue: boolean)
		local win = window(f, x, y, w, h)
		local m = Instance.new("Frame")
		m.BackgroundColor3 = MOUTH
		m.BorderSizePixel = 0
		m.Size = UDim2.new(1, -2 * LINE, 2, -2 * LINE)
		m.Position = UDim2.new(0, LINE, -1, LINE)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = m
		outline(m, LINE)
		m.Parent = win
		if tongue then
			box(win, 0.5, 0.8, 0.42, 0.32, TONGUE, 1)
		end
		if teeth then
			local t = box(win, 0.5, 0.17, 0.84, 0.26, WHITE, 0.25)
			box(t, 0.35, 0.5, 0.025, 1, INK)
			box(t, 0.65, 0.5, 0.025, 1, INK)
		end
		bar(f, x, y - h * 0.5 + 0.011, w, 0.025) -- the flat top lip line
	end
	-- an open oval mouth (o / O), optional top teeth
	local function omouth(f: Instance, x: number, y: number, w: number, h: number, teeth: boolean)
		local m = box(f, x, y, w, h, MOUTH, 1)
		outline(m, LINE)
		if teeth then
			box(m, 0.5, 0.2, 0.56, 0.18, WHITE, 1)
		end
		return m
	end
	local function mouth(f: Instance, kind: string)
		if kind == "smile" then
			curve(f, 0.5, MY - 0.01, 0.34, 0.3, true, 4)
		elseif kind == "small" then
			curve(f, 0.5, MY - 0.01, 0.18, 0.25, true, 3.5)
		elseif kind == "frown" then
			curve(f, 0.5, MY + 0.02, 0.27, 0.25, false, 3.5)
		elseif kind == "open" then -- talking / grin: D with teeth
			dmouth(f, 0.5, MY + 0.025, 0.32, 0.14, true, true)
		elseif kind == "big" then -- laughing
			dmouth(f, 0.5, MY + 0.04, 0.44, 0.21, true, true)
		elseif kind == "scream" then
			dmouth(f, 0.5, MY + 0.06, 0.44, 0.27, true, true)
		elseif kind == "o" then
			omouth(f, 0.5, MY + 0.02, 0.085, 0.1, false)
		elseif kind == "O" then -- the meme shock mouth: tall oval, lip ring, top teeth
			omouth(f, 0.5, MY + 0.06, 0.17, 0.23, true)
			local lip = box(f, 0.5, MY + 0.06, 0.21, 0.28, WHITE, 1)
			lip.BackgroundTransparency = 1
			outline(lip, 1.5)
		elseif kind == "line" then
			bar(f, 0.5, MY, 0.16, 0.025)
		elseif kind == "flat" then
			bar(f, 0.5, MY, 0.09, 0.022)
		elseif kind == "smirk" then
			curve(f, 0.55, MY - 0.01, 0.2, 0.25, true, 3.5)
			bar(f, 0.635, MY - 0.03, 0.035, 0.022, -45)
		elseif kind == "cat" then -- :3
			curve(f, 0.457, MY - 0.005, 0.09, 0.42, true, 3.5)
			curve(f, 0.543, MY - 0.005, 0.09, 0.42, true, 3.5)
		elseif kind == "wavy" then -- worried wobble
			curve(f, 0.41, MY + 0.01, 0.1, 0.4, false, 3.5)
			curve(f, 0.5, MY - 0.01, 0.1, 0.4, true, 3.5)
			curve(f, 0.59, MY + 0.01, 0.1, 0.4, false, 3.5)
		elseif kind == "grit" then -- grimace: wide clenched teeth
			local t = box(f, 0.5, MY + 0.01, 0.5, 0.14, WHITE, 0.45)
			outline(t, LINE)
			box(t, 0.5, 0.5, 0.94, 0.12, INK)
			for i = 1, 5 do
				box(t, i / 6, 0.5, 0.022, 1, INK)
			end
		elseif kind == "teeth" then -- a wide grin that is all teeth
			local win = window(f, 0.5, MY + 0.02, 0.5, 0.15)
			local t = Instance.new("Frame")
			t.BackgroundColor3 = WHITE
			t.BorderSizePixel = 0
			t.Size = UDim2.new(1, -2 * LINE, 2, -2 * LINE)
			t.Position = UDim2.new(0, LINE, -1, LINE)
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(1, 0)
			c.Parent = t
			outline(t, LINE)
			t.Parent = win
			box(win, 0.5, 0.42, 0.9, 0.06, INK)
			for i = 1, 5 do
				box(win, i / 6, 0.4, 0.018, 0.8, INK)
			end
			bar(f, 0.5, MY + 0.02 - 0.075 + 0.011, 0.5, 0.025)
		elseif kind == "toothy" then -- a lopsided grin showing teeth (sweaty smirk)
			dmouth(f, 0.53, MY + 0.015, 0.3, 0.12, true, false)
		elseif kind == "yell" then
			dmouth(f, 0.5, MY + 0.04, 0.3, 0.2, true, true)
		end
	end

	-- ---------------------------------------------------------------- the 28 faces
	local function draw(f: Frame, e: string, open: boolean)
		for _, c in ipairs(f:GetChildren()) do
			c:Destroy()
		end
		local m = "small"
		if e == "blink" then
			brows(f, "flat")
			eyes(f, "shut")
		elseif e == "happy" then
			brows(f, "up")
			eyes(f, "closed")
			m = "smile"
			blush(f)
		elseif e == "grin" then -- the reference's beaming grin: shut ^ eyes, a wide row of teeth
			brows(f, "up")
			eyes(f, "closed")
			m = "teeth"
		elseif e == "laugh" then
			brows(f, "up")
			eyes(f, "squeeze")
			m = "big"
		elseif e == "joy" then
			brows(f, "high")
			eyes(f, "closed")
			m = "big"
			blush(f)
		elseif e == "shock" then -- the meme shock face
			brows(f, "high")
			eyes(f, "tiny")
			m = "O"
			box(f, 0.455, 0.585, 0.035, 0.04, INK, 1) -- nostrils
			box(f, 0.545, 0.585, 0.035, 0.04, INK, 1)
			bar(f, 0.27, 0.73, 0.22, 0.02, 72) -- cheek lines
			bar(f, 0.73, 0.73, 0.22, 0.02, -72)
		elseif e == "gasp" then
			brows(f, "up")
			eyes(f, "wide")
			m = "o"
		elseif e == "scared" then
			brows(f, "worry")
			eyes(f, "wide")
			m = "scream"
			drop(f, 0.86, 0.26, 0.07)
		elseif e == "worried" then -- side-eye worry
			brows(f, "worry")
			eyes(f, "open", -0.04, 0.04)
			m = "wavy"
		elseif e == "sad" then
			brows(f, "sad")
			eyes(f, "droop", 0, 0.01)
			m = "frown"
		elseif e == "cry" then
			brows(f, "sad")
			eyes(f, "droop", 0, 0.015)
			m = "wavy"
			tears(f, EY + 0.08)
		elseif e == "angry" then
			brows(f, "angry")
			eyes(f, "mad")
			m = "frown"
		elseif e == "yell" then
			brows(f, "angry")
			eyes(f, "squeeze")
			m = "yell"
		elseif e == "smug" then -- the reference's cat smug: side glance, :3
			brows(f, "one")
			eyes(f, "half", 0.05)
			m = "cat"
		elseif e == "sly" then
			brows(f, "angry")
			eyes(f, "half", 0.06)
			m = "smirk"
		elseif e == "wink" then
			brows(f, "up")
			eye(f, LX, -1, "closed")
			eye(f, RX, 1, "open")
			m = "smile"
		elseif e == "determined" then
			brows(f, "firm")
			eyes(f, "mad")
			m = "line"
		elseif e == "oops" then -- grimace
			brows(f, "worry")
			eyes(f, "wide", -0.04)
			m = "grit"
			drop(f, 0.86, 0.3, 0.07)
		elseif e == "embarrassed" then -- the reference's sweaty grin
			brows(f, "block")
			eyes(f, "line")
			m = "toothy"
			drop(f, 0.86, 0.36, 0.07)
			blush(f)
		elseif e == "love" then
			brows(f, "up")
			eyes(f, "heart")
			m = "smile"
			blush(f)
		elseif e == "sleepy" then
			brows(f, "flat")
			eyes(f, "shut")
			m = "o"
		elseif e == "bored" then -- the reference's unimpressed stare
			brows(f, "none")
			eyes(f, "chill")
			m = "flat"
		elseif e == "confused" then
			brows(f, "one")
			eye(f, LX, -1, "open", 0.02, 0)
			eye(f, RX, 1, "wide", -0.02, 0)
			m = "wavy"
		elseif e == "suspicious" then -- "bruh" squint
			brows(f, "one")
			eyes(f, "bruh", 0.05)
			m = "flat"
		elseif e == "proud" then
			brows(f, "block")
			eyes(f, "line")
			m = "smirk"
		elseif e == "dizzy" then
			brows(f, "sad")
			eyes(f, "x")
			m = "wavy"
		elseif e == "lookup" then
			brows(f, "up")
			eyes(f, "open", 0, -0.05)
			m = "o"
		elseif e == "talk" then
			brows(f, "flat")
			eyes(f, "open")
			m = "open"
		else -- neutral
			brows(f, "flat")
			eyes(f, "open")
			m = "small"
		end
		if open then -- talking: swap the mouth for an open one in the face's mood
			local sadish = e == "sad" or e == "cry" or e == "angry" or e == "worried" or e == "scared"
			if e == "scared" or e == "yell" then
				mouth(f, m)
			else
				mouth(f, sadish and "o" or "open")
			end
		else
			mouth(f, m)
		end
	end
	FACE.draw = draw
	-- set a rig's face (the card is made the first time; the original decal is hidden)
	function FACE.set(rig: Model?, e: string, open: boolean?)
		if not rig then
			return
		end
		local head = rig:FindFirstChild("Head") :: BasePart?
		if not head then
			return
		end
		-- uploaded face decals (maker/faces.py art; ids in the game's world.lua as FACE.decals[name] / [name.."+"]):
		-- a Decal on the Head wraps the head mesh like a real Roblox face, so it never slides off at side angles
		local dkey = e .. (open and "+" or "")
		local did = FACE.decals[dkey] or FACE.decals[e]
		if not did and next(FACE.decals) ~= nil then -- a face with no decal (blink) never brings the card back
			did = FACE.decals[e == "blink" and "sleepy" or "neutral"]
		end
		if did then
			local dec = head:FindFirstChild("ReelFaceDecal") :: Decal?
			if not dec then
				for _, d in ipairs(head:GetChildren()) do
					if d:IsA("Decal") then
						d.Transparency = 1
					end
				end
				local nd = Instance.new("Decal")
				nd.Name = "ReelFaceDecal"
				nd.Face = Enum.NormalId.Front
				nd.Transparency = 0
				nd.Parent = head
				dec = nd
				local card = rig:FindFirstChild("ReelFaceCard")
				if card then
					card:Destroy()
					FACE.guis[rig] = nil
				end
			end
			local tex = "rbxassetid://" .. tostring(did)
			if (dec :: Decal).Texture ~= tex then
				(dec :: Decal).Texture = tex
			end
			return
		end
		local g = FACE.guis[rig]
		if not g then
			for _, d in ipairs(head:GetChildren()) do
				if d:IsA("Decal") then
					d.Transparency = 1
				end
			end
			-- R6 heads are 2:1 parts drawn as a ~1.25 stud ball: draw on a square card just in front of the face,
			-- joined with a classic Weld (a WeldConstraint shows as a green square in Studio captures)
			local plate = Instance.new("Part")
			plate.Name = "ReelFaceCard"
			plate.Size = Vector3.new(1.05, 1.05, 0.05)
			plate.Transparency = 1
			plate.CanCollide = false
			plate.CanQuery = false
			plate.CanTouch = false
			plate.Massless = true
			plate.CFrame = head.CFrame * CFrame.new(0, 0, -0.62)
			local w = Instance.new("Weld")
			w.Part0 = head
			w.Part1 = plate
			w.C0 = CFrame.new(0, 0, -0.62)
			w.Parent = plate
			plate.Parent = rig
			local sg = Instance.new("SurfaceGui")
			sg.Name = "ReelFace"
			sg.Face = Enum.NormalId.Front
			sg.CanvasSize = Vector2.new(200, 200)
			sg.LightInfluence = 0.7
			sg.Adornee = plate
			ours[sg] = true
			local f = Instance.new("Frame")
			f.BackgroundTransparency = 1
			f.Size = UDim2.fromScale(0.9, 0.9)
			f.Position = UDim2.fromScale(0.05, 0.05)
			f.Parent = sg
			sg.Parent = plate
			g = { f = f, key = "" }
			FACE.guis[rig] = g
		end
		local key = e .. (open and "+" or "")
		if g.key ~= key then
			g.key = key
			draw(g.f, e, open == true)
		end
	end
end
local JOINT_BY_PART = {
	Head = "Neck", UpperTorso = "Waist", LowerTorso = "Root",
	RightUpperArm = "RightShoulder", LeftUpperArm = "LeftShoulder", RightLowerArm = "RightElbow", LeftLowerArm = "LeftElbow",
	RightHand = "RightWrist", LeftHand = "LeftWrist", RightUpperLeg = "RightHip", LeftUpperLeg = "LeftHip",
	RightLowerLeg = "RightKnee", LeftLowerLeg = "LeftKnee",
	-- R6 (the top story reels' rig: one block per limb, no elbows/knees)
	Torso = "Waist", ["Right Arm"] = "RightShoulder", ["Left Arm"] = "LeftShoulder", ["Right Leg"] = "RightHip", ["Left Leg"] = "LeftHip",
}
-- R6 Motor6D C0 frames are turned, so the R15-style values (x = raise forward / chin up, y = turn, z = out from the
-- body for the right side) are remapped per joint (worked out from the R6 C0 matrices)
local R6MAP = {
	-- z sign (Dec 13 fix): about the joint's X axis (forward for the right arm, backward for the left), a positive
	-- angle swings the hanging arm toward the torso, so "out" is -z on the right and +z on the left (lane run R2: the
	-- old map turned every "out" in and every "in" out, so rest arms flared)
	RightShoulder = function(x: number, y: number, z: number): CFrame
		return CFrame.Angles(-z, y, x)
	end,
	LeftShoulder = function(x: number, y: number, z: number): CFrame
		return CFrame.Angles(z, y, -x)
	end,
	RightHip = function(x: number, y: number, z: number): CFrame
		return CFrame.Angles(-z, y, x)
	end,
	LeftHip = function(x: number, y: number, z: number): CFrame
		return CFrame.Angles(z, y, -x)
	end,
	Neck = function(x: number, y: number, z: number): CFrame
		return CFrame.Angles(-x, z, y)
	end,
	Waist = function(x: number, y: number, z: number): CFrame -- RootJoint turns the whole body: half strength
		return CFrame.Angles(-x * 0.5, z * 0.5, y * 0.5)
	end,
}
local jointLogged: { [Model]: boolean } = {}
local function rigJoints(rig: Model): { [string]: any }
	local hum0 = rig:FindFirstChildOfClass("Humanoid")
	local isR6 = hum0 ~= nil and hum0.RigType == Enum.HumanoidRigType.R6
	local out = {}
	local seen = {}
	for _, d in ipairs(rig:GetDescendants()) do
		if d:IsA("Motor6D") then
			local p1 = d.Part1
			local name = (p1 and JOINT_BY_PART[p1.Name]) or d.Name
			out[name] = { kind = "m", inst = d, c0 = d.C0, r6 = isR6 }
			table.insert(seen, "M:" .. d.Name .. ">" .. (p1 and p1.Name or "?"))
		elseif d:IsA("AnimationConstraint") then
			local a0 = d.Attachment0
			local a1 = d.Attachment1
			local p1 = a1 and a1.Parent
			local name = (p1 and JOINT_BY_PART[p1.Name]) or d.Name
			if a0 and not out[name] then
				out[name] = { kind = "a", inst = a0, c0 = a0.CFrame }
			end
			table.insert(seen, "A:" .. d.Name .. ">" .. (p1 and p1.Name or "?"))
		end
	end
	for name, j in pairs(out) do
		j.name = name
	end
	if not jointLogged[rig] then
		jointLogged[rig] = true
		log("joints", rig.Name, #seen, table.concat(seen, " "))
	end
	return out
end
local function setJoint(j: any, x: number, y: number, z: number)
	if j.kind == "a" then
		j.inst.CFrame = j.c0 * CFrame.Angles(x, y, z)
	elseif j.r6 and R6MAP[j.name] then
		j.inst.C0 = j.c0 * R6MAP[j.name](x, y, z)
	else
		j.inst.C0 = j.c0 * CFrame.Angles(x, y, z)
	end
end

-- ============================================================ poses (R6 joint angles in radians)
-- x = raise forward / chin up, y = turn, z = out from the body (right side); R6MAP turns them into each joint's C0.
-- 18 poses. A pose holds until the next one; act() is a pose that goes back to what was held before.
local POSES = {
	"rest", "wave", "point", "point_l", "cheer", "shock", "hands_head", "facepalm", "shrug", "cross", "think", "fists",
	"reach", "recoil", "slump", "hold", "phone", "give", "sit", "lantern",
}
local P: { [string]: { [string]: { number } } } = {
	rest = { RightShoulder = { 0.05, 0, -0.04 }, LeftShoulder = { 0.05, 0, 0.04 } }, -- arms hang a hair in
	wave = { RightShoulder = { 2.7, 0, 0.4 }, LeftShoulder = { 0.05, 0, -0.03 }, Neck = { 0.1, 0, 0 } },
	point = { RightShoulder = { 1.55, 0, 0.1 }, LeftShoulder = { 0.05, 0, -0.03 } },
	point_l = { LeftShoulder = { 1.55, 0, -0.1 }, RightShoulder = { 0.05, 0, 0.03 } },
	cheer = { RightShoulder = { 2.8, 0, 0.45 }, LeftShoulder = { 2.8, 0, -0.45 }, Neck = { 0.25, 0, 0 } },
	-- engine pass 5 (Part 1 engine review: "arms-out reactions" read as a T-pose in 9:16): "whoa" hands raised in front
	-- of the chest, a little apart, instead of both arms flung out to the sides
	shock = { RightShoulder = { 1.25, 0.35, 0.22 }, LeftShoulder = { 1.25, -0.35, -0.22 }, Neck = { 0.12, 0, 0 }, Waist = { 0.14, 0, 0 } },
	hands_head = { RightShoulder = { 2.95, 0, 0.75 }, LeftShoulder = { 2.95, 0, -0.75 }, Neck = { -0.05, 0, 0 } },
	facepalm = { RightShoulder = { 2.35, 0, -0.5 }, LeftShoulder = { 0.05, 0, -0.03 }, Neck = { -0.3, 0, 0 } },
	shrug = { RightShoulder = { 0.55, 0.2, 0.6 }, LeftShoulder = { 0.55, -0.2, -0.6 }, Neck = { 0.05, 0, 0.15 } }, -- pass 5: 1.0 out ran off the 9:16 edges
	-- R6 has no elbows: arms folded = both arms forward-down turned in across the belly by y (+y turns the right arm in,
	-- -y the left); the old z values only twisted two straight-forward arms (gate 8: "zombie arms")
	cross = { RightShoulder = { 1.05, 0.65, 0 }, LeftShoulder = { 0.95, -0.65, 0 }, Neck = { 0.08, 0, 0 } },
	think = { RightShoulder = { 2.15, 0, -0.45 }, LeftShoulder = { 0.6, 0, 0.55 }, Neck = { 0.18, 0, 0.12 } },
	fists = { RightShoulder = { 1.3, 0.5, 0 }, LeftShoulder = { 1.25, -0.5, 0 }, Waist = { -0.08, 0, 0 } },
	reach = { RightShoulder = { 1.7, 0, 0 }, LeftShoulder = { 0.35, 0, 0 }, Waist = { -0.15, 0, 0 }, Neck = { 0.1, 0, 0 } },
	recoil = { RightShoulder = { 1.6, 0.7, 0.3 }, LeftShoulder = { 1.5, -0.7, -0.3 }, Waist = { 0.2, 0, 0 }, Neck = { -0.1, 0, 0 } }, -- hands up at the chest (F17: at face height they hid it)
	slump = { RightShoulder = { -0.05, 0, 0 }, LeftShoulder = { -0.05, 0, 0 }, Neck = { -0.45, 0, 0 }, Waist = { -0.18, 0, 0 } },
	hold = { RightShoulder = { 0.6, 0, -0.1 }, LeftShoulder = { 0.12, 0, 0 }, Neck = { -0.35, 0, 0 } },
	phone = { RightShoulder = { 1.9, 0, -0.35 }, LeftShoulder = { 0.1, 0, 0 }, Neck = { -0.4, 0, 0 } },
	lantern = { RightShoulder = { 0.55, 0, 0.12 }, LeftShoulder = { 0.05, 0, -0.03 } }, -- a lamp held out at the side, head up
	give = { RightShoulder = { 1.05, 0, -0.15 }, LeftShoulder = { 1.05, 0, 0.15 }, Neck = { -0.1, 0, 0 } },
	sit = { RightHip = { 1.57, 0, 0 }, LeftHip = { 1.57, 0, 0 }, RightShoulder = { 0.3, 0, 0 }, LeftShoulder = { 0.3, 0, 0 } },
	-- throw parts (Skip a Rock): wind up and release
	wind = { RightShoulder = { -0.5, 0, 0.85 }, LeftShoulder = { 1.0, 0, 0 }, Waist = { 0, 0.45, 0 }, RightHip = { 0.3, 0, 0 }, LeftHip = { -0.2, 0, 0 } },
	release = { RightShoulder = { 1.6, -0.4, 0 }, LeftShoulder = { -0.4, 0, 0 }, Waist = { -0.25, -0.6, 0 }, LeftHip = { 0.5, 0, 0 }, RightHip = { -0.3, 0, 0 } },
	fish = { RightShoulder = { 0.7, 0, -0.15 }, LeftShoulder = { 0.7, 0, 0.15 }, Neck = { -0.1, 0, 0 } },
	crouch = { RightHip = { 1.4, 0, 0 }, LeftHip = { 1.4, 0, 0 }, RightShoulder = { 0.5, 0, 0 }, LeftShoulder = { 0.3, 0, 0 }, Neck = { -0.35, 0, 0 } },
}
local DROP = { sit = 1.0, crouch = 0.6 } -- crouch 1.4 sank legs into the sand (gate review s56) -- poses that lower the body (studs); sit = on a 1-stud seat

-- ============================================================ acting clips (keyframed joint moves, Dec 13)
-- Our own story moves on the R6 rig (Roblox ships only a few stock R6 clips: no throw, talk, pick up, cry...).
-- Same joint values as the poses. Each clip: dur (s), loop, keys = { { t, { Joint = { x, y, z } } } }; joints a clip
-- names override the pose while it plays (eased in/out 0.15 s); root = { lift (studs), lean } optional per key.
-- add(name) keys use the pose list's joints; anything not named stays with the pose (and the idle clip under it).
local CLIPS: { [string]: any } = {
	-- explaining with both hands, head bobbing (talking people in the reference never hold still)
	talk = { dur = 1.6, loop = true, keys = {
		{ 0, { RightShoulder = { 0.7, 0, 0.15 }, LeftShoulder = { 0.25, 0, -0.1 }, Neck = { 0.05, 0.1, 0 } } },
		{ 0.4, { RightShoulder = { 1.1, 0, 0.35 }, LeftShoulder = { 0.35, 0, -0.15 }, Neck = { -0.05, 0.05, 0 } } },
		{ 0.8, { RightShoulder = { 0.5, 0, 0.1 }, LeftShoulder = { 0.9, 0, -0.35 }, Neck = { 0.08, -0.1, 0 } } },
		{ 1.2, { RightShoulder = { 0.35, 0, 0.1 }, LeftShoulder = { 1.15, 0, -0.3 }, Neck = { -0.03, -0.05, 0 } } },
		{ 1.6, { RightShoulder = { 0.7, 0, 0.15 }, LeftShoulder = { 0.25, 0, -0.1 }, Neck = { 0.05, 0.1, 0 } } },
	} },
	-- a full sidearm skip throw: wind back, step, whip through, follow through
	throw = { dur = 1.0, keys = {
		{ 0, { RightShoulder = { 0.1, 0, 0.1 }, LeftShoulder = { 0.3, 0, -0.1 }, Waist = { 0, 0, 0 } } },
		{ 0.35, { RightShoulder = { -0.9, 0, 1.1 }, LeftShoulder = { 1.3, 0, -0.2 }, Waist = { 0.1, 0.7, 0 }, RightHip = { 0.25, 0, 0 }, LeftHip = { -0.35, 0, 0 }, Neck = { 0, -0.4, 0 } } },
		{ 0.55, { RightShoulder = { 1.7, 0, 0.6 }, LeftShoulder = { -0.3, 0, -0.4 }, Waist = { -0.25, -0.7, 0 }, RightHip = { -0.3, 0, 0 }, LeftHip = { 0.55, 0, 0 }, Neck = { 0.1, 0.3, 0 } } },
		{ 0.8, { RightShoulder = { 1.0, 0, -0.5 }, LeftShoulder = { -0.4, 0, -0.3 }, Waist = { -0.3, -0.9, 0 }, RightHip = { -0.35, 0, 0 }, LeftHip = { 0.6, 0, 0 }, Neck = { 0.15, 0.45, 0 } } },
		{ 1.0, { RightShoulder = { 0.8, 0, -0.4 }, LeftShoulder = { -0.2, 0, -0.2 }, Waist = { -0.2, -0.8, 0 }, RightHip = { -0.3, 0, 0 }, LeftHip = { 0.5, 0, 0 }, Neck = { 0.2, 0.45, 0 } } },
	} },
	-- bend down, reach, come up holding it to the eyes
	pickup = { dur = 1.2, keys = {
		{ 0, { RightShoulder = { 0.1, 0, 0 }, Waist = { 0, 0, 0 }, Neck = { 0, 0, 0 } } },
		{ 0.45, { RightShoulder = { 0.9, 0, 0 }, LeftShoulder = { 0.4, 0, 0 }, Waist = { -0.55, 0, 0 }, Neck = { -0.35, 0, 0 } } },
		{ 0.7, { RightShoulder = { 1.0, 0, 0 }, LeftShoulder = { 0.4, 0, 0 }, Waist = { -0.5, 0, 0 }, Neck = { -0.3, 0, 0 } } },
		{ 1.2, { RightShoulder = { 1.9, 0, -0.3 }, LeftShoulder = { 0.2, 0, 0 }, Waist = { 0.05, 0, 0 }, Neck = { 0.05, 0.15, 0 } } },
	} },
	-- holding something up at the face, turning it, looking it over
	examine = { dur = 1.4, loop = true, keys = {
		{ 0, { RightShoulder = { 1.9, 0, -0.3 }, LeftShoulder = { 1.5, 0, 0.35 }, Neck = { 0.05, 0.12, 0 } } },
		{ 0.7, { RightShoulder = { 2.0, 0.25, -0.35 }, LeftShoulder = { 1.6, 0.2, 0.4 }, Neck = { 0.1, 0.2, 0.08 } } },
		{ 1.4, { RightShoulder = { 1.9, 0, -0.3 }, LeftShoulder = { 1.5, 0, 0.35 }, Neck = { 0.05, 0.12, 0 } } },
	} },
	-- hands over the face, shoulders shaking
	cry = { dur = 0.5, loop = true, keys = {
		{ 0, { RightShoulder = { 2.3, 0, -0.55 }, LeftShoulder = { 2.3, 0, 0.55 }, Neck = { -0.25, 0, 0 }, Waist = { -0.12, 0, 0 } } },
		{ 0.25, { RightShoulder = { 2.4, 0, -0.5 }, LeftShoulder = { 2.4, 0, 0.5 }, Neck = { -0.32, 0, 0 }, Waist = { -0.16, 0, 0 } } },
		{ 0.5, { RightShoulder = { 2.3, 0, -0.55 }, LeftShoulder = { 2.3, 0, 0.55 }, Neck = { -0.25, 0, 0 }, Waist = { -0.12, 0, 0 } } },
	} },
	-- scratching the head, puzzled
	scratch = { dur = 0.6, loop = true, keys = {
		{ 0, { RightShoulder = { 2.7, 0, 0.35 }, Neck = { 0.05, 0, -0.12 } } },
		{ 0.3, { RightShoulder = { 2.85, 0, 0.25 }, Neck = { 0.05, 0, -0.15 } } },
		{ 0.6, { RightShoulder = { 2.7, 0, 0.35 }, Neck = { 0.05, 0, -0.12 } } },
	} },
	-- come here
	beckon = { dur = 0.7, loop = true, keys = {
		{ 0, { RightShoulder = { 1.3, 0, 0.1 }, Neck = { 0.05, 0, 0.08 } } },
		{ 0.35, { RightShoulder = { 1.75, 0, 0.1 }, Neck = { 0.05, 0, 0.08 } } },
		{ 0.7, { RightShoulder = { 1.3, 0, 0.1 }, Neck = { 0.05, 0, 0.08 } } },
	} },
	-- a nervous look left and right
	lookaround = { dur = 1.6, keys = {
		{ 0, { Neck = { 0, 0, 0 }, Waist = { 0, 0, 0 } } },
		{ 0.45, { Neck = { 0, 0.7, 0 }, Waist = { 0, 0.15, 0 } } },
		{ 1.0, { Neck = { 0, -0.7, 0 }, Waist = { 0, -0.15, 0 } } },
		{ 1.6, { Neck = { 0.05, 0, 0 }, Waist = { 0, 0, 0 } } },
	} },
	-- an angry finger jabbing (side-on so it crosses the frame)
	jab = { dur = 0.4, loop = true, keys = {
		{ 0, { RightShoulder = { 1.4, 0, 0.1 }, LeftShoulder = { 0.2, 0, -0.25 }, Neck = { -0.05, 0, 0 }, Waist = { -0.1, 0, 0 } } },
		{ 0.2, { RightShoulder = { 1.7, 0, 0.05 }, LeftShoulder = { 0.2, 0, -0.25 }, Neck = { 0.02, 0, 0 }, Waist = { -0.15, 0, 0 } } },
		{ 0.4, { RightShoulder = { 1.4, 0, 0.1 }, LeftShoulder = { 0.2, 0, -0.25 }, Neck = { -0.05, 0, 0 }, Waist = { -0.1, 0, 0 } } },
	} },
	-- arms pumping overhead
	pump = { dur = 0.5, loop = true, keys = {
		{ 0, { RightShoulder = { 2.6, 0, 0.5 }, LeftShoulder = { 2.6, 0, -0.5 }, Neck = { 0.2, 0, 0 } } },
		{ 0.25, { RightShoulder = { 3.0, 0, 0.3 }, LeftShoulder = { 3.0, 0, -0.3 }, Neck = { 0.25, 0, 0 } } },
		{ 0.5, { RightShoulder = { 2.6, 0, 0.5 }, LeftShoulder = { 2.6, 0, -0.5 }, Neck = { 0.2, 0, 0 } } },
	} },
	-- clapping hands
	clap = { dur = 0.36, loop = true, keys = {
		{ 0, { RightShoulder = { 1.35, 0, 0.35 }, LeftShoulder = { 1.35, 0, -0.35 } } },
		{ 0.18, { RightShoulder = { 1.35, 0, -0.08 }, LeftShoulder = { 1.35, 0, 0.08 } } },
		{ 0.36, { RightShoulder = { 1.35, 0, 0.35 }, LeftShoulder = { 1.35, 0, -0.35 } } },
	} },
	-- a one-arm slap down onto something in front (round 4 hook, Fable: "arm from raised to the sign in 0.15 s"): the
	-- LEFT arm (the far arm on a side-on actor) up high, then struck down to level in 0.12 s with a small
	-- bounce; ends on point_l's arm, so start it over a point_l pose. Arm only: the head keeps its look().
	slap_l = { dur = 0.5, keys = {
		{ 0, { LeftShoulder = { 2.8, 0, -0.25 } } }, -- near straight up (beside the head, not over what it hits)
		{ 0.15, { LeftShoulder = { 2.95, 0, -0.3 } } },
		{ 0.27, { LeftShoulder = { 1.42, 0, -0.1 } } },
		{ 0.35, { LeftShoulder = { 1.68, 0, -0.1 } } },
		{ 0.5, { LeftShoulder = { 1.55, 0, -0.1 } } },
	} },
	-- creeping in, bent over (round 4, Fable s22: "crouch-walk, torso tilted 30 degrees"): the body leans in from the
	-- root, chin up to see ahead, hands a little forward, the head looking left then right. Legs stay with the walk
	-- (R6 has no knees: pair it with anim(t, "walk", { drop = ... }) and frame waist-up so the sunk feet are unseen).
	creep = { dur = 1.6, loop = true, keys = {
		{ 0, { Waist = { -0.85, 0.12, 0 }, Neck = { 0.45, 0.5, 0 }, RightShoulder = { 0.6, 0, 0.12 }, LeftShoulder = { 0.5, 0, -0.12 } } },
		{ 0.8, { Waist = { -0.85, -0.12, 0 }, Neck = { 0.45, -0.5, 0 }, RightShoulder = { 0.5, 0, 0.12 }, LeftShoulder = { 0.6, 0, -0.12 } } },
		{ 1.6, { Waist = { -0.85, 0.12, 0 }, Neck = { 0.45, 0.5, 0 }, RightShoulder = { 0.6, 0, 0.12 }, LeftShoulder = { 0.5, 0, -0.12 } } },
	} },
	-- round 6 (F25 s50: "arms out stiff, no hand to chin" on every take; the think POSE's arm, x 2.15 with z -0.45,
	-- points forward-up and OUT, the hand 1.8 off the body at head height). Hand to chin, worked out on the R6 joints
	-- (shoulder pivot at the arm's inner top edge): the right arm turned in across the chest (y 0.85) and raised (x ~2),
	-- its end under the chin ~0.7 in front of the face; the left arm folded across the belly under it; a small forward
	-- lean, the hand rubbing. No Neck key (a clip's joints replace look(), so the head stays free for look()).
	ponder = { dur = 0.6, loop = true, keys = {
		{ 0, { RightShoulder = { 2.05, 0.85, 0.3 }, LeftShoulder = { 0.55, -0.75, 0.8 }, Waist = { -0.1, 0, 0 } } },
		{ 0.3, { RightShoulder = { 1.9, 0.9, 0.22 }, LeftShoulder = { 0.6, -0.75, 0.8 }, Waist = { -0.13, 0, 0 } } },
		{ 0.6, { RightShoulder = { 2.05, 0.85, 0.3 }, LeftShoulder = { 0.55, -0.75, 0.8 }, Waist = { -0.1, 0, 0 } } },
	} },
	-- round 6 (s51 "the ticking got louder"): the right hand up beside the ear (arm straight up at the side of the head,
	-- its end at ear height just clear of the head's side), the other arm hanging loose; a small pulse. No Neck key.
	listen = { dur = 0.5, loop = true, keys = {
		{ 0, { RightShoulder = { 2.65, -0.6, 0.3 }, LeftShoulder = { 0.15, 0, -0.08 }, Waist = { -0.06, 0, 0 } } },
		{ 0.25, { RightShoulder = { 2.75, -0.6, 0.34 }, LeftShoulder = { 0.2, 0, -0.1 }, Waist = { -0.08, 0, 0 } } },
		{ 0.5, { RightShoulder = { 2.65, -0.6, 0.3 }, LeftShoulder = { 0.15, 0, -0.08 }, Waist = { -0.06, 0, 0 } } },
	} },
	-- round 6 (s57 "holds the bottle up to the window"; F24 wave pose put the hand IN FRONT of the face, z +0.4 turns
	-- the right arm in): the held prop raised up and a little OUT at the right of the head (hand ~1.75 right, at the
	-- top of the head, 0.8 forward), turned to and fro as if looked through. No Neck key.
	peer = { dur = 0.7, loop = true, keys = {
		{ 0, { RightShoulder = { 2.6, 0, -0.2 }, LeftShoulder = { 0.3, 0, -0.05 } } },
		{ 0.35, { RightShoulder = { 2.7, 0.3, -0.25 }, LeftShoulder = { 0.35, 0, -0.08 } } },
		{ 0.7, { RightShoulder = { 2.6, 0, -0.2 }, LeftShoulder = { 0.3, 0, -0.05 } } },
	} },
	-- arms folded, foot tapping impatience is not on R6: a head shake with arms crossed
	tsk = { dur = 0.8, keys = {
		{ 0, { RightShoulder = { 1.25, 0, -0.65 }, LeftShoulder = { 1.15, 0, 0.65 }, Neck = { 0, 0, 0 } } },
		{ 0.2, { RightShoulder = { 1.25, 0, -0.65 }, LeftShoulder = { 1.15, 0, 0.65 }, Neck = { 0, 0.35, 0 } } },
		{ 0.45, { RightShoulder = { 1.25, 0, -0.65 }, LeftShoulder = { 1.15, 0, 0.65 }, Neck = { 0, -0.35, 0 } } },
		{ 0.8, { RightShoulder = { 1.25, 0, -0.65 }, LeftShoulder = { 1.15, 0, 0.65 }, Neck = { 0, 0, 0 } } },
	} },
}
-- clipAt = the old key-to-key smoothstep (motion "linear"); the default runner plays clips with 06_motion's clipAtW
local function clipAt(c: any, u: number): { [string]: { number } }
	local keys = c.keys
	if c.loop then
		u = u % c.dur
	else
		u = math.clamp(u, 0, c.dur)
	end
	local a, b = keys[1], keys[#keys]
	for i = 1, #keys - 1 do
		if u >= keys[i][1] and u <= keys[i + 1][1] then
			a, b = keys[i], keys[i + 1]
			break
		end
	end
	local span = b[1] - a[1]
	local k = span > 0 and (u - a[1]) / span or 1
	k = k * k * (3 - 2 * k)
	local out = {}
	for jn, va in pairs(a[2]) do
		local vb = b[2][jn] or va
		out[jn] = { va[1] + (vb[1] - va[1]) * k, va[2] + (vb[2] - va[2]) * k, va[3] + (vb[3] - va[3]) * k }
	end
	for jn, vb in pairs(b[2]) do
		if not out[jn] then
			out[jn] = { vb[1] * k, vb[2] * k, vb[3] * k }
		end
	end
	return out
end

-- ============================================================ small helpers
local function smooth(a: number): number
	a = math.clamp(a, 0, 1)
	return a * a * (3 - 2 * a)
end
local jointCache: { [Model]: any } = {}
local function joints(rig: Model): any
	local j = jointCache[rig]
	if not j then
		j = rigJoints(rig)
		jointCache[rig] = j
	end
	return j
end

-- ============================================================ ReelRec (inlined from ReelRec.lua by build.py)
local ReelRec = (function()
-- ReelRec  (pure Luau, no Roblox calls)  -- kit: records a part file into a timeline.
-- Used two ways: inlined into ReelKit.client.lua by build.py (Studio filming), and run by lune
-- (kit/export.luau) in the cloud to write shots.json / cues.json and run the code checks.
-- The part file returns function(K); shots are keyed by WORD NUMBER (0-based) in the voice's word list
-- ({ {w, s, e}, ... }), so a new voice take moves every cut. Each shot's function runs ONCE and records keys.
local ReelRec = {}

function ReelRec.build(partFn: (any) -> (), wordsIn: { any }?, opt: any): any
	local say = opt.warn or print
	local WORDS: { any } = {}
	local REC = { cast = {}, dress = {}, sets = {}, hideNpcs = {}, look = "gold", shots = {}, name = "part", tail = 1.2, fx = {} }
	local K = {}
	function K.name(n: string)
		REC.name = n
	end
	function K.cast(t: { [string]: string })
		for k, v in pairs(t) do
			REC.cast[k] = v
		end
	end
	function K.dress(t: { [string]: any })
		for k, v in pairs(t) do
			REC.dress[k] = v
		end
	end
	function K.sets(t: { [string]: any })
		for k, v in pairs(t) do
			REC.sets[k] = v
		end
	end
	function K.hideNpcs(t: { string })
		REC.hideNpcs = t
	end
	function K.look(name: string)
		REC.look = name
	end
	function K.words(list: { any })
		WORDS = list
	end
	function K.fx(name: string, fn: any) -- a per-part effect, a pure function of the shot's local time
		REC.fx[name] = fn
	end
	function K.tail(sec: number)
		REC.tail = sec
	end
	function K.shot(id: string, w0: number, w1: number?, what: string, fn: (any) -> ())
		table.insert(REC.shots, { id = id, w0 = w0, w1 = w1, what = what, fn = fn })
	end
	K.POSES = opt.poses
	K.FACES = opt.faces

	if wordsIn then
		WORDS = wordsIn
	end
	partFn(K)
	assert(#WORDS > 0, "[Reel] no words: add ModuleScript ReplicatedStorage.ReelWords or call K.words")

	local function wordS(i: number): number
		local w = WORDS[math.clamp(i + 1, 1, #WORDS)]
		return w.s or w[2]
	end
	local function wordE(i: number): number
		local w = WORDS[math.clamp(i + 1, 1, #WORDS)]
		return w.e or w[3]
	end
	local SHOTS = REC.shots
	for i, s in ipairs(SHOTS) do
		s.i = i
		s.t0 = (i == 1) and 0 or wordS(s.w0)
	end
	for i, s in ipairs(SHOTS) do
		local nxt = SHOTS[i + 1]
		s.t1 = nxt and nxt.t0 or (wordE(#WORDS - 1) + REC.tail)
		s.dur = s.t1 - s.t0
		if s.dur < 0.4 then
			say(string.format("[Reel] check SHORT %s %.2f s (never under 0.4)", s.id, s.dur))
		end
	end

	-- the recorder handed to each shot function
	local function sortKeys(list: { any })
		table.sort(list, function(a, b)
			return a.t < b.t
		end)
	end
	local function newActor(s: any, key: string, o: any): any
		local A = {
			key = key, pos = o.pos or { 0, 0 }, yaw = o.yaw, away = o.away == true, motionMode = o.motion,
			faces = { { t = -1, v = o.face or "neutral" } }, poses = { { t = -1, v = o.pose or "rest" } },
			moves = {}, turns = {}, looks = {}, talks = {}, jumps = {}, nods = {}, shakes = {}, holds = {}, anims = {}, clips = {},
		}
		function A.face(t: number, name: string)
			table.insert(A.faces, { t = t, v = name })
		end
		-- "linear" = the old pose-to-pose tweens for this actor (default: weighted motion, kit 06_motion)
		function A.motion(mode: string?)
			A.motionMode = mode
		end
		function A.pose(t: number, name: string)
			table.insert(A.poses, { t = t, v = name })
		end
		function A.act(t: number, name: string, hold: number?)
			table.insert(A.poses, { t = t, v = name, act = hold or 0.8 })
		end
		-- a real Roblox R6 animation (kit ANIMS: wave, point, cheer, laugh, dance, dance2, dance3, sit, jump, fall,
		-- climb, slash, tool) layered on the pose and scrubbed from the shot clock. o.speed (1), o.dur (nil = until
		-- the next anim key), o.at (start this many seconds into the clip), o.drop (studs the body sinks while it runs:
		-- sit on a 2-stud seat = 0, on the floor = 2). anim(t, nil) = back to idle.
		function A.anim(t: number, name: string?, o: any?)
			o = o or {}
			table.insert(A.anims, { t = t, v = name, speed = o.speed or 1, dur = o.dur, at = o.at or 0, drop = o.drop or 0 })
		end
		-- one of our keyframed acting clips (kit CLIPS: talk, throw, pickup, examine, cry, scratch, beckon, lookaround,
		-- jab, pump, clap, tsk, slap_l, creep, ponder, listen, peer) from t; o.dur (nil = until the next clip key; a one-shot clip holds its
		-- last frame), o.speed. clip(t, nil) = stop.
		function A.clip(t: number, name: string?, o: any?)
			o = o or {}
			table.insert(A.clips, { t = t, v = name, speed = o.speed or 1, dur = o.dur })
		end
		function A.emote(t: number, name: string, dur: number?) -- the stock R6 emote when there is one, else a pose
			local real = { wave = true, point = true, cheer = true, laugh = true, dance = true, dance2 = true, dance3 = true }
			if real[name] then
				A.anim(t, name, { dur = dur })
			else
				A.act(t, name == "shrug" and "shrug" or "wave", dur or 1.0)
			end
		end
		local function addMove(t0: number, t1: number, to: { number }, kind: string)
			table.insert(A.moves, { t = t0, t1 = math.max(t1, t0 + 0.01), to = to, kind = kind })
		end
		function A.walk(t0: number, t1: number, to: { number })
			addMove(t0, t1, to, "walk")
		end
		function A.run(t0: number, t1: number, to: { number })
			addMove(t0, t1, to, "run")
		end
		function A.move(t: number, to: { number }, dur: number?)
			addMove(t, t + (dur or 0.01), to, "move")
		end
		function A.turn(t: number, yaw: any)
			table.insert(A.turns, { t = t, v = yaw })
		end
		function A.look(t: number, yaw: number, pitch: number?)
			table.insert(A.looks, { t = t, yaw = yaw, pitch = pitch or 0 })
		end
		function A.talk(t0: number, t1: number)
			table.insert(A.talks, { t = t0, t1 = t1 })
		end
		function A.jump(t: number, h: number?)
			table.insert(A.jumps, { t = t, h = h or 2 })
		end
		function A.nod(t: number)
			table.insert(A.nods, { t = t })
		end
		function A.shakeHead(t: number)
			table.insert(A.shakes, { t = t })
		end
		function A.hold(t: number, kind: string?) -- a held prop in the right hand from t (nil = empty hand)
			table.insert(A.holds, { t = t, v = kind })
		end
		if o.hold then
			table.insert(A.holds, { t = -1, v = o.hold })
		end
		function A.head(t: number?): any
			return { actor = A, part = "head", t = t }
		end
		function A.chest(t: number?): any
			return { actor = A, part = "chest", t = t }
		end
		function A.feet(t: number?): any
			return { actor = A, part = "feet", t = t }
		end
		return A
	end
	local function newProp(s: any, kind: string, o: any): any
		local Pr = { kind = kind, pos = o.pos or { 0, 0 }, y = o.y or 0, yaw = o.yaw or 0, scale = o.scale or 1,
			moves = {}, turns = {}, grows = {}, shows = {}, n = #s.props + 1 }
		Pr.visible0 = o.hidden ~= true
		function Pr.move(t: number, to: { number }, dur: number?, y: number?)
			table.insert(Pr.moves, { t = t, t1 = t + (dur or 0.01), to = to, y = y })
		end
		Pr.walk = Pr.move
		Pr.drive = Pr.move
		function Pr.turn(t: number, yaw: number, dur: number?)
			table.insert(Pr.turns, { t = t, t1 = t + (dur or 0.2), v = yaw })
		end
		function Pr.grow(t: number, scale: number, dur: number?)
			table.insert(Pr.grows, { t = t, t1 = t + (dur or 0.25), v = scale })
		end
		function Pr.show(t: number)
			table.insert(Pr.shows, { t = t, v = true })
		end
		function Pr.hide(t: number)
			table.insert(Pr.shows, { t = t, v = false })
		end
		return Pr
	end
	local function targetOf(x: any): any
		return x
	end
	for _, s in ipairs(SHOTS) do
		s.setName = "beach"
		s.look = REC.look
		s.actors = {}
		s.props = {}
		s.camMove = nil
		s.accents = {}
		s.sfxList = {}
		s.cards = {}
		s.poofs = {}
		function s.w(i: number): number
			return wordS(i) - s.t0
		end
		function s.we(i: number): number
			return wordE(i) - s.t0
		end
		function s.set(name: string, look: string?)
			s.setName = name
			s.look = look or s.look
		end
		function s.add(key: string, o: any?): any
			local A = newActor(s, key, o or {})
			table.insert(s.actors, A)
			if #s.actors > 5 then
				say("[Reel] check ACTORS " .. s.id .. " has more than 5 actors")
			end
			return A
		end
		function s.prop(kind: string, o: any?): any
			local Pr = newProp(s, kind, o or {})
			table.insert(s.props, Pr)
			if #s.props > 6 then
				say("[Reel] check PROPS " .. s.id .. " has more than 6 props")
			end
			return Pr
		end
		-- one camera move per shot
		function s.push(target: any, d0: any, d1: any, o: any?)
			s.camMove = { kind = "push", target = targetOf(target), d0 = d0, d1 = d1 or d0, o = o or {} }
		end
		function s.orbit(target: any, o: any)
			s.camMove = { kind = "orbit", target = target, o = o or {} }
		end
		function s.track(a: any, b: any, dist: number?, o: any?)
			s.camMove = { kind = "track", a = a, b = b, dist = dist, o = o or {} }
		end
		-- over the near actor b's shoulder onto actor a (b is filmed from behind: marked away automatically)
		function s.ots(a: any, b: any, o: any?)
			b.away = true
			s.camMove = { kind = "ots", a = a, b = b, o = o or {} }
		end
		function s.glide(p0: { number }, p1: { number }, aim0: { number }, aim1: { number }?, o: any?)
			s.camMove = { kind = "glide", p0 = p0, p1 = p1, aim0 = aim0, aim1 = aim1 or aim0, o = o or {} }
		end
		function s.drone(target: any, o: any)
			s.camMove = { kind = "drone", target = target, o = o or {} }
		end
		function s.crash(t: number, amount: number?)
			table.insert(s.accents, { kind = "crash", t = t, v = amount or 0.62 })
		end
		function s.whip(t: number)
			table.insert(s.accents, { kind = "whip", t = t })
		end
		function s.shake(amt: number, t0: number, t1: number)
			table.insert(s.accents, { kind = "shake", t = t0, t1 = t1, v = amt })
		end
		function s.sfx(t: number, kind: string, params: any?, gainDb: number?)
			table.insert(s.sfxList, { t = t, kind = kind, params = params, gain = gainDb })
		end
		function s.poof(t: number, pos: { number })
			table.insert(s.poofs, { t = t, pos = pos })
			s.sfx(t, "poof")
		end
		function s.fx(name: string, params: any?)
			s.fxName = name
			s.fxParams = params or {}
		end
		-- "linear" = the old pose-to-pose tweens for every actor in this shot (default: weighted motion, kit 06_motion)
		function s.motion(mode: string?)
			s.motionMode = mode
		end
		function s.card(t0: number, t1: number, text: string)
			table.insert(s.cards, { t = t0, t1 = t1, text = text })
		end
		s.fn(s)
		for _, A in ipairs(s.actors) do
			for _, l in ipairs({ A.faces, A.poses, A.moves, A.turns, A.looks, A.talks, A.jumps, A.nods, A.shakes, A.holds, A.anims, A.clips }) do
				sortKeys(l)
			end
		end
		if not s.camMove and s.actors[1] then
			s.camMove = { kind = "push", target = s.actors[1], d0 = "MED", d1 = "MED", o = {}, auto = true } -- auto: the runner picks the size
		end
	end
	-- shot grammar checks (code only, before anything is built)
	for i = 2, #SHOTS do
		local a, b = SHOTS[i - 1].camMove, SHOTS[i].camMove
		if a and b and a.kind == "push" and b.kind == "push" and a.d1 == "CU" and b.d0 == "CU" and a.target and b.target and a.target.key == b.target.key then
			say("[Reel] check CU2 " .. SHOTS[i].id .. ": two close-ups of the same person in a row")
		end
	end

	REC.words = WORDS
	REC.wordS = wordS
	REC.wordE = wordE
	return REC
end

-- the final timeline for the cloud tools: shots = [{id, s, e}], cues = [{t, kind, params, gain_db}] (seconds)
function ReelRec.exports(REC: any): ({ any }, { any })
	local shots, cues = {}, {}
	local prevSet: string? = nil
	local function place(n: string): string -- dock/dockout and beach/beachland are the same place
		return (string.gsub(string.gsub(n, "out$", ""), "land$", ""))
	end
	for _, s in ipairs(REC.shots) do
		table.insert(shots, { id = s.id, s = s.t0, e = s.t1, note = s.what })
		if prevSet and place(s.setName) ~= place(prevSet) then
			table.insert(cues, { t = s.t0, kind = "whoosh", params = {}, gain_db = -3, auto = true }) -- place change
		end
		prevSet = s.setName
		for _, c in ipairs(s.sfxList) do
			table.insert(cues, { t = s.t0 + c.t, kind = c.kind, params = c.params or {}, gain_db = c.gain or 0 })
		end
		for _, a in ipairs(s.accents) do
			if a.kind == "crash" then
				local near = false
				for _, c in ipairs(s.sfxList) do
					if math.abs(c.t - a.t) < 0.1 then
						near = true
					end
				end
				if not near then
					table.insert(cues, { t = s.t0 + a.t, kind = "zip", params = {}, gain_db = 0, auto = true })
				end
			elseif a.kind == "whip" then
				table.insert(cues, { t = s.t0 + a.t, kind = "whoosh", params = { length = 0.25 }, gain_db = 0, auto = true })
			end
		end
	end
	table.sort(cues, function(a, b)
		return a.t < b.t
	end)
	for i, c in ipairs(cues) do
		c.seed = c.seed or i -- sound.py varies each cue by its seed
	end
	return shots, cues
end

return ReelRec

end)()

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

-- ============================================================ weighted motion (engine upgrade Dec 14, ACTING lane)
-- Fable (best4): pose-to-pose tweens with no weight or arcs score 0-1 on acting. Pose changes, clip blends and look turns
-- were one 0.18 s smoothstep between two angle sets. Now, by default, every joint move
--  1. starts on a stagger: the head leads, the torso follows, the hips, then the arms trail (STAGGER, 0-0.065 s);
--  2. on a big move (>= BIG rad) first dips the other way: anticipation, <= ANT_MAX rad over ANT_T s;
--  3. eases in-out cubic to a point a little past the target: overshoot <= OVER_MAX rad;
--  4. settles back onto the target over SETTLE s (ease in-out), then holds exactly on it.
-- Arms (R6 maths: CFrame.Angles = Rx*Ry*Rz; on a forward-horizontal arm z only twists it; crossing needs y): only the
-- raise (x) gets anticipation/overshoot. A y or z overshoot on folded or raised arms pushes the hand into the body, and
-- a y/z anticipation on an uncrossing arm would swing it in, so y and z only ease. The arm moves on an arc: turning IN
-- across the body (y in, or z in) waits ARC_LAG for the arm to come forward first; turning OUT leads and the raise
-- trails (uncross, then drop), and a big raise bows out to the side on the way (ARC_OUT). kit/motioncheck.luau runs
-- every pose pair and every clip through the R6 joint model: no new path goes into the head or torso.
-- Opt out (old linear tweens and breathing, exactly): s.motion("linear") for a shot, s.add(key, { motion = "linear" })
-- or A.motion("linear") for one actor.
local MOTION = {
	STAGGER = { Neck = 0, Waist = 0.025, RightHip = 0.035, LeftHip = 0.035, RightShoulder = 0.05, LeftShoulder = 0.065 },
	BIG = 0.5, -- rad: moves at least this big anticipate
	ANT_T = 0.08, -- s
	ANT_MAX = 0.1, -- rad
	ANT_FRAC = 0.12, -- of the move
	SMALL = 0.15, -- rad: moves under this neither anticipate nor overshoot
	OVER_MAX = 0.12, -- rad
	OVER_FRAC = 0.1, -- of the move
	SETTLE = 0.15, -- s
	ARC_LAG = 0.07, -- s
	ARC_OUT = 0.14, -- rad of sideways bow at the middle of a full raise
	X_MAX = 3.08, -- an overshoot never takes a raise past straight up
	-- clips: per-joint time offsets (s) inside a clip (head ahead of the keys, arms behind) and the overshoot at a
	-- one-shot clip's last key
	CLIP_LEAD = { Neck = 0.035, Waist = 0.01, RightHip = 0, LeftHip = 0, RightShoulder = -0.03, LeftShoulder = -0.04 },
	CLIP_OVER = 0.08, -- of the last segment's move, <= OVER_MAX
}
local ZERO3 = { 0, 0, 0 }
local function easeIO3(u: number): number
	u = math.clamp(u, 0, 1)
	if u < 0.5 then
		return 4 * u * u * u
	end
	local v = -2 * u + 2
	return 1 - v * v * v / 2
end
local function moveMain(mag: number): number
	return math.clamp(0.1 + 0.06 * mag, 0.12, 0.28) -- shots run ~1 s (Part 1 median 0.98): a full raise lands by ~0.35 s
end
-- the share of a move of size mag (rad) done el s after it started; dips below 0 (anticipation) and passes 1
-- (overshoot) when allowed, then sits on exactly 1
local function moveFrac(el: number, mag: number, ant: boolean, over: boolean): number
	if el <= 0 then
		return 0
	end
	local a = (ant and mag >= MOTION.BIG) and math.min(MOTION.ANT_FRAC, MOTION.ANT_MAX / mag) or 0
	local antT = a > 0 and MOTION.ANT_T or 0
	local o = (over and mag >= MOTION.SMALL) and math.min(MOTION.OVER_FRAC, MOTION.OVER_MAX / mag) or 0
	local main = moveMain(mag)
	if el < antT then
		return -a * math.sin(el / antT * math.pi / 2)
	end
	el -= antT
	if el < main then
		return -a + (1 + o + a) * easeIO3(el / main)
	end
	el -= main
	if el < MOTION.SETTLE then
		return 1 + o * (1 - easeIO3(el / MOTION.SETTLE))
	end
	return 1
end
local function isArm(name: string): boolean
	return name == "RightShoulder" or name == "LeftShoulder"
end
-- one joint from a to b ({x, y, z} radians, the pose list's values) el s after the move began. ra/rb (default a/b):
-- fixed ends the move's shape is chosen from (timing, which channel leads, anticipation/overshoot on or off), for a
-- blend whose ends keep moving (a clip playing under it), so the shape never flips mid-move
local function jointMove(name: string, a: { number }, b: { number }, el: number, ra: { number }?, rb: { number }?): (number, number, number)
	el -= MOTION.STAGGER[name] or 0.04
	local dx, dy, dz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
	if dx * dx + dy * dy + dz * dz < 1e-8 then
		return b[1], b[2], b[3]
	end
	local fa, fb = ra or a, rb or b
	local mag = math.max(0.02, math.sqrt((fb[1] - fa[1]) ^ 2 + (fb[2] - fa[2]) ^ 2 + (fb[3] - fa[3]) ^ 2))
	if not isArm(name) then
		local p = moveFrac(el, mag, true, true)
		return a[1] + dx * p, a[2] + dy * p, a[3] + dz * p
	end
	-- which way is "in": +y turns the right arm in across the body (-y the left) at any raise; z swings the arm about
	-- the torso's forward axis, so it carries a hanging arm OUT for +z (right) but a raised one (x past 90 deg) IN, over
	-- the head (04_poses: wave's z +0.4 puts the hand in front of the face). zOut(x) = the out direction of z at raise x,
	-- smooth through 0 at horizontal (where z only twists the arm).
	local inS = name == "RightShoulder" and 1 or -1
	local function zOut(xx: number): number
		return inS * math.cos(xx)
	end
	local ry, rz = fb[2] - fa[2], fb[3] - fa[3]
	local yIn = ry * inS > 0.05
	-- uncrossing leads only for a real cross (a forward arm turned in by y), else a tilt of y on a raised arm would
	-- hold the raise back while z swings it over the head
	local yOut = ry * inS < -0.3 and fa[1] > 0.5 and fa[1] < 2.4
	-- z moving in keeps pace with the raise (lagging it leaves a big z on a near-horizontal arm, which swings the block
	-- about its off-axis R6 pivot into the torso), and then y keeps pace too (folding by both at once, as authored)
	local zIn = rz * zOut(fb[1]) < -0.05
	-- z moving out leads only where z really swings the arm (hanging or overhead, not near horizontal)
	local zLead = rz * zOut(fa[1]) > 0.05 and math.abs(math.cos(fa[1])) > 0.5
	if zIn then
		yIn = false
	end
	local lag = MOTION.ARC_LAG
	local elX = (yOut or zLead) and not (yIn or zIn) and el - lag or el
	-- a folded start (turned in by y, or by z for where the arm is) is already against the body: no dip back into it;
	-- a folded end gets no overshoot past it
	local function folded(v: { number }): boolean
		return v[2] * inS > 0.3 or v[3] * zOut(v[1]) < -0.2
	end
	local antOn = not folded(fa)
	local px = moveFrac(elX, mag, antOn, not folded(fb))
	local x = a[1] + dx * px
	-- y and z wait out the raise's anticipation (else they lead it by ANT_T and the arm twists about its off-axis R6
	-- pivot into the torso before it moves); z keeps time with the raise unless it leads
	local antT = (antOn and mag >= MOTION.BIG) and MOTION.ANT_T or 0
	local py = moveFrac((yIn and el - lag or el) - antT, mag, false, false)
	local pz = moveFrac((zLead and el or elX) - antT, mag, false, false)
	local z = a[3] + dz * pz
	-- overhead (x > 2.2) the head is right there: an anticipation or overshoot never lifts the arm past the higher of its
	-- two poses; the extra goes into a swing outward instead (same size, then settles)
	local top = math.max(a[1], b[1])
	if top > 2.2 and x > top then
		z += math.sign(zOut(top)) * (x - top)
		x = top
	end
	if x > MOTION.X_MAX and b[1] <= MOTION.X_MAX and a[1] <= MOTION.X_MAX then
		x = MOTION.X_MAX
	end
	-- a big raise bows out to the side on the way (an arc, not a straight lerp between two angle sets)
	local bow = MOTION.ARC_OUT * math.clamp(math.abs(fb[1] - fa[1]) / 1.5, 0, 1)
	if bow > 0 then
		z += zOut(x) * bow * math.sin(math.pi * math.clamp(px, 0, 1))
	end
	return x, a[2] + dy * py, z
end
-- held-pose segments (each time the held pose changes: pose keys, act() returns), worked out once per actor from
-- curPose so they match it exactly
local function poseSegs(A: any, curPose: any): { any }
	if A._segs then
		return A._segs
	end
	local times = {}
	for _, k in ipairs(A.poses) do
		if k.t >= 0 then
			table.insert(times, k.t)
		end
		if k.act then
			table.insert(times, k.t + k.act)
		end
	end
	table.sort(times)
	local segs = { { t = -math.huge, v = (curPose(A, -0.5)) } }
	for _, t in ipairs(times) do
		local v = (curPose(A, t))
		if t > segs[#segs].t and v ~= segs[#segs].v then
			table.insert(segs, { t = t, v = v })
		end
	end
	A._segs = segs
	return segs
end
-- where joint `name` stands when segment i starts: the previous move evaluated at that moment, worked out in order from
-- the first segment and kept (a new pose starts from wherever the last move had got to: no pop when keys come fast)
local function segFrom(segs: { any }, i: number, P: any, name: string): { number }
	local seg = segs[i]
	seg.from = seg.from or {}
	local f = seg.from[name]
	if f then
		return f
	end
	local prevSeg = segs[i - 1]
	local tgt = (P[prevSeg.v] or P.rest)[name] or ZERO3
	if i == 2 then
		f = tgt
	else
		local x, y, z = jointMove(name, segFrom(segs, i - 1, P, name), tgt, seg.t - prevSeg.t)
		f = { x, y, z }
	end
	seg.from[name] = f
	return f
end
-- this joint's pose value at lt with weight (anticipation, stagger, overshoot, settle, arcs)
local function poseJoint(A: any, curPose: any, P: any, name: string, lt: number): (number, number, number)
	local segs = poseSegs(A, curPose)
	local i = 1
	for n = 2, #segs do
		if segs[n].t <= lt then
			i = n
		else
			break
		end
	end
	local tgt = (P[segs[i].v] or P.rest)[name] or ZERO3
	if i == 1 then
		return tgt[1], tgt[2], tgt[3]
	end
	return jointMove(name, segFrom(segs, i, P, name), tgt, lt - segs[i].t)
end
-- secondary motion on a standing actor (added after clips, so nobody is frozen under a held clip or pose): breathing
-- in the chest and shoulders, small held head turns that change every ~1.5-2.3 s, a slow weight shift at the hips
-- with the waist leaning against it. ph = the actor's own phase. Returns dx, dy, dz for the joint.
local function hash01(n: number): number
	local v = math.sin(n * 12.9898 + 78.233) * 43758.5453
	return v - math.floor(v)
end
local function secondary(name: string, t: number, ph: number, w: number): (number, number, number)
	if w <= 0 then
		return 0, 0, 0
	end
	local breath = math.sin((t + ph) * 2 * math.pi / 3.6) -- one breath every 3.6 s
	local sway = math.sin((t + ph) * 2 * math.pi / 6.5) -- weight from foot to foot every 6.5 s
	if name == "Waist" then
		return 0.022 * breath * w, 0, -0.03 * sway * w
	elseif name == "RightShoulder" or name == "LeftShoulder" then
		return 0.02 * breath * w, 0, 0
	elseif name == "RightHip" or name == "LeftHip" then
		return 0, 0, 0.03 * sway * w -- both legs lean one way: the hips slide over the standing foot
	elseif name == "Neck" then
		-- micro-turns: a new small aim each beat, reached in 0.18 s and held (eyes-led, like a person listening)
		local beat = 1.5 + 0.8 * hash01(math.floor(ph * 7))
		local u = (t + ph) / beat
		local n = math.floor(u)
		local k = easeIO3((u - n) * beat / 0.18)
		local y0, y1 = (hash01(n) - 0.5) * 0.14, (hash01(n + 1) - 0.5) * 0.14
		local x0, x1 = (hash01(n + 0.5) - 0.5) * 0.06, (hash01(n + 1.5) - 0.5) * 0.06
		return (x0 + (x1 - x0) * k - 0.012 * breath) * w, (y0 + (y1 - y0) * k) * w, 0
	end
	return 0, 0, 0
end
-- clip keys as a smooth curve (monotone cubic per channel: the joint flows through the keys without stopping at each
-- one, and never goes past the values on either side, so no new reach); u per joint is shifted by CLIP_LEAD
local function hermite(p0: number, p1: number, m0: number, m1: number, h: number, s: number): number
	local s2, s3 = s * s, s * s * s
	return (2 * s3 - 3 * s2 + 1) * p0 + (s3 - 2 * s2 + s) * h * m0 + (-2 * s3 + 3 * s2) * p1 + (s3 - s2) * h * m1
end
local function slope(keys: { any }, i: number, jn: string, ch: number, loop: boolean, dur: number): number
	-- Fritsch-Carlson style: zero at a turning point, else the harmonic mean of the two side slopes
	local n = #keys
	local function val(j: number): number
		local v = keys[j][2][jn]
		return v and v[ch] or 0
	end
	local ip, inn = i - 1, i + 1
	local tp, tn
	if loop then
		-- the last key repeats the first on a loop
		if i == 1 or i == n then
			ip, inn = n - 1, 2
			tp, tn = keys[n - 1][1] - dur, keys[2][1]
		end
	elseif i == 1 or i == n then
		return 0
	end
	tp = tp or keys[ip][1]
	tn = tn or keys[inn][1]
	local t0 = keys[i][1]
	if i == n and loop then
		t0 = 0
	end
	local hp, hn = t0 - tp, tn - t0
	if hp <= 0 or hn <= 0 then
		return 0
	end
	local dp, dn = (val(i) - val(ip)) / hp, (val(inn) - val(i)) / hn
	if dp * dn <= 0 then
		return 0
	end
	return 2 / (1 / dp + 1 / dn) * 0.5 * (hp + hn) / math.max(hp, hn) -- harmonic mean, eased on uneven spacing
end
local function clipCurve(c: any, jn: string, u: number): { number }?
	local keys = c.keys
	local n = #keys
	if c.loop then
		u = u % c.dur
	end
	-- one-shot: past the end the last key holds, after a small overshoot along the last move
	local over = 0
	if not c.loop and u > c.dur then
		over = u - c.dur
		u = c.dur
	end
	u = math.max(u, 0)
	local i = n - 1
	for j = 1, n - 1 do
		if u <= keys[j + 1][1] then
			i = j
			break
		end
	end
	local a, b = keys[i], keys[i + 1]
	local va, vb = a[2][jn], b[2][jn]
	if not va and not vb then
		return nil
	end
	va = va or ZERO3 -- as clipAt: a joint new in b comes from 0, one missing from b holds a's value
	vb = vb or va
	local h = b[1] - a[1]
	local s = h > 0 and math.clamp((u - a[1]) / h, 0, 1) or 1
	local out = {}
	for ch = 1, 3 do
		if a[2][jn] == nil or b[2][jn] == nil then
			out[ch] = va[ch] + (vb[ch] - va[ch]) * easeIO3(s)
		else
			out[ch] = hermite(va[ch], vb[ch], slope(keys, i, jn, ch, c.loop, c.dur), slope(keys, i + 1, jn, ch, c.loop, c.dur), h, s)
		end
	end
	if over > 0 and not c.loop and n >= 2 then
		local lp = keys[n - 1][2][jn] or ZERO3
		local d = { vb[1] - lp[1], vb[2] - lp[2], vb[3] - lp[3] }
		if isArm(jn) then
			d[2], d[3] = 0, 0 -- arms overshoot on the raise only (see jointMove)
		end
		local mag = math.sqrt(d[1] * d[1] + d[2] * d[2] + d[3] * d[3])
		if mag >= MOTION.SMALL then
			local amt = math.min(MOTION.CLIP_OVER, MOTION.OVER_MAX / mag)
			local e = over / (MOTION.SETTLE + 0.1)
			local bump = e < 1 and math.sin(math.pi * e) * (1 - e) * 1.54 or 0 -- peaks at 1 near e = 0.35
			for ch = 1, 3 do
				out[ch] += d[ch] * amt * bump
			end
			if isArm(jn) and out[1] > MOTION.X_MAX and vb[1] <= MOTION.X_MAX then
				out[1] = MOTION.X_MAX
			end
		end
	end
	return out
end
local function clipAtW(c: any, u: number): { [string]: { number } }
	local out = {}
	local names = {}
	for _, k in ipairs(c.keys) do
		for jn in pairs(k[2]) do
			names[jn] = true
		end
	end
	for jn in pairs(names) do
		local v = clipCurve(c, jn, u + (MOTION.CLIP_LEAD[jn] or 0))
		if v then
			out[jn] = v
		end
	end
	return out
end

-- ============================================================ acting that reads on camera (engine pass 2, Dec 14)
-- Fable (F27): acting only +0.2, "most poses read unchanged": the weighted moves were right but small, and an actor
-- with no new key stood nearly still for the whole shot. Three defaults (off with motion "linear", like the rest):
--  1. ACCENT: on the word a face, pose or stock emote changes, the head and torso make a beat that fits the new
--     feeling (shock = chin up + lean back, sad = head drops + lean in, angry = lean in, sly = head tilt, happy =
--     chin up + tilt, else a nod), peaking at ACC_RISE s and settling to ACC_HOLD of it (a new attitude that holds
--     until the next beat, so the first and last frames of a shot differ).
--  2. IDLE BOOST: a stretch of more than IDLE_AFTER s with nothing going on (no key, clip, talk, emote or move) gets a
--     bigger, faster breath/weight shift and wider head turns (idleExtra(), boost 0..1). Busy actors keep the small one.
--  3. HEAD: talking bobs and tilts the head on the syllables; a look() turns the body a share of the way after the head
--     (the neck takes the same share back, so the gaze lands where it was keyed).
MOTION.ACC_RISE = 0.14
MOTION.ACC_SETTLE = 0.32
MOTION.ACC_HOLD = 0.45
MOTION.ACC_HANDOVER = 0.2 -- s: the last beat's held part hands over to a new one
MOTION.ACC_MERGE = 0.15 -- s: a face and a pose key this close are one beat
MOTION.IDLE_AFTER = 0.4
MOTION.IDLE_RAMP = 0.25
MOTION.LOOK_BODY = 0.5 -- share of a look() the body turns (RootJoint, half strength: ~25% of the turn in the world)
MOTION.LOOK_LAG = 0.12
MOTION.EMOTE_IN = 0.45 -- s: a stock emote's weight comes in/out over this (was 0.2 s: s29's cheer threw YWyn's arms
-- from his sides to straight up in ~0.1 s; peak blend speed now 3.3/s instead of 7.5/s)
MOTION.EMOTE_WARP = 0.35 -- s: an emote's own clock starts at rest and reaches full speed after this
-- Neck / Waist peaks per beat kind ({ x, y, z }: x = chin up / lean back, z = tilt). Waist runs at half strength on R6.
local ACC_KINDS: { [string]: { Neck: { number }, Waist: { number } } } = {
	back = { Neck = { 0.22, 0, 0.04 }, Waist = { 0.24, 0, 0 } },
	down = { Neck = { -0.26, 0, 0.05 }, Waist = { -0.2, 0, 0 } },
	fwd = { Neck = { -0.1, 0, 0 }, Waist = { -0.26, 0, 0 } },
	tilt = { Neck = { -0.04, 0.06, 0.2 }, Waist = { -0.06, 0, 0.06 } },
	up = { Neck = { 0.18, 0, 0.1 }, Waist = { 0.12, 0, 0 } },
	nod = { Neck = { -0.2, 0, 0.07 }, Waist = { -0.1, 0, 0 } },
}
local ACC_FACE: { [string]: string } = {
	shock = "back", gasp = "back", scared = "back", oops = "back", lookup = "back",
	sad = "down", cry = "down", sleepy = "down", bored = "down", worried = "down",
	angry = "fwd", yell = "fwd", determined = "fwd",
	suspicious = "tilt", confused = "tilt", sly = "tilt", smug = "tilt",
	happy = "up", joy = "up", laugh = "up", grin = "up", proud = "up",
}
local ACC_POSE: { [string]: string } = {
	shock = "back", recoil = "back", hands_head = "back", slump = "down", facepalm = "down", hold = "down", phone = "down",
	fists = "fwd", reach = "fwd", give = "fwd", point = "fwd", point_l = "fwd", think = "tilt", shrug = "tilt",
	cheer = "up", wave = "up",
}
local ACC_EMOTE: { [string]: string } = { cheer = "up", wave = "up", laugh = "up", point = "fwd" }
-- poses with the hands on the head: the head's beat shrinks to this share (motioncheck: else the head nods into the hands)
local ACC_NECK_SCALE: { [string]: number } = { hands_head = 0.2 }
-- the actor's beats, worked out once: { t, kind, sgn }
local function accentEvents(A: any, curPose: any): { any }
	if A._acc then
		return A._acc
	end
	local ev = {}
	for i, f in ipairs(A.faces) do
		if f.t >= 0 and i > 1 and f.v ~= A.faces[i - 1].v then
			table.insert(ev, { t = f.t, kind = ACC_FACE[f.v] or "nod", face = true })
		end
	end
	local segs = poseSegs(A, curPose)
	for i = 2, #segs do
		if segs[i].t >= 0 then
			table.insert(ev, { t = segs[i].t, kind = ACC_POSE[segs[i].v] or "nod" })
		end
	end
	for _, k in ipairs(A.anims or {}) do
		if k.t >= 0 and k.v and k.v ~= "sit" then
			table.insert(ev, { t = k.t, kind = ACC_EMOTE[k.v] or "nod" })
		end
	end
	table.sort(ev, function(a, b)
		return a.t < b.t
	end)
	-- merge beats that land together (the face says what it means: it wins)
	local out = {}
	for _, e in ipairs(ev) do
		local last = out[#out]
		if last and e.t - last.t < MOTION.ACC_MERGE then
			if e.face and not last.face then
				last.kind, last.face = e.kind, true
			end
		else
			table.insert(out, e)
		end
	end
	local h = #A.key
	for i, e in ipairs(out) do
		e.sgn = (i + h) % 2 == 0 and 1 or -1
	end
	A._acc = out
	return out
end
-- the beat envelope el s after it: up to 1 at ACC_RISE, then down to ACC_HOLD
local function accEnv(el: number): number
	if el <= 0 then
		return 0
	end
	if el < MOTION.ACC_RISE then
		return smooth(el / MOTION.ACC_RISE)
	end
	el -= MOTION.ACC_RISE
	return 1 - (1 - MOTION.ACC_HOLD) * easeIO3(el / MOTION.ACC_SETTLE)
end
local function accVec(e: any, name: string): { number }?
	local v = ACC_KINDS[e.kind] and ACC_KINDS[e.kind][name]
	if not v then
		return nil
	end
	return { v[1], v[2] * e.sgn, v[3] * e.sgn }
end
-- Neck / Waist offset from the beats at lt (the last beat over the held part of the one before, handed over smoothly)
local function accentAt(A: any, curPose: any, name: string, lt: number): (number, number, number)
	if name ~= "Neck" and name ~= "Waist" then
		return 0, 0, 0
	end
	local ev = accentEvents(A, curPose)
	local i = 0
	for n, e in ipairs(ev) do
		if e.t <= lt then
			i = n
		else
			break
		end
	end
	if i == 0 then
		return 0, 0, 0
	end
	local e = ev[i]
	local el = lt - e.t
	local x, y, z = 0, 0, 0
	local v = accVec(e, name)
	if v then
		local k = accEnv(el)
		x, y, z = v[1] * k, v[2] * k, v[3] * k
	end
	if i > 1 then
		local pv = accVec(ev[i - 1], name)
		if pv then
			local k = accEnv(e.t - ev[i - 1].t) * (1 - smooth(el / MOTION.ACC_HANDOVER))
			x, y, z = x + pv[1] * k, y + pv[2] * k, z + pv[3] * k
		end
	end
	return x, y, z
end
-- 0..1: the actor is in a stretch of more than IDLE_AFTER s with nothing going on (no beat, look, nod, jump, talk,
-- move, timed clip or emote): the whole stretch gets the boost, faded over IDLE_RAMP at its ends (a shot with no keys
-- for this actor is boosted from its first frame). animLoops = which stock emotes loop (kit ANIMS).
local function idleBoost(A: any, curPose: any, lt: number, animLoops: { [string]: boolean }): number
	local last, nxt = -math.huge, math.huge
	local function upd(t0: number, t1: number) -- something went on from t0 to t1
		if t0 <= lt then
			last = math.max(last, math.min(t1, lt))
		end
		if t0 > lt then
			nxt = math.min(nxt, t0)
		end
	end
	for _, e in ipairs(accentEvents(A, curPose)) do
		upd(e.t, e.t + MOTION.ACC_RISE + MOTION.ACC_SETTLE)
	end
	for _, k in ipairs(A.looks) do
		if k.t >= 0 then
			upd(k.t, k.t + 0.35)
		end
	end
	for _, k in ipairs(A.nods) do
		upd(k.t, k.t + 0.35)
	end
	for _, k in ipairs(A.shakes) do
		upd(k.t, k.t + 0.5)
	end
	for _, k in ipairs(A.jumps) do
		upd(k.t, k.t + 0.45)
	end
	for _, k in ipairs(A.talks) do
		upd(k.t, k.t1)
	end
	for _, k in ipairs(A.moves) do
		upd(k.t, k.t1)
	end
	-- a clip or emote is busy for its dur, else until it has played through (a loop: until the next key)
	local function keyed(list: { any }, len: (any) -> number)
		for i, k in ipairs(list) do
			if k.v then
				local nk = list[i + 1]
				local e = k.t + (k.dur or len(k))
				if nk then
					e = math.min(e, nk.t)
				end
				upd(math.max(k.t, -10), e)
			end
		end
	end
	keyed(A.clips, function(k: any): number
		local c = CLIPS[k.v]
		if not c then
			return 0
		end
		return c.loop and math.huge or c.dur / math.max(k.speed or 1, 0.05) + 0.2
	end)
	keyed(A.anims or {}, function(k: any): number
		return (animLoops[k.v] or k.v == "sit") and math.huge or 2.0
	end)
	if nxt - last <= MOTION.IDLE_AFTER then
		return 0
	end
	return smooth((lt - last) / MOTION.IDLE_RAMP) * smooth((nxt - lt) / MOTION.IDLE_RAMP)
end
-- extra secondary motion for an idle actor (boost 0..1), on top of secondary()
local function idleExtra(name: string, t: number, ph: number, b: number): (number, number, number)
	if b <= 0 then
		return 0, 0, 0
	end
	local br = math.sin((t + ph) * 2 * math.pi / 2.2) -- a fuller, quicker breath
	local sh = math.sin((t + ph) * 2 * math.pi / 3.0 + 1.1) -- weight from foot to foot
	if name == "Waist" then
		return 0.04 * br * b, 0.05 * math.sin((t + ph) * 2 * math.pi / 4.1) * b, -0.06 * sh * b
	elseif name == "RightShoulder" or name == "LeftShoulder" then
		return 0.035 * br * b, 0, 0
	elseif name == "RightHip" or name == "LeftHip" then
		return 0, 0, 0.06 * sh * b
	elseif name == "Neck" then
		-- wider held head turns (a new aim each ~1.1-1.6 s, reached in 0.22 s) and a tilt that drifts
		local beat = 1.1 + 0.5 * hash01(math.floor(ph * 5) + 3)
		local u = (t + ph) / beat
		local n = math.floor(u)
		local k = easeIO3((u - n) * beat / 0.22)
		local y0, y1 = (hash01(n + 7) - 0.5) * 0.3, (hash01(n + 8) - 0.5) * 0.3
		return -0.02 * br * b, (y0 + (y1 - y0) * k) * b, 0.06 * math.sin((t + ph) * 2 * math.pi / 3.3) * b
	end
	return 0, 0, 0
end
-- talking: the head bobs on the syllables and tilts, the chest leans with it (w = how much they are talking, 0..1)
local function talkHead(name: string, t: number, ph: number, w: number): (number, number, number)
	if w <= 0 then
		return 0, 0, 0
	end
	if name == "Neck" then
		return 0.08 * math.sin((t + ph) * 2 * math.pi / 0.52) * w, 0.05 * math.sin((t + ph) * 2 * math.pi / 1.7) * w,
			0.06 * math.sin((t + ph) * 2 * math.pi / 1.3 + 0.6) * w
	elseif name == "Waist" then
		return -0.04 * (0.5 + 0.5 * math.sin((t + ph) * 2 * math.pi / 1.04)) * w, 0, 0
	end
	return 0, 0, 0
end
-- stock emote weight el s after its key (weighted = eased over EMOTE_IN, else the old 0.2 s smoothstep)
local function emoteW(el: number, weighted: boolean): number
	if weighted then
		return smooth(el / MOTION.EMOTE_IN)
	end
	return smooth(el / 0.2)
end
-- an emote's clock el s after its key: starts at speed 0, full speed from EMOTE_WARP (so a clip whose first frames
-- throw the arms up plays them slowly while its weight comes in)
local function emoteClock(el: number, weighted: boolean): number
	local B = MOTION.EMOTE_WARP
	if not weighted or el <= 0 then
		return el
	end
	if el < B then
		return el * el / (2 * B)
	end
	return el - B / 2
end

-- ============================================================ load the part file + words
local partFn = require(ReplicatedStorage:WaitForChild("ReelShots")) :: any
local wordsMod = ReplicatedStorage:FindFirstChild("ReelWords")
local REC = ReelRec.build(partFn, wordsMod and require(wordsMod) :: any or nil, { warn = warn, poses = POSES, faces = FACES })
local SHOTS: { any } = REC.shots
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
