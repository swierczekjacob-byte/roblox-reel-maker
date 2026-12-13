-- ReelShots  (ModuleScript)  -- games/skip-a-rock/parts: ANIMATION + INTERIOR TEST (Dec 13 rework). Real Roblox R6
-- animations layered on the poses, and the first interiors from free store packs (ReplicatedStorage.ReelSets, inserted
-- by the lane). Film as one video segment. Needs no ReelWords: one word every 2 s.
return function(K: any)
	K.name("animtest")
	K.look("day")
	K.cast({ Narr = "Narrator", Gus = "Gus", Mayor = "Mayor", Bea = "Bea", Kid1 = "Kid1", Kid2 = "Kid2" })
	K.hideNpcs({ "Gus", "Puddle", "Bea", "Finn" })
	K.dress({
		sign = { kind = "sign", set = "beach", x = -8.5, z = -4, yaw = 0, text = "NO SKIPPING\nBY ORDER OF THE MAYOR" },
		pebbles = { kind = "pebbles", set = "beach", x = 3.5, z = 1.5 },
		trophies = { kind = "trophies", set = "basement", x = 2.4, z = -2.2, yaw = 0 },
		-- free store dressing (ReplicatedStorage.ReelSets, inserted by the lane): busy backgrounds like the reference
		shelf = { kind = "model", model = "Shelf", set = "basement", x = -2.6, z = -3.4, yaw = 90 },
		barrel = { kind = "model", model = "Market", child = "Barrel", set = "dock", x = -1.5, z = -2.6 },
		dockbox = { kind = "model", model = "Market", child = "BoxA", set = "dock", x = -1.4, z = -3.6, yaw = 15 },
		docklamp = { kind = "model", model = "Lantern", set = "dock", x = 1.5, z = -2.8 },
		boat = { kind = "model", model = "Boat", set = "underdock", x = 4.5, z = 1.5, yaw = 20 },
		stallA = { kind = "model", model = "Market", child = "StallA", set = "plaza", x = -9, z = -5, yaw = 20 },
		stallB = { kind = "model", model = "Market", child = "StallB", set = "plaza", x = 9, z = -5.5, yaw = -20 },
		lights = { kind = "model", model = "LightString", set = "plaza", x = 0, z = -4.5 },
		bench = { kind = "model", model = "CityProps", child = "MetalBench_01_A", set = "plaza", x = 5.5, z = -2.6, yaw = 90 },
		planter = { kind = "model", model = "CityProps", child = "Planter_Round_01_A", set = "plaza", x = -5.6, z = -2.6 },
		chair = { kind = "model", model = "BeachChair", set = "beach", x = -6.2, z = -1.4, yaw = 30 },
		lamppost = { kind = "model", model = "CityProps", child = "StreetLamp_Small_Var01", set = "street", x = -3.4, z = -3 },
		mailbox = { kind = "model", model = "CityProps", child = "Mailbox_01_A", set = "street", x = 3.6, z = -3.4 },
	})
	-- interiors from free store models (the lane inserts them into ReplicatedStorage.ReelSets). The kit finds an open
	-- floor spot with furniture behind on its own (spot = "auto"); floor = studs from the model's bottom to its floor.
	K.sets({
		bedroom = { interior = "Bedroom", spot = "auto", floor = 2.6, fallback = "plaza", lamps = { { 0, 6, 0, 0.8, 16 } } },
		kidroom = { interior = "Bedroom2", spot = "auto", floor = 2.8, fallback = "plaza", lamps = { { 0, 6, 0, 0.8, 16 } } },
		basement = { interior = "LogHouse", spot = "auto", floor = 2.5, fallback = "underdock", lamps = { { 0, 6, 0, 0.7, 18 } } },
		cabin = { interior = "Cabin", spot = "auto", floor = 1.8, fallback = "plaza", lamps = { { 0, 6, 0, 0.8, 16 } } },
	})
	local words = {}
	for i = 1, 11 do
		table.insert(words, { w = "w" .. i, s = (i - 1) * 2.0, e = (i - 1) * 2.0 + 1.8 })
	end
	K.words(words)
	local shot = K.shot
	shot("a01", 0, 0, "idle under everyone + a real wave", function(s)
		s.set("plaza")
		local a = s.add("Narr", { pos = { -2.6, 0 }, yaw = 15, face = "happy" })
		local b = s.add("Kid2", { pos = { 2.6, 0 }, yaw = -15, face = "grin" })
		b.emote(0.2, "wave")
		s.track(a, b, nil, { h = 0.2 })
	end)
	shot("a02", 1, 1, "point + cheer", function(s)
		s.set("plaza")
		local a = s.add("Gus", { pos = { -2.6, 0 }, yaw = 15, face = "angry" })
		local b = s.add("Mayor", { pos = { 2.6, 0 }, yaw = -15, face = "joy" })
		a.emote(0.1, "point")
		b.emote(0.3, "cheer")
		s.track(a, b, nil, { h = 0.2 })
	end)
	shot("a03", 2, 2, "laugh + dance", function(s)
		s.set("plaza")
		local a = s.add("Kid1", { pos = { -2.6, 0 }, yaw = 15, face = "laugh" })
		local b = s.add("Bea", { pos = { 2.6, 0 }, yaw = -15, face = "joy" })
		a.anim(0, "laugh")
		b.anim(0, "dance2")
		s.track(a, b, nil, { h = 0.2 })
	end)
	shot("a04", 3, 3, "walk + run clips", function(s)
		s.set("plaza")
		local a = s.add("Narr", { pos = { -5, 1 }, yaw = 90, face = "determined" })
		local b = s.add("Kid2", { pos = { -6, -2.5 }, face = "grin" })
		a.walk(0, 1.9, { 2, 1 })
		b.run(0.2, 1.4, { 6, -2.5 })
		s.push({ 0, 3, 0 }, "FULL", "FULL", { h = 1 })
	end)
	shot("a05", 4, 4, "holding the stone (tool clip) + fishing pose", function(s)
		s.set("dock")
		local a = s.add("Narr", { pos = { -2.4, 0 }, yaw = 15, face = "smug", hold = "stone" })
		local b = s.add("Gus", { pos = { 2.4, 0 }, yaw = -15, pose = "fish", face = "neutral", hold = "rod" })
		s.track(a, b, nil, { h = 0.2 })
	end)
	shot("a06", 5, 5, "sit clip on the dock edge", function(s)
		s.set("dock")
		local a = s.add("Kid1", { pos = { 0, 0 }, face = "sad" })
		a.anim(0, "sit", { drop = 2 })
		s.push(a, "MED", "MED", { h = 0.3 })
	end)
	shot("a07", 6, 6, "interior: bedroom", function(s)
		s.set("bedroom")
		local a = s.add("Narr", { face = "happy" })
		s.push(a, "FULL", "MED", { h = 1 })
	end)
	shot("a08", 7, 7, "interior: basement", function(s)
		s.set("basement", "night")
		local a = s.add("Gus", { pose = "lantern", face = "sad", hold = "lantern" })
		s.push(a, "FULL", "MED", { h = 1 })
	end)
	shot("a09", 8, 8, "interior: kid room (sit on bed? + point)", function(s)
		s.set("kidroom")
		s.prop("bench", { pos = { -2.4, -0.25 }, yaw = 25 })
		local a = s.add("Kid1", { pos = { -2.4, 0 }, yaw = 25, face = "sad", pose = "hold", hold = "stone" })
		a.anim(-1, "sit", { drop = 0.5 })
		local b = s.add("Bea", { pos = { 2.6, -0.4 }, yaw = "Kid1", face = "angry" })
		b.emote(0.05, "point")
		b.talk(0.1, 1.8)
		s.track(a, b, nil, { h = 0.3 })
	end)
	shot("a10", 9, 9, "interior: cabin", function(s)
		s.set("cabin")
		local a = s.add("Narr", { face = "worried" })
		local b = s.add("Gus", { pos = { 3, 0 }, yaw = "Narr", face = "neutral" })
		s.prop("bench", { pos = { 0, -0.25 } })
		s.prop("bench", { pos = { 3, -0.25 } })
		a.anim(-1, "sit", { drop = 0.5 })
		b.anim(-1, "sit", { drop = 0.5 })
		b.talk(0.2, 1.5)
		s.track(a, b, nil, { h = 0.3 })
	end)
	K.tail(1.0)
end
