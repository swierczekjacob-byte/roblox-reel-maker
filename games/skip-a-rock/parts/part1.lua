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
		trophies = { kind = "trophies", set = "basement", x = 1.1, z = -1.0, yaw = 0 }, -- level with Gus, beside him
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
		plazaplant = { kind = "model", model = "CityProps", child = "Planter_Round_01_A", set = "plaza", x = -7, z = -2.4 },
		-- the narrator just moved in: moving boxes round his room
		movebox1 = { kind = "model", model = "Market", child = "BoxA", set = "bedroom", x = -4.2, z = -2.6, yaw = 12 },
		movebox2 = { kind = "model", model = "Market", child = "BoxB", set = "bedroom", x = 3.3, z = -2.6, yaw = -20 },
		movebox3 = { kind = "model", model = "Market", child = "BoxC", set = "bedroom", x = 3.9, z = -0.8, yaw = 40 },
	})
	-- interiors from free store models (the lane inserts them into ReplicatedStorage.ReelSets). The kit finds an open
	-- floor spot with furniture behind on its own (spot = "auto"); floor = studs from the model's bottom to its floor.
	K.sets({
		bedroom = { interior = "Bedroom", spot = "auto", floor = 2.6, fallback = "plaza", lamps = { { 0, 6, 0, 0.8, 16 } } },
		kidroom = { interior = "Bedroom2", spot = "auto", floor = 2.8, fallback = "bedroom", lamps = { { 0, 6, 0, 0.8, 16 } } },
		-- F16/F17: the empty LogHouse filmed as a bare lavender panel; the dressed log cabin reads as a cellar
		basement = { interior = "Cabin", spot = "auto", floor = 1.8, fallback = "underdock", lamps = { { 0, 5, 0, 0.6, 16 } } },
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
		s.set("basement", "night")
		local g = s.add("Gus", { pos = { -0.6, -1.2 }, yaw = 0, pose = "lantern", face = "sad", hold = "lantern" })
		g.look(0, 0, -12)
		s.push("trophies", 6.2, 5.8, { h = 1.2, yaw = -15 }) -- framed on the chained trophy table, Gus beside it (F19: cut at the edge)
		s.sfx(0.15, "ding", nil, -3)
	end)
	shot("s18", 57, 59, "close on Gus in the basement, lantern light on his face", function(s)
		s.set("basement", "night")
		local g = s.add("Gus", { pos = { -2.6, 0.6 }, yaw = 30, pose = "lantern", face = "worried", hold = "lantern" })
		s.push(g, "CU", 3.1)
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
	-- CLIMAX (team-climax, F19 review: "no action at 44-46 s, the stone never seen skimming away, a sign-only shot,
	-- plaza groups in a front-facing line, the hero's face behind his own arm at the end"). Rules used below:
	-- * the skip fx always leaves the dockout origin along +z (out over the lake): a lens that sees it must sit on the
	--   shore side looking out (behind the thrower, or in front of people who stand with their backs to the lake)
	-- * groups: rows at different depths, everyone turned ~30 deg off the lens toward someone off frame
	shot("s42", 177, 179, "So nobody did: the mayor smug under his NO SKIPPING sign, arms crossed, a kid trudging past behind", function(s)
		s.set("beach")
		local m = s.add("Mayor", { pos = { -6.4, -2.6 }, yaw = -20, pose = "cross", face = "smug" })
		m.nod(0.25)
		local k = s.add("Kid1", { pos = { -3.0, -6.0 }, face = "bored" })
		k.walk(0, s.dur, { -4.2, -3.9 }) -- diagonal toward the lens so the face reads (a profile walker fails the solver)
		k.look(0, 0, -15)
		s.push({ -7.3, 3.4, -3.0 }, "FULL", 8.4, { yaw = -15, h = 0.5 })
		s.sfx(0.1, "thud")
	end)
	shot("s43", 180, 183, "HERO: the narrator in his room at night, smug, stone in hand, low lens", function(s)
		s.set("bedroom", "night")
		local n = s.add("Narr", { yaw = 180, pose = "hold", face = "smug", hold = "stone" })
		n.clip(0.1, "examine")
		s.push(n, "MED", 5.6, { h = 0.2, yaw = -30 }) -- run F16: the low lens at yaw 30 sat inside a white bed
	end)
	-- ACTION (F19: the yaw 55 lens stood out over the water, so the stone flew behind it and was never seen): the
	-- lens starts in front for the wind-up (face) and swings round behind him through the release, ending on the
	-- glowing stone skimming away into the dark
	shot("s44", 184, 189, "the narrator winds up and throws at night, the camera swings round behind him as the glowing stone skims away", function(s)
		s.set("dockout", "night")
		local sp = 1.25 -- release at 0.44 s: ~0.9 s of the stone in flight on screen
		s.fx("skip", { t = -0.55 / sp, glow = true, speed = 11, size = 2.4 })
		local n = s.add("Narr", { face = "determined", hold = "stone", away = true }) -- seen from behind at the end
		n.clip(0, "throw", { speed = sp })
		n.hold(0.55 / sp, nil)
		n.face(0.55 / sp + 0.1, "grin")
		s.orbit(n, { dist = 6.2, yaw0 = 45, yaw1 = 150, h = 0.9 })
		s.sfx(0.55 / sp, "whoosh")
	end)
	shot("s45", 190, 194, "the town goes quiet in the dark plaza: staggered rows, the mayor in front, Bea, Finn with a lantern and a neighbour behind, all staring off toward the lake", function(s)
		s.set("plaza", "night")
		local m = s.add("Mayor", { pos = { 1.0, 2.4 }, yaw = 30, pose = "recoil", face = "shock" })
		local b = s.add("Bea", { pos = { -1.5, 0.9 }, yaw = 35, pose = "shock", face = "gasp" }) -- hands_head hid her face (F19 solve)
		local f = s.add("Finn", { pos = { 2.3, -0.4 }, yaw = 25, pose = "lantern", face = "gasp", hold = "lantern" })
		local c = s.add("C1", { pos = { -0.3, -1.9 }, yaw = 30, face = "shock" })
		m.look(0.15, 10, 5)
		b.look(0.25, -10, 5)
		f.nod(0.3)
		c.jump(0.1, 0.6)
		s.push({ 0.3, 2.8, 0.6 }, "FULL", 8.6, { yaw = -5, h = 1.2 })
	end)
	-- THE stone shot: low behind his shoulder (narrator at the left edge), the lens looking out along the stone's
	-- path, so the glowing stone and a splash ring at every skip run away into the middle of the frame
	shot("s47", 195, 198, "It skipped ten times: over the narrator's shoulder, the glowing stone skimming away across the night lake, a splash ring at every skip", function(s)
		s.set("dockout", "night")
		s.fx("skip", { t = 0.55, glow = true, speed = 14, size = 2.6 })
		local n = s.add("Narr", { pos = { -1.2, 0 }, yaw = 10, pose = "release", face = "shock", away = true })
		n.look(0.3, 20, -5)
		s.glide({ 0.4, 3.6, -5.0 }, { 0.3, 3.4, -4.2 }, { 0.6, 0, 18 }, nil, { fixed = true, fov = 66 })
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
	-- reverse of s51, from over the water past the dock end: Gus runs DOWN the dock toward us and the narrator (F19:
	-- he started past the dock end in the water, FEET moved him 1.2, and ran back toward the shore)
	shot("s51b", 210, 216, "old Gus runs down the dock toward us at night swinging his lantern, the narrator's back in the foreground", function(s)
		s.set("dockout", "night")
		local g = s.add("Gus", { pos = { -0.2, -8.5 }, pose = "lantern", face = "shock", hold = "lantern" })
		g.run(0, s.dur * 0.85, { 0.1, -2.2 })
		s.add("Narr", { pos = { -0.6, 1.2 }, yaw = "back", face = "worried", away = true })
		s.glide({ 0.6, 2.5, 4.4 }, { 0.5, 2.4, 3.8 }, { -0.1, 3.4, -7 }, { 0, 3.6, -2.5 }, { fixed = true, fov = 60 })
	end)
	shot("s52", 217, 221, "close on old Gus, lantern light on his face", function(s)
		s.set("dock", "night")
		local g = s.add("Gus", { pose = "lantern", face = "worried", hold = "lantern" })
		g.look(0.4, 0, -10)
		s.push(g, "CU", 3.1)
		s.sfx(0.3, "tick", nil, -3)
	end)
	shot("s53", 222, 225, "Gus stares out at the water with his lantern and whispers, the narrator a step behind watching him", function(s)
		s.set("dockout", "night")
		local g = s.add("Gus", { pos = { -0.6, 0.8 }, yaw = 15, pose = "lantern", face = "sad", hold = "lantern" })
		g.talk(0.2, s.dur - 0.2)
		local n = s.add("Narr", { pos = { 1.6, -0.8 }, yaw = "Gus", face = "worried" })
		n.look(0.5, 0, -5)
		s.push(g, "MED", 6.0, { yaw = -25, h = 0.3 })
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
	shot("s57", 237, 240, "back in his room, the narrator holds the bottle up against the window, side-on", function(s)
		s.set("bedroom", "morning")
		local n = s.add("Narr", { pose = "hold", face = "confused", hold = "bottle" })
		n.clip(0.1, "examine")
		s.push(n, "MED", 5.4, { side = -1, yaw = 40, h = 0.3 }) -- side-on: the raised arm crosses the frame, not the face
	end)
	-- PROP TO LENS: the note big and flat to the lens beside his face, so "Keep throwing. - W.M." reads on screen
	shot("s58", 241, 243, "PROP TO LENS: the narrator holds the note out at us, Keep throwing. - W.M. readable, his face beside it", function(s)
		s.set("bedroom", "morning")
		local n = s.add("Narr", { pose = "give", face = "gasp" })
		n.look(0.2, 15, -8) -- reading it
		present(s, n, "letter", 0, 0, 1, { yaw = 0, scale = 1.3, push = 0.7 })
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
	shot("s61", 245, 249, "the ink was still wet: the note in his hand, he looks down at it then up, scared", function(s)
		s.set("bedroom", "morning")
		local n = s.add("Narr", { pose = "hold", face = "worried", hold = "letter" })
		n.look(0, 0, -20)
		n.look(0.5, 0, 0)
		n.face(0.5, "scared")
		s.push(n, "MED", 5.2, { side = -1, yaw = 25, h = 0.2 })
	end)
	-- F19: a straight front-facing line (and Finn's face covered): three depths, interleaved so every head has its own
	-- gap, everyone turned 30 deg toward the narrator off frame, the lens square to the set so the bodies read 3/4
	shot("s61b", 250, 254, "the whole town in the plaza, staggered rows turned 3/4 toward the narrator off frame: the mayor jabbing in front, Finn tsking, a kid pointing, a neighbour behind", function(s)
		s.set("plaza", "morning")
		local m = s.add("Mayor", { pos = { 0.9, 2.4 }, yaw = 30, face = "angry" })
		local f = s.add("Finn", { pos = { -1.5, 0.9 }, yaw = 30, pose = "cross", face = "suspicious" })
		local k = s.add("Kid1", { pos = { 2.4, 0.2 }, yaw = 35, face = "lookup" })
		local c = s.add("C2", { pos = { -0.4, -1.6 }, yaw = 25, face = "confused" })
		m.clip(0.1, "jab")
		m.talk(0.2, s.dur - 0.2)
		f.clip(0.3, "tsk")
		k.emote(0.1, "point")
		c.nod(0.4)
		s.push({ 0.3, 2.8, 0.6 }, "FULL", 8.6, { yaw = -8, h = 1.4 })
	end)
	-- F19: the scratch clip put his arm over his face and the mayor out of frame: arms down, head-only lookaround,
	-- the mayor and Bea close behind him at two depths, both facing him
	shot("s61c", 255, 260, "the narrator unsure, glancing from face to face, the mayor and Bea staring at him from behind", function(s)
		s.set("plaza", "morning")
		local n = s.add("Narr", { yaw = -15, face = "worried" })
		n.clip(0.15, "lookaround", { speed = 1.1 })
		s.add("Mayor", { pos = { 1.5, -2.6 }, yaw = "Narr", pose = "cross", face = "angry" })
		local b = s.add("Bea", { pos = { -1.6, -3.6 }, yaw = "Narr", face = "suspicious" })
		b.clip(0.3, "tsk")
		s.push(n, "MED", 5.6, { yaw = 20, h = 0.3 })
	end)
	-- END (sets up the "Throw again? YES / NO" card drawn later in the TOP THIRD): sunset, the lake behind him, he
	-- tosses the stone up and catches it twice, then holds it out to us with a sly look. Nothing above ~5.4 studs
	-- (his hair) sits in the top third: the lens aims below his head and the toss peaks under it
	shot("s62", 261, nil, "END: at sunset on the dock the narrator tosses the stone and catches it, then holds it out to us with a sly look (top third kept clear for the end card)", function(s)
		s.set("dock", "gold")
		local n = s.add("Narr", { pose = "give", face = "determined" })
		local st = s.prop("stone", { pos = { 1.5, 1.75 }, y = 3.05, yaw = 90, scale = 1.25 })
		st.move(0.15, { 1.5, 1.75 }, 0.3, 4.3)
		st.move(0.45, { 1.5, 1.75 }, 0.3, 3.05)
		st.move(0.85, { 1.5, 1.75 }, 0.3, 4.3)
		st.move(1.15, { 1.5, 1.75 }, 0.3, 3.05)
		n.look(0.15, 0, 15)
		n.look(1.45, 0, 0)
		n.face(1.5, "sly")
		n.nod(1.7)
		s.glide({ 0.8, 3.4, 7.2 }, { 0.7, 3.4, 5.6 }, { 0.7, 4.6, 0.6 }, nil, { fixed = true, fov = 62 })
		s.sfx(0.75, "whoosh")
		s.sfx(1.2, "tick")
	end)
	K.tail(1.8)
end
