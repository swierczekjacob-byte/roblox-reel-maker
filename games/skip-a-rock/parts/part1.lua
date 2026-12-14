-- ReelShots  (ModuleScript)  -- NOT part of the game: games/skip-a-rock/parts. Part 1 "The Last Skip".
-- Shots are keyed by WORD NUMBER (0-based) in ReelWords (parts/part1.words.lua, from the am_adam 1.4x take of
-- parts/part1.script.txt). A new take = regenerate the words,
-- every cut follows. API: kit/README.md.
-- Dec 13 review: shot grammar matched to @stickman.deadzone (2+ people ~37% of shots, props held out to the lens,
-- foreground layers, low lens for hero/punch, a little high for sad beats, no shot over 1.5 s but the end card).
return function(K: any)
	K.name("part1")
	K.look("gold")
	K.cast({
		Narr = "Narrator", Gus = "Gus", YGus = "YoungGus", YWyn = "YoungWyn", Mayor = "Mayor", Bea = "Bea", Finn = "Finn",
		Kid1 = "Kid1", Kid2 = "Kid2", C1 = "Crowd1", C2 = "Crowd2", C3 = "Crowd3", C4 = "Crowd4",
	})
	K.hideNpcs({ "Gus", "Puddle", "Bea", "Finn" }) -- the game's own copies step out while we film
	K.dress({
		sign = { kind = "sign", set = "beach", x = -8.5, z = -4, yaw = 0, text = "NO SKIPPING\nBY ORDER OF THE MAYOR" },
		pebbles = { kind = "pebbles", set = "beach", x = 3.5, z = 1.5 },
		-- the basement (Dec 14 set pass; F19 read "a plain wall, no trophies, no chains"): the code-built brick cellar
		-- (world.lua ROOMS.cellar) with the chained trophy table beside Gus under a bare bulb, and a wall of chained
		-- trophies behind him (in frame behind his head in the close-up)
		trophies = { kind = "trophies", set = "basement", x = 1.7, z = -1.2, width = 3.0, bulb = true },
		trophywall = { kind = "trophyshelf", set = "basement", x = 0, z = -4.0, width = 5.6 },
		-- free store dressing (ReplicatedStorage.ReelSets, inserted by the lane): busy backgrounds like the reference
		barrel = { kind = "model", model = "Market", child = "Barrel", set = "dock", x = -1.5, z = -2.6 },
		dockbox = { kind = "model", model = "Market", child = "BoxA", set = "dock", x = -1.4, z = -3.6, yaw = 15 },
		docklamp = { kind = "model", model = "Lantern", set = "dock", x = 1.5, z = -2.8 },
		boat = { kind = "model", model = "Boat", set = "underdock", x = 4.5, z = 1.5, yaw = 20 },
		stallA = { kind = "model", model = "Market", child = "StallA", set = "plaza", x = -9, z = -5, yaw = 20 },
		stallB = { kind = "model", model = "Market", child = "StallB", set = "plaza", x = 9, z = -5.5, yaw = -20 },
		lights = { kind = "model", model = "LightString", set = "plaza", x = 0, z = -4.5 },
		chair = { kind = "model", model = "BeachChair", set = "beach", x = -8.6, z = -3.2, yaw = 30 },
		lamppost = { kind = "model", model = "CityProps", child = "StreetLamp_Small_Var01", set = "street", x = -3.4, z = -3 },
		mailbox = { kind = "model", model = "CityProps", child = "Mailbox_01_A", set = "street", x = 3.6, z = -3.4 },
		-- gate 3 (Dec 13): "sets sparse, avatar showroom": every set gets layers behind the actors
		beachstall = { kind = "model", model = "Market", child = "StallC", set = "beach", x = -4.5, z = -7.5, yaw = 10 },
		beachlights = { kind = "model", model = "LightString", set = "beach", x = 2, z = -6.5 },
		beachbarrel = { kind = "model", model = "Market", child = "Barrel", set = "beach", x = 6, z = -4.2 },
		beachbox = { kind = "model", model = "Market", child = "BoxB", set = "beach", x = 6.8, z = -5.4, yaw = 25 },
		plazastall = { kind = "model", model = "Market", child = "StallC", set = "plaza", x = 0, z = -9, yaw = 0 },
		plazabarrel = { kind = "model", model = "Market", child = "Barrel", set = "plaza", x = -5.5, z = -3.6 },
		plazabench = { kind = "model", model = "CityProps", child = "MetalBench_01_A", set = "plaza", x = 5.5, z = -3.8, yaw = 0 },
		-- the narrator just moved in: moving boxes round his room
		movebox1 = { kind = "model", model = "Market", child = "BoxA", set = "bedroom", x = -4.2, z = -2.6, yaw = 12 },
		movebox2 = { kind = "model", model = "Market", child = "BoxB", set = "bedroom", x = 3.3, z = -2.6, yaw = -20 },
		movebox3 = { kind = "model", model = "Market", child = "BoxC", set = "bedroom", x = 3.9, z = -0.8, yaw = 40 },
		-- Dec 14 set pass (F19: "plaza half bare stone"): a market-day plaza. A 9:16 frame is narrow (MED shows about
		-- x +-2.6 at the actors, +-3.6 at z -5), so everything sits close in: lamps and a barrel just past the actors,
		-- cart and crates in the background, bunting over their heads, low planters in the lower corners of FULL shots and
		-- chalk hopscotch on the paving in front (flat, never blocks a lens). Plaza actors stand at |x| <= 3.5, z -2.6..3.2.
		-- (the old grey Planter_Round here was the 9.7-stud drum that read as a blank wall right of frame: gone)
		plazalampL = { kind = "lamp", set = "plaza", x = -4.2, z = -2.4 },
		plazalampR = { kind = "lamp", set = "plaza", x = 3.4, z = -4.0 },
		plazabunting = { kind = "bunting", set = "plaza", x = 0, z = -1.6, width = 15, height = 7.9, sag = 1.0 },
		plazacart = { kind = "cart", set = "plaza", x = -7.0, z = 1.8, yaw = 160 },
		plazacrates = { kind = "crates", set = "plaza", x = -3.6, z = -5.6, yaw = -10 },
		plazaflowersL = { kind = "flowers", set = "plaza", x = -3.0, z = 2.6, yaw = 10, width = 3.0 },
		plazaflowersR = { kind = "flowers", set = "plaza", x = 3.3, z = 3.0, yaw = -10, width = 3.0 },
		hopscotch = { kind = "hopscotch", set = "plaza", x = 0, z = 4.4 },
		plazanews = { kind = "model", model = "CityProps", child = "Newspaper_Stand_01_A", set = "plaza", x = -6.2, z = -1.0, yaw = 20 },
		-- the beach (backs to the lake; the waterline is ~2 studs behind z 0): a sandcastle, towel, umbrella and shells on
		-- the sand in front, reeds at the waterline, ducks out on the water behind. Seen reversed from beachland too.
		sandcastle = { kind = "sandcastle", set = "beach", x = -2.2, z = 3.4, yaw = 15 },
		towel = { kind = "towel", set = "beach", x = 1.4, z = 5.6, yaw = 20 },
		umbrella = { kind = "umbrella", set = "beach", x = 5.2, z = -1.2 },
		driftlog = { kind = "log", set = "beach", x = 7.4, z = -0.6, length = 3.0 },
		shells = { kind = "shells", set = "beach", x = 0.8, z = 3.0, radius = 4.2 },
		reedsL = { kind = "reeds", set = "beach", x = -4.0, z = -3.4 },
		reedsR = { kind = "reeds", set = "beach", x = 3.6, z = -3.6 },
		beachducks = { kind = "ducks", set = "beach", x = -1.6, z = -9.5, n = 4, heading = 70 },
		-- the dock: a rowboat tied alongside near the shore end, gear on the planks, life on the water round the end
		-- (kept off the stone's lane, x = 0 straight out)
		dockboat = { kind = "model", model = "Boat", set = "dock", x = 5.0, z = 3.0, yaw = 8, y = -0.7 },
		dockgear = { kind = "dockgear", set = "dock", x = -1.4, z = 2.6 },
		dockducks = { kind = "ducks", set = "dock", x = -3.4, z = -9.5, n = 3, heading = -40 },
		lilyL = { kind = "lilypads", set = "dock", x = -3.8, z = -5.2 },
		lilyR = { kind = "lilypads", set = "dock", x = 3.6, z = -7.5 },
		buoy = { kind = "buoy", set = "dock", x = -2.8, z = -16 },
	})
	-- interiors from free store models (the lane inserts them into ReplicatedStorage.ReelSets). The kit finds an open
	-- floor spot with furniture behind on its own (spot = "auto"); floor = studs from the model's bottom to its floor.
	K.sets({
		bedroom = { interior = "Bedroom", spot = "auto", floor = 2.6, fallback = "plaza", lamps = { { 0, 6, 0, 0.8, 16 } } },
		kidroom = { interior = "Bedroom2", spot = "auto", floor = 2.8, fallback = "bedroom", lamps = { { 0, 6, 0, 0.8, 16 } } },
		-- F16/F17: the empty LogHouse filmed as a bare lavender panel; the dressed log cabin reads as a cellar
		-- Dec 14: the Cabin read as a warm lounge (F19 "a plain wall"): a code-built brick cellar (world.lua ROOMS.cellar),
		-- dark walls, moonlight through a barred window, the bulb over the trophies + Gus's lantern as the keys; one dim fill
		basement = { interior = "@cellar", x = 0, z = 0, fallback = "underdock", lamps = { { -1.5, 6.5, 3.5, 0.35, 14 } } },
		cabin = { interior = "Cabin", spot = "auto", floor = 1.8, fallback = "plaza", lamps = { { 0, 6, 0, 2.2, 18 }, { 0, 4.5, -4, 1.2, 12 }, { 0, 4, 3.5, 1.4, 14 } } },
	})

	-- the stone skipping out across the lake from the dock end (rings where it touched); params: t (time offset), speed
	local fxParts: any = nil
	K.fx("skip", function(_s: any, lt: number, p: any, env: any)
		-- the shot checks rebuild the set folder before filming, which took the stone with it (runs F6/F7: no stone):
		-- rebuild whenever our parts are gone
		if fxParts and fxParts.stone.Parent == nil then
			fxParts = nil
		end
		if not fxParts then
			local stone = env.part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.18, 0.9, 0.9), Color = Color3.fromRGB(120, 128, 135), Material = Enum.Material.Slate })
			local glow = Instance.new("PointLight")
			glow.Range = 10
			glow.Brightness = 3
			glow.Color = Color3.fromRGB(255, 225, 170)
			glow.Parent = stone
			local rings = {}
			for i = 1, 14 do
				rings[i] = env.part({ Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.05, 1, 1), Color = Color3.fromRGB(235, 245, 255), Material = Enum.Material.SmoothPlastic, Transparency = 1 })
			end
			fxParts = { stone = stone, glow = glow, rings = rings }
		end
		-- size: the hook shots read the stone from far off (lane runs F6/H1: at size 1 the night stone was a still
		-- blurred dot on the far shore), so it can be drawn bigger with a brighter glow and wider rings
		local sz = p.size or 1
		fxParts.stone.Size = Vector3.new(0.18 * sz, 0.9 * sz, 0.9 * sz)
		fxParts.glow.Range = 10 * math.sqrt(sz)
		fxParts.glow.Brightness = 1.5 + sz * 0.5
		local base = env.sets.dockout
		-- out over the water = the dockout set's own facing (run F9: env.OUT is the lane's forward, which on the narrow
		-- Pond is not the dock's, so the stone skipped off frame to the right of every lake shot)
		local lv = base.LookVector
		local out = Vector3.new(lv.X, 0, lv.Z).Unit
		local from = base.Position + out * 2 + Vector3.new(0, 1.6, 0)
		-- the real water surface, found once by a ray at the terrain water 12 studs out: GameConfig.WaterLevel is not
		-- the Pond's surface here, so the stone ran under the water in every take (F1-F8: never seen)
		if not fxParts.wy then
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Include
			rp.FilterDescendantsInstances = { workspace.Terrain }
			rp.IgnoreWater = false
			local probe = from + out * 12
			local hit = workspace:Raycast(probe + Vector3.new(0, 60, 0), Vector3.new(0, -160, 0), rp)
			fxParts.wy = hit and hit.Position.Y or env.W
			print(string.format("[Reel] skip fx: water surface %.2f (WaterLevel %.2f, %s)", fxParts.wy, env.W, hit and hit.Material.Name or "no hit"))
		end
		local W = fxParts.wy :: number
		local t = lt + (p.t or 0)
		if t < 0 then -- not thrown yet: nothing sits glowing at the dock end (F18: a static glow by his feet)
			fxParts.stone.CFrame = CFrame.new(0, 5000, 0)
			fxParts.glow.Enabled = false
			for _, r in ipairs(fxParts.rings) do
				r.Transparency = 1
			end
			return
		end
		local speed = p.speed or 22
		local hop = 7
		local dist = math.max(t, 0) * speed
		local k = dist / hop
		local h = math.abs(math.sin(math.pi * k)) * 1.6 * math.max(0.35, 1 - k * 0.02) * math.max(1, sz * 0.6)
		local y = (t < 0.15) and (from.Y - (from.Y - W) * (math.max(t, 0) / 0.15)) or (W + 0.1 + h)
		local pos = from + out * dist
		fxParts.stone.CFrame = CFrame.new(pos.X, y, pos.Z) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(t * 25, 0, 0)
		local lit = p.glow == true or (env.look == "night" and p.glow ~= false)
		fxParts.glow.Enabled = lit
		-- a light inside a part never lights that part (run F11: "a big plain grey disc"): the glowing stone is neon
		fxParts.stone.Material = lit and Enum.Material.Neon or Enum.Material.Slate
		fxParts.stone.Color = lit and Color3.fromRGB(255, 150, 40) or Color3.fromRGB(120, 128, 135) -- deep gold: the pale gold bloomed to a white blob (gate 7)
		for i, r in ipairs(fxParts.rings) do
			local touchK = math.floor(k) - (i - 1)
			local age = (k - touchK) * hop / speed
			if touchK >= 1 and age < 1.6 then
				local rp = from + out * (touchK * hop)
				local size = (1 + age * 5) * math.max(1, sz * 0.7)
				r.Size = Vector3.new(0.05, size, size)
				r.CFrame = CFrame.new(rp.X, W + 0.06, rp.Z) * CFrame.Angles(0, 0, math.rad(90))
				r.Transparency = 0.3 + age / 1.6 * 0.7
			else
				r.Transparency = 1
			end
		end
	end)
	K.fx("none", function()
		if fxParts then
			fxParts.stone.CFrame = CFrame.new(0, 5000, 0)
			for _, r in ipairs(fxParts.rings) do
				r.Transparency = 1
			end
		end
	end)

	-- lake views from the dock end ("dockout" faces the lake: +z is out over the water)
	local function lake(s: any)
		s.glide({ 1.6, 2.6, -2.5 }, { 1.2, 2.4, -1.5 }, { 0, 0.6, 26 })
	end
	local function lakeLow(s: any)
		s.glide({ -1.2, 1.4, -1.5 }, { -1.0, 1.3, -0.8 }, { 0, 0.9, 40 }, nil, { fixed = true })
	end
	-- ---------------------------------------------------------------- reference grammar helpers (Dec 13 review)
	-- @stickman.deadzone shows a prop HELD OUT TO THE LENS: the prop big and sharp in the foreground, the face behind it.
	-- Our held stone is a thin disc seen edge-on from the front and sits at the hip in "hold", so it never read
	-- (sheets s23, s31c, s56, s58, s60). Here the actor takes the "give" pose (arms out ~80 deg: right hand ~1.5 studs to
	-- the actor's right, ~1.5 forward, ~3.4 up) and a free prop is placed AT that hand, turned to face the lens.
	-- f = 1: actor faces +z (the camera side), f = -1: actor faces away from the set (yaw "back").
	local function present(s: any, a: any, kind: string, x: number, z: number, f: number, o: any?)
		local op = o or {}
		local hx, hz = x + 1.5 * f, z + 1.75 * f
		local p = s.prop(kind, { pos = { hx, hz }, y = op.y or 3.05, yaw = op.yaw or 90, scale = op.scale or 1.1 })
		local back = op.back or 5.2 -- lens distance in front of the actor
		local lx = x + 1.15 * f
		s.glide(
			{ lx + 0.1 * f, op.h or 4.0, z + back * f },
			{ lx, (op.h or 4.0) - 0.05, z + (back - (op.push or 0.5)) * f },
			{ x + 0.95 * f, 3.75, z + 1.2 * f },
			nil,
			{ fov = op.fov or 70 }
		)
		return p
	end
	-- over-the-shoulder that keeps the near actor >= 4 studs from the lens and the line to the far face clear of the
	-- near head (passes ~0.45 over the near shoulder): far actor at {0, zf} facing +z, near actor at {0, zn} facing -z.
	local function ots(s: any, zf: number, zn: number, sx: number)
		s.glide({ 2.6 * sx, 4.5, zn + 3.4 }, { 2.4 * sx, 4.45, zn + 3.0 }, { 0, 4.4, zf }, nil, { fov = 62 })
	end

	local shot = K.shot

	-- HOOK: his first shot is always the hero facing us, low lens, a big pose (never a back of a head)
	-- Jacob Dec 13: "the hook needs to be better": open on a FACE (shocked, close, crash zoom) with the glowing stone
	-- skipping on the night lake right behind him, then the stone itself
	-- gate 6: "nothing strange is shown in the first 3 s": open on the impossible thing itself (the glowing stone
	-- skipping on the night lake by itself, close, a hit on frame 1), THEN the narrator's shocked face
	-- HOOK (gate 9: the empty-water shot inside the first 1.5 s read as nothing; the refs open on the forbidden rule
	-- or a face): frame 1 is the mayor at night jabbing at the NO SKIPPING sign, then the narrator's shocked face with
	-- the glowing stone hopping away behind him
	-- Hook director pass (team-hook, Dec 14), from 6 reference openings at 0/0.5/1/1.5/2.5 s: frame 0 is always a big
	-- readable face mid-reaction with something behind it (never empty scenery), the camera already moving, and the
	-- second shot widens to the place/people. Every frame has 2 depth layers; nobody stands still or in a row.
	shot("s01", 0, 3, "HOOK: the forbidden rule: the mayor at night slaps the NO SKIPPING sign, yelling across the frame at a kid caught mid-throw behind him (crash zoom)", function(s)
		s.set("beach", "night")
		-- turned to the sign (his right hand jabs at it, across the frame, never at the lens); face 3/4 to the lens
		-- the sign over his right shoulder (screen-left); he turns 40 deg to the kid on screen-right and jabs at her across
		-- the frame (never at the lens). Beach z < -2 is water: everyone stays inland of the sign.
		local m = s.add("Mayor", { pos = { -6.8, -2.4 }, yaw = -40, face = "yell" })
		m.clip(0, "jab", { speed = 1.3 })
		-- layer 2: a kid caught winding up a throw, frozen, eyes wide (the rule being broken: the story in one frame)
		local k = s.add("Kid1", { pos = { -4.9, -1.4 }, yaw = 25, pose = "wind", face = "scared", hold = "stone" })
		k.act(0.4, "recoil", 0.6)
		s.push(m, "MED", 5.6, { yaw = 30, h = -0.45, roll = 7 })
		s.crash(0.02, 0.9)
		s.shake(0.05, 0.02, 0.22)
		s.sfx(0, "impact")
		s.sfx(0.3, "tick")
		s.sfx(0.75, "tick")
	end)
	shot("s01b", 4, 6, "the narrator's shocked face at night, the glowing stone skipping across the lake right behind him", function(s)
		s.set("dockout", "night")
		s.fx("skip", { t = 0.6, glow = true, speed = 8, size = 3 })
		local n = s.add("Narr", { pos = { -1.8, -1 }, yaw = 180, face = "gasp" })
		n.act(0.2, "recoil", 0.45)
		n.look(0.22, 40, 8) -- whips round to look over his shoulder at it
		n.face(0.25, "shock")
		s.push(n, "MCU", 4.2, { yaw = 0, h = 0.9, roll = -5 })
		s.crash(0.02, 0.55)
		s.shake(0.02, 0.03, 0.25)
		s.sfx(0.02, "whoosh")
		s.sfx(0.3, "tick")
	end)
	shot("s03", 7, 10, "the narrator and a kid at the dock end at night, the glowing stone skipping out behind them: he points after it, she grabs his arm", function(s)
		s.set("dockout", "night")
		s.fx("skip", { t = 1.2, glow = true, speed = 14, size = 2 })
		-- a V, not a line: narrator front-left, kid behind-right, both turned half back toward the lake
		local n = s.add("Narr", { pos = { -1.3, -0.4 }, yaw = 140, face = "shock" })
		n.look(0, 45, 5)
		n.emote(0.05, "point") -- "look!": turned 40 deg so the arm crosses the frame
		n.face(s.dur * 0.5, "grin")
		local k = s.add("Kid2", { pos = { 1.3, -2.2 }, yaw = 215, pose = "recoil", face = "gasp" })
		k.look(0.2, -40, 5)
		s.track(n, k, nil, { h = 0.3, roll = 5 })
		s.sfx(0.3, "tick")
	end)
	shot("s03b", 11, 13, "for forty years: old Gus sitting alone on the dock edge at night, the glowing stone skimming right past him", function(s)
		s.set("dockout", "night")
		-- the stone leaves from the dock middle, so Gus sits off to the side and turns his head to follow it out
		s.fx("skip", { t = -0.15, glow = true, speed = 6, size = 2 })
		local g = s.add("Gus", { pos = { -1.7, 0 }, face = "sad" })
		g.anim(-1, "sit", { drop = 2 })
		g.look(0, -35, 6)
		g.look(0.55, 10, 12) -- follows it out over the water
		g.face(0.5, "lookup")
		s.prop("lantern", { pos = { -2.9, -0.8 }, y = 0.2 })
		s.push(g, "MED", 5.4, { yaw = 30, h = -0.7 })
	end)
	shot("s05", 14, 19, "every night: the narrator jolted awake in his room by the tick, looking round in the dark", function(s)
		s.set("bedroom", "night")
		local n = s.add("Narr", { pose = "slump", face = "sleepy" })
		-- the tick lands at 0.3: he jumps, eyes wide, then looks round (hands kept off the face: F18)
		n.face(0.3, "shock")
		n.jump(0.3, 0.5)
		n.act(0.3, "recoil", 0.35)
		n.pose(0.65, "rest")
		n.clip(0.65, "lookaround", { speed = 1.6 })
		n.face(0.8, "scared")
		s.push(n, "MED", 5.2, { yaw = 20, h = 0.3 })
		s.crash(0.3, 0.88)
		s.sfx(0.3, "tick", nil, -4)
	end)
	-- Tick. Tick. Tick: three words, three places, growing each time (one kid, two townsfolk, the whole plaza)
	shot("s06b", 20, 20, "Tick: a kid on the dock at night flinches, the glowing stone skipping behind her", function(s)
		s.set("dockout", "night")
		s.fx("skip", { t = 2.2, glow = true })
		local k = s.add("Kid2", { pos = { -1.4, 0 }, yaw = 165, face = "scared" })
		k.jump(0.02, 0.4)
		k.act(0.02, "recoil", 0.4)
		k.look(0.1, 45, 0)
		s.push(k, "MCU", 4.4, { yaw = 15, roll = 6 })
		s.crash(0.02, 0.85)
		s.sfx(0, "tock", nil, -1)
	end)
	shot("s06c", 21, 21, "Tick: a townsperson in the plaza at night jumps and spins round, another behind her looks up", function(s)
		s.set("plaza", "night")
		local c = s.add("C3", { pos = { -0.6, 0.4 }, face = "shock" })
		c.jump(0.02, 0.45)
		c.act(0.02, "shock", 0.4)
		c.clip(0.1, "lookaround", { speed = 2.4 })
		local d = s.add("C2", { pos = { 2.0, -2.4 }, yaw = -25, face = "worried" })
		d.look(0.05, 30, 15)
		s.push(c, "MED", 5.2, { yaw = -25, roll = -6, h = -0.3 })
		s.sfx(0, "tock", { f0 = 760 })
	end)
	shot("s06d", 22, 22, "Tick: the whole plaza at night glares out at the lake: fists, folded arms, a head shake (V group, not a line)", function(s)
		s.set("plaza", "night")
		local a = s.add("C1", { pos = { 0, 0.6 }, pose = "fists", face = "angry" })
		local b = s.add("C4", { pos = { -2.4, -1.8 }, yaw = -15, face = "suspicious" })
		b.clip(0.02, "tsk")
		local c = s.add("Bea", { pos = { 2.3, -2.2 }, yaw = 20, pose = "cross", face = "angry" })
		c.shakeHead(0.1)
		a.look(0.1, 0, 8)
		s.push(a, "FULL", 7.6, { yaw = 0, h = -0.4 })
		s.crash(0.02, 0.88)
		s.sfx(0, "tock", { f0 = 700 }, 2)
	end)
	-- RULE: WIDE place -> INS rule object -> enforcer -> reaction
	shot("s07", 23, 27, "the beach by day: kids doing anything but throwing, at three depths: one sits in the sand, one scrolls a phone, one walks past kicking pebbles", function(s)
		s.set("beach")
		-- beach z < -2 is water: depth comes from the sitting kid in front and the walker behind
		local k1 = s.add("Kid1", { pos = { -1.6, 1.6 }, yaw = 25, face = "bored" })
		k1.anim(-1, "sit", { drop = 2 })
		k1.look(0, 0, -20) -- drawing in the sand, then a sigh
		k1.face(0.7, "sleepy")
		local k2 = s.add("Kid2", { pos = { 0.9, 0.4 }, yaw = -20, pose = "phone", face = "bored", hold = "phone" })
		k2.look(0, 0, -25)
		k2.nod(0.6)
		local f = s.add("Finn", { pos = { -3.6, -1.6 }, yaw = "right", face = "bored" })
		f.walk(0, s.dur, { -0.6, -1.8 }) -- stops short of the phone kid (never hidden behind her)
		s.push(k2, "FULL", 8.2, { yaw = 10, h = 1.6 })
		s.sfx(s.dur - 0.07, "swell", { length = 1.2 }, -2) -- sucks in to the gap before "Nobody."
	end)
	shot("s09", 28, 28, "PUNCH: the mayor: Nobody. (low hero angle, the sign behind, his jab across the frame, not at the lens)", function(s)
		s.set("beach")
		local m = s.add("Mayor", { pos = { -5.6, -2.0 }, yaw = 30, face = "yell" })
		m.clip(0, "jab", { speed = 1.3 })
		s.push(m, "MED", 5.4, { side = -1, yaw = 20, roll = 8, h = -0.8 })
		s.crash(0.05)
		s.shake(0.04, 0.05, 0.25)
		s.sfx(0, "impact", { f0 = 40 }, 3)
	end)
	-- Team-mid restage (Dec 14, review staging 5 / acting 5): every actor acts on the line, groups staggered in depth
	-- at 3/4, framing varies wide / waist / insert, arms that reach forward are shot from the side (no zombie arms)
	shot("s11", 29, 33, "the mayor tips a box of round pebbles onto the beach, a kid gasping behind, the pile in front", function(s)
		s.set("beach")
		local td = s.w(31) -- "dumped"
		local m = s.add("Mayor", { pos = { 1.2, -0.4 }, yaw = -40, pose = "give", face = "smug", hold = "box" })
		local k = s.add("Kid2", { pos = { -2.6, -3.2 }, yaw = "Mayor", face = "worried" })
		local box = s.prop("box", { pos = { 2.9, 1.0 }, y = 0, yaw = 40, hidden = true })
		box.show(td)
		m.hold(td, nil)
		m.pose(td, "shrug")
		m.pose(td + 0.35, "cross")
		m.face(td + 0.1, "grin")
		m.nod(td + 0.4)
		k.face(td + 0.05, "gasp")
		k.act(td + 0.05, "shock", 0.6)
		s.push(m, "FULL", "MED", { yaw = 20, h = 0.8 })
		s.sfx(0.1, "thud", nil, -3)
	end)
	shot("s12", 34, 38, "WIDE, high: kids spread over the pebble beach, one digging, one walking head down, one far behind", function(s)
		s.set("beach")
		local a = s.add("Kid1", { pos = { -3.0, 1.6 }, yaw = 70, face = "confused" })
		local b = s.add("Kid2", { pos = { 3.0, 0.4 }, yaw = -30, pose = "crouch", face = "bored" })
		local c = s.add("C2", { pos = { -1.2, -3.8 }, yaw = 80, face = "worried" })
		a.walk(0, s.dur, { -0.6, 2.4 })
		a.look(0, 0, -20)
		b.clip(0.05, "pickup", { speed = 1.2 })
		c.walk(0.1, s.dur, { 2.2, -4.2 })
		c.look(0.1, 0, -20)
		a.shakeHead(s.dur * 0.6)
		s.push(a, "WIDE", 11.5, { yaw = 15, h = 2.6 })
	end)
	shot("s12b", 39, 43, "waist, from above: a kid crouched digging in the pebble pile, her friend shrugging behind", function(s)
		s.set("beach")
		local k = s.add("Kid2", { pos = { 3.0, 0.6 }, yaw = -25, pose = "crouch", face = "confused" })
		local f = s.add("Kid1", { pos = { 5.3, -1.8 }, yaw = "Kid2", face = "bored" })
		k.clip(0, "pickup", { speed = 1.3 })
		k.face(s.w(41), "sad") -- "flat"
		k.shakeHead(s.w(42))
		f.act(s.w(41), "shrug", 0.7)
		f.face(s.w(41), "embarrassed")
		s.push(k, "MED", 5.0, { yaw = 20, h = 1.3 })
	end)
	shot("s14", 44, 48, "grounded: a kid on his bed hiding the stone, his mom over him jabbing a finger, telling him off", function(s)
		s.set("kidroom")
		s.prop("bench", { pos = { -1.6, -0.25 }, yaw = -35 })
		local k = s.add("Kid1", { pos = { -1.6, 0 }, yaw = -35, pose = "hold", face = "oops", hold = "stone" })
		k.anim(-1, "sit", { drop = 0.5 })
		local m = s.add("Bea", { pos = { 0.9, -1.0 }, yaw = "Kid1", face = "angry" })
		m.clip(0, "jab")
		m.talk(0.05, s.dur - 0.05)
		k.look(0, 0, 10)
		k.face(s.w(46), "scared") -- "grounded"
		k.act(s.w(46), "recoil", 0.4)
		s.track(k, m, 6.4, { h = 0.9 })
		s.sfx(0.1, "bonk")
	end)
	shot("s15", 49, 50, "close from a little above: the kid slumped on his bed, crying over the stone in his lap", function(s)
		s.set("kidroom")
		s.prop("bench", { pos = { -1.6, -0.25 }, yaw = -35 })
		local k = s.add("Kid1", { pos = { -1.6, 0 }, yaw = -35, pose = "hold", face = "cry", hold = "stone" })
		k.anim(-1, "sit", { drop = 0.5 })
		k.look(0, 0, -8)
		k.nod(0.25) -- a sob
		s.push(k, "MCU", 4.2, { side = -1, yaw = 30, h = 1.0 })
	end)
	shot("s16", 51, 56, "the basement: old Gus with a lantern beside the chained trophies, looking down", function(s)
		-- Dec 14: brick cellar; Gus on the right of frame, the chained trophy table under its bulb on the left, the
		-- chained trophy wall behind both (framed on a point between them, not the table: F19 cut it at the edge)
		s.set("basement", "night")
		local g = s.add("Gus", { pos = { -1.6, 0.3 }, yaw = 0, pose = "lantern", face = "sad", hold = "lantern" })
		g.look(0, 0, -14)
		g.clip(0.5, "lookaround", { speed = 0.8 }) -- glances over at the cups and back (arms stay on the lantern)
		s.push({ 0.15, 3.4, -0.5 }, 7.2, 6.6, { h = 0.9, yaw = -8 })
		s.sfx(0.15, "ding", nil, -3)
	end)
	shot("s18", 57, 59, "close on Gus in the basement, lantern light on his face, the chained trophy wall behind his head", function(s)
		s.set("basement", "night")
		local g = s.add("Gus", { pos = { -0.4, 0.6 }, yaw = 10, pose = "lantern", face = "worried", hold = "lantern" })
		g.look(0.5, 0, -8)
		g.shakeHead(0.6)
		s.push(g, "CU", 3.1, { h = 0.15 })
	end)
	shot("s18b", 60, 63, "WIDE, low: the rope across the old throwing dock in front, the mayor pacing behind it on guard", function(s)
		s.set("dock")
		local m = s.add("Mayor", { pos = { -1.6, -1.6 }, yaw = 0, face = "suspicious" })
		s.prop("rope", { pos = { 0, 2.6 }, y = 0 })
		m.walk(0, s.dur * 0.7, { 0.8, -1.6 })
		m.turn(s.dur * 0.72, 0)
		m.pose(s.dur * 0.72, "cross")
		m.look(s.dur * 0.72, 0, 0)
		s.push(m, 11, 9.5, { yaw = 15, h = 0.6 })
	end)
	shot("s18c", 64, 67, "two-shot across the rope: a kid reaches for it, the mayor jabs at him and shakes his head", function(s)
		s.set("dock")
		s.prop("rope", { pos = { 0, 2.6 }, y = 0 })
		local k = s.add("Kid2", { pos = { -2.6, 3.4 }, yaw = "Mayor", face = "happy" })
		local m = s.add("Mayor", { pos = { 1.2, 1.7 }, yaw = "Kid2", face = "angry" })
		k.act(0, "reach", 0.45)
		m.clip(0, "jab", { dur = 0.5 })
		m.face(0.1, "yell")
		m.talk(0.1, 0.5)
		k.face(0.3, "sad")
		k.pose(0.5, "slump")
		m.pose(0.5, "cross")
		m.shakeHead(0.55)
		s.track(k, m, 6.6, { h = 0.3 })
		s.sfx(0.1, "thud", nil, -3)
	end)
	-- INTRO (the narrator): FULL with townsfolk, then him doing his thing
	shot("s19", 68, 71, "the new kid carries a moving box into his new room, looking round it, boxes everywhere", function(s)
		s.set("bedroom")
		local n = s.add("Narr", { pos = { -0.6, -3.6 }, yaw = 15, pose = "give", face = "happy", hold = "box" })
		n.walk(0, s.dur * 0.8, { 0.2, 0.6 })
		n.look(0.15, 30, 8)
		n.look(0.55, -30, 8)
		n.face(0.5, "grin")
		s.push(n, 7.5, "MED", { yaw = 40, h = -0.2 })
	end)
	shot("s20", 72, 77, "two townsfolk staggered in the plaza stare at him; one leans in and whispers, the other nods", function(s)
		s.set("plaza")
		local a = s.add("C1", { pos = { -0.9, 0.9 }, yaw = -35, face = "sly" })
		local b = s.add("C4", { pos = { 1.1, -0.9 }, yaw = 25, pose = "cross", face = "suspicious" })
		local c = s.add("C3", { pos = { -3.6, -4.2 }, yaw = 30, pose = "cross", face = "bored" })
		a.clip(0.1, "talk")
		a.talk(0.1, s.w(75))
		a.face(s.w(75), "suspicious")
		b.nod(0.5)
		b.clip(s.w(76), "tsk")
		c.nod(0.6)
		s.track(a, b, 6.2, { h = 0.5, side = -1 })
	end)
	shot("s22", 78, 84, "low, from the dark: the narrator crouches in under the dock toward us, looking round", function(s)
		s.set("underdock")
		local n = s.add("Narr", { pos = { -0.8, -1.8 }, yaw = 20, pose = "crouch", face = "happy" })
		n.move(0, { 0.2, 0.4 }, s.dur * 0.85)
		n.clip(0.2, "lookaround", { speed = 1.2 })
		n.face(s.w(83), "confused") -- "crawled"
		s.push(n, "FULL", 6.8, { yaw = 35, h = -0.6 })
	end)
	shot("s23", 85, 89, "side-on, low: the narrator stoops and picks the flat stone up off the sand, gasping", function(s)
		s.set("underdock")
		local n = s.add("Narr", { pos = { 0, 0 }, yaw = 0, face = "confused" })
		local st = s.prop("stone", { pos = { 0.15, 1.3 }, y = 0.15, yaw = 0, scale = 1.2 })
		local tg = s.w(88) -- "found"
		n.clip(math.max(tg - 0.45, 0), "pickup")
		st.hide(tg)
		n.hold(tg, "stone")
		n.face(tg, "gasp")
		s.push(n, "MED", 5.6, { yaw = 60, h = -0.3 })
		s.sfx(0.1, "sparkle")
	end)
	shot("s24", 90, 91, "INSERT edge-on: the stone held flat in his hand, big and sharp, his shocked face behind", function(s)
		s.set("underdock")
		local n = s.add("Narr", { yaw = "back", pose = "give", face = "shock" })
		present(s, n, "stone", 0, 0, -1, { h = 3.35, back = 4.2, push = 0.4, scale = 1.3, fov = 62 })
		n.look(0, 0, -12)
		s.crash(0.05, 0.85)
		s.sfx(0.05, "ding")
	end)
	shot("s25", 92, 93, "And warm: from above, the narrator cups the stone at his chest, surprised and smiling", function(s)
		s.set("underdock")
		local n = s.add("Narr", { pose = "hold", face = "gasp", hold = "stone" })
		n.face(0.3, "happy")
		n.nod(0.2)
		s.push(n, "MCU", 4.0, { yaw = 35, h = 1.3 })
	end)
	shot("s25b", 94, 100, "the narrator backs up clutching the stone, looking all round under the dock (slow orbit)", function(s)
		s.set("underdock")
		local n = s.add("Narr", { pos = { 0, 0.4 }, pose = "recoil", face = "suspicious", hold = "stone" })
		n.move(0.1, { 0.3, -0.6 }, s.dur * 0.5)
		n.clip(0.2, "lookaround")
		n.face(s.w(98), "scared") -- "been"
		s.orbit(n, { dist = 6.2, yaw0 = -40, yaw1 = 5, h = 0.9 })
	end)
	-- INTRO (Gus): side-on so the rod crosses the frame; the narrator comes up the dock behind him
	shot("s26", 101, 104, "old Gus fishing at the dock end, side-on, rod across the frame, the narrator walking up behind", function(s)
		s.set("dockout")
		local g = s.add("Gus", { pos = { 0.4, 0 }, pose = "fish", face = "bored", hold = "rod" })
		local n = s.add("Narr", { pos = { 0.0, -5.5 }, pose = "hold", face = "happy", hold = "stone" })
		n.walk(0, s.dur, { 0.2, -3.6 })
		g.act(0.45, "reach", 0.3) -- a tug on the line
		g.face(0.7, "sleepy")
		g.nod(0.9)
		s.push(g, "MED", 6.0, { yaw = 35, h = 0.5 })
	end)
	shot("s27", 105, 110, "profile two-shot: the narrator holds the stone out, Gus turns from his rod to it: shock", function(s)
		s.set("dockout")
		local n = s.add("Narr", { pos = { -2.5, 0.2 }, yaw = "right", pose = "give", face = "grin", hold = "stone" })
		local g = s.add("Gus", { pos = { 0.9, 0 }, pose = "fish", face = "bored", hold = "rod" })
		g.turn(0.12, 50) -- half round to him: the rod swings across the frame, clear of him
		g.face(0.15, "shock")
		g.jump(0.18, 0.5)
		n.face(s.w(108), "happy") -- "my"
		s.track(n, g, 6.4, { h = 0.4 })
		s.crash(0.15, 0.85)
		s.sfx(0.1, "bonk")
	end)
	shot("s28", 111, 113, "ACTION, low: Gus throws his arms out and steps back, the rod clattering down in front of him", function(s)
		s.set("dock")
		local g = s.add("Gus", { pos = { 0, -0.5 }, pose = "shock", face = "gasp" })
		local rod = s.prop("rod", { pos = { 0.2, 1.1 }, y = 2.4, yaw = 90 })
		rod.move(0.08, { 0.3, 1.3 }, 0.25, 0)
		g.move(0.05, { 0, -1.1 }, 0.3)
		g.face(0.3, "scared")
		s.push(g, "MED", 5.6, { side = -1, yaw = 35, h = -0.7 })
		s.sfx(0.4, "thud", nil, -3)
	end)
	-- F18 ~28.5 s: a dark block over Gus; both on benches side by side, nothing between them and the lens
	shot("s28b", 114, 117, "He sat me down: in his cabin Gus pats the bench, the narrator sits beside him with the stone", function(s)
		s.set("cabin")
		s.prop("bench", { pos = { -1.5, -0.3 }, yaw = -25 })
		s.prop("bench", { pos = { 1.5, -0.6 }, yaw = 25 })
		local g = s.add("Gus", { pos = { -1.5, 0 }, yaw = -25, face = "worried" })
		local n = s.add("Narr", { pos = { 1.5, -0.3 }, yaw = 25, pose = "hold", face = "confused", hold = "stone" })
		g.anim(-1, "sit", { drop = 0.5 })
		n.anim(-1, "sit", { drop = 0.5 })
		g.clip(0, "beckon")
		g.face(0.4, "sad")
		s.track(g, n, 6.2, { h = 0.7 })
	end)
	shot("s28c", 118, 121, "Gus telling him everything, waist-close at 3/4, both hands moving as he talks", function(s)
		s.set("cabin")
		s.prop("bench", { pos = { -1.5, -0.3 }, yaw = -25 })
		local g = s.add("Gus", { pos = { -1.5, 0 }, yaw = -25, face = "sad" })
		g.anim(-1, "sit", { drop = 0.5 })
		g.clip(0, "talk")
		g.talk(0.05, s.dur - 0.1)
		g.face(s.w(121), "worried") -- "everything"
		s.push(g, "MCU", 4.2, { yaw = 30, h = 0.3 })
	end)
	-- FLASH: younger cast. Team review (F18/F19): the flashback figures were small in side-by-side two-shots (a 9:16 frame
	-- is ~2 x 0.56 x distance wide, so two R6 bodies side by side sit 10+ studs off), almost nothing moved, the beach
	-- stall roof and light-string pole filled the lake-side shots, and Wyn's throw was never shown. Now: pairs and crowds
	-- are staggered IN DEPTH (near actor on one side, far actor on the other, like the refs), every actor has a clip or
	-- emote, beach actors stay on the dry strip in front (z >= 0.4, x <= 1.2: the StallC footprint reaches x 2.8 / z -0.4
	-- and the sand dips by the pebbles), and nothing is shot from the lake side of the beach.
	-- Glides below are NOT fixed: the solver still checks them. Numbers checked with a 9:16 projection (heads 14-20% of
	-- the frame height, no head behind another).
	shot("s29", 122, 124, "young Gus and Wyn cheering and jumping at the festival", function(s)
		s.set("beach", "flash")
		local b = s.add("YWyn", { pos = { -1.2, 2.6 }, yaw = 10, face = "laugh" }) -- near, screen right
		local a = s.add("YGus", { pos = { 0.9, 0.6 }, yaw = -10, face = "joy" }) -- far, screen left (F19: Wyn sank by the pebbles)
		b.clip(0, "pump")
		a.clip(0.08, "pump")
		a.jump(0.05, 1.2)
		b.jump(0.3, 1.0)
		s.glide({ -0.1, 3.9, 9.0 }, { -0.2, 3.8, 8.3 }, { -0.2, 3.5, 1.2 }, nil, { fov = 56 })
		s.sfx(0.05, "pop")
	end)
	shot("s30", 125, 129, "young Gus proud in front, his best friend Wyn waving over his shoulder", function(s)
		s.set("beach", "flash")
		local g = s.add("YGus", { pos = { 0.4, 2.6 }, yaw = -12, pose = "cross", face = "proud" })
		local w = s.add("YWyn", { pos = { -1.7, 0.7 }, yaw = 15, face = "grin" })
		g.nod(0.3)
		g.look(0.55, 25, 0) -- glances back at his best friend
		g.face(0.55, "grin")
		w.emote(0, "wave")
		w.jump(0.2, 0.6)
		s.glide({ 0.8, 4.0, 8.6 }, { 0.7, 3.9, 7.9 }, { -0.3, 3.6, 1.4 }, nil, { fov = 56 })
	end)
	shot("s31", 130, 133, "Wyn tossing the stone up and catching it", function(s)
		s.set("beach", "flash")
		local w = s.add("YWyn", { pos = { 0, 0.8 }, pose = "hold", face = "grin" })
		-- a real toss: a free stone flips up out of his right hand past his face and drops back (F19: examine read as
		-- holding still)
		local st = s.prop("stone", { pos = { 1.4, 1.9 }, y = 1.6, yaw = 90, scale = 1.4 })
		st.move(0.06, { 1.3, 1.9 }, 0.3, 5.4)
		st.move(0.38, { 1.4, 1.9 }, 0.3, 1.6)
		st.turn(0.06, 450, 0.62)
		w.look(0.05, 0, 22) -- eyes up with the stone
		w.look(0.45, 0, -6)
		s.push(w, "MED", 5.4, { yaw = -25, h = 0.2 }) -- from his right side, the tossing hand nearest the lens
	end)
	shot("s31x", 134, 139, "Wyn holds the stone up high at the water's edge, young Gus amazed behind him, the huge lake behind them (low)", function(s)
		-- was shot from the lake side: the beach stall roof filled 70% of the frame and a light-string pole cut through
		-- both boys (F18 32.5-33.5 s). Now from the land side, low, the open lake filling the background.
		s.set("beach", "flash")
		local w = s.add("YWyn", { pos = { 0.6, 2.6 }, yaw = -12, pose = "cheer", face = "grin", hold = "stone" })
		local g = s.add("YGus", { pos = { -1.4, 0.6 }, yaw = -35, face = "gasp" }) -- behind, turned to Wyn
		w.clip(0, "pump", { speed = 0.55 })
		g.face(0.5, "grin")
		g.clip(0.45, "clap")
		s.glide({ -0.3, 2.7, 8.8 }, { -0.3, 2.6, 8.0 }, { -0.3, 4.1, 1.0 }, nil, { fov = 58 }) -- low: the hero up-angle
	end)
	shot("s31b", 140, 143, "young Gus and Wyn grin at each other", function(s)
		s.set("beach", "flash")
		-- F19 CLIPs: Gus inside Wyn's arm and in the StallC at {2.8, -0.4}: now 2.8 studs apart on the dry strip
		local b = s.add("YWyn", { pos = { -0.9, 2.4 }, yaw = -35, face = "laugh", hold = "stone" })
		local a = s.add("YGus", { pos = { 1.1, 0.4 }, yaw = 35, face = "grin" })
		b.clip(0, "talk")
		b.talk(0, s.dur)
		a.clip(0, "clap")
		a.nod(0.15)
		s.glide({ -0.5, 4.0, 8.6 }, { -0.5, 3.9, 8.0 }, { 0, 3.6, 1.3 }, nil, { fov = 56 })
	end)
	shot("s31c", 144, 145, "PUNCH + PROP TO LENS: The Last Skip, Wyn holds the stone out at us", function(s)
		s.set("beach", "flash")
		local w = s.add("YWyn", { pose = "hold", face = "determined", hold = "stone" })
		w.clip(0, "examine", { speed = 1.5 })
		s.push(w, "MCU", 4.2, { yaw = -20, h = -0.5 })
		s.crash(0.05, 0.85)
		s.sfx(0.05, "boom")
	end)
	shot("s32", 146, 151, "the whole town came to watch: the crowd packed on the dock in staggered rows, cheering, clapping, waving (Wyn's view)", function(s)
		-- was a side-by-side pair from the lake side of the beach (stall roof + pole in front). Now the town on the dock,
		-- facing the thrower at the end, seen from his spot: two near (one each side), one in the middle, two at the back,
		-- each doing something different; the dock, shore and town behind them. Same place as the throw (no extra whoosh).
		s.set("dockout", "flash")
		local b = s.add("Bea", { pos = { -1.1, -1.0 }, yaw = -8, face = "happy" })
		local d = s.add("C4", { pos = { 1.5, -2.4 }, yaw = 8, face = "joy" })
		local c = s.add("C2", { pos = { -0.2, -4.2 }, face = "laugh" })
		local e = s.add("C1", { pos = { -2.6, -6.2 }, yaw = -12, face = "grin" })
		local f = s.add("C3", { pos = { 2.8, -6.4 }, yaw = 12, face = "happy" })
		b.emote(0, "wave")
		d.clip(0.05, "clap")
		d.jump(0.25, 0.9)
		c.emote(0.1, "cheer")
		e.clip(0.15, "clap")
		f.clip(0, "pump")
		f.jump(0.5, 0.8)
		s.glide({ 0.0, 6.4, 5.6 }, { 0.0, 6.2, 4.9 }, { 0, 3.4, -4.0 }, nil, { fov = 58 })
	end)
	-- ACTION (refs: MED mid-pose -> INS object -> reaction): wind-up and release close on Wyn, then the stone itself
	-- skipping away between the two boys. The stone glows here too: the same stone the narrator sees at night, and a
	-- plain grey stone did not read on the day water.
	shot("s33", 152, 156, "Wyn winds up and throws from the dock end (wind-up close, the stone leaves his hand), young Gus behind", function(s)
		s.set("dockout", "flash")
		-- Wyn stands left of the stone's path (it launches at x 0), so his body never hides it
		local w = s.add("YWyn", { pos = { -1.2, 0.3 }, face = "determined", hold = "stone" })
		local g = s.add("YGus", { pos = { 0.4, -3.3 }, yaw = 10, face = "worried" }) -- behind, past Wyn's left shoulder
		local sp = 1.0 / math.max(s.dur * 0.67, 0.7) -- release (clip 0.55) on "left"
		w.clip(0, "throw", { speed = sp })
		w.hold(0.55 / sp, nil)
		w.face(0.55 / sp, "yell")
		g.clip(0, "clap", { speed = 0.6 })
		g.face(0.55 / sp, "gasp")
		s.fx("skip", { t = -0.55 / sp, speed = 12, size = 1.6, glow = true })
		s.push(w, 4.4, 6.2, { yaw = 50, h = 0.1 }) -- wind-up close, pulls out on the release
		s.sfx(0.55 / sp, "whoosh")
		s.sfx(s.dur, "riser", { length = s.dur }, -3) -- rises through the throw, ends on the cut
	end)
	shot("s34", 157, 161, "behind the boys at the dock end: the glowing stone skipping away between them, rings on the lake", function(s)
		s.set("dockout", "flash")
		s.fx("skip", { t = 0.1, speed = 13, size = 1.8, glow = true }) -- two touch-downs (rings) inside the shot
		local w = s.add("YWyn", { pos = { -1.2, 0.3 }, pose = "release", face = "determined", away = true })
		local g = s.add("YGus", { pos = { 1.6, 0.6 }, yaw = 115, pose = "shock", face = "gasp" }) -- turned to Wyn: 3/4 face
		w.look(0.2, 0, 8) -- watches it go
		g.look(0.3, -45, 5) -- head snaps out to the lake after the stone
		g.face(0.45, "shock")
		-- over Wyn's right shoulder: Wyn left, Gus right, the stone's path down the gap between them (glide fixed: the
		-- solver would swing the lens round to Wyn's face and lose the stone)
		s.glide({ 0.3, 5.0, -5.2 }, { 0.3, 4.8, -4.6 }, { 0.1, 2.2, 12 }, { 0.1, 2.0, 14 }, { fov = 56, fixed = true })
		s.crash(0.05, 0.85)
		s.sfx(0.05, "boom")
	end)
	shot("s37", 162, 164, "Wyn bolts down the dock, low and close, Bea frozen in shock far behind", function(s)
		s.set("dockout", "flash")
		local w = s.add("YWyn", { pos = { 0.4, -4.4 }, face = "determined" })
		w.run(0, s.dur, { 0.4, -3.0 })
		local b = s.add("Bea", { pos = { 1.1, -9.8 }, yaw = -10, pose = "shock", face = "gasp" })
		b.look(0.1, 15, 0)
		s.glide({ -2.3, 3.9, 1.3 }, { -2.0, 3.8, 0.7 }, { 0.4, 4.0, -4.0 }, { 0.4, 4.0, -3.2 }, { fov = 54 })
		s.crash(0.02, 0.85)
	end)
	shot("s38", 165, 168, "Wyn runs down the dock toward us after the stone, young Gus reaching after him behind", function(s)
		s.set("dockout", "flash")
		-- F19: YWyn inside the beach StallC; now on the open dock, the end props (barrel/box/lamp) behind the lens
		local w = s.add("YWyn", { pos = { -0.9, -4.6 }, face = "determined" })
		w.run(0, s.dur, { -0.8, -1.4 })
		local g = s.add("YGus", { pos = { 1.4, -5.8 }, yaw = 50, pose = "reach", face = "scared" })
		g.walk(0.2, s.dur, { 1.3, -5.0 })
		g.face(0.5, "yell")
		s.glide({ 0.6, 3.8, 5.0 }, { 0.5, 3.7, 4.4 }, { -0.1, 3.5, -3.0 }, nil, { fov = 56 })
	end)
	-- FEEL: sad beats from a little above, held
	shot("s39", 169, 172, "young Gus alone at the dock end, the empty lake behind him, crying and sinking to his knees", function(s)
		-- the cry clip's overhead arms flip outward (T-pose on F19): face + a crumple instead
		s.set("dock", "flash")
		local g = s.add("YGus", { pos = { 0, -0.6 }, face = "cry" })
		g.look(0, 0, -8)
		g.shakeHead(0.1)
		g.pose(0.4, "crouch")
		g.look(0.45, 0, 10) -- head back up to us, tears
		s.push(g, "MCU", 4.4, { yaw = 15, h = 0.5 })
	end)
	shot("s40", 173, 176, "old Gus alone on the dock edge, sitting, a stone in his hand he will not throw", function(s)
		s.set("dockout")
		local g = s.add("Gus", { yaw = 180, pose = "hold", face = "sad", hold = "stone" })
		g.anim(-1, "sit", { drop = 1.2 })
		g.look(0, 0, -6) -- down at the stone
		g.shakeHead(0.35)
		g.look(0.6, 0, 6)
		s.push(g, "MED", 6.2, { side = -1, yaw = 35, h = 0 })
	end)
	-- CLIMAX (team-climax, F19 review: "no action at 44-46 s, the stone never seen skimming away, a sign-only shot,
	-- plaza groups in a front-facing line, the hero's face behind his own arm at the end"). Rules used below:
	-- * the skip fx always leaves the dockout origin along +z (out over the lake): a lens that sees it must sit on the
	--   shore side looking out (behind the thrower, or in front of people who stand with their backs to the lake)
	-- * groups: rows at different depths, everyone turned ~30 deg off the lens toward someone off frame
	-- round 2 (F21): the mayor was buried in StallC (its awning reaches ~6.5 studs toward the sand from its centre: every
	-- actor stays >= 7.6 from it) and the solver swung the lens out over the water onto a dark hull and pole. Now a low
	-- fixed 3/4 from the -x end of the beach: the mayor screen-left, waist-up, arms crossed; the sign beside him to the
	-- right (never behind his head); a kid trudging past behind, inland of the waterline (z > -2)
	shot("s42", 177, 179, "So nobody did: the mayor smug under his NO SKIPPING sign, arms crossed, a kid trudging past behind", function(s)
		s.set("beach")
		local m = s.add("Mayor", { pos = { -8.6, 0.8 }, yaw = 20, pose = "cross", face = "smug" })
		m.look(0, -10, 8) -- chin up
		m.nod(0.3)
		-- the kid slumps out from behind the mayor's shoulder toward the sign post (fixed lens: no solver swing)
		local k = s.add("Kid1", { pos = { -7.2, -1.2 }, pose = "slump", face = "sad" })
		k.walk(0, s.dur, { -8.4, -1.5 })
		s.glide({ -13.8, 1.8, 6.9 }, { -13.3, 1.8, 6.3 }, { -10.1, 3.4, 0.6 }, nil, { fixed = true, fov = 54 })
		s.sfx(0.1, "thud")
	end)
	-- round 2: F21's lens stood behind a white shelf unit (the narrator faced the furniture, yaw 180). Facing the open
	-- floor like s58/s60 (the night window behind him), low waist-up 3/4, stone raised at his face
	shot("s43", 180, 183, "HERO: the narrator in his room at night, smug, stone in hand, low lens", function(s)
		s.set("bedroom", "night")
		local n = s.add("Narr", { yaw = 15, pose = "hold", face = "smug", hold = "stone" })
		n.clip(0.05, "examine")
		n.look(0.35, -12, 6)
		s.push(n, "MED", 4.8, { yaw = -30, h = -0.6 })
	end)
	-- ACTION, round 2 (F21: the lens swung behind him and his own body hid the stone the whole shot). The lens hangs
	-- low over the water just past the dock end, on his face for the wind-up (0-0.34 s), then whips round and tilts
	-- down after the stone as it skims past and away: the stone in frame from ~0.4 s and in the UPPER half from ~0.6 s
	-- to the cut (with the rings at z 9 and 16). Planned with a projection of the fx path (skip fx: x 0 from z 2).
	shot("s44", 184, 189, "the narrator winds up and throws at night, the camera swings round as the glowing stone skims away past the lens", function(s)
		s.set("dockout", "night")
		local sp = 1.6 -- release at 0.34 s
		s.fx("skip", { t = -0.55 / sp, glow = true, speed = 9, size = 2.6 })
		local n = s.add("Narr", { pos = { -2.0, 0 }, face = "determined", hold = "stone" })
		n.clip(0, "throw", { speed = sp })
		n.hold(0.55 / sp, nil)
		n.face(0.55 / sp + 0.08, "grin")
		s.glide({ -3.0, 1.5, 4.0 }, { -2.7, 1.5, 3.6 }, { -2.0, 3.9, 0 }, { -1.0, -5.0, 10 }, { fixed = true, fov = 70 })
		s.sfx(0.55 / sp, "whoosh")
	end)
	-- round 2: back to F18's closer framing (FULL on the mayor in front, low), everyone >= 3 studs apart (F21 CLIPs:
	-- arms inside the neighbour), heads turned 3/4 toward the lake behind the lens, Finn's lit lantern held out at his
	-- side away from the faces (F21: glow blew Bea and the mayor white)
	shot("s45", 190, 194, "the town goes quiet in the dark plaza: staggered rows, the mayor in front, Bea, Finn with a lantern and a neighbour behind, all staring off toward the lake", function(s)
		s.set("plaza", "night")
		-- all turned ~25 deg to screen-left (+x), past the lens toward the lake; the lens on the set axis
		local m = s.add("Mayor", { pos = { 0, 2.8 }, yaw = -25, pose = "recoil", face = "shock" })
		local b = s.add("Bea", { pos = { -2.6, 0.6 }, yaw = -20, pose = "shock", face = "gasp" })
		local f = s.add("Finn", { pos = { 2.6, 0.2 }, yaw = -30, pose = "lantern", face = "gasp", hold = "lantern" })
		local c = s.add("C1", { pos = { -1.4, -2.0 }, yaw = -20, face = "shock" })
		m.look(0.15, -8, 5)
		b.look(0.25, -10, 5)
		f.nod(0.3)
		c.jump(0.1, 0.6)
		s.push(m, "FULL", 8.0, { yaw = 25, h = 0.3 })
	end)
	-- THE stone shot, round 2 (F21: over his shoulder the stone ran straight away down the lens axis and read as a
	-- glow hanging by the barrel). Reverse angle from out on the lake, low, looking back at the dock end: the narrator
	-- small top-left in his follow-through, 3/4 to us, and the glowing stone skimming ACROSS the upper half of the frame
	-- from his hand toward screen-right for the whole shot, a ring at every touch (projection: 1.1 s in the upper half)
	shot("s47", 195, 198, "It skipped ten times: reverse from the lake, the narrator at the dock end in his follow-through, the glowing stone skimming across the frame toward us, a splash ring at every skip", function(s)
		s.set("dockout", "night")
		s.fx("skip", { t = 0, glow = true, speed = 9, size = 2.6 })
		local n = s.add("Narr", { pos = { -1.2, 0 }, yaw = -15, pose = "release", face = "shock" })
		n.look(0.15, -15, -12) -- following the stone out
		n.face(0.6, "joy")
		s.glide({ 12, 2.5, 17 }, { 11.6, 2.4, 16.7 }, { 0, -3, 7 }, nil, { fixed = true, fov = 56 })
		s.sfx(0.2, "tick")
	end)
	-- counting reaction with the stone still in frame: two townsfolk on the dock, backs to the lake, the stone hopping
	-- far out between their heads (high lens), faces snap to shock on "Thirty-eight" (Gus first appears running, s51b)
	shot("s48", 199, 200, "Twenty. Thirty-eight.: Bea and Finn on the dock glance back, the glowing stone still skipping far out between them; on Thirty-eight both snap to shock, Bea jumps", function(s)
		s.set("dock", "night")
		s.fx("skip", { t = 1.9, glow = true, speed = 13, size = 3.2 })
		local b = s.add("Bea", { pos = { -1.3, 2.2 }, yaw = -15, face = "gasp" })
		local f = s.add("Finn", { pos = { 1.3, 0.8 }, yaw = 15, pose = "lantern", face = "gasp", hold = "lantern" })
		b.look(0, 45, 0)
		f.look(0, -45, 0)
		local t38 = s.w(200)
		b.look(t38, 0, 5)
		f.look(t38, 0, 5)
		b.face(t38, "shock")
		f.face(t38, "shock")
		b.pose(t38, "shock")
		b.jump(t38, 1.0)
		s.glide({ 0, 6.2, 9.5 }, { 0, 5.8, 8.6 }, { 0, 1.2, -14 }, nil, { fixed = true, fov = 62 })
		s.crash(0.05, 0.85)
		s.shake(0.06, t38, t38 + 0.25)
		s.sfx(0.05, "pop")
		s.sfx(t38, "impact", nil, 1)
	end)
	shot("s50", 201, 204, "the narrator, puzzled, hand to chin", function(s)
		s.set("dockout", "night")
		-- round 2 (F21: the scratch clip put the hand at his shoulder): the think pose, hand at the chin, head tilting
		local n = s.add("Narr", { yaw = 180, pose = "think", face = "confused" })
		n.look(0, -10, 4)
		n.look(0.3, -25, 10)
		s.push(n, "MED", 6.0)
	end)
	shot("s51", 205, 209, "the narrator at the dock end looking back at us, the empty lake behind him", function(s)
		s.set("dockout", "night")
		local n = s.add("Narr", { yaw = 160, face = "suspicious" })
		n.clip(0.1, "lookaround")
		s.push(n, "MED", 6.2, { yaw = 0, h = 0.4 })
		s.sfx(0.3, "tick")
	end)
	-- reverse of s51: Gus runs DOWN the dock toward us and the narrator (F19: he started past the dock end in the water)
	shot("s51b", 210, 216, "old Gus runs down the dock toward us at night swinging his lantern, the lens low on the planks, a thin slice of the narrator's shoulder at the right edge", function(s)
		s.set("dockout", "night")
		-- round 2 (F21: the narrator's back 3 studs from the lens filled the frame, Gus never seen): the lens low on the
		-- planks short of the dock end (the barrel, box and lamp are behind it), Gus runs in from far down the dock and
		-- stops ~4.5 studs off the lens, big and looking up; the narrator stands off the line (~3.4 studs from the lens)
		-- so only his arm/shoulder edge shows at the right of frame (it slides in as the lens tilts up to Gus)
		local g = s.add("Gus", { pos = { -0.2, -9.0 }, pose = "lantern", face = "shock", hold = "lantern" })
		g.run(0, s.dur * 0.8, { 0.1, -3.1 })
		g.face(s.dur * 0.8, "worried")
		s.add("Narr", { pos = { -2.5, -1.6 }, yaw = "back", face = "worried", away = true }) -- only his arm/shoulder edge at screen-right
		s.glide({ 0.5, 1.7, 1.4 }, { 0.4, 1.6, 1.0 }, { -0.3, 3.0, -9 }, { -0.1, 3.7, -3.1 }, { fixed = true, fov = 60 })
	end)
	shot("s52", 217, 221, "close on old Gus, lantern light on his face", function(s)
		s.set("dock", "night")
		-- round 2 (F21: static): he glances off at the water, then snaps back to us wide-eyed as the lens pushes in
		local g = s.add("Gus", { pose = "lantern", face = "worried", hold = "lantern" })
		g.look(0, 30, -6)
		g.look(0.35, 0, 4)
		g.face(0.35, "scared")
		s.push(g, 4.2, 3.3, { side = -1, yaw = 20, h = 0.2 })
		s.sfx(0.3, "tick", nil, -3)
	end)
	shot("s53", 222, 225, "Gus stares out at the water with his lantern and whispers, the narrator a step behind watching him", function(s)
		s.set("dockout", "night")
		local g = s.add("Gus", { pos = { -0.6, 0.8 }, yaw = 15, pose = "lantern", face = "sad", hold = "lantern" })
		g.talk(0.2, s.dur - 0.2)
		local n = s.add("Narr", { pos = { 1.6, -0.8 }, yaw = "Gus", face = "worried" })
		n.look(0.5, 0, -5)
		s.push(g, "MED", 6.0, { yaw = -25, h = 0.3 })
		s.sfx(s.dur - 0.27, "swell", { length = 1.6, hi = 2000, f0 = 70 }, -2) -- dark swell into the gap before "Wyn."
	end)
	shot("s54", 226, 226, "PUNCH: Gus: Wyn. (lantern-lit)", function(s)
		s.set("dock", "night")
		local g = s.add("Gus", { pose = "lantern", face = "cry", hold = "lantern" })
		s.push(g, "CU", 2.9, { side = -1, h = 0.3 })
		s.crash(0.05, 0.8)
		s.sfx(0, "impact", { f0 = 36, hi = 1500 }, -1)
	end)
	shot("s55", 227, 229, "WIDE: morning on the beach, the narrator walking, a jogger passing", function(s)
		s.set("beach", "morning")
		-- round 2 (F21: the narrator tiny, no jogger): closer (half-frame tall), a jogger crossing diagonally in front
		local n = s.add("Narr", { pos = { 0, 1 }, face = "neutral" })
		n.walk(0, s.dur * 0.8, { 0, 3.5 })
		local j = s.add("C3", { pos = { -5.0, 7.6 }, face = "happy" })
		j.run(0, s.dur, { 4.2, 5.2 })
		s.push(n, 11, 9.5, { yaw = 15 })
	end)
	shot("s56", 230, 236, "INS low: the bottle on the sand in the foreground, the narrator crouching to reach for it behind", function(s)
		s.set("beach", "morning")
		-- round 2 (F21: he stood stiff behind a still bottle): he spots it, crouches and reaches over it while the low lens
		-- creeps in along the sand; the bottle sharp in the lower third, ~3 studs off the lens
		local n = s.add("Narr", { pos = { 0, -0.6 }, face = "gasp" })
		n.look(0, 0, -25)
		n.pose(0.3, "crouch")
		n.clip(0.35, "pickup", { speed = 0.9 })
		n.face(0.6, "lookup")
		s.prop("bottle", { pos = { 0.5, 1.0 }, y = 0, yaw = 20 })
		s.glide({ 1.6, 1.5, 4.6 }, { 1.2, 1.3, 3.9 }, { 0.3, 1.8, 0 }, { 0.4, 1.6, 0.2 }, { fixed = true, fov = 62 })
		s.sfx(0.1, "sparkle")
	end)
	shot("s57", 237, 240, "back in his room, the narrator holds the bottle up against the window, side-on", function(s)
		s.set("bedroom", "morning")
		local n = s.add("Narr", { pose = "hold", face = "confused", hold = "bottle" })
		n.clip(0.1, "examine")
		s.push(n, "MED", 5.4, { side = -1, yaw = 40, h = 0.3 }) -- side-on: the raised arm crosses the frame, not the face
	end)
	-- PROP TO LENS, round 2 (F21: the note sat far and small at the side): the note (text side to the lens) in his
	-- right hand ~3.3 studs off the lens filling the lower-left, his reading face upper-right. Planned by projection;
	-- the hand of the give pose is at about (1.5, 2.86, 1.42) (the old y 3.05 / z 1.75 floated above it)
	shot("s58", 241, 243, "PROP TO LENS: the narrator holds the note out at us, Keep throwing. - W.M. readable, his face beside it", function(s)
		s.set("bedroom", "morning")
		local n = s.add("Narr", { pose = "give", face = "gasp" })
		n.look(0.2, 15, -8) -- reading it
		n.look(0.8, 0, 0)
		s.prop("letter", { pos = { 1.5, 1.45 }, y = 3.15, yaw = 30, scale = 1.15 })
		s.glide({ -0.4, 3.6, 4.8 }, { -0.3, 3.6, 4.5 }, { 1.2, 4.2, 0 }, nil, { fixed = true, fov = 70 })
		s.sfx(0.1, "sparkle")
		s.sfx(s.dur - 0.5, "riser", { length = 1.4 }, 2) -- builds into the gap before the W.M. hit
	end)
	shot("s60", 244, 244, "PUNCH: W.M. (crash on the narrator's face)", function(s)
		s.set("bedroom", "morning")
		local n = s.add("Narr", { face = "shock" })
		s.push(n, "MCU", 4.4, { yaw = -10, roll = -6 })
		s.crash(0.05, 0.85)
		s.sfx(0, "impact")
	end)
	shot("s61", 245, 249, "the ink was still wet: the note in his hand, he looks down at it then up, scared", function(s)
		s.set("bedroom", "morning")
		-- round 2 (F21: the held letter showed its blank back): a free note at his hand (hold pose hand ~(1.5, 2.3, 1.0)),
		-- text side turned to the lens, lower-left; his face upper-right looks down at it, then up at us
		local n = s.add("Narr", { pose = "hold", face = "worried" })
		s.prop("letter", { pos = { 1.5, 0.95 }, y = 2.75, yaw = 22, scale = 1.15 })
		n.look(0, 10, -22)
		n.look(0.5, 0, 4)
		n.face(0.5, "scared")
		s.glide({ 0, 3.4, 4.6 }, { 0.05, 3.4, 4.3 }, { 0.9, 3.2, 0 }, nil, { fixed = true, fov = 70 })
	end)
	-- F19: a straight front-facing line (and Finn's face covered): three depths, interleaved so every head has its own
	-- gap, everyone turned 30 deg toward the narrator off frame, the lens square to the set so the bodies read 3/4
	shot("s61b", 250, 254, "the whole town in the plaza, staggered rows turned 3/4 toward the narrator off frame: the mayor jabbing in front, Finn tsking, a kid pointing, a neighbour behind", function(s)
		s.set("plaza", "morning")
		-- round 2 (F21: the group sat small in the top half over bare paving; arms inside neighbours): >= 3 studs apart,
		-- the kid a step to screen-left, all turned to screen-right, the lens down at chest height and closer
		local m = s.add("Mayor", { pos = { 0.8, 2.4 }, yaw = 30, face = "angry" })
		local f = s.add("Finn", { pos = { -1.9, 0.8 }, yaw = 30, pose = "cross", face = "suspicious" })
		local k = s.add("Kid1", { pos = { 2.9, -0.4 }, yaw = 30, face = "lookup" })
		local c = s.add("C2", { pos = { -0.2, -1.6 }, yaw = 25, face = "confused" })
		m.clip(0.1, "jab")
		m.talk(0.2, s.dur - 0.2)
		f.clip(0.3, "tsk")
		k.emote(0.1, "point")
		c.nod(0.4)
		s.push({ 0.4, 2.4, 0.4 }, "FULL", 7.2, { yaw = -6, h = 0.2 })
	end)
	-- F19: the scratch clip put his arm over his face and the mayor out of frame: arms down, head-only lookaround,
	-- the mayor and Bea close behind him at two depths, both facing him
	shot("s61c", 255, 260, "the narrator unsure, glancing from face to face, the mayor and Bea staring at him from behind", function(s)
		s.set("plaza", "morning")
		-- round 2 (F21: Bea inside the well, the mayor inside Bea's arm): both kept inside z -2.4 (the well's stones) and
		-- 3.7 apart, one over each shoulder; waist-close on him
		local n = s.add("Narr", { yaw = -15, face = "worried" })
		n.clip(0.15, "lookaround", { speed = 1.1 })
		s.add("Mayor", { pos = { 1.8, -2.2 }, yaw = "Narr", pose = "cross", face = "angry" })
		local b = s.add("Bea", { pos = { -1.9, -2.4 }, yaw = "Narr", face = "suspicious" })
		b.clip(0.3, "tsk")
		s.push(n, "MED", 5.0, { yaw = 20, h = 0.3 })
	end)
	-- END (sets up the "Throw again? YES / NO" card drawn later in the TOP THIRD): sunset, the lake behind him, he
	-- tosses the stone up and catches it twice, then holds it out to us with a sly look. Nothing above ~5.4 studs
	-- (his hair) sits in the top third: the lens aims below his head and the toss peaks under it
	shot("s62", 261, nil, "END: at sunset on the dock the narrator tosses the stone and catches it, then holds it out to us with a sly look (top third kept clear for the end card)", function(s)
		s.set("dock", "gold")
		local n = s.add("Narr", { pose = "give", face = "determined" })
		-- round 2 (F21: the stone floated beside his arm): the give pose's right hand is at about (1.5, 2.86, 1.42),
		-- so the stone rests on it (centre 3.0 = y 2.7 + the prop's 0.3) and every toss starts and lands there
		local st = s.prop("stone", { pos = { 1.5, 1.42 }, y = 2.7, yaw = 90, scale = 1.25 })
		st.move(0.15, { 1.5, 1.42 }, 0.3, 4.0)
		st.move(0.45, { 1.5, 1.42 }, 0.3, 2.7)
		st.move(0.85, { 1.5, 1.42 }, 0.3, 4.0)
		st.move(1.15, { 1.5, 1.42 }, 0.3, 2.7)
		n.look(0.15, 0, 15)
		n.look(1.45, 0, 0)
		n.face(1.5, "sly")
		n.nod(1.7)
		s.glide({ 0.8, 3.4, 7.2 }, { 0.7, 3.4, 5.6 }, { 0.7, 4.6, 0.6 }, nil, { fixed = true, fov = 62 })
		s.sfx(0.75, "whoosh")
		s.sfx(1.2, "tick")
		s.sfx(1.7, "button") -- the end button right after "no."
	end)
	K.tail(1.8)
end
