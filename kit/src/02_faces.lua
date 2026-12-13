-- ============================================================ faces (drawn by us on a card in front of the head)
-- 28 faces + "blink"; any face can talk (the mouth opens and closes while the actor talks).
local FACES = {
	"neutral", "happy", "grin", "laugh", "joy", "shock", "gasp", "scared", "worried", "sad", "cry", "angry", "yell",
	"smug", "sly", "wink", "determined", "oops", "embarrassed", "love", "sleepy", "bored", "confused", "suspicious",
	"proud", "dizzy", "lookup", "talk",
}
local FACE = { guis = {} :: { [Model]: any } }
do
	local INK = Color3.fromRGB(28, 24, 22)
	local WHITE = Color3.new(1, 1, 1)
	local BLUSH = Color3.fromRGB(255, 150, 150)
	local TEAR = Color3.fromRGB(120, 190, 255)
	local RED = Color3.fromRGB(220, 60, 70)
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
	-- an arc: a ring stroke clipped to its lower half (smile) or upper half (frown)
	local function arc(parent: Instance, x: number, y: number, w: number, smile: boolean, thick: number)
		local clip = Instance.new("Frame")
		clip.AnchorPoint = Vector2.new(0.5, smile and 0 or 1)
		clip.Position = UDim2.fromScale(x, y)
		clip.Size = UDim2.fromScale(w, w * 0.5)
		clip.BackgroundTransparency = 1
		clip.ClipsDescendants = true
		clip.Parent = parent
		local ring = Instance.new("Frame")
		ring.Size = UDim2.fromScale(1, 2)
		ring.Position = UDim2.fromScale(0, smile and -1 or 0)
		ring.BackgroundTransparency = 1
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = ring
		local s = Instance.new("UIStroke")
		s.Thickness = thick
		s.Color = INK
		s.Parent = ring
		ring.Parent = clip
	end
	local function outline(fr: Frame, t: number)
		local st = Instance.new("UIStroke")
		st.Thickness = t
		st.Color = INK
		st.Parent = fr
	end
	-- the reference reels' anime eye: white sclera with an ink outline and a heavy top lash, a big dark pupil
	-- with two highlights (dx/dy move the pupil)
	local function animeEye(f: Instance, x: number, w: number, h: number, pupil: number, ox: number, oy: number)
		local sc = box(f, x, 0.43, w, h, WHITE, 0.45)
		outline(sc, 2.5)
		box(f, x + ox, 0.45 + oy, pupil, pupil * 1.25, INK, 1)
		box(f, x + ox + pupil * 0.18, 0.41 + oy, pupil * 0.36, pupil * 0.42, WHITE, 1)
		box(f, x + ox - pupil * 0.2, 0.49 + oy, pupil * 0.18, pupil * 0.2, WHITE, 1)
		box(f, x, 0.43 - h * 0.5, w * 1.12, 0.035, INK, 1, x < 0.5 and -6 or 6)
	end
	local function eye(f: Instance, x: number, kind: string, dx: number?, dy: number?)
		local ox, oy = dx or 0, dy or 0
		if kind == "wide" then
			animeEye(f, x, 0.21, 0.24, 0.1, ox, oy)
		elseif kind == "tiny" then -- shock: big whites, pin pupils
			local sc = box(f, x, 0.42, 0.22, 0.27, WHITE, 1)
			outline(sc, 2.5)
			box(f, x, 0.42, 0.045, 0.055, INK, 1)
		elseif kind == "closed" then -- happy arcs
			arc(f, x, 0.43, 0.15, false, 5)
		elseif kind == "shut" then -- flat line (blink, sleepy)
			box(f, x, 0.45, 0.14, 0.035, INK, 1)
		elseif kind == "half" then
			box(f, x, 0.45, 0.14, 0.045, INK, 1)
			box(f, x + ox, 0.48, 0.07, 0.055, INK, 1)
		elseif kind == "squint" then
			box(f, x, 0.45, 0.14, 0.05, INK, 1, x < 0.5 and 12 or -12)
		elseif kind == "heart" then
			box(f, x - 0.03, 0.41, 0.08, 0.08, RED, 1)
			box(f, x + 0.03, 0.41, 0.08, 0.08, RED, 1)
			box(f, x, 0.45, 0.08, 0.08, RED, 0.1, 45)
		elseif kind == "x" then
			box(f, x, 0.43, 0.15, 0.035, INK, 1, 45)
			box(f, x, 0.43, 0.15, 0.035, INK, 1, -45)
		else -- the default open eye (anime style); dx/dy move the pupil (look up / side)
			animeEye(f, x, 0.18, 0.18, 0.11, ox, oy)
		end
	end
	local function eyes(f: Instance, kind: string, dx: number?, dy: number?)
		eye(f, 0.34, kind, dx, dy)
		eye(f, 0.66, kind, dx, dy)
	end
	local function brows(f: Instance, kind: string)
		local y, rot, lift = 0.27, 0, 0
		if kind == "angry" then
			rot = 18
		elseif kind == "sad" then
			rot = -16
		elseif kind == "up" then
			lift = -0.05
		elseif kind == "high" then
			lift = -0.08
		elseif kind == "one" then -- one raised (sly, suspicious, confused)
			box(f, 0.34, 0.27, 0.18, 0.05, INK, 1, 0)
			box(f, 0.66, 0.2, 0.18, 0.05, INK, 1, -12)
			return
		end
		box(f, 0.34, y + lift - 0.02, 0.18, 0.05, INK, 1, rot)
		box(f, 0.66, y + lift - 0.02, 0.18, 0.05, INK, 1, -rot)
	end
	local function mouth(f: Instance, kind: string)
		if kind == "smile" then
			arc(f, 0.5, 0.62, 0.3, true, 6)
		elseif kind == "small" then
			arc(f, 0.5, 0.63, 0.18, true, 5)
		elseif kind == "frown" then
			arc(f, 0.5, 0.75, 0.24, false, 6)
		elseif kind == "open" then -- D-shaped open grin with teeth
			local m = box(f, 0.5, 0.67, 0.36, 0.2, INK, 0.5)
			box(m, 0.5, 0.15, 0.9, 0.3, WHITE, 0.3)
		elseif kind == "big" then -- laughing
			local m = box(f, 0.5, 0.68, 0.42, 0.26, INK, 0.5)
			box(m, 0.5, 0.12, 0.9, 0.24, WHITE, 0.3)
			box(m, 0.5, 0.8, 0.5, 0.3, Color3.fromRGB(230, 110, 120), 1)
		elseif kind == "o" then
			box(f, 0.5, 0.7, 0.13, 0.17, INK, 1)
		elseif kind == "O" then
			box(f, 0.5, 0.7, 0.2, 0.25, INK, 1)
		elseif kind == "line" then
			box(f, 0.5, 0.68, 0.2, 0.035, INK, 1)
		elseif kind == "smirk" then
			arc(f, 0.57, 0.62, 0.22, true, 5)
		elseif kind == "wavy" then
			for i = 0, 3 do
				box(f, 0.4 + i * 0.065, 0.69 + (i % 2) * 0.03, 0.08, 0.035, INK, 1, (i % 2 == 0) and 25 or -25)
			end
		elseif kind == "yell" then
			local m = box(f, 0.5, 0.7, 0.3, 0.24, INK, 0.35)
			box(m, 0.5, 0.82, 0.6, 0.3, Color3.fromRGB(230, 110, 120), 1)
		elseif kind == "flat" then
			box(f, 0.5, 0.7, 0.14, 0.03, INK, 1)
		end
	end
	local function blush(f: Instance)
		box(f, 0.24, 0.6, 0.12, 0.07, BLUSH, 1)
		box(f, 0.76, 0.6, 0.12, 0.07, BLUSH, 1)
	end
	local function draw(f: Frame, e: string, open: boolean)
		for _, c in ipairs(f:GetChildren()) do
			c:Destroy()
		end
		local m = "small"
		if e == "blink" then
			brows(f, "flat")
			eyes(f, "shut")
		elseif e == "happy" then
			brows(f, "flat")
			eyes(f, "closed")
			m = "smile"
			blush(f)
		elseif e == "grin" then
			brows(f, "up")
			eyes(f, "dot")
			m = "open"
		elseif e == "laugh" then
			brows(f, "up")
			eyes(f, "closed")
			m = "big"
		elseif e == "joy" then
			brows(f, "high")
			eyes(f, "closed")
			m = "big"
			blush(f)
		elseif e == "shock" then
			brows(f, "high")
			eyes(f, "tiny")
			m = "O"
		elseif e == "gasp" then
			brows(f, "up")
			eyes(f, "wide")
			m = "o"
		elseif e == "scared" then
			brows(f, "sad")
			eyes(f, "wide")
			m = "wavy"
			box(f, 0.83, 0.28, 0.05, 0.1, TEAR, 1)
		elseif e == "worried" then
			brows(f, "sad")
			eyes(f, "dot")
			m = "wavy"
		elseif e == "sad" then
			brows(f, "sad")
			eyes(f, "dot", 0, 0.02)
			m = "frown"
		elseif e == "cry" then
			brows(f, "sad")
			eyes(f, "closed")
			m = "frown"
			for _, x in ipairs({ 0.3, 0.7 }) do
				box(f, x, 0.58, 0.05, 0.22, TEAR, 1)
			end
		elseif e == "angry" then
			brows(f, "angry")
			eyes(f, "dot")
			m = "frown"
		elseif e == "yell" then
			brows(f, "angry")
			eyes(f, "squint")
			m = "yell"
		elseif e == "smug" then
			brows(f, "one")
			eyes(f, "half")
			m = "smirk"
		elseif e == "sly" then
			brows(f, "angry")
			eyes(f, "half", 0.03)
			m = "smirk"
		elseif e == "wink" then
			brows(f, "up")
			eye(f, 0.34, "closed")
			eye(f, 0.66, "dot")
			m = "smile"
		elseif e == "determined" then
			brows(f, "angry")
			eyes(f, "dot")
			m = "line"
		elseif e == "oops" then
			brows(f, "sad")
			eyes(f, "wide", -0.03)
			m = "wavy"
			box(f, 0.82, 0.3, 0.06, 0.11, TEAR, 1)
		elseif e == "embarrassed" then
			brows(f, "sad")
			eyes(f, "closed")
			m = "wavy"
			blush(f)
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
		elseif e == "bored" then
			brows(f, "flat")
			eyes(f, "half")
			m = "flat"
		elseif e == "confused" then
			brows(f, "one")
			eyes(f, "dot", 0.02)
			m = "wavy"
		elseif e == "suspicious" then
			brows(f, "angry")
			eyes(f, "half", 0.035)
			m = "flat"
		elseif e == "proud" then
			brows(f, "up")
			eyes(f, "closed")
			m = "smirk"
		elseif e == "dizzy" then
			brows(f, "sad")
			eyes(f, "x")
			m = "wavy"
		elseif e == "lookup" then
			brows(f, "up")
			eyes(f, "dot", 0, -0.05)
			m = "o"
		elseif e == "talk" then
			brows(f, "flat")
			eyes(f, "dot")
			m = "open"
		else -- neutral
			brows(f, "flat")
			eyes(f, "dot")
			m = "small"
		end
		if open then -- talking: swap the mouth for an open one in the face's mood
			local sadish = e == "sad" or e == "cry" or e == "angry" or e == "worried" or e == "scared"
			mouth(f, sadish and "o" or "open")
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
