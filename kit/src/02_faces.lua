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
