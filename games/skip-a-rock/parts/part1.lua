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
	shot("s01", 0, 3, "HOOK: the mayor at night by the NO SKIPPING sign, furious, jabbing at it (crash zoom)", function(s)
		s.set("beach", "night")
		local m = s.add("Mayor", { pos = { -6.4, -2.6 }, face = "yell" })
		m.clip(0, "jab")
		s.push(m, "MED", 6.4, { yaw = -25, h = -0.3, roll = 6 })
		s.crash(0.02, 0.6)
		s.sfx(0, "boom", nil, -2)
		s.sfx(0.3, "tick")
		s.sfx(0.75, "tick")
	end)
	shot("s01b", 4, 6, "the narrator's shocked face at night, the glowing stone skipping across the lake right behind him", function(s)
		s.set("dockout", "night")
		s.fx("skip", { t = 0.6, glow = true, speed = 8, size = 3 })
		local n = s.add("Narr", { pos = { -1.8, -1 }, yaw = 180, face = "shock" })
		n.look(0.3, 40, 0) -- glances round to look at it
		s.push(n, "MED", 4.6, { yaw = 0, h = 1.0, roll = -5 })
		s.crash(0.02, 0.55)
		s.shake(0.02, 0.03, 0.25)
		s.sfx(0.02, "whoosh")
		s.sfx(0.3, "tick")
	end)
	shot("s03", 7, 10, "the narrator at the dock end at night, lantern up, the stone skipping out behind him", function(s)
		s.set("dockout", "night")
		s.fx("skip", { t = 3.0 })
		local n = s.add("Narr", { yaw = 150, face = "confused" })
		n.face(s.dur * 0.5, "grin")
		n.emote(0.05, "point")
		s.push(n, "MED", 5.6, { h = 0.3 })
		s.sfx(0.3, "tick")
	end)
	shot("s03b", 11, 13, "for forty years: old Gus sitting alone on the dock edge at night, watching it (seeds Gus)", function(s)
		s.set("dockout", "night")
		local g = s.add("Gus", { face = "sad" })
		g.anim(-1, "sit", { drop = 2 })
		g.look(0, 0, 6)
		s.prop("lantern", { pos = { 2.8, -0.6 }, y = 0.2 })
		s.push(g, "MED", 6.0, { yaw = 30, h = -0.7 })
	end)
	shot("s05", 14, 19, "every night: the narrator sitting up in bed in his room, hands over his ears", function(s)
		s.set("bedroom", "night")
		local n = s.add("Narr", { face = "scared" }) -- hands_head hid the face (F18)
		n.clip(0, "lookaround", { speed = 1.2 })
		s.push(n, "MED", 5.8, { yaw = 20, h = 0.3 })
		s.sfx(0.3, "tick", nil, -4)
	end)
	-- Tick. Tick. Tick: three words, three places (gate 3: one held frame for all three read as a freeze)
	shot("s06b", 20, 20, "Tick: a kid on the dock at night, hands over her ears", function(s)
		s.set("dockout", "night")
		s.fx("skip", { t = 2.2, glow = true })
		local k = s.add("Kid2", { yaw = 170, face = "scared" })
		k.clip(0, "lookaround", { speed = 2.0 })
		s.push(k, "MCU", 4.4, { yaw = 15, roll = 6 })
		s.sfx(0.02, "tick")
	end)
	shot("s06c", 21, 21, "Tick: a townsperson in the plaza at night jumps and looks round", function(s)
		s.set("plaza", "night")
		local c = s.add("C3", { face = "shock" })
		c.clip(0, "lookaround", { speed = 2.2 })
		s.push(c, "MED", 5.2, { yaw = -25, roll = -6 })
		s.sfx(0.02, "tick")
	end)
	shot("s06d", 22, 22, "Tick: the mayor in the plaza at night, scowling at the lake", function(s)
		s.set("plaza", "night")
		local m = s.add("Mayor", { pose = "cross", face = "angry" })
		m.clip(0.1, "tsk")
		s.push(m, "MCU", 4.2, { yaw = 15, h = -0.5 })
		s.crash(0.02, 0.88)
		s.sfx(0.02, "tick", nil, 2)
	end)
	-- RULE: WIDE place -> INS rule object -> enforcer -> reaction
	shot("s07", 23, 27, "the beach: kids doing anything but throwing (one sits in the sand, one scrolls a phone, one walks past)", function(s)
		s.set("beach")
		local k1 = s.add("Kid1", { pos = { -2.0, 0.6 }, face = "bored" })
		k1.anim(-1, "sit", { drop = 2 })
		local k2 = s.add("Kid2", { pos = { 1.6, 1.2 }, pose = "phone", face = "bored", hold = "phone" })
		k1.clip(0, "talk")
		k1.talk(0.1, s.dur - 0.1)
		s.push(k2, "FULL", 9.5, { h = 1.6 })
	end)
	shot("s09", 28, 28, "PUNCH: the mayor: Nobody. (low, his real point across the frame, not at the lens)", function(s)
		s.set("beach")
		local m = s.add("Mayor", { face = "yell" })
		m.clip(0, "jab")
		s.push(m, "MED", 5.6, { side = -1, yaw = 40, roll = 8, h = -0.45 })
		s.crash(0.05)
		s.sfx(0.05, "boom")
	end)
	shot("s11", 29, 33, "the mayor tips a box of round pebbles onto the beach, the pile in the foreground", function(s)
		s.set("beach")
		local m = s.add("Mayor", { pos = { 1.6, 1.2 }, yaw = 5, pose = "give", face = "smug", hold = "box" })
		m.clip(0.1, "tsk")
		s.push(m, "FULL", 7.6, { yaw = 10, h = 1.0 })
		s.sfx(0.1, "thud", nil, -3)
	end)
	shot("s12", 34, 38, "two kids walk over the pebbles looking down for one flat stone", function(s)
		s.set("beach")
		local a = s.add("Kid1", { pos = { 0.6, 2.8 }, face = "confused" })
		local b = s.add("Kid2", { pos = { 5.8, 2.4 }, face = "bored" })
		a.walk(0, s.dur, { 0.8, 5.0 })
		b.walk(0.1, s.dur, { 5.6, 4.6 })
		a.look(0, 0, -15)
		b.look(0, 0, -15)
		s.track(a, b, nil, { h = 0.2 })
	end)
	shot("s12b", 39, 43, "a kid crouched digging in the pebble pile, a friend shrugging behind", function(s)
		s.set("beach")
		local k = s.add("Kid2", { pos = { 0, 1.5 }, face = "confused" })
		k.clip(0, "pickup", { speed = 1.0 })
		s.push(k, "MED", 5.6, { yaw = 10 })
	end)
	shot("s14", 44, 48, "grounded: a kid sits on his bed with the stone, his mom in the doorway pointing and telling him off", function(s)
		s.set("kidroom")
		s.prop("bench", { pos = { -2.4, -0.25 }, yaw = 25 })
		local k = s.add("Kid1", { pos = { -2.4, 0 }, yaw = 25, pose = "hold", face = "oops", hold = "stone" })
		k.anim(-1, "sit", { drop = 0.5 })
		local m = s.add("Bea", { pos = { 2.6, -0.4 }, yaw = "Kid1", face = "angry" })
		m.clip(0.05, "jab")
		m.talk(0.1, s.dur - 0.1)
		k.clip(0.2, "lookaround", { speed = 1.5 })
		s.track(k, m, nil, { h = 0.3 })
		s.sfx(0.1, "bonk")
	end)
	shot("s15", 49, 50, "close on the kid on his bed, crying, from a little above", function(s)
		s.set("kidroom")
		s.prop("bench", { pos = { -2.4, -0.25 }, yaw = 25 })
		local k = s.add("Kid1", { pos = { -2.4, 0 }, yaw = 25, face = "cry" })
		k.anim(-1, "sit", { drop = 0.5 })
		k.clip(0, "cry")
		s.push(k, "MCU", 4.8, { side = -1, h = 0.2 })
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
	shot("s18b", 60, 63, "WIDE: the old throwing dock roped off from the shore, the mayor behind the rope", function(s)
		s.set("dock")
		local m = s.add("Mayor", { pos = { 0, -0.6 }, pose = "cross", face = "angry" })
		s.prop("rope", { pos = { 0, 2.6 }, y = 0 })
		s.push(m, "FULL", 9, { yaw = 6 })
	end)
	shot("s18c", 64, 67, "the mayor guarding the rope, arms crossed, low lens, he shakes his head", function(s)
		s.set("dock")
		local m = s.add("Mayor", { pos = { 0, -0.6 }, pose = "cross", face = "angry" })
		m.clip(0, "tsk")
		s.prop("rope", { pos = { 0, 2.6 }, y = 0 })
		s.push(m, "MED", 5.8, { yaw = -30, h = -0.45 })
		s.sfx(0.1, "thud", nil, -3)
	end)
	-- INTRO (the narrator): FULL with townsfolk, then him doing his thing
	shot("s19", 68, 71, "the new kid carries a moving box into his new room, boxes everywhere", function(s)
		s.set("bedroom")
		local n = s.add("Narr", { pos = { 0, -4 }, pose = "give", face = "happy", hold = "box" })
		n.walk(0, s.dur, { 0, 1.2 })
		s.push(n, 7.5, 6.5, { yaw = 30 })
	end)
	shot("s20", 72, 77, "two townsfolk stare, arms crossed; one whispers to the other", function(s)
		s.set("plaza")
		local a = s.add("C1", { pos = { -2.5, 0 }, pose = "cross", face = "bored" })
		local b = s.add("C4", { pos = { 2.5, 0 }, pose = "cross", face = "suspicious" })
		a.look(0.4, -35, 0)
		a.clip(0.45, "talk")
		a.talk(0.45, s.dur - 0.1)
		b.clip(0, "tsk")
		s.track(a, b, nil, { h = 0.4 })
	end)
	shot("s22", 78, 84, "low, from the dark: the narrator crawls in under the dock", function(s)
		s.set("underdock")
		local n = s.add("Narr", { pos = { 0, 1.2 }, pose = "crouch", face = "confused" })
		n.move(0, { 0, 0 }, s.dur)
		n.clip(0, "lookaround", { speed = 1.3 })
		s.push(n, "MCU", 4.4, { h = 0.2, yaw = 20 })
	end)
	shot("s23", 85, 89, "PROP TO LENS: the flat stone held out at us, the narrator's face behind, the dock behind him", function(s)
		s.set("underdock")
		local n = s.add("Narr", { yaw = "back", pose = "give", face = "gasp" })
		present(s, n, "stone", 0, 0, -1)
		s.sfx(0.1, "sparkle")
	end)
	shot("s24", 90, 91, "close: shocked", function(s)
		s.set("underdock")
		local n = s.add("Narr", { yaw = "back", pose = "hold", face = "shock", hold = "stone" })
		s.push(n, "CU", 3.0, { side = -1, h = -0.2 })
		s.sfx(0.05, "ding")
	end)
	shot("s25", 92, 93, "And warm: the narrator turns the stone over in his hands, surprised", function(s)
		s.set("underdock")
		local n = s.add("Narr", { pose = "hold", face = "gasp", hold = "stone" })
		n.clip(0, "examine", { speed = 1.4 })
		s.push(n, "MCU", 4.4, { yaw = 60, h = 0.6, still = true })
	end)
	shot("s25b", 94, 100, "the narrator glances around under the dock, uneasy", function(s)
		s.set("underdock")
		local n = s.add("Narr", { yaw = "back", pose = "hold", face = "suspicious", hold = "stone" })
		n.clip(0.1, "lookaround")
		s.push(n, "MED", 5.8, { side = -1 })
	end)
	-- INTRO (Gus): MED doing his thing, side-on so the rod crosses the frame
	shot("s26", 101, 104, "old Gus fishing at the dock end, side-on, rod across the frame", function(s)
		s.set("dockout")
		local g = s.add("Gus", { pose = "fish", face = "bored", hold = "rod" })
		s.push(g, "MED", 6.0, { yaw = 40 })
	end)
	shot("s27", 105, 110, "Gus turns: shock", function(s)
		s.set("dockout")
		local g = s.add("Gus", { pos = { 0, 0 }, pose = "recoil", face = "shock" })
		s.push(g, "MED", 5.2, { yaw = -25, roll = -6 }) -- gate 8: the OTS was half filled by the narrator's hair
		s.crash(0.1, 0.8)
		s.sfx(0.1, "bonk")
	end)
	shot("s28", 111, 113, "ACTION: Gus recoils and the rod falls across the planks in front of him", function(s)
		s.set("dock")
		local g = s.add("Gus", { pos = { 0, -0.5 }, pose = "recoil", face = "gasp" })
		local rod = s.prop("rod", { pos = { 0.2, 1.1 }, y = 2.4, yaw = 90 })
		rod.move(0.12, { 0.3, 1.3 }, 0.28, 0)
		s.push(g, "MED", 6.0, { side = -1, yaw = 20 })
		s.sfx(0.4, "thud", nil, -3)
	end)
	shot("s28b", 114, 117, "He sat me down: Gus and the narrator sit at the table in his cabin, side by side two-shot", function(s)
		s.set("cabin")
		s.prop("bench", { pos = { -2.4, -0.25 }, yaw = 20 })
		s.prop("bench", { pos = { 2.4, -0.25 }, yaw = -20 })
		local g = s.add("Gus", { pos = { -2.4, 0 }, yaw = 20, face = "sad" })
		local n = s.add("Narr", { pos = { 2.4, 0 }, yaw = -20, pose = "hold", face = "confused", hold = "stone" })
		g.anim(-1, "sit", { drop = 0.5 })
		n.anim(-1, "sit", { drop = 0.5 })
		g.talk(0.2, s.dur - 0.1)
		g.clip(0.2, "talk")
		n.clip(0, "examine")
		s.track(g, n, 8.2, { h = 0.2 })
	end)
	shot("s28c", 118, 121, "Gus telling him everything, close, his hands moving as he talks", function(s)
		s.set("cabin")
		s.prop("bench", { pos = { -2.4, -0.25 }, yaw = 20 })
		local g = s.add("Gus", { pos = { -2.4, 0 }, yaw = 20, face = "sad" })
		g.anim(-1, "sit", { drop = 0.5 })
		g.talk(0.05, s.dur - 0.1)
		g.clip(0, "talk")
		s.prop("bench", { pos = { -1.3, 3.0 }, yaw = 200 })
		local n = s.add("Narr", { pos = { -1.3, 3.25 }, yaw = 200, face = "confused" })
		n.anim(-1, "sit", { drop = 0.5 })
		s.ots(g, n, { side = 1 })
	end)
	-- FLASH: younger cast, MED/TWO only
	shot("s29", 122, 124, "young Gus and Wyn cheering and jumping at the festival", function(s)
		s.set("beach", "flash")
		local a = s.add("YGus", { pos = { -2.4, 0 }, yaw = 15, face = "joy" })
		local b = s.add("YWyn", { pos = { 2.4, 0 }, yaw = -15, face = "laugh" })
		a.clip(0, "pump")
		b.clip(0.1, "pump")
		a.jump(0.1, 1.2)
		s.track(a, b, nil, { h = -0.2 })
		s.sfx(0.05, "pop")
	end)
	shot("s30", 125, 129, "young Gus proud in front, his best friend Wyn waving over his shoulder", function(s)
		s.set("beach", "flash")
		local g = s.add("YGus", { pos = { -2.5, 0 }, pose = "cross", face = "proud" })
		local w = s.add("YWyn", { pos = { 2.5, 0 }, face = "grin" })
		w.emote(0, "wave")
		s.track(g, w, nil, { h = 0.2 })
	end)
	shot("s31", 130, 133, "Wyn tossing the stone up and catching it", function(s)
		s.set("beach", "flash")
		local w = s.add("YWyn", { face = "grin", hold = "stone" })
		w.clip(0, "examine")
		s.push(w, "MED", 5.8)
	end)
	shot("s31x", 134, 139, "the two boys side by side at the water's edge, Wyn pointing out at the huge lake (seen from the lake)", function(s)
		s.set("beach", "flash")
		local g = s.add("YGus", { pos = { -2.4, 0 }, yaw = 180, face = "grin" })
		g.clip(0, "clap")
		local w = s.add("YWyn", { pos = { 2.4, 0 }, yaw = 180, pose = "point", face = "grin", hold = "stone" })
		s.track(g, w, nil, { h = 0.3 })
	end)
	shot("s31b", 140, 143, "young Gus and Wyn grin at each other", function(s)
		s.set("beach", "flash")
		local b = s.add("YWyn", { pos = { 0, 0 }, pose = "hold", face = "laugh", hold = "stone" })
		b.clip(0, "talk")
		b.talk(0, s.dur)
		local a = s.add("YGus", { pos = { 2.8, -0.4 }, face = "grin" })
		a.clip(0, "clap")
		s.push(b, "MED", 6.0, { yaw = -12 }) -- side-by-side pair (gate 8/F17: the OTS head filled 69% of the frame)
	end)
	shot("s31c", 144, 145, "PUNCH + PROP TO LENS: The Last Skip, Wyn holds the stone out at us", function(s)
		s.set("beach", "flash")
		local w = s.add("YWyn", { pose = "hold", face = "determined", hold = "stone" })
		w.clip(0, "examine", { speed = 1.5 })
		s.push(w, "MCU", 4.2, { yaw = -20, h = -0.5 })
		s.crash(0.05, 0.85)
		s.sfx(0.05, "boom")
	end)
	shot("s32", 146, 151, "the whole town came to watch: a crowd cheering, jumping, waving", function(s)
		s.set("beachland", "flash")
		local b = s.add("Bea", { pos = { -2.5, 0 }, face = "happy" })
		local c = s.add("C2", { pos = { 2.5, 0 }, face = "grin" })
		local d = s.add("C4", { pos = { 0.3, -4.2 }, face = "grin" })
		b.clip(0, "clap")
		c.emote(0.2, "wave")
		d.jump(0.25, 1.0)
		d.clip(0.1, "pump")
		s.track(b, c, nil, { h = 0.5 })
	end)
	shot("s33", 152, 156, "Wyn winds up and throws, young Gus watching behind", function(s)
		s.set("beach", "flash")
		local w = s.add("YWyn", { yaw = 150, face = "determined", hold = "stone" })
		local sp = 1.0 / math.max(s.dur, 0.7)
		w.clip(0, "throw", { speed = sp })
		w.hold(0.55 / sp, nil)
		s.push(w, "MED", 6.0, { yaw = 0 })
		s.sfx(0.55 / sp, "whoosh")
		s.sfx(0, "riser", { length = s.dur }, -3)
	end)
	shot("s34", 157, 161, "Wyn just after the throw, the stone flying out behind him", function(s)
		s.set("dockout", "flash")
		s.fx("skip", { t = 0.2 })
		local w = s.add("YWyn", { yaw = 170, pose = "release", face = "determined" })
		s.push(w, "MED", 6.2, { h = 0.4 })
		s.crash(0.05, 0.85)
		s.sfx(0.05, "boom")
	end)
	shot("s37", 162, 164, "Wyn runs", function(s)
		s.set("beachland", "flash")
		local w = s.add("YWyn", { pos = { -3, -2 }, face = "determined" })
		w.run(0, s.dur, { 2, 4 })
		s.push(w, "FULL", 10, { side = 1, h = 0.4 })
	end)
	shot("s38", 165, 168, "Wyn running off with the stone, young Gus reaching after him behind", function(s)
		s.set("beach", "flash")
		local w = s.add("YWyn", { pos = { 1.2, -2 }, face = "determined" })
		w.run(0, s.dur, { 1.2, 1.5 })
		s.add("YGus", { pos = { -2.4, -3.0 }, pose = "reach", face = "scared" })
		s.push(w, "MED", 6.6, { yaw = 25 })
	end)
	-- FEEL: sad beats from a little above, held
	shot("s39", 169, 172, "young Gus crying, from a little above", function(s)
		s.set("beach", "flash")
		local g = s.add("YGus", { face = "cry" })
		g.look(0, 0, -8)
		g.clip(0, "cry")
		s.push(g, "MCU", 4.4, { h = 0.1 })
	end)
	shot("s40", 173, 176, "old Gus alone on the dock edge, sitting, from above", function(s)
		s.set("dockout")
		local g = s.add("Gus", { yaw = 180, face = "sad" })
		g.anim(-1, "sit", { drop = 1.2 })
		g.look(0, 0, 8)
		s.push(g, "MED", 6.2, { side = -1, yaw = 35, h = 0 })
	end)
	shot("s42", 177, 179, "INS: the NO SKIPPING sign", function(s)
		s.set("beach")
		s.push("sign", 9.5, 8.8, { h = 0.6, yaw = 12 })
		s.sfx(0.1, "thud")
	end)
	shot("s43", 180, 183, "HERO: the narrator in his room at night, smug, stone in hand, low lens", function(s)
		s.set("bedroom", "night")
		local n = s.add("Narr", { yaw = 180, pose = "hold", face = "smug", hold = "stone" })
		n.clip(0.1, "examine")
		s.push(n, "MED", 5.6, { h = 0.2, yaw = -30 }) -- run F16: the low lens at yaw 30 sat inside a white bed
	end)
	-- ACTION: MED actor mid-pose (side-on, the stone flying behind) instead of a second back shot
	shot("s44", 184, 189, "side-on low: the narrator winds up and throws at night, the stone skimming away", function(s)
		s.set("dockout", "night")
		s.fx("skip", { t = -0.45, glow = true, speed = 9, size = 2.2 }) -- slow + big: at speed 22 it left the frame in 0.3 s (F19)
		local n = s.add("Narr", { face = "determined", hold = "stone" })
		local sp = 1.0 / math.max(s.dur * 0.9, 0.7)
		n.clip(0, "throw", { speed = sp })
		n.hold(0.55 / sp, nil)
		s.push(n, "MED", 6.2, { yaw = 55, h = -0.3 }) -- gate 8: from the front the throw read as standing still
		s.sfx(0.55 / sp, "whoosh")
	end)
	shot("s45", 190, 194, "the town staring out of the dark: the mayor in front, Bea and Finn (with a lantern) behind", function(s)
		s.set("plaza", "night")
		local m = s.add("Mayor", { pos = { 0, 3.2 }, pose = "recoil", face = "shock" })
		s.add("Bea", { pos = { -2.6, 0.2 }, pose = "hands_head", face = "shock" })
		s.add("Finn", { pos = { 2.6, 0.2 }, pose = "lantern", face = "gasp", hold = "lantern" })
		s.push(m, "FULL", 9.0, { yaw = 0, h = 0.3 })
	end)
	shot("s47", 195, 198, "the narrator just after the throw, the stone skipping on behind him", function(s)
		s.set("dockout", "night")
		s.fx("skip", { t = 1.2 })
		local n = s.add("Narr", { yaw = 170, pose = "release", face = "shock" }) -- still in the follow-through (gate 8: A-pose)
		n.look(0.3, 35, 0)
		s.push(n, "MED", 6.2, { h = 0.5, yaw = -25 })
		s.sfx(0.2, "tick")
	end)
	shot("s48", 199, 200, "old Gus on the dock with his lantern: Twenty. Thirty-eight. (face snaps to shock on the second number, low)", function(s)
		s.set("dock", "night")
		local g = s.add("Gus", { pose = "lantern", face = "gasp", hold = "lantern" })
		local t38 = s.w(200)
		g.face(t38, "shock")
		g.pose(t38, "shock")
		s.push(g, "MCU", 4.4, { side = -1, h = 0.2, still = true })
		s.crash(0.05, 0.85)
		s.shake(0.06, t38, t38 + 0.25)
		s.sfx(0.05, "pop")
		s.sfx(t38, "pop", nil, 2)
	end)
	shot("s50", 201, 204, "the narrator, puzzled, hand to chin", function(s)
		s.set("dockout", "night")
		local n = s.add("Narr", { yaw = 180, face = "confused" })
		n.clip(0, "scratch")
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
	shot("s51b", 210, 216, "old Gus runs down the dock at night swinging his lantern, low lens", function(s)
		s.set("dock", "night")
		local g = s.add("Gus", { pos = { 1.2, -3.5 }, pose = "lantern", face = "shock", hold = "lantern" })
		g.run(0, s.dur, { 0.4, 2 })
		s.push(g, 9.5, 8.5, { side = 1, h = 0.3 })
	end)
	shot("s52", 217, 221, "close on old Gus, lantern light on his face", function(s)
		s.set("dock", "night")
		local g = s.add("Gus", { pose = "lantern", face = "worried", hold = "lantern" })
		g.look(0.4, 0, -10)
		s.push(g, "CU", 3.1)
		s.sfx(0.3, "tick", nil, -3)
	end)
	shot("s53", 222, 225, "Gus stares at the water with his lantern and whispers", function(s)
		s.set("dockout", "night")
		local g = s.add("Gus", { pos = { 0, 0.6 }, pose = "lantern", face = "sad", hold = "lantern" })
		g.talk(0.2, s.dur - 0.2)
		s.push(g, "MED", 6.0, { yaw = 20, h = 0.3 })
	end)
	shot("s54", 226, 226, "PUNCH: Gus: Wyn. (lantern-lit)", function(s)
		s.set("dock", "night")
		local g = s.add("Gus", { pose = "lantern", face = "cry", hold = "lantern" })
		s.push(g, "CU", 2.9, { side = -1, h = 0.3 })
		s.crash(0.05, 0.8)
		s.sfx(0.05, "thud", nil, -3)
	end)
	shot("s55", 227, 229, "WIDE: morning on the beach, the narrator walking, a jogger passing", function(s)
		s.set("beach", "morning")
		local n = s.add("Narr", { pos = { 0, 1 }, face = "neutral" })
		n.walk(0, s.dur * 0.8, { 0, 3.5 })
		s.push(n, "WIDE", 12)
	end)
	shot("s56", 230, 236, "INS low: the bottle on the sand in the foreground, the narrator crouching to it behind", function(s)
		s.set("beach", "morning")
		local n = s.add("Narr", { pos = { 0, -0.6 }, face = "gasp" })
		n.clip(0.15, "pickup", { speed = 0.8 })
		s.prop("bottle", { pos = { 0.6, 1.6 }, y = 0, yaw = 20 })
		s.glide({ 1.2, 3.2, 5.6 }, { 1.1, 3.0, 5.0 }, { 0.3, 2.6, 0.4 }, nil, { fov = 60 })
		s.sfx(0.1, "sparkle")
	end)
	shot("s57", 237, 240, "back in his room, the narrator holds the bottle up to his face", function(s)
		s.set("bedroom", "morning")
		local n = s.add("Narr", { pose = "hold", face = "confused", hold = "bottle" })
		n.clip(0.1, "examine")
		s.push(n, "MED", 6.0, { side = -1, yaw = 20 })
	end)
	shot("s58", 241, 243, "the narrator reads the note in his room, held up to his face: Keep throwing", function(s)
		s.set("bedroom", "morning")
		local n = s.add("Narr", { pose = "hold", face = "gasp", hold = "letter" })
		s.push(n, "MED", 5.6, { yaw = 20, h = 0.4 })
		s.sfx(0.1, "sparkle")
		s.sfx(0.15, "riser", nil, 2) -- builds into the W.M. boom
	end)
	shot("s60", 244, 244, "PUNCH: W.M. (crash on the narrator's face)", function(s)
		s.set("bedroom", "morning")
		local n = s.add("Narr", { face = "shock" })
		s.push(n, "MCU", 4.4, { yaw = -10, roll = -6 })
		s.crash(0.05, 0.85)
		s.sfx(0.05, "boom")
	end)
	shot("s61", 245, 249, "close: scared, the letter still in his hand", function(s)
		s.set("bedroom", "morning")
		local n = s.add("Narr", { face = "scared" })
		n.clip(0.1, "lookaround")
		s.push(n, "MCU", 4.4, { side = -1, h = 0.2 })
	end)
	shot("s61b", 250, 254, "the town gathered, all eyes and a real point on the narrator: staggered rows", function(s)
		s.set("plaza", "morning")
		local m = s.add("Mayor", { pos = { 0, 3.2 }, pose = "cross", face = "angry" })
		local f = s.add("Finn", { pos = { -3.5, 0.7 }, pose = "cross", face = "suspicious" })
		f.clip(0.3, "tsk")
		local k = s.add("Kid1", { pos = { 3.1, 0.4 }, yaw = -10, face = "lookup" })
		k.emote(0.1, "point")
		m.shakeHead(0.35)
		m.clip(0.6, "jab")
		m.talk(0.2, s.dur - 0.2)
		s.push(m, "FULL", 9.0, { yaw = 0, h = 0.3 })
	end)
	shot("s61c", 255, 260, "close on the narrator, unsure", function(s)
		s.set("plaza", "morning")
		local n = s.add("Narr", { face = "worried" })
		n.clip(0.2, "scratch")
		s.add("Mayor", { pos = { 2.4, -2.6 }, pose = "cross", face = "angry" }) -- glaring behind him (OTS: 67% near block)
		s.push(n, "MED", 5.0, { yaw = -15 })
	end)
	-- END: the held card shot: the hero offering the stone to the viewer (the question)
	shot("s62", 261, nil, "END: the narrator at the dock end at sunset winds up and throws, the stone skimming away", function(s)
		s.set("dockout", "gold")
		s.fx("skip", { t = -0.9, glow = false })
		local n = s.add("Narr", { face = "determined", hold = "stone" })
		n.face(1.4, "sly")
		n.clip(0.2, "throw", { speed = 1.0 })
		n.hold(0.75, nil)
		s.push(n, "MED", 6.4, { yaw = 50, h = -0.3 })
		s.sfx(0.75, "whoosh")
		s.sfx(1.2, "tick")
	end)
	K.tail(1.8)
end
