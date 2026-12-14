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
		-- round 3 (F22 s16: the table fell out of frame right): in 0.3 and a little narrower, so cups + chain sit beside Gus
		trophies = { kind = "trophies", set = "basement", x = 1.4, z = -1.2, width = 2.6, bulb = true },
		trophywall = { kind = "trophyshelf", set = "basement", x = 0, z = -4.0, width = 5.6 },
		-- free store dressing (ReplicatedStorage.ReelSets, inserted by the lane): busy backgrounds like the reference
		-- fix round (F21 CLIP s34 YGus inside the Barrel, 2 studs off): the barrel and box went to the dock's +x corner
		-- (clear of every dock/dockout actor by ~3 studs centre to centre), the thin lamp post to the -x corner. In dockout
		-- terms (x and z flip) they sit at the end either side of the stone's lane, never in it.
		-- round 3 (F22 s47 "crate, rowboat and lantern at the dock foot partly in water"): the planks end ~3 studs out
		-- from the set origin (z -3), so z -3.4 was over the water: barrel and lantern back onto the planks, inboard of
		-- the corner bollards (x +-4.3, z ~-1.8), clear of the s18b Mayor walk (-1.8,-2.4 -> 0.6,-1.0) and every dock
		-- actor by 2.4+; the box is dropped (no room left between the bollard, the walk and the stone's lane)
		barrel = { kind = "model", model = "Market", child = "Barrel", set = "dock", x = 3.0, z = -2.2 },
		docklamp = { kind = "model", model = "Lantern", set = "dock", x = -3.8, z = -0.9 },
		boat = { kind = "model", model = "Boat", set = "underdock", x = 4.5, z = 1.5, yaw = 20 },
		stallA = { kind = "model", model = "Market", child = "StallA", set = "plaza", x = -9, z = -5, yaw = 20 },
		stallB = { kind = "model", model = "Market", child = "StallB", set = "plaza", x = 9, z = -5.5, yaw = -20 },
		lights = { kind = "model", model = "LightString", set = "plaza", x = 0, z = -4.5 },
		chair = { kind = "model", model = "BeachChair", set = "beach", x = -9.2, z = -3.0, yaw = 30 }, -- 2.4+ off the Mayor (s01/s42)
		lamppost = { kind = "model", model = "CityProps", child = "StreetLamp_Small_Var01", set = "street", x = -3.4, z = -3 },
		mailbox = { kind = "model", model = "CityProps", child = "Mailbox_01_A", set = "street", x = 3.6, z = -3.4 },
		-- gate 3 (Dec 13): "sets sparse, avatar showroom": every set gets layers behind the actors
		-- fix round (F21): the beach StallC is gone. Its footprint spread from x -7 to +3 at the waterline (its pivot is not
		-- its middle), so it clipped the Mayor/Kid1 in s01, Finn in s07, the Mayor/Kid2 in s11, the Mayor in s42 (+ YGus
		-- s31b, YWyn s38 in earlier takes) and its awning post stood in the water in front of s42. The LightString's
		-- poles stood in the lake behind s56 ("a post at his feet"): gone too. The shore runs on a slant (water at z -1.8
		-- by x 5, about -4 by x -4), so the barrel and box moved up onto dry sand at the far +x side.
		beachbarrel = { kind = "model", model = "Market", child = "Barrel", set = "beach", x = 7.6, z = 2.4 },
		beachbox = { kind = "model", model = "Market", child = "BoxB", set = "beach", x = 8.0, z = 0.6, yaw = 25 },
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
		-- the sandcastle sat 3 studs from the s01 lens (F21: lower-left foreground block): now out at +x past the s07/s55
		-- lens lines, 3+ studs from every beach actor
		sandcastle = { kind = "sandcastle", set = "beach", x = 4.0, z = 4.4, yaw = 15 },
		towel = { kind = "towel", set = "beach", x = 1.4, z = 5.6, yaw = 20 },
		umbrella = { kind = "umbrella", set = "beach", x = 5.8, z = 0.8 }, -- was at the water's edge (F21 s07/s12)
		driftlog = { kind = "log", set = "beach", x = 6.4, z = 5.8, length = 3.0 },
		shells = { kind = "shells", set = "beach", x = 0.8, z = 3.0, radius = 4.2 },
		-- reeds: reedsR stood in the lake behind s56 (F21 "reeds at his feet") and reedsL in the s42 walker's path: one clump
		-- left, at the shore by the sign and chair, 3+ studs from the Mayor's s01/s09/s42 spots
		-- round 3 (F22 s42: the clump stood in the shallows, beach z < about -2 is water): up onto the wet sand
		reedsL = { kind = "reeds", set = "beach", x = -11.4, z = -0.4 },
		beachducks = { kind = "ducks", set = "beach", x = -1.6, z = -9.5, n = 4, heading = 70 },
		-- the dock: a rowboat tied alongside near the shore end, gear on the planks, life on the water round the end
		-- (kept off the stone's lane, x = 0 straight out)
		-- round 3 (F22 s47: the rowboat sat half under the deck; the deck is 10 wide, posts to x +-5.3): tied alongside clear of it
		dockboat = { kind = "model", model = "Boat", set = "dock", x = 7.6, z = 2.4, yaw = 8, y = -0.7 },
		dockgear = { kind = "dockgear", set = "dock", x = -1.4, z = 2.6 },
		dockducks = { kind = "ducks", set = "dock", x = -3.4, z = -9.5, n = 3, heading = -40 },
		lilyL = { kind = "lilypads", set = "dock", x = -3.8, z = -5.2 },
		lilyR = { kind = "lilypads", set = "dock", x = 3.6, z = -7.5 },
		buoy = { kind = "buoy", set = "dock", x = -2.8, z = -16 },
		-- Gus's cabin (fix round, F21 s28b/s28c "a blank white panel on the wall right behind the heads"): a big framed
		-- painting of the lake at sunset (a skipping stone's rings on it) hung on the first wall straight behind the
		-- bench, covering that panel, and a fish plaque beside it
		cabinart = { kind = "wallart", set = "cabin", x = -0.6, z = 0, height = 5.2, width = 5.4, tall = 3.8, fish = true },
		-- round 5: the "sand" set (K.sets below) gets its own sign and a little beach life (its own copies: the old
		-- "beach" set and its dressing stay where they are for the shots still filmed there)
		sandsign = { kind = "sign", set = "sand", x = -1.5, z = -2.4, yaw = -10, text = "NO SKIPPING\nBY ORDER OF THE MAYOR" },
		sandreeds = { kind = "reeds", set = "sand", x = -3.2, z = -5.6 },
		sandumbrella = { kind = "umbrella", set = "sand", x = 3.4, z = -8.6 },
		sandtowel = { kind = "towel", set = "sand", x = 2.2, z = -6.2, yaw = 20 },
		sandducks = { kind = "ducks", set = "sand", x = -14, z = -6, n = 3, heading = 30 },
		sandshells = { kind = "shells", set = "sand", x = 1.2, z = -15.2, radius = 2.2 },
		-- round 6 (hook, s12/s12b on real sand): the mayor's pebble heap, up the bank behind s42's lens (z 10.5, looking
		-- -z) and outside s55's view (z 3..9), so no other sand shot sees it; the kids stand on its water side (x -1.4)
		sandpebbles = { kind = "pebbles", set = "sand", x = 1.5, z = 14.0 },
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
		-- round 5 (F24 s42/s55/s56 "on planks, not sand"; F23/F24 s01 "mayor in the lake between two docks"): since the
		-- game's 16-spot update (skip-a-rock #926, synced to the lane before F23) the Pond's docks stand 19-22 apart round
		-- the point, so world.lua's findBeach (first dry hit 22 studs to the side of dock 1) lands on dock 2's deck and the
		-- whole "beach" set is a pier. F22 (before #926) found real sand. This set is on known sand instead, worked out
		-- from the game's LakeLayout (lune, Pond lane-1 frame): the water left of dock 1 ends in a straight bank 62.25
		-- studs to its side from 12 studs behind the dock origin to 40+ studs out (no trail, trees or landmarks within
		-- 35 studs). Origin 3.5 inland of that bank (on the waterline slope's dry part, the sand ~W+2.5; the waterline
		-- itself ~4 studs further out), along the dock 7-9 studs out from its origin. Facing back toward the shore
		-- (-OUT): set +z = along the bank toward the docks' shore, -z = along the bank out toward the open lake,
		-- +x = inland (uphill, a berm ~8 in), -x = the water (~7.5 off). Lenses along the bank (+-z) stand on the same
		-- sand height as the actors; a lens inland (+x) looking at the water sees the cove and dock 1 ~60 studs off.
		sand = { from = "dockout", x = -65.75, z = -4, yaw = 180 },
	})

	-- the stone skipping out across the lake from the dock end (rings where it touched); params: t (time offset), speed,
	-- size (drawn bigger for far shots), glow
	-- round 3 (F22 s34/s44/s47 "the glowing stone is a flat yellow disc", s34 "no rings"): a real flat river stone (a
	-- squashed grey-brown ball, spinning flat as it flies), never neon itself (under the night bloom the neon disc filled
	-- a third of the frame); lit = a faint warm halo just round it + a short light on the water. Its drawn size grows
	-- only with the square root of `size`. Rings are real rings now (thin foam segments, not filled discs that read as
	-- blobs), with a white splash puff at every touch, bright enough to read on day water.
	local fxParts: any = nil
	local NSEG, NRING = 16, 6
	local function hideFx()
		if not fxParts then
			return
		end
		fxParts.stone.Transparency = 1
		fxParts.halo.Transparency = 1
		fxParts.stone.CFrame = CFrame.new(0, -500, 0) -- under the map (y 5000 over the origin is where the cast parks)
		fxParts.halo.CFrame = fxParts.stone.CFrame
		fxParts.glow.Enabled = false
		for _, r in ipairs(fxParts.rings) do
			for _, sg in ipairs(r.segs) do
				sg.Transparency = 1
			end
			r.splash.Transparency = 1
		end
	end
	K.fx("skip", function(_s: any, lt: number, p: any, env: any)
		-- the shot checks rebuild the set folder before filming, which took the stone with it (runs F6/F7: no stone):
		-- rebuild whenever our parts are gone
		if fxParts and fxParts.stone.Parent == nil then
			fxParts = nil
		end
		if not fxParts then
			local function flatBall(props: any, scale: Vector3): BasePart
				props.Class = "Part"
				props.CanQuery = false -- the lens/clip gates must never see the effect
				props.CastShadow = false
				local b = env.part(props)
				local m = Instance.new("SpecialMesh")
				m.MeshType = Enum.MeshType.Sphere
				m.Scale = scale
				m.Parent = b
				return b
			end
			local stone = flatBall({ Size = Vector3.new(1, 1, 1), Color = Color3.fromRGB(112, 108, 104), Material = Enum.Material.Slate }, Vector3.new(1, 0.32, 0.78))
			local halo = flatBall({ Size = Vector3.new(1, 1, 1), Color = Color3.fromRGB(255, 176, 90), Material = Enum.Material.Neon, Transparency = 1 }, Vector3.new(1, 0.55, 0.9))
			local glow = Instance.new("PointLight")
			glow.Range = 5
			glow.Brightness = 0.8
			glow.Color = Color3.fromRGB(255, 205, 150)
			glow.Shadows = false
			glow.Parent = stone
			local rings = {}
			for i = 1, NRING do
				local segs = {}
				for j = 1, NSEG do
					segs[j] = env.part({ Size = Vector3.new(0.2, 0.06, 0.5), Color = Color3.fromRGB(250, 252, 255), Material = Enum.Material.SmoothPlastic, Transparency = 1, CanQuery = false, CastShadow = false })
				end
				local splash = flatBall({ Size = Vector3.new(1, 1, 1), Color = Color3.fromRGB(250, 252, 255), Material = Enum.Material.SmoothPlastic, Transparency = 1 }, Vector3.new(1, 1.5, 1))
				rings[i] = { segs = segs, splash = splash }
			end
			fxParts = { stone = stone, halo = halo, glow = glow, rings = rings }
		end
		local sz = p.size or 1
		local grow = math.sqrt(math.max(sz, 0.5))
		local d = 0.75 * grow -- stone width in studs: 0.75 at size 1, 1.3 at size 3
		fxParts.stone.Size = Vector3.new(d, d, d)
		fxParts.halo.Size = Vector3.new(d * 1.6, d * 1.6, d * 1.6)
		fxParts.glow.Range = 4 + 1.5 * grow
		fxParts.glow.Brightness = 0.8
		local base = env.sets.dockout
		-- out over the water = the dockout set's own facing (run F9: env.OUT is the lane's forward, which on the narrow
		-- Pond is not the dock's, so the stone skipped off frame to the right of every lake shot)
		local lv = base.LookVector
		local out = Vector3.new(lv.X, 0, lv.Z).Unit
		-- round 6 (hook): p.x = start this many studs to the dockout set's right (default 0, the stone's old lane), so a
		-- shot can run it past an actor instead of behind him
		local rv = base.RightVector
		local from = base.Position + out * 2 + Vector3.new(rv.X, 0, rv.Z).Unit * (p.x or 0) + Vector3.new(0, 1.6, 0)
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
			hideFx()
			return
		end
		local lit = p.glow == true or (env.look == "night" and p.glow ~= false)
		local night = env.look == "night"
		local speed = p.speed or 22
		local hop = 7
		local dist = t * speed
		local k = dist / hop
		local h = math.abs(math.sin(math.pi * k)) * 1.6 * math.max(0.35, 1 - k * 0.02) * math.max(1, sz * 0.6)
		local y = (t < 0.15) and (from.Y - (from.Y - W) * (t / 0.15)) or (W + 0.1 + h)
		local pos = from + out * dist
		-- flat, spinning about its own up axis, nose tipped up a touch like a real skimmer
		local cf = CFrame.lookAt(Vector3.new(pos.X, y + d * 0.16, pos.Z), Vector3.new(pos.X, y + d * 0.16, pos.Z) + out)
			* CFrame.Angles(math.rad(10), 0, 0)
			* CFrame.Angles(0, t * 25, 0)
		fxParts.stone.CFrame = cf
		fxParts.stone.Transparency = 0
		if env.key then
			env.key("stone", cf.Position) -- camera pass 3: lens checks keep the skipping stone in frame
		end
		-- lit: the stone itself warms a little (it is not lit by its own light) inside a faint halo
		fxParts.stone.Color = lit and Color3.fromRGB(176, 140, 104) or Color3.fromRGB(112, 108, 104)
		fxParts.halo.CFrame = cf
		fxParts.halo.Transparency = lit and (night and 0.8 or 0.86) or 1
		fxParts.glow.Enabled = lit
		local ringC = night and Color3.fromRGB(200, 218, 236) or Color3.fromRGB(250, 252, 255)
		local ringT0 = night and 0.35 or 0.05
		for i, r in ipairs(fxParts.rings) do
			local touchK = math.floor(k) - (i - 1)
			local age = (k - touchK) * hop / speed
			if touchK >= 1 and age < 1.6 then
				local rp = from + out * (touchK * hop)
				local rad = (0.45 + age * 2.0) * grow
				local seg = 2 * math.pi * rad / NSEG * 1.12
				local wid = 0.14 * grow * (1 - age / 1.6 * 0.5)
				local tr = ringT0 + (1 - ringT0) * (age / 1.6)
				local yy = W + 0.12
				for j, sg in ipairs(r.segs) do
					local a = (j - 1) / NSEG * 2 * math.pi
					sg.Size = Vector3.new(wid, 0.06, seg)
					sg.CFrame = CFrame.new(rp.X + math.cos(a) * rad, yy, rp.Z + math.sin(a) * rad) * CFrame.Angles(0, -a, 0)
					sg.Color = ringC
					sg.Transparency = tr
				end
				if age < 0.35 then -- the splash puff: up fast, then gone
					local u = age / 0.35
					local ps = (0.35 + u * 0.6) * grow
					r.splash.Size = Vector3.new(ps, ps, ps)
					r.splash.CFrame = CFrame.new(rp.X, W + ps * 0.55, rp.Z)
					r.splash.Color = ringC
					r.splash.Transparency = ringT0 + (1 - ringT0) * u
				else
					r.splash.Transparency = 1
				end
			else
				for _, sg in ipairs(r.segs) do
					sg.Transparency = 1
				end
				r.splash.Transparency = 1
			end
		end
	end)
	K.fx("none", function()
		hideFx()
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
	shot("s01", 0, 3, "HOOK: the forbidden rule: the mayor at night slaps the NO SKIPPING sign, yelling over his shoulder at us (crash zoom)", function(s)
		s.set("beach", "night")
		-- Round 5 (F24: he stood knee-deep in the lake between two docks and the crash cropped the sign to "NO SK.. BY
		-- OR.."): the "beach" set is really the end of the next dock along (planks x -2.6..7.4, z -14.8..29, checked
		-- against LakeLayout/MapBuilder; x -5.8 is open water). The Mayor now stands on those planks (1.8, -3.0) with
		-- his own sign (mid fx "sign", post on the planks at x -1.1, board x -2.8..0.6, face z -5.05, y 3.0..5.6), side-on
		-- facing it (yaw 90), head turned back 65 to us. slap_l ends with the arm level at y ~3.3, 1.5 ahead and 1.5 to
		-- his left: the board's face sits 2.0 to his left, so the arm lands flat across the bare bottom of the board's
		-- near end, in front of it, with NO SKIPPING clear above. Lens from his right, a stud behind his shoulder line, so
		-- the board sits 2 studs deeper than him and still fits beside him. 9:16 projection: frame 0 = whole Mayor
		-- (u 0.31, face v 0.38) and the whole board (u 0.43-0.79); the stacked crashes (64 -> 50) and the dolly in end
		-- knees-up, face u 0.2 v 0.33 (upper third), NO SKIPPING at u 0.39-0.90 v 0.33 clear of his head, hand on the
		-- board (u 0.45). Start fov 64, not 70: at 70 the beach umbrella's canopy hung into the top-left corner.
		local m = s.add("Mayor", { pos = { 1.8, -3.0 }, yaw = 90, pose = "point_l", face = "yell" })
		s.fx("mid", { kind = "sign", x = -1.1, z = -5.15 })
		m.look(0, -65, 4) -- over his shoulder at us
		m.talk(0, s.dur)
		m.clip(-0.15, "slap_l") -- already raised on frame 0, lands at 0.12
		m.clip(0.42, "slap_l") -- and again (lands at 0.69)
		m.face(0.55, "angry")
		s.glide({ 2.4, 3.6, 7.8 }, { 3.1, 3.4, 4.6 }, { 0.2, 2.9, -4.0 }, { 0.2, 3.4, -4.0 }, { fixed = true, fov = 64 })
		s.crash(0.12, 0.92)
		s.crash(0.22, 0.92)
		s.crash(0.32, 0.92)
		s.shake(0.06, 0.12, 0.26)
		s.shake(0.04, 0.69, 0.8)
		s.sfx(0.12, "impact")
		s.sfx(0.27, "tick") -- covers the 0.22 / 0.32 crashes (no auto zips; the cue count and seeds stay as before)
		s.sfx(0.69, "impact", nil, -3)
	end)
	shot("s01b", 4, 6, "the narrator's shocked face at night, the glowing stone skipping across the lake right behind him", function(s)
		s.set("dockout", "night")
		-- camera pass 4 (F29 PROP: the stone ran behind his body or under the frame the whole shot): at this size the
		-- head fills the 9:16 width, so the stone is seen only far out at eye height beside his head. 9:16 projection:
		-- lens 2.1 over his head, crash 0.7 (was 0.55: the head filled the frame), the stone 18-24 studs out and 2 to
		-- the right of the old lane: head u 0.50 v 0.32, stone u 0.76-0.87 v 0.34-0.37 for the whole shot
		s.fx("skip", { t = 2.0, glow = true, speed = 8, size = 3, x = 2 })
		local n = s.add("Narr", { pos = { -1.8, -1 }, yaw = 180, face = "gasp" })
		n.act(0.2, "shock", 0.45) -- round 3 (F22: the recoil forearms were two big blocks over his chest): arms flung out
		n.look(0.22, 40, 8) -- whips round to look over his shoulder at it
		n.face(0.25, "shock")
		s.push(n, "MCU", 4.2, { yaw = 0, h = 2.2, roll = -5 })
		s.crash(0.02, 0.7)
		s.shake(0.02, 0.03, 0.25)
		s.sfx(0.02, "whoosh")
		s.sfx(0.3, "tick")
	end)
	shot("s03", 7, 10, "the narrator and a kid at the dock end at night, the glowing stone skipping out between them: he points after it, she grabs his arm", function(s)
		s.set("dockout", "night")
		-- Round 6 (F25 9/16: "arms folded in a mid-frame band; the point and the arm-grab don't read"): the two face each
		-- other side-on across the stone's lane (it skims straight out at x 0), heads turned back to the lens. The
		-- narrator (left, facing +x) jabs his NEAR (right) arm out level at it; Kid2 (right, facing -x, 1 stud nearer the
		-- lens) gasps, arms out low, then shoots her NEAR (left) hand onto his forearm at 0.2 s. Their arms touch face to face
		-- (his z -0.7..0.3, hers z -1.7..-0.7; his tip x ~0.4-0.6, hers -0.25: her hand over his wrist), no arm in a body.
		-- R6 profiles 2.4 apart are as tight as a touching point + grab gets, so the frame is thigh-up, not waist-up.
		-- 9:16 projection (calibrated on the F25 frame): heads u 0.22 / 0.79, v 0.29 / 0.32 (upper third), the arms
		-- meet at u 0.49 v 0.52, lake behind both heads to the top (horizon ~0); the stone (drawn from z 11 to z 20 in
		-- the shot) climbs the gap between the heads, v 0.45 -> 0.33, clear above their arms.
		s.fx("skip", { t = 0.69, glow = true, speed = 13, size = 2.5 })
		local n = s.add("Narr", { pos = { -1.15, 1.3 }, yaw = -90, pose = "point", face = "shock" })
		n.look(0, -60, 10) -- back over his shoulder to us
		n.clip(0, "jab", { speed = 1.2 }) -- the point pumps at it
		n.face(0.4, "grin")
		local k = s.add("Kid2", { pos = { 1.25, 0.3 }, yaw = 90, pose = "shock", face = "gasp" })
		k.look(0, 60, 10)
		-- arms flung out low in a gasp, then her near hand shoots onto his forearm (not slap_l: its raised arm stood on
		-- the line from the lens to her face for the first 0.2 s; not recoil: its hands at her chest met his fingertip)
		k.pose(0.2, "point_l")
		k.face(0.3, "scared")
		-- camera pass 3 (F28: "no stone"): from 6.5 up the stone's path ran exactly behind the two arms (rays to the arms
		-- and to the stone 20 studs out had the same slope). Lens 2.3 higher, a touch nearer and narrower: the stone climbs
		-- between the heads above the arms (v 0.41 -> 0.20 for water at -3, 0.45 -> 0.24 at -4; arms v 0.55; heads
		-- u 0.21 / 0.80, v 0.41 / 0.48)
		s.glide({ 0.1, 8.8, -6.2 }, { 0.1, 8.7, -5.8 }, { 0.1, 2.4, 3.0 }, nil, { fixed = true, fov = 46 })
		s.sfx(0.25, "tick")
	end)
	shot("s03b", 11, 13, "for forty years: old Gus sitting alone on the dock edge at night, the glowing stone skimming past him", function(s)
		s.set("dockout", "night")
		-- Round 6 (F25 9: "Gus low in frame, arms blown white, stone never seen"): no lantern prop (it sat a stud from his
		-- arm and blew the white sleeves out; only the kit's soft night key on his face now), Gus 0.6 further from the
		-- barrel, the lens up and back with a wider lens so his face sits in the upper third. The stone now starts 1.4 to
		-- the right of the old lane (fx x) so it skims out past his left shoulder instead of behind his body. 9:16
		-- projection: face u 0.42 v 0.33, hat top v 0.21, his shoulders v ~0.37 (left one at u 0.79), the lake up to the
		-- horizon at v 0.16; the stone (z 10 -> 23 in the shot) at u 0.73-0.76, v 0.41 -> 0.28, open water right of his
		-- head. He sags (slump), shakes his head on "forty", then glances round toward it on "years".
		-- camera pass 4 (F29 PROP: from 0.5 s the stone ran behind his right arm, whose top sits at v 0.36 in the F29
		-- frame): thrown a second earlier, so it is already 22-36 studs out, above the shoulder line: u 0.70, v 0.32 -> 0.26
		s.fx("skip", { t = 1.6, glow = true, speed = 14, size = 2, x = 1.4 })
		local g = s.add("Gus", { pos = { -0.6, 1.3 }, yaw = 190, pose = "slump", face = "sad" })
		g.anim(-1, "sit", { drop = 2 })
		g.look(0, 0, 4)
		g.shakeHead(s.w(12))
		g.pose(s.w(13), "rest")
		g.look(s.w(13), 35, 8) -- glances round over his left shoulder toward it
		g.face(s.w(13), "lookup")
		s.glide({ 0.3, 3.4, -4.5 }, { 0.3, 3.4, -4.2 }, { -0.4, 0.5, 2.5 }, nil, { fixed = true, fov = 62 })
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
		-- camera pass 4 (F29 PROP: the stone was behind her body the whole shot): lens 2.1 over her head, straight on, the
		-- stone already 37-43 studs out (bigger so it reads): head u 0.50 v 0.32, stone u 0.23 -> 0.14, v 0.36 -> 0.29
		s.fx("skip", { t = 2.0, glow = true, speed = 14, size = 2.2, x = 1 })
		local k = s.add("Kid2", { pos = { -1.4, 0 }, yaw = 165, face = "scared" })
		k.jump(0.02, 0.4)
		k.act(0.02, "shock", 0.4) -- round 3 (F22: crossed forearms covered her whole torso): arms flung out, head down
		k.look(0.1, 45, -8)
		s.push(k, "MCU", 4.4, { yaw = 0, h = 2.2, roll = 6 })
		s.crash(0.02, 0.85)
		s.sfx(0, "tock", nil, -1)
	end)
	shot("s06c", 21, 21, "Tick: a townsperson in the plaza at night jumps and spins round, another behind her looks up", function(s)
		s.set("plaza", "night")
		local c = s.add("C3", { pos = { -0.6, 0.4 }, face = "shock" })
		c.jump(0.02, 0.45)
		c.act(0.02, "shock", 0.4)
		c.clip(0.1, "lookaround", { speed = 2.4 })
		-- round 3 (F22: "small in the middle band, lower 45% paving"): waist-up on the jumper, the other one closer in
		-- behind her shoulder
		local d = s.add("C2", { pos = { 1.4, -2.6 }, yaw = -25, face = "worried" })
		d.look(0.05, 30, 15)
		s.push(c, 4.8, 4.4, { yaw = -20, roll = -6, h = -0.4 })
		s.sfx(0, "tock", { f0 = 760 })
	end)
	shot("s06d", 22, 22, "Tick: the whole plaza at night glares out at the lake: fists, folded arms, a head shake (V group, not a line)", function(s)
		s.set("plaza", "night")
		-- Round 3 (F22: "skin blown white by the lanterns, group small, lower half paving"): lens at knee height (1.5) and
		-- ~6 studs off the front man (was ~10), so a symmetric V hid the back two behind his shoulders (a low lens drops
		-- far heads to the front man's shoulder line). Planned with a 9:16 projection: a staggered diagonal instead, the
		-- arms-folded man big at front-left (head x -0.6, y 0.31), the fists man mid-depth centre (head x 0.16), Bea
		-- glaring and shaking her head further back at the right (x 0.76); heads clear of every nearer body, the bunting
		-- and lamps over them, nobody within 1.8 of a lamp post.
		local a = s.add("C1", { pos = { 2.0, 1.4 }, yaw = 35, pose = "cross", face = "angry" })
		local b = s.add("C4", { pos = { -1.4, -2.5 }, yaw = -30, pose = "fists", face = "angry" })
		b.jump(0.02, 0.3) -- jolted by the tick, fists up
		local c = s.add("Bea", { pos = { -3.3, -0.8 }, yaw = -20, pose = "cross", face = "suspicious" })
		c.shakeHead(0.1)
		a.look(0.1, -10, 8)
		a.nod(0.25)
		s.glide({ 2.0, 1.5, 7.6 }, { 1.9, 1.5, 7.2 }, { -0.3, 3.7, -1.0 }, nil, { fixed = true, fov = 70 })
		s.crash(0.02, 0.9)
		s.sfx(0, "tock", { f0 = 700 }, 2)
	end)
	-- RULE: WIDE place -> INS rule object -> enforcer -> reaction
	shot("s07", 23, 27, "the beach by day: kids doing anything but throwing, at three depths: one sits in the sand, one scrolls a phone, one walks past kicking pebbles", function(s)
		s.set("beach")
		-- Round 3 (F22: "three kids bunched at one depth, small, bottom half bare sand"): planned with a 9:16 projection.
		-- Lens at the sitting kid's eye level (2.5). Near: Kid2 sits large on the towel in the lower left (head x -0.3,
		-- y -0.1, body to the bottom edge). Mid: Kid1 scrolls a phone at the right (x 0.52, 8 studs). Far: Finn kicks
		-- through the pebble heap at the left toward the lens (11.8 -> 9.2 studs), never behind the other two. Dressing
		-- kept 1.6+ studs off (sandcastle, umbrella, log, barrel); everyone on dry sand (z > -0.8).
		local k2 = s.add("Kid2", { pos = { 1.35, 5.8 }, yaw = -35, face = "bored" })
		k2.anim(-1, "sit", { drop = 2 })
		k2.look(0, 15, -18) -- staring at the sand
		k2.clip(0.5, "scratch", { speed = 0.8 })
		k2.face(0.6, "sleepy")
		local k1 = s.add("Kid1", { pos = { -1.35, 3.3 }, yaw = -48, pose = "phone", face = "bored", hold = "phone" })
		k1.look(0, 0, -22)
		k1.face(0.7, "sleepy")
		local f = s.add("Finn", { pos = { 3.6, -0.6 }, face = "bored" })
		f.walk(0, s.dur, { 3.3, 1.9 }) -- out of the pebbles toward the lens, kicking
		f.look(0, 0, -15)
		s.glide({ 1.2, 2.5, 11.3 }, { 1.1, 2.5, 10.8 }, { 0.1, 3.3, 0 }, nil, { fixed = true, fov = 70 })
		s.sfx(s.dur - 0.07, "swell", { length = 1.2 }, -2) -- sucks in to the gap before "Nobody."
	end)
	shot("s09", 28, 28, "PUNCH: the mayor: Nobody. (low hero angle, the sign behind, his jab across the frame, not at the lens)", function(s)
		s.set("beach")
		-- Round 5 (every take so far: he stood in the lake; x -5.6 is open water between two docks, see s01): on the
		-- dock planks beside s01's sign (mid fx "sign", same spot), in the same place relative to the board as the F21
		-- take (its near end a stud to his left, 1.75 behind). A fixed low lens (2.2, under his chest) from the shore
		-- side instead of the solver's push: 9:16 projection after the crash (68 -> 53): face u 0.30 v 0.33, the jab's
		-- fist out at the left (u 0.1), NO SKIPPING whole at u 0.42-0.92 just clear of his head, knees-up.
		local m = s.add("Mayor", { pos = { 1.6, -3.4 }, yaw = 30, face = "yell" })
		s.fx("mid", { kind = "sign", x = -1.1, z = -5.15 })
		m.look(0, -20, 6) -- yelling at us, chin up
		m.clip(0, "jab", { speed = 1.3 })
		s.glide({ 2.2, 2.2, 4.9 }, { 2.15, 2.2, 4.5 }, { 0.0, 3.4, -5.0 }, { 0.0, 3.45, -5.0 }, { fixed = true, fov = 68, roll = 3 })
		s.crash(0.05, 0.78)
		s.shake(0.04, 0.05, 0.25)
		s.sfx(0, "impact", { f0 = 40 }, 3)
	end)
	-- Team-mid restage (Dec 14, review staging 5 / acting 5): every actor acts on the line, groups staggered in depth
	-- at 3/4, framing varies wide / waist / insert, arms that reach forward are shot from the side (no zombie arms)
	-- Round 2 (F21 review, Dec 14): s11/s12/s15/s19 go back to F18's simpler staging with its faults fixed; s22-s25b are
	-- really under the dock (a part-built deck over the beach sand); actors side by side stay >= 3 studs apart and
	-- beach actors stay at z >= 0.4 (the beach StallC footprint reaches z -0.4: F21 CLIPs in s11); no barrels near a lens.
	-- Part-built pieces for these shots ("mid" fx): built once from fx parts (in the ReelSet folder, so ground rays and
	-- the CLIP gate skip them and the lens gates see them), shown while their shot runs, taken out a moment after.
	-- (no CFrame at load: the cloud exporter runs this file under Lune)
	local function farCF(): any
		return CFrame.new(0, 5000, 0)
	end
	local function uprightCF(): any
		return CFrame.Angles(0, 0, math.rad(90))
	end
	local midBuilt: { [string]: any } = {}
	local midHider: any = nil
	local function midModel(key: string, env: any, build: (any) -> any): any
		local b = midBuilt[key]
		if b then
			local ok = pcall(function()
				b.m.Parent = env.setFolder
			end)
			if not ok or b.m.Parent == nil then
				b = nil
			end
		end
		if not b then
			local m = Instance.new("Model")
			m.Name = "ReelMid_" .. key
			local refs = build(m)
			m.Parent = env.setFolder
			b = { m = m, refs = refs or {}, used = 0 }
			midBuilt[key] = b
		end
		b.used = os.clock()
		if not midHider then
			midHider = game:GetService("RunService").Heartbeat:Connect(function()
				for _, x in pairs(midBuilt) do
					if x.m.Parent ~= nil and os.clock() - x.used > 0.25 then
						x.m.Parent = nil
					end
				end
			end)
		end
		return b
	end
	-- a set point (x right, z toward the camera) at world height y
	local function midAt(env: any, x: number, y: number, z: number): any
		local base = env.set
		local p = (base * CFrame.new(x, 0, -z)).Position
		return CFrame.new(p.X, y, p.Z) * (base - base.Position)
	end
	local function midGround(env: any, x: number, z: number): number
		local g = env.ground((env.set * CFrame.new(x, 0, -z)).Position)
		return g.Y
	end
	-- UNDER THE OLD DOCK (s22-s25b; F21: "he just sits on the dock in daylight"): a plank deck on dark joists 6.3 studs
	-- over the beach sand, pilings and skirt boards down both sides (x +-4.6), open to the bright lake behind him (z -0.3)
	-- and running out past the lens (z 12.8). Built on the beach set: the actors stand on the real sand between the
	-- sandcastle and the pebble pile, which now lie under the deck. A dim warm fill in front keeps faces readable.
	local UD = { x = 4.6, z0 = -0.3, z1 = 12.8, clear = 6.3 }
	local function buildUnder(m: any, env: any): any
		local top, low = -math.huge, math.huge
		for _, q in ipairs({ { -0.6, 0.6 }, { 0, 2.6 }, { 0, 6 }, { 0, 10 }, { 0, 12.5 }, { 3.4, 5 }, { -3.4, 5 } }) do
			local y = midGround(env, q[1], q[2])
			top, low = math.max(top, y), math.min(low, y)
		end
		local ceil = top + UD.clear -- joist undersides (world height)
		local len, zc = UD.z1 - UD.z0, (UD.z0 + UD.z1) / 2
		local WOOD, PALE, DARK = Color3.fromRGB(86, 64, 46), Color3.fromRGB(102, 80, 58), Color3.fromRGB(54, 41, 32)
		for i = 0, 8 do -- deck planks along the dock, thin gaps between (slits of light)
			local x = -UD.x + 0.5 + i * (2 * UD.x - 1) / 8
			env.part({ Size = Vector3.new(0.9, 0.25, len), CFrame = midAt(env, x, ceil + 0.72, zc), Color = (i % 2 == 0) and WOOD or PALE, Material = Enum.Material.WoodPlanks, Parent = m })
		end
		local z = UD.z0 + 0.1
		while z <= UD.z1 do -- heavy joists across, overhead in every frame
			env.part({ Size = Vector3.new(2 * UD.x + 0.4, 0.6, 0.45), CFrame = midAt(env, 0, ceil + 0.3, z), Color = DARK, Material = Enum.Material.Wood, Parent = m })
			z += 1.8
		end
		for _, sx in ipairs({ -1, 1 }) do
			env.part({ Size = Vector3.new(0.5, 0.7, len), CFrame = midAt(env, sx * (UD.x - 0.1), ceil + 0.25, zc), Color = DARK, Material = Enum.Material.Wood, Parent = m })
			for _, pz in ipairs({ UD.z0 + 0.2, 3.2, 6.4, 9.6, UD.z1 - 0.3 }) do
				local g = midGround(env, sx * (UD.x - 0.3), pz) - 0.6
				local h = ceil + 0.6 - g
				env.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 0.8, 0.8), CFrame = midAt(env, sx * (UD.x - 0.3), g + h / 2, pz) * uprightCF(), Color = Color3.fromRGB(72, 58, 46), Material = Enum.Material.Wood, Parent = m })
			end
			local y = low - 0.5
			while y < ceil do -- skirt boards: the low sun stays out, the sides read dark
				env.part({ Size = Vector3.new(0.2, 0.8, len), CFrame = midAt(env, sx * (UD.x + 0.15), y + 0.4, zc), Color = WOOD, Material = Enum.Material.WoodPlanks, Parent = m })
				y += 0.92
			end
		end
		for _, px in ipairs({ -2.5, 2.5 }) do -- two pilings framing the bright opening behind him
			local g = midGround(env, px, UD.z0 + 0.2) - 0.6
			local h = ceil + 0.6 - g
			env.part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 0.75, 0.75), CFrame = midAt(env, px, g + h / 2, UD.z0 + 0.2) * uprightCF(), Color = Color3.fromRGB(72, 58, 46), Material = Enum.Material.Wood, Parent = m })
		end
		for i, q in ipairs({ { -3.6, 1.9 }, { 3.7, 3.7 }, { -3.7, 7.3 }, { 3.5, 9.1 }, { -2.1, 0.2 }, { 2.2, 5.5 } }) do -- weed hanging off the joists
			local hl = 0.5 + (i % 3) * 0.3
			env.part({ Size = Vector3.new(0.12, hl, 0.12), CFrame = midAt(env, q[1], ceil - hl / 2, q[2]), Color = Color3.fromRGB(68, 102, 56), Material = Enum.Material.Grass, CastShadow = false, Parent = m })
		end
		local fill = env.part({ Size = Vector3.new(0.2, 0.2, 0.2), CFrame = midAt(env, 0.4, top + 3.4, 5.2), Transparency = 1, CanQuery = false, CastShadow = false, Parent = m })
		local pl = Instance.new("PointLight")
		pl.Color = Color3.fromRGB(255, 222, 186)
		pl.Brightness = 0.9
		pl.Range = 9
		pl.Shadows = false
		pl.Parent = fill
		return {}
	end
	-- THE DUMP (s11; F21: "box never visibly tips"): a cardboard box in the mayor's hands ("give" pose) tips forward over
	-- its front edge on "dumped" and round pebbles pour out onto a heap in front of him. p = { x, z, yaw (his), t }
	local function buildDump(m: any, env: any): any
		local r = { peb = {}, inner = {} }
		r.body = env.part({ Size = Vector3.new(1.8, 1.1, 1.3), Color = Color3.fromRGB(196, 158, 108), Material = Enum.Material.Cardboard, Parent = m })
		r.mouth = env.part({ Size = Vector3.new(1.6, 0.06, 1.1), Color = Color3.fromRGB(70, 54, 40), Material = Enum.Material.SmoothPlastic, CastShadow = false, Parent = m })
		for i = 1, 16 do
			local sz = 0.36 + (i % 4) * 0.08
			local c = 140 + (i % 4) * 12
			table.insert(r.peb, env.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(sz, sz, sz), Color = Color3.fromRGB(c, c - 2, c - 10), Material = Enum.Material.Slate, Parent = m }))
		end
		for i = 1, 4 do
			table.insert(r.inner, env.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.45, 0.45, 0.45), Color = Color3.fromRGB(150, 148, 140), Material = Enum.Material.Slate, Parent = m }))
		end
		return r
	end
	local function animDump(r: any, lt: number, p: any, env: any)
		local Y = math.rad(p.yaw or 0)
		local fx, fz = -math.sin(Y), math.cos(Y)
		local gy = midGround(env, p.x, p.z)
		local hx, hz = p.x + fx * 1.6, p.z + fz * 1.6
		local H = midAt(env, hx, gy + 3.15, hz).Position
		local F1 = midAt(env, hx + fx, gy + 3.15, hz + fz).Position
		local cf0 = CFrame.lookAt(H, F1)
		local edge = Vector3.new(0, -0.55, -0.65) -- front-bottom edge (-Z = his forward)
		local function boxAt(t: number): any
			local u = math.clamp((t - p.t) / 0.4, 0, 1)
			u = u * u * (3 - 2 * u)
			return cf0 * CFrame.new(edge) * CFrame.Angles(-math.rad(110) * u, 0, 0) * CFrame.new(-edge)
		end
		local cf = boxAt(lt)
		r.body.CFrame = cf
		r.mouth.CFrame = cf * CFrame.new(0, 0.53, 0)
		local tipped = lt > p.t + 0.12
		for i, q in ipairs(r.inner) do
			q.CFrame = tipped and farCF() or cf * CFrame.new(-0.55 + (i - 1) * 0.36, 0.5, (i % 2) * 0.3 - 0.15)
		end
		for i, b in ipairs(r.peb) do
			local t0 = p.t + 0.12 + (i - 1) * 0.028
			local k = lt - t0
			if k < 0 then
				b.CFrame = farCF()
			else
				local src = (boxAt(t0) * CFrame.new(((i % 3) - 1) * 0.45, 0.55, -0.3)).Position
				local a = i * 2.39
				local rad = 0.15 + (i % 5) * 0.17
				local lx, lz = p.x + fx * 2.7 + math.cos(a) * rad, p.z + fz * 2.7 + math.sin(a) * rad
				local ly = midGround(env, lx, lz) + b.Size.Y * 0.4 + ((i > 9) and 0.22 or 0)
				local land = midAt(env, lx, ly, lz).Position
				local T = 0.3
				local u = math.min(k / T, 1)
				local pos = Vector3.new(src.X + (land.X - src.X) * u, src.Y + (land.Y - src.Y) * u * u, src.Z + (land.Z - src.Z) * u)
				b.CFrame = CFrame.new(pos)
			end
		end
	end
	-- THE CABIN WALL (s28b/s28c; F21: "a blank white panel right behind the heads"): a plank board standing in front of
	-- the wall behind them with a fishing net, a framed lake photo, a shelf of jars and two crossed oars. No shadows (the
	-- room's own back lamp still reaches the actors).
	local function buildWall(m: any, env: any): any
		local base = env.set
		local function F(x: number, y: number, z: number): any
			return base * CFrame.new(x, y, -z)
		end
		local Z = -3.9
		local function P(props: any)
			props.CastShadow = false
			props.Parent = m
			return env.part(props)
		end
		for i = 0, 4 do
			P({ Size = Vector3.new(7.6, 0.8, 0.15), CFrame = F(0, 2.6 + i * 0.84, Z), Color = (i % 2 == 0) and Color3.fromRGB(124, 88, 58) or Color3.fromRGB(110, 78, 52), Material = Enum.Material.WoodPlanks })
		end
		for i = 0, 8 do -- the net, hung on the left (screen right)
			P({ Size = Vector3.new(0.05, 2.6, 0.05), CFrame = F(-3.3 + i * 0.34, 4.5, Z + 0.12) * CFrame.Angles(0, 0, math.rad((i % 2) * 4 - 2)), Color = Color3.fromRGB(66, 62, 54), Material = Enum.Material.Fabric })
			P({ Size = Vector3.new(2.8, 0.05, 0.05), CFrame = F(-1.95, 3.3 + i * 0.3, Z + 0.13), Color = Color3.fromRGB(66, 62, 54), Material = Enum.Material.Fabric })
		end
		for i = 0, 3 do -- floats on the net
			P({ Shape = Enum.PartType.Ball, Size = Vector3.new(0.3, 0.3, 0.3), CFrame = F(-3.1 + i * 0.75, 5.85, Z + 0.18), Color = Color3.fromRGB(230, 120, 40), Material = Enum.Material.SmoothPlastic })
		end
		P({ Size = Vector3.new(1.5, 1.15, 0.12), CFrame = F(2.9, 4.85, Z + 0.1), Color = Color3.fromRGB(60, 40, 28), Material = Enum.Material.Wood }) -- photo frame
		P({ Size = Vector3.new(1.25, 0.45, 0.04), CFrame = F(2.9, 5.05, Z + 0.17), Color = Color3.fromRGB(150, 200, 235), Material = Enum.Material.SmoothPlastic })
		P({ Size = Vector3.new(1.25, 0.45, 0.04), CFrame = F(2.9, 4.63, Z + 0.17), Color = Color3.fromRGB(60, 120, 170), Material = Enum.Material.SmoothPlastic })
		P({ Size = Vector3.new(2.4, 0.14, 0.55), CFrame = F(2.0, 3.45, Z + 0.3), Color = Color3.fromRGB(92, 64, 42), Material = Enum.Material.Wood }) -- shelf
		for i, c in ipairs({ Color3.fromRGB(120, 170, 120), Color3.fromRGB(200, 150, 60), Color3.fromRGB(110, 140, 190) }) do
			P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5 + (i % 2) * 0.2, 0.38, 0.38), CFrame = F(1.2 + i * 0.55, 3.8 + (i % 2) * 0.1, Z + 0.32) * uprightCF(), Color = c, Material = Enum.Material.Glass, Transparency = 0.2 })
		end
		for _, sg in ipairs({ -1, 1 }) do -- crossed oars, top right of middle (round 3: at x 0.2 they stuck up behind Gus's hat in s28c)
			P({ Size = Vector3.new(0.16, 3.0, 0.08), CFrame = F(1.5, 5.9, Z + 0.2) * CFrame.Angles(0, 0, math.rad(32 * sg)), Color = Color3.fromRGB(150, 110, 70), Material = Enum.Material.Wood })
			P({ Size = Vector3.new(0.5, 0.9, 0.06), CFrame = F(1.5, 5.9, Z + 0.22) * CFrame.Angles(0, 0, math.rad(32 * sg)) * CFrame.new(0, 1.45, 0), Color = Color3.fromRGB(170, 60, 50), Material = Enum.Material.Wood })
		end
		return {}
	end
	-- a stone turned face-on to a lens position (s27: the held stone read edge-on at eye level): { sx, sy, sz, cx, cy, cz }
	local function buildStone(m: any, env: any): any
		local st = env.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(1, 1, 1), Color = Color3.fromRGB(112, 118, 122), Material = Enum.Material.Slate, Parent = m })
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Scale = Vector3.new(0.95, 0.36, 0.74)
		mesh.Parent = st
		return { st = st }
	end
	local function buildLamp(m: any, env: any): any
		local pt = env.part({ Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, CanQuery = false, CastShadow = false, Parent = m })
		local pl = Instance.new("PointLight")
		pl.Color = Color3.fromRGB(255, 204, 150)
		pl.Shadows = false
		pl.Parent = pt
		return { pt = pt, pl = pl }
	end
	-- the message bottle, ~1.7 long (x1.3 the held one), its axis along X: green glass, neck, cork, a cream paper roll
	-- tied with red string inside (the glass only 0.35 see-through so the green reads on bright sand)
	local function buildBottle(m: any, env: any): any
		-- round 5 (F24 s56: "the glass renders as stacked layers"): see-through glass parts overlapping each other and the
		-- paper inside drew as stacked translucent bands. Now opaque: one straight green body, a neck of the same green on
		-- the same axis (they read as one solid), a cork. No inner paper (the note is shown in s58)
		local list = {}
		local function P(props: any, at: any)
			props.Parent = m
			table.insert(list, { env.part(props), at })
		end
		local cyl = Enum.PartType.Cylinder
		local GREEN = Color3.fromRGB(38, 140, 70)
		P({ Shape = cyl, Size = Vector3.new(1.3, 0.8, 0.8), Color = GREEN, Material = Enum.Material.SmoothPlastic, Reflectance = 0.18 }, CFrame.new(0, 0, 0))
		P({ Shape = cyl, Size = Vector3.new(0.55, 0.4, 0.4), Color = GREEN, Material = Enum.Material.SmoothPlastic, Reflectance = 0.18 }, CFrame.new(0.85, 0, 0))
		P({ Shape = cyl, Size = Vector3.new(0.22, 0.3, 0.3), Color = Color3.fromRGB(150, 108, 66), Material = Enum.Material.Wood }, CFrame.new(1.2, 0, 0))
		return { parts = list }
	end
	-- THE MAYOR'S SIGN on dry planks (round 5, hook; F24: the "beach" set is the end of the next dock along, so the
	-- dressing sign and the Mayor at x -5.8 stood in the lake between two docks; that dock's planks run x -2.6..7.4,
	-- z -14.8..29 in beach terms, worked out from LakeLayout/MapBuilder): a post and a 3.4 x 2.6 board standing on the
	-- planks, its face to the camera side. NO SKIPPING big in the top half; the bottom third is bare wood where the
	-- slap lands. p = { x, z } (board centre), the post on the ground under it.
	local function buildSign(m: any, env: any): any
		local post = env.part({ Size = Vector3.new(0.35, 5.4, 0.35), Color = Color3.fromRGB(95, 70, 45), Material = Enum.Material.Wood, Parent = m })
		local board = env.part({ Size = Vector3.new(3.4, 2.6, 0.2), Color = Color3.fromRGB(235, 225, 200), Material = Enum.Material.Wood, Parent = m })
		local g = Instance.new("SurfaceGui")
		g.Face = Enum.NormalId.Front
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 80
		g.LightInfluence = 0.6 -- still reads in the night hook
		local function line(text: string, y: number, h: number, color: Color3)
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency = 1
			l.Position = UDim2.fromScale(0.04, y)
			l.Size = UDim2.fromScale(0.92, h)
			l.Text = text
			l.TextScaled = true
			l.Font = Enum.Font.FredokaOne
			l.TextColor3 = color
			l.Parent = g
		end
		line("NO SKIPPING", 0.05, 0.42, Color3.fromRGB(190, 30, 30))
		line("BY ORDER OF THE MAYOR", 0.5, 0.17, Color3.fromRGB(70, 46, 30))
		g.Parent = board
		return { post = post, board = board }
	end
	K.fx("mid", function(_s: any, lt: number, p: any, env: any)
		if p.kind == "sign" then
			local b = midModel("sign", env, function(m: any): any
				return buildSign(m, env)
			end)
			local gy = midGround(env, p.x, p.z)
			b.refs.board.CFrame = midAt(env, p.x, gy + 4.3, p.z)
			b.refs.post.CFrame = midAt(env, p.x, gy + 2.7, p.z - 0.25)
		elseif p.kind == "under" then
			midModel("under", env, function(m: any): any
				return buildUnder(m, env)
			end)
		elseif p.kind == "wall" then
			midModel("wall", env, function(m: any): any
				return buildWall(m, env)
			end)
		elseif p.kind == "dump" then
			local b = midModel("dump", env, function(m: any): any
				return buildDump(m, env)
			end)
			animDump(b.refs, lt, p, env)
		elseif p.kind == "stone" then
			local b = midModel("stone", env, function(m: any): any
				return buildStone(m, env)
			end)
			local fy = midGround(env, p.sx, p.sz)
			local sp = midAt(env, p.sx, fy + p.sy, p.sz).Position
			local cp = midAt(env, p.cx, fy + p.cy, p.cz).Position
			b.refs.st.CFrame = CFrame.lookAt(sp, cp) * CFrame.Angles(-math.rad(70), 0, 0) -- flat face mostly to the lens
		elseif p.kind == "lamp" then
			-- round 4 (best-of review s53/s54: "lantern tiny, face dark"): a hidden warm fill in front of the face, as if
			-- from the lantern. p = { x, y (over the floor), z, b (brightness), range }
			local b = midModel("lamp", env, function(m: any): any
				return buildLamp(m, env)
			end)
			local fy = midGround(env, p.x, p.z)
			b.refs.pt.CFrame = midAt(env, p.x, fy + p.y, p.z)
			b.refs.pl.Brightness = p.b or 0.8
			b.refs.pl.Range = p.range or 10
		elseif p.kind == "bottle" then
			-- round 4 (best-of review s56: "bottle nearly invisible"): a big green bottle with a paper roll inside, lying on
			-- the sand. p = { x, z, yaw (its long axis, degrees off across-the-set) }
			local b = midModel("bottle", env, function(m: any): any
				return buildBottle(m, env)
			end)
			local fy = midGround(env, p.x, p.z)
			local cf = midAt(env, p.x, fy + 0.4, p.z) * CFrame.Angles(0, math.rad(p.yaw or 0), 0)
			for _, q in ipairs(b.refs.parts) do
				q[1].CFrame = cf * q[2]
			end
		end
	end)
	shot("s11", 29, 33, "the mayor tips a box of round pebbles onto the beach, a kid gasping over his shoulder, the heap in front", function(s)
		-- F18 framing (the mayor big and close, the sign behind) + the tip and the kid; both on the dry strip (z >= 0.4)
		s.set("beach")
		local td = s.w(31) -- "dumped"
		local m = s.add("Mayor", { pos = { 1.0, 3.0 }, yaw = -10, pose = "give", face = "smug" })
		-- round 3 (F22: her face half behind his shoulder): 1.4 further screen-right and 0.3 nearer, clear of him
		local k = s.add("Kid2", { pos = { -2.3, 0.8 }, yaw = -20, face = "worried" }) -- over his left shoulder, 4.0 away
		s.fx("mid", { kind = "dump", x = 1.0, z = 3.0, yaw = -10, t = td })
		k.look(0, -25, -8)
		m.face(td + 0.1, "grin")
		m.nod(td + 0.55)
		k.face(td + 0.12, "gasp")
		k.act(td + 0.12, "shock", 0.6)
		k.jump(td + 0.14, 0.35)
		-- round 3: the solver's own F22 answer (yaw 20) written in, a touch closer so the pair fills more of the frame
		s.push({ -0.4, 3.5, 1.9 }, 7.0, 6.3, { yaw = 20, h = 0.7, fov = 58, roll = 0 })
		s.sfx(td + 0.3, "thud", nil, -3)
	end)
	shot("s12", 34, 38, "MID two-shot on the sand: two kids at the mayor's pebble heap, one digging through it, the other scratching his head", function(s)
		-- Round 6 (F25 9/11: "kids tiny, half the frame bare sand"; F25's tighter take was the same pair and framing as
		-- s12b = a jump cut): on the real "sand" set (the old "beach" set is dock 2's deck) at the sand pebble heap
		-- (dressing sandpebbles, x 1.5 z 14). Eye-level MID two-shot from inland looking out at the water: both kids on
		-- the heap's water side facing the lens, the heap big across the bottom of the frame. s12b then cuts to a high
		-- close on Kid2 alone. 9:16 projection: heads u 0.28 / 0.71, v 0.24 (upper third), hips v 0.51, heap centre
		-- v ~0.87 and running out of the bottom edge, the lake behind both heads (horizon v 0.07, a little tilted down).
		s.set("sand")
		local b = s.add("Kid2", { pos = { -1.4, 13.0 }, yaw = -80, face = "determined" }) -- digging
		local a = s.add("Kid1", { pos = { -1.5, 15.0 }, yaw = -100, face = "confused" })
		b.clip(0.05, "pickup", { speed = 1.2 }) -- bends into the heap, comes up with one to her eyes
		b.face(s.w(37), "sad") -- "so"
		b.shakeHead(s.w(37) + 0.1)
		a.look(0, 15, -10) -- down at her heap
		a.clip(0.1, "scratch")
		a.look(s.w(36), 0, 5) -- "beach,": up to us
		a.face(s.w(36), "bored")
		s.glide({ 6.5, 5.8, 14.0 }, { 6.1, 5.7, 14.0 }, { -1.3, 2.2, 14.0 }, nil, { fixed = true, fov = 56 })
	end)
	shot("s12b", 39, 43, "CLOSE from above: Kid2 alone at the pebble heap looks up at us, shrugs and shakes her head", function(s)
		-- Round 6: a different size AND angle from s12 (no jump cut): a high close on Kid2 alone, lens ~2.6 out in front
		-- of her and 2.0 over her head, looking down past her at the pebbles and the sand (filled: sand and pebbles round
		-- her, the waterline top-left). 9:16 projection: face u 0.41 v 0.31 (a third of the frame tall), her body
		-- tapering to her feet at v ~0.87 among the heap's edge (u 0.65 v 0.73). She looks down at the heap, then up at
		-- us with a shrug on "flat" and a head shake on "left".
		s.set("sand")
		local k = s.add("Kid2", { pos = { -1.4, 13.0 }, yaw = -110, face = "confused" })
		k.look(0, -10, -20) -- down at the pebbles
		k.look(s.w(41), -15, 25) -- "flat": up at us
		k.act(s.w(41), "shrug", 0.5)
		k.face(s.w(41), "sad")
		k.shakeHead(s.w(43)) -- "left."
		s.glide({ 0.88, 6.4, 11.44 }, { 0.75, 6.3, 11.55 }, { -1.5, 3.2, 13.3 }, nil, { fixed = true, fov = 52 })
	end)
	shot("s14", 44, 48, "grounded: a kid on his bed hiding the stone at his side, his mom jabbing a finger at him across the frame", function(s)
		-- mirrored (F21: her near arm jabbed across her own face): her jabbing right arm is on the far side now, the kid
		-- turns away from her with the stone in his hand on our side
		s.set("kidroom")
		s.prop("bench", { pos = { 1.6, -0.25 }, yaw = -20 })
		local k = s.add("Kid1", { pos = { 1.6, 0 }, yaw = -20, face = "oops", hold = "stone" })
		k.anim(-1, "sit", { drop = 0.5 })
		local m = s.add("Bea", { pos = { -1.3, -1.3 }, yaw = "Kid1", face = "angry" })
		m.clip(0, "jab")
		m.talk(0.05, s.dur - 0.05)
		k.look(0, 25, 15) -- round 3 (F22: eyes under his hair): chin up 15
		k.face(s.w(46), "scared") -- "grounded"
		k.act(s.w(46), "recoil", 0.35)
		-- round 3 (F22: wall above and floor below took half the frame): a step closer, level
		-- camera pass 4 (F29 PROP "stone never in frame"): the stone in his hand at his outer side sat past the left
		-- frame edge (u -0.16). Lens round to his front-right (yaw -40), aimed 0.85 nearer him and a touch further back:
		-- 9:16 projection: stone u 0.13-0.16 v 0.78, his head u 0.48 v 0.43, hers u 0.72 v 0.38
		s.push({ 1.0, 3.4, -0.6 }, 6.5, 6.0, { yaw = -40, h = 0.7, roll = 0 })
		s.sfx(0.1, "bonk")
	end)
	shot("s15", 49, 50, "close, a little above: the kid slumped on his bed crying, the stone in his hands in his lap", function(s)
		-- F18 close-up (Fable pick) but crying from the first frame and the stone held in the lap, on our side; slow push
		s.set("kidroom")
		s.prop("bench", { pos = { 1.6, -0.25 }, yaw = -20 })
		local k = s.add("Kid1", { pos = { 1.6, 0 }, yaw = -20, pose = "hold", face = "cry", hold = "stone" })
		k.anim(-1, "sit", { drop = 0.5 })
		k.face(0, "cry")
		k.look(0, 0, 16) -- chin up out of the hold pose's head-down, the face stays readable
		k.look(0.3, 0, 8) -- a sob (F22: the nod dropped his face under his hair for half the shot)
		k.look(0.45, 0, 16)
		-- round 3 (F22: the stone in his lap out of frame, and the aim jumped chest -> head when the push crossed 4.2):
		-- aimed on a fixed point between chin and lap (0.5 under s14's chest aim), so the hands and stone sit on the bottom edge
		s.push({ 1.6, 2.9, 0 }, 4.8, 4.4, { side = -1, yaw = 40, h = 1.0, roll = 0 })
	end)
	shot("s16", 51, 56, "the basement: old Gus with a lantern beside the chained trophies, looking down", function(s)
		-- Dec 14: brick cellar; Gus on the right of frame, the chained trophy table under its bulb on the left, the
		-- chained trophy wall behind both (framed on a point between them, not the table: F19 cut it at the edge)
		s.set("basement", "night")
		-- round 3 (F22: "no lantern and no chains read; arms hang stiff", and the solver swung the lens 60 deg because his
		-- face sat at the frame edge): the lantern hugged to his belly in folded arms (lit wick, in the middle of the
		-- frame, its light on his chest), the head glancing to the cups and back; Gus in to -1.1 and the table in to 1.4 so both sit inside the ~+-2.6 studs a 9:16 frame shows at 6.6
		local g = s.add("Gus", { pos = { -1.1, 0.3 }, yaw = 10, pose = "cross", face = "sad", hold = "lantern" })
		g.look(0, 0, -9) -- head down but the face still reads under the hat brim
		g.clip(0.35, "lookaround", { speed = 0.8 }) -- glances over at the cups and back (arms stay on the lantern)
		s.push({ 0.15, 3.0, -0.5 }, 7.2, 6.6, { h = -0.4, yaw = -8 }) -- engine pass: low (was 0.9: the third MED eye-level in a row), up into his downcast face
		s.sfx(0.15, "ding", nil, -3)
	end)
	shot("s18", 57, 59, "close on Gus in the basement, lantern light on his face, the chained trophy wall behind his head", function(s)
		s.set("basement", "night")
		-- fix round (F21 review: "face neutral and still for the whole shot"): sad, a slow head drop in steps (each look
		-- eases over 0.2 s), one small shake near the bottom (the shot is 0.65 s); the chained trophy wall stays right behind the head
		local g = s.add("Gus", { pos = { -0.4, 0.6 }, yaw = 10, pose = "lantern", face = "sad", hold = "lantern" })
		g.look(0.02, 0, -3)
		g.look(0.18, 0, -7)
		g.look(0.34, 0, -11)
		g.shakeHead(0.4)
		g.look(0.48, 0, -15)
		-- round 3 (F22: "hat brim shades the eyes", skin orange): lens ~10 deg lower, under the brim (the warm lights are
		-- halved in world.lua)
		s.push(g, "CU", 3.1, { h = -0.4 })
	end)
	shot("s18b", 60, 63, "WIDE, low: the rope across the old throwing dock in front, the mayor pacing behind it on guard", function(s)
		-- Fable: lens just over rope height so the rope crosses the bottom third in front; posts out of frame; he paces
		-- toward us at 3/4 (F21: a sideways walk read as a profile)
		s.set("dock")
		local m = s.add("Mayor", { pos = { -1.8, -2.4 }, yaw = -50, face = "suspicious" })
		s.prop("rope", { pos = { 0, 2.6 }, y = 0 })
		m.walk(0, s.dur * 0.6, { 0.6, -1.0 })
		m.turn(s.dur * 0.62, 0)
		m.pose(s.dur * 0.62, "cross")
		m.face(s.dur * 0.62, "angry")
		m.shakeHead(s.dur * 0.8)
		s.glide({ 0.3, 3.9, 5.6 }, { 0.2, 3.8, 5.1 }, { -0.3, 3.0, -1.4 }, nil, { fov = 62 })
	end)
	-- HOOK team per-shot dressing (round 4): built once like the "mid" pieces (midModel: shown while its shot runs,
	-- hidden 0.25 s after), so nothing here stands in any other shot's frame.
	-- dock: Fable s18c "add dock posts, a crate and a warning sign behind": a DOCK CLOSED sign on a post turned to the
	-- s18c lens (between the two heads on screen, above the barrel), a crate and a bollard on the camera-side edge
	-- (clear of the barrel, the lamp, the corner bollards and both actors by 2+ studs)
	local function buildHookDock(m: any, env: any): any
		local function P(props: any): any
			props.Parent = m
			return env.part(props)
		end
		local WOOD, DARK = Color3.fromRGB(110, 80, 52), Color3.fromRGB(64, 48, 36)
		local sx, sz = 3.6, -0.3
		local gy = midGround(env, sx, sz)
		P({ Size = Vector3.new(0.3, 4.6, 0.3), CFrame = midAt(env, sx, gy + 2.3, sz), Color = DARK, Material = Enum.Material.Wood })
		local board = P({ Size = Vector3.new(2.0, 1.1, 0.15), CFrame = midAt(env, sx, gy + 4.0, sz) * CFrame.Angles(0, math.rad(42), 0) * CFrame.new(0, 0, -0.2), Color = Color3.fromRGB(240, 232, 210), Material = Enum.Material.Wood })
		local g = Instance.new("SurfaceGui")
		g.Face = Enum.NormalId.Front
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 80
		g.LightInfluence = 1
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 1)
		l.Text = "DOCK\nCLOSED"
		l.TextScaled = true
		l.Font = Enum.Font.FredokaOne
		l.TextColor3 = Color3.fromRGB(190, 30, 30)
		l.Parent = g
		g.Parent = board
		local cx, cz = 4.1, 0.6
		P({ Size = Vector3.new(1.3, 1.3, 1.3), CFrame = midAt(env, cx, midGround(env, cx, cz) + 0.65, cz) * CFrame.Angles(0, math.rad(15), 0), Color = WOOD, Material = Enum.Material.WoodPlanks })
		P({ Size = Vector3.new(1.34, 0.16, 1.34), CFrame = midAt(env, cx, midGround(env, cx, cz) + 1.0, cz) * CFrame.Angles(0, math.rad(15), 0), Color = DARK, Material = Enum.Material.Wood })
		local bx, bz = 4.6, 2.2
		P({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, 0.65, 0.65), CFrame = midAt(env, bx, midGround(env, bx, bz) + 0.8, bz) * uprightCF(), Color = DARK, Material = Enum.Material.Wood })
		return {}
	end
	K.fx("hook", function(_s: any, _lt: number, p: any, env: any)
		if p.kind == "dock" then
			midModel("hookdock", env, function(m: any): any
				return buildHookDock(m, env)
			end)
		elseif p.kind == "under" then
			-- s22: the same deck as s23-s25b, darker under it (Fable: "drop exposure there"); applyLook resets the
			-- exposure every frame before the fx runs, so this only holds while the shot is on
			midModel("under", env, function(m: any): any
				return buildUnder(m, env)
			end)
			game:GetService("Lighting").ExposureCompensation -= p.shade or 0.5
		end
	end)
	shot("s18c", 64, 67, "two-shot across the rope from the side: a kid reaches for it, the mayor jabs at him across the frame and shakes his head", function(s)
		-- round 4 (Fable: "small, kid's back to the lens, 40% sky, dark empty dock"; F23: the solver pulled out x1.9 on a
		-- head cut and the kid's reach went into the Mayor's head): planned with a 9:16 projection. The lens on the
		-- kid's far side (inland, 6.8 up) at 3/4, tilted down so the lake and planks are behind them (horizon 0.87
		-- up): Kid2 left, nearer, Mayor right, 3.5 apart across the low rope (no arm reaches the other); both faces
		-- <25 deg off the lens (heads 0.33 / 0.38 up). The kid reaches with her FAR (left) arm, the Mayor jabs with his
		-- far (right) arm, so neither arm comes at the lens. Fixed (no solver pull-out). Dressing: a DOCK CLOSED sign
		-- between the heads, a crate and a bollard (fx "hook"), the barrel behind the Mayor.
		s.set("dock")
		s.fx("hook", { kind = "dock" })
		s.prop("rope", { pos = { 0, 2.6 }, y = -0.7 }) -- sunk 0.7: the rope runs low across the lower middle
		local k = s.add("Kid2", { pos = { 1.8, 4.4 }, yaw = 120, face = "happy" })
		local m = s.add("Mayor", { pos = { 0.0, 1.4 }, yaw = -20, face = "angry" })
		k.look(0, -45, 0)
		m.look(0, 45, 4)
		k.act(0, "point_l", 0.45)
		m.clip(0, "jab", { dur = 0.5 })
		m.face(0.1, "yell")
		m.talk(0.1, 0.5)
		k.face(0.3, "sad")
		k.pose(0.5, "slump")
		m.pose(0.5, "cross")
		m.shakeHead(0.55)
		s.glide({ -4.6, 6.8, 9.4 }, { -4.5, 6.75, 9.15 }, { 1.0, 2.6, 3.0 }, nil, { fixed = true, fov = 62 })
		s.sfx(0.1, "thud", nil, -3)
	end)
	-- INTRO (the narrator): FULL with townsfolk, then him doing his thing
	shot("s19", 68, 71, "the new kid carries a moving box into his new room, looking round it, boxes everywhere", function(s)
		-- F18 walk-in (Fable pick) with F21's look-round; the box carried lower (arms at 40 deg, not 60) so face and chest stay clear
		s.set("bedroom")
		local n = s.add("Narr", { pos = { 0, -4 }, pose = "fish", face = "happy", hold = "box" }) -- arms lower than "give"
		n.walk(0, s.dur * 0.85, { 0, 0.1 }) -- round 3 (F22: the last frames went dark as he walked on into the shadow): stops 0.7 short
		n.look(0.2, 30, 6)
		n.look(0.6, -30, 6)
		n.look(0.95, 0, 4)
		n.face(0.55, "grin")
		s.push(n, 7.5, "MED", { yaw = 30 })
	end)
	shot("s20", 72, 77, "two townsfolk in the plaza stare at him; one leans in whispering behind her hand, the other nods", function(s)
		-- round 3 (F22: the third townsperson stood on a market stall roof; the track put the pair side by side, the
		-- solver pulled out x1.9 to fit both heads, so both were small with the roof in the middle): staggered in depth
		-- now, the whisperer big and waist-up on the right, the nodder 3 studs behind on the left (3.1 apart, no arms
		-- inside each other), nobody near the stalls; fixed lens (9:16 projection: heads at y 0.35, x 0.68 / 0.29)
		s.set("plaza")
		local a = s.add("C1", { pos = { -0.6, 1.4 }, yaw = -15, pose = "think", face = "sly" })
		local b = s.add("C4", { pos = { 1.6, -0.8 }, yaw = 25, pose = "cross", face = "suspicious" })
		a.look(0, -30, -4) -- head turned in to her ear
		a.talk(0.1, s.w(75))
		a.look(s.w(75), 0, 0)
		a.face(s.w(75), "suspicious")
		b.look(0.1, 10, 0)
		b.nod(0.5)
		b.clip(s.w(76), "tsk")
		s.glide({ -1.8, 4.6, 6.6 }, { -1.5, 4.55, 6.1 }, { 0.4, 3.5, 0 }, nil, { fov = 50 })
	end)
	shot("s22", 78, 84, "low, from the dark under the dock: dark beams overhead, the narrator crouch-walks in toward us, looking round", function(s)
		-- round 4 (Fable: "stands upright in daylight, arms-out A-pose; fix: crouch-walk, hips down 1 stud, torso tilted
		-- 30 deg, camera low inside the shade with a beam across the top, drop exposure"): the creep clip leans him in
		-- ~25 deg from the root with his chin up and hands forward, looking left and right; a walk anim key sinks the
		-- body 0.9 (R6 has no knees: the sunk feet stay below the frame, which holds him waist-up). Lens 2 up under
		-- the deck, tilted up a little (9:16 projection: the far joist across the top at 0.82, head 0.14 -> 0.36 up,
		-- hips at the bottom edge, the bright lake opening behind him); exposure -0.5 under the deck (fx "hook"), the
		-- deck's own warm fill on his face.
		s.set("beach")
		s.fx("hook", { kind = "under", shade = 0.5 })
		local n = s.add("Narr", { pos = { -0.2, -0.2 }, face = "worried" })
		n.walk(0, s.dur * 0.9, { -0.1, 2.2 })
		n.anim(0, "walk", { drop = 0.9 })
		n.clip(0, "creep")
		n.face(s.w(83), "confused") -- "crawled"
		s.glide({ 0.6, 2.0, 6.6 }, { 0.5, 2.0, 6.2 }, { -0.2, 2.8, 1.0 }, { -0.2, 2.9, 1.4 }, { fov = 56 })
	end)
	shot("s23", 85, 89, "under the dock, 3/4 low: the narrator stoops and picks the flat stone up off the sand, gasping on THIS", function(s)
		-- Fable: mirrored (lens on his right, the side the hand comes up), face kept to the lens
		s.set("beach")
		s.fx("mid", { kind = "under" })
		local n = s.add("Narr", { pos = { -0.4, 1.4 }, yaw = 0, face = "confused" })
		local st = s.prop("stone", { pos = { -0.25, 2.7 }, y = -0.12, yaw = 0, scale = 1.2 })
		local tg = s.w(88) -- "found"
		n.clip(math.max(tg - 0.45, 0), "pickup")
		st.hide(tg)
		n.hold(tg, "stone")
		n.face(tg, "confused")
		n.face(s.w(89), "gasp") -- "this"
		-- round 3 (F22: the pickup happened under the bottom edge): aimed on his chest, 0.5 lower, so the hand at the
		-- sand stays in frame (head ~0.32 from the top)
		s.push(n.chest(), 5.6, 5.0, { side = -1, yaw = 30, h = -0.3 })
		s.sfx(s.w(89), "sparkle")
	end)
	shot("s24", 90, 91, "INSERT: the stone flat in his open palm big and close in the lower third, his shocked face behind", function(s)
		-- Fable: a true insert (F21: small at hip height). Fixed lens 2.3 from the stone, looking down onto it (the
		-- flat pebble shows its face), his face upper third; numbers checked with a 9:16 projection
		s.set("beach")
		s.fx("mid", { kind = "under" })
		local n = s.add("Narr", { pos = { -0.6, 1.6 }, yaw = -20, pose = "give", face = "shock" })
		s.prop("stone", { pos = { 1.41, 2.73 }, y = 2.8, yaw = 41, scale = 1.15 }) -- centre 3.1: on the palm
		n.look(0, 0, -10)
		s.glide({ 3.0, 4.0, 4.13 }, { 2.79, 3.88, 3.95 }, { 0.8, 3.6, 2.4 }, nil, { fov = 66, fixed = true })
		s.crash(0.05, 0.9)
		s.sfx(0.05, "ding")
	end)
	shot("s25", 92, 93, "And warm: a little above, the narrator cups the stone at his chest, surprised then smiling", function(s)
		-- Fable: lower lens (F21: hair filled the frame), hands and stone at the chest below the chin, no head-down nod
		s.set("beach")
		s.fx("mid", { kind = "under" })
		local n = s.add("Narr", { pos = { 0, 1.6 }, pose = "recoil", face = "gasp", hold = "stone" })
		n.look(0, 0, 8)
		n.face(0.3, "happy")
		s.push(n, "MCU", 4.0, { yaw = 30, h = 1.0 })
	end)
	shot("s25b", 94, 100, "the narrator backs up clutching the stone, looking all round under the dock (slow orbit)", function(s)
		s.set("beach")
		s.fx("mid", { kind = "under" })
		local n = s.add("Narr", { pos = { 0, 2.2 }, pose = "recoil", face = "suspicious", hold = "stone" })
		n.move(0.1, { 0.2, 1.0 }, s.dur * 0.5)
		n.clip(0.2, "lookaround")
		n.face(s.w(98), "scared") -- "been"
		s.orbit(n, { dist = 4.8, yaw0 = -30, yaw1 = 10, h = 0.9 })
	end)
	-- INTRO (Gus): side-on so the rod crosses the frame; the narrator comes up the dock behind him
	shot("s26", 101, 104, "old Gus fishing at the dock end, side-on, rod across the frame, the narrator walking up behind", function(s)
		-- round 3 (F22: Gus square-on with his arms spread, no rod, the narrator hidden right behind him): fixed lens
		-- over the water 60 deg off his facing (side-on, face still under the 65 deg gate), the rod running from his hands
		-- off the right edge; the narrator walks in from the left edge up the shore side of the dock, ending clear of
		-- Gus's head (9:16 projection: Gus head x 0.51 y 0.35, narrator 0.17 -> 0.25, rod hand 0.77)
		s.set("dockout")
		local g = s.add("Gus", { pos = { 0, -0.5 }, yaw = -10, pose = "fish", face = "bored", hold = "rod" })
		local n = s.add("Narr", { pos = { -1.8, -5.4 }, pose = "hold", face = "happy", hold = "stone" })
		n.walk(0, s.dur * 0.9, { -2.0, -2.7 })
		g.look(0, 0, -6) -- watching his line
		g.nod(0.4) -- a tug on the line
		g.face(0.75, "suspicious")
		g.look(0.8, -30, 0) -- half an ear to the footsteps
		s.glide({ 6.6, 4.4, 1.9 }, { 6.1, 4.3, 1.7 }, { -0.2, 3.4, -0.6 }, nil, { fov = 54 })
	end)
	shot("s27", 105, 110, "two-shot from the shore end: the narrator holds the stone out between them, Gus snaps round to it: shock", function(s)
		-- round 5 (best-of: the pair small and side-on, faces in profile; F24: closer, but the narrator's recoil forearms
		-- made a bar across the middle that hid the stone; NOT CLEAN "Narr face covered"): restaged for a fixed lens
		-- straight down the dock from the shore end, a touch high so the lake is the backdrop. The narrator near-left,
		-- turned 3/4 toward Gus (yaw -115) with his head round to us; "give" holds both hands out low (belly height), so
		-- the stone sits on his near hand under the faces, never across them. Gus 3.4 behind on the right, out at his
		-- line (back 3/4 to us), snaps round on the stone (turn at 0.12) to face it 3/4, arms flung out in shock. 9:16
		-- projection after the crash: narrator face u 0.24 v 0.39 (waist at 0.76), Gus face u 0.67 v 0.37, stone
		-- u 0.41 v 0.70; his far arm only crosses Gus's belly. Planks: dock x +-5, end at z ~3; dock gear (1.4, -2.6) and
		-- the lamp (3.8, 0.9) stay 2.2+ studs off.
		s.set("dockout")
		local n = s.add("Narr", { pos = { -0.6, -1.6 }, yaw = -115, pose = "give", face = "grin" })
		local g = s.add("Gus", { pos = { 1.2, 1.6 }, yaw = 20, face = "bored" })
		s.fx("mid", { kind = "stone", sx = -0.06, sy = 3.2, sz = -3.5, cx = 0.0, cy = 4.8, cz = -8.8 })
		n.look(0, -35, 4) -- face round to the lens
		g.turn(0.12, 169) -- snaps round to the stone
		g.face(0.15, "shock")
		g.act(0.15, "shock", 0.8)
		g.jump(0.18, 0.5)
		n.face(s.w(108), "happy") -- "my"
		s.glide({ 0.0, 4.8, -8.8 }, { 0.0, 4.75, -8.4 }, { 0.3, 3.6, 0.0 }, nil, { fixed = true, fov = 52 })
		s.crash(0.15, 0.9)
		s.sfx(0.1, "bonk")
	end)
	shot("s28", 111, 113, "ACTION, low: Gus throws his arms out and stumbles back a step, the rod clattering down through the foreground", function(s)
		s.set("dock")
		local g = s.add("Gus", { pos = { 0, -0.4 }, pose = "shock", face = "gasp" })
		local rod = s.prop("rod", { pos = { 0.5, 0.9 }, y = 2.7, yaw = 75 })
		rod.move(0.06, { 0.9, 1.7 }, 0.24, 0)
		rod.turn(0.06, 40, 0.3)
		rod.move(0.3, { 1.0, 1.8 }, 0.07, 0.3) -- clatter: a bounce
		rod.move(0.37, { 1.05, 1.85 }, 0.08, 0)
		g.jump(0.04, 0.5)
		g.move(0.04, { 0.1, -1.8 }, 0.32) -- a real step back
		g.face(0.3, "scared")
		g.act(0.36, "recoil", 0.2)
		s.push(g, "MED", 5.6, { side = -1, yaw = 35, h = -0.7 })
		s.shake(0.05, 0.3, 0.45)
		s.sfx(0.3, "thud", nil, -3)
	end)
	-- F18 ~28.5 s: a dark block over Gus; both on benches side by side, nothing between them and the lens
	shot("s28b", 114, 117, "He sat me down: in his cabin Gus pats the bench, the narrator sits beside him with the stone", function(s)
		-- Fable: the wall behind the heads dressed (net, photo, shelf, oars), the pat big and visible; the two staggered
		-- 3.8 apart (F21: 3.0 side by side, his beckoning arm inside the narrator)
		s.set("cabin")
		s.fx("mid", { kind = "wall" })
		s.prop("bench", { pos = { -1.3, 0.25 }, yaw = 0 })
		s.prop("bench", { pos = { 1.9, -1.85 }, yaw = 25 })
		local g = s.add("Gus", { pos = { -1.3, 0.5 }, yaw = -30, face = "worried" })
		local n = s.add("Narr", { pos = { 1.9, -1.6 }, yaw = 25, pose = "hold", face = "confused", hold = "stone" })
		g.anim(-1, "sit", { drop = 0.5 })
		n.anim(-1, "sit", { drop = 0.5 })
		for _, t in ipairs({ 0.02, 0.2, 0.38 }) do -- pat, pat, pat
			g.act(t, "point", 0.1)
		end
		g.face(0.3, "sad")
		n.look(0, 20, 0)
		n.nod(s.w(117)) -- "down"
		-- round 3 (F22: too wide, half the frame floor after the solver pulled out x1.35 for a head cut): closer, level
		-- (the dutch tilt cut a seated head), aim 0.2 higher so the heads clear the top
		s.push({ 0.3, 3.6, -0.5 }, 5.8, 5.2, { yaw = 0, h = 0.4, roll = 0 })
	end)
	shot("s28c", 118, 121, "Gus telling him everything, waist-close at 3/4, a new hand gesture on every word", function(s)
		s.set("cabin")
		s.fx("mid", { kind = "wall" })
		s.prop("bench", { pos = { -1.3, 0.25 }, yaw = -20 })
		local g = s.add("Gus", { pos = { -1.3, 0.5 }, yaw = -20, face = "sad" })
		g.anim(-1, "sit", { drop = 0.5 })
		g.talk(0.05, s.dur - 0.1)
		g.act(s.w(118), "shrug", 0.15) -- "and"
		g.clip(s.w(119), "talk", { dur = s.w(120) - s.w(119), speed = 1.6 }) -- "told"
		g.act(s.w(120), "give", 0.2) -- "me" (round 3: "fists" swung a forearm across his face; hands stay below the chin)
		g.nod(s.w(120) + 0.05)
		g.act(s.w(121), "shrug", 0.3) -- "everything"
		g.face(s.w(121), "worried")
		-- round 3 (lane: the wall oars stuck up behind his hat): lens 10 deg squarer, so his head lands left of the oars
		s.push(g, "MCU", 4.2, { yaw = 20, h = 0.3 })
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
		-- F21: the pump clip's overhead arms fold inward over Wyn's face (overhead z flips): the stock cheer emote throws
		-- them outward. Wyn moved off the sandcastle (it stood 1.3 studs from him, in the lower right of every frame).
		local b = s.add("YWyn", { pos = { -0.4, 2.8 }, yaw = 10, face = "laugh" }) -- near, screen right
		local a = s.add("YGus", { pos = { 1.2, 0.4 }, yaw = -10, face = "joy" }) -- far, screen left, 2.9 studs off
		b.emote(0, "cheer")
		a.emote(0.08, "cheer")
		a.jump(0.05, 1.2)
		b.jump(0.3, 1.0)
		s.glide({ 0.4, 3.9, 9.0 }, { 0.3, 3.8, 8.3 }, { 0.3, 3.5, 1.2 }, nil, { fov = 56 }) -- sandcastle 25 deg off: out
		s.sfx(0.05, "pop")
	end)
	shot("s30", 125, 129, "young Gus proud in front, his best friend Wyn waving over his shoulder", function(s)
		s.set("beach", "flash")
		-- F21: Wyn stood right behind the sandcastle (-2.2, 3.4), its towers cut both boys' legs: both moved to the +x
		-- side and the lens with them, so the sandcastle sits 24 deg off the lens axis (out of frame)
		local g = s.add("YGus", { pos = { 1.1, 2.6 }, yaw = -12, pose = "cross", face = "proud" })
		local w = s.add("YWyn", { pos = { -1.2, 0.4 }, yaw = 15, face = "grin" })
		g.nod(0.3)
		g.look(0.55, 25, 0) -- glances back at his best friend
		g.face(0.55, "grin")
		w.emote(0, "wave")
		w.jump(0.2, 0.6)
		s.glide({ 1.6, 4.0, 8.8 }, { 1.5, 3.9, 8.1 }, { 0.0, 3.6, 1.4 }, nil, { fov = 56 })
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
		s.push(w, "MED", 5.4, { yaw = -25, h = 3.0 }) -- from his right side, the tossing hand nearest the lens; engine pass: high (s30 before is MED eye, s31x after is low)
	end)
	shot("s31x", 134, 139, "Wyn holds the stone up high at the water's edge, young Gus amazed behind him, the huge lake behind them (low)", function(s)
		-- round 5 (best-of: the sandcastle across the foreground; F24: the solver pulled the lens out x1.9 and round 60
		-- deg, tiny figures behind a post): a fixed lens, nothing between it and the faces (sandcastle, umbrella, pebbles
		-- all checked out of the frame/sightlines with a 9:16 projection), low from the land side with the lake behind.
		-- Both on the dock planks the "beach" set really stands on (x -2.6..7.4). Wyn big on the right, facing us 3/4,
		-- the stone held up beside his head on his right ("wave" arm: up and out at the side, so it never crosses his
		-- face from a frontal lens); young Gus 3.3 behind on the left, under the raised stone, looking up at it. Projected:
		-- Wyn face u 0.72 v 0.34 (knees-up), Gus face u 0.25 v 0.45, stone u ~0.14 v 0.27, 5.4-6 / 8-8.7 studs off.
		s.set("beach", "flash")
		local w = s.add("YWyn", { pos = { -1.4, 3.0 }, yaw = -15, pose = "wave", face = "grin", hold = "stone" })
		local g = s.add("YGus", { pos = { 0.9, 0.5 }, yaw = -20, pose = "shock", face = "gasp" })
		w.look(0.1, 0, 6) -- chin up, proud
		w.jump(0.5, 0.4)
		w.face(0.6, "determined")
		g.look(0.15, 20, 18) -- up at the stone (to his left, toward the lens)
		g.face(0.5, "joy")
		g.jump(0.7, 0.6)
		s.glide({ -1.2, 2.4, 8.8 }, { -1.15, 2.4, 8.1 }, { -0.4, 4.0, 0.5 }, { -0.4, 4.05, 0.5 }, { fixed = true, fov = 58 })
	end)
	shot("s31b", 140, 143, "young Gus and Wyn grin at each other", function(s)
		s.set("beach", "flash")
		-- F19 CLIPs: Gus inside Wyn's arm and in the StallC at {2.8, -0.4}: now 2.8 studs apart on the dry strip
		-- F21: CLIP YGus head in Wyn's right arm (2.8 studs apart, the arm swung at him) and Gus side/back on: now
		-- 3.5 apart, Gus turned 50 deg to Wyn (3/4 to the lens) laughing, Wyn's head turned to Gus
		local b = s.add("YWyn", { pos = { -1.4, 2.6 }, yaw = -30, face = "laugh", hold = "stone" })
		local a = s.add("YGus", { pos = { 1.2, 0.6 }, yaw = 50, face = "grin" })
		b.clip(0, "talk")
		b.talk(0, s.dur)
		b.look(0.05, -25, 0)
		a.emote(0, "laugh")
		a.nod(0.15)
		s.glide({ -0.5, 4.0, 8.6 }, { -0.5, 3.9, 8.0 }, { 0, 3.6, 1.3 }, nil, { fov = 56 })
	end)
	shot("s31c", 144, 145, "PUNCH + PROP TO LENS: The Last Skip, Wyn holds the stone out at us", function(s)
		s.set("beach", "flash")
		local w = s.add("YWyn", { pose = "hold", face = "determined", hold = "stone" })
		w.clip(0, "examine", { speed = 1.5 })
		-- camera pass 4 (F29 PROP: the held stone sat on the left edge, u ~0.12, cut by the crash): lens 10 deg further
		-- round to his stone hand, so the stone comes in beside his chin (projected u +0.2, F29 frame calibrated)
		s.push(w, "MCU", 4.2, { yaw = -30, h = -0.5 })
		s.crash(0.05, 0.85)
		s.sfx(0.05, "boom")
	end)
	shot("s32", 146, 151, "the whole town came to watch: the crowd packed on the dock in staggered rows, cheering, clapping, waving (Wyn's view)", function(s)
		-- was a side-by-side pair from the lake side of the beach (stall roof + pole in front). Now the town on the dock,
		-- facing the thrower at the end, seen from his spot: two near (one each side), one in the middle, two at the back,
		-- each doing something different; the dock, shore and town behind them. Same place as the throw (no extra whoosh).
		s.set("dockout", "flash")
		-- F22: Bea at the frame edge (x 0.89) -> the solver pulled the lens back x1.6 and the dock-end barrel came into the
		-- bottom of frame; CLIP C4 head in Bea's waving arm. Now three clear depths (near 0.6 / 2.8, middle 5.8, back
		-- 8.0-8.4), every pair >= 3.1 studs apart, every head inside x 0.2-0.8 (Bea 0.76, C4 0.22, C2 0.46, C1 0.78,
		-- C3 0.20 at heights 0.52 / 0.39 / 0.28 / 0.22), so the solver has nothing to fix and the barrel/box/lamp stay
		-- under the lens.
		local b = s.add("Bea", { pos = { -0.9, -0.6 }, yaw = -8, face = "happy" })
		local d = s.add("C4", { pos = { 1.4, -2.8 }, yaw = 8, face = "joy" })
		local c = s.add("C2", { pos = { 0.2, -5.8 }, face = "laugh" })
		local e = s.add("C1", { pos = { -2.2, -8.0 }, yaw = -12, face = "grin" })
		local f = s.add("C3", { pos = { 2.2, -8.4 }, yaw = 12, face = "happy" })
		b.emote(0, "wave")
		d.clip(0.05, "clap")
		d.jump(0.25, 0.9)
		c.emote(0.1, "cheer")
		e.clip(0.15, "clap")
		f.clip(0, "pump")
		f.jump(0.5, 0.8)
		s.glide({ 0.2, 8.0, 5.0 }, { 0.2, 7.8, 4.6 }, { 0, 2.4, -4.4 }, nil, { fov = 54 })
	end)
	-- ACTION (refs: MED mid-pose -> INS object -> reaction): wind-up and release close on Wyn, then the stone itself
	-- skipping away between the two boys. The stone glows here too: the same stone the narrator sees at night, and a
	-- plain grey stone did not read on the day water.
	shot("s33", 152, 156, "Wyn winds up and throws from the dock end (wind-up close, the stone leaves his hand), young Gus behind", function(s)
		s.set("dockout", "flash")
		-- F21: lens on his LEFT (yaw 50): the stone hand wound back behind his body (no stone seen) and Gus fell out of
		-- frame. Now from his right front (the throwing side: the stone hand 2.7 studs from the lens on the wind-up);
		-- Wyn 1.8 studs back from the end props (lamp/barrel/box at z 2.6-3.6, all outside the frustum from here).
		-- F22: the release was never seen (the lens pulled out to 7 and the held stone just vanished; the skip fx starts
		-- 3.5 studs in front of him, off frame) and Gus's face fell out of frame. Now the lens stays close (4.4 -> 5.2),
		-- a free stone leaves his hand at the release and flies out low toward the lake, off the lower right of frame
		-- (screen 0.53,0.50 -> 0.9,0.75 in 0.16 s), and Gus stands further left behind him (screen x ~0.25).
		local w = s.add("YWyn", { pos = { -1.0, -1.5 }, face = "determined", hold = "stone" })
		local g = s.add("YGus", { pos = { -2.6, -4.6 }, yaw = -15, face = "worried" })
		local sp = 1.0 / math.max(s.dur * 0.67, 0.7) -- release (clip 0.55) on "left"
		local rel = 0.55 / sp
		w.clip(0, "throw", { speed = sp })
		w.hold(rel, nil)
		w.face(rel, "yell")
		g.clip(0, "clap", { speed = 0.6 })
		g.face(rel, "gasp")
		local st = s.prop("stone", { pos = { 0.3, -0.3 }, y = 3.3, yaw = 90, scale = 1.2, hidden = true })
		st.show(rel)
		st.move(rel, { 1.2, 1.4 }, 0.16, 2.4)
		st.move(rel + 0.16, { 1.8, 3.0 }, 0.12, 1.2)
		st.turn(rel, 600, 0.3)
		st.hide(rel + 0.3)
		s.fx("skip", { t = -rel, speed = 12, size = 1.6, glow = true })
		-- camera pass 4 (F29 PROP: the wind-up hand swung out of the left edge, then the stone flew out right): a touch
		-- wider and at eye height, so the stone hand stays in through the wind-up (projected: in frame ~0.45 s of the
		-- hand + thrown stone, was ~0.3)
		s.push(w, 5.2, 5.8, { yaw = -50, h = 1.2 }) -- close on the stone hand through the release
		s.sfx(rel, "whoosh")
		s.sfx(s.dur, "riser", { length = s.dur }, -3) -- rises through the throw, ends on the cut
	end)
	shot("s34", 157, 161, "behind the boys at the dock end: the glowing stone skipping away between them, rings on the lake", function(s)
		s.set("dockout", "flash")
		-- F22: Wyn's hat and back filled the left 40%, Gus cut by the right edge, both seen from behind. Faces AND the
		-- stone in the upper half cannot share a 9:16 frame here (checked by brute force: with the stone path in frame
		-- the lens is always ~150 deg round from where the boys look, and from the lake side the stone drops 3 studs
		-- to the water and leaves frame at the bottom). So: one face. Gus now stands nearer the end and has turned to
		-- Wyn ("did you SEE that?"): his face 3/4 to the lens (35 deg), shocked; Wyn a step nearer the shore in his
		-- follow-through, watching it go; the lens high behind Wyn's left shoulder and lower than F22 (y 7, 7 studs
		-- off), no crash zoom (it cut the stone's path). Projected: Wyn head 0.18,0.38, Gus head 0.77,0.22, the stone
		-- running up the middle 0.44,0.45 -> 0.37,0.24 with both rings on its path (0.42,0.45 / 0.37,0.28).
		-- Slower stone (11) so it stays in frame for the whole shot.
		-- camera pass 4 (F29 PROP at 0 s; F29 frames: the stone was hidden behind the boys' arms for the first ~0.2 s
		-- and left the top-left corner by the end): thrown 0.35 s earlier, slower, 1.2 to the left, so it starts clear
		-- of both silhouettes and stays in: projected u 0.25 -> 0.13, v 0.35 -> 0.12 (F29 frames ran ~0.06 up-left of
		-- the projection: still in)
		s.fx("skip", { t = 0.75, speed = 6, size = 1.6, glow = true, x = -1.2 })
		local w = s.add("YWyn", { pos = { -1.4, -1.6 }, yaw = -6, pose = "release", face = "determined", away = true })
		local g = s.add("YGus", { pos = { 1.0, 0.4 }, yaw = "YWyn", pose = "shock", face = "gasp" })
		w.look(0.2, 0, 6) -- watches it go
		g.face(0.3, "joy")
		g.jump(0.35, 0.5)
		g.look(0.55, -25, 4) -- glances out after the stone, face still 3/4 to us
		g.face(0.6, "shock")
		-- glide fixed: the solver would swing the lens round to Wyn's face and lose the stone
		-- camera pass 3 (F28: "no glowing stone or rings"): at y 7 the stone's path ran behind Wyn's release arm and Gus's
		-- body (R6 arms make the pair one silhouette at chest height). Searched (9:16, both bodies as boxes, water at
		-- -2.5..-4): a high lens behind Wyn's left shoulder looking down past them puts the stone above both shoulder
		-- lines: stone 0.37,0.32 -> 0.21,0.08; Gus face 0.82,0.29 (46 deg off his facing); Wyn's back 0.41,0.56
		s.glide({ -2.0, 10.0, -5.0 }, { -2.05, 9.9, -4.8 }, { 0.5, -3.0, 4.0 }, nil, { fov = 54, fixed = true })
		s.sfx(0.05, "boom")
	end)
	shot("s37", 162, 164, "Wyn bolts down the dock, low and close, Bea frozen in shock far behind", function(s)
		s.set("dockout", "flash")
		-- F22: s37 and s38 were the same framing (Wyn running at the lens from the dock end, eye level). Now s37 is the
		-- LOW one: the lens 1.2 studs off the planks at his left front (22 deg), tracking with him, looking up at the
		-- run (head 0.28 -> 0.20, knees-up); Bea frozen in shock far back on the screen-left side (x ~0.35, clear of
		-- his arms). No crash zoom (it pushed Bea out of frame).
		local w = s.add("YWyn", { pos = { -0.4, -7.4 }, face = "determined" })
		w.run(0, s.dur, { -0.4, -5.9 })
		local b = s.add("Bea", { pos = { 3.8, -9.4 }, yaw = 20, pose = "shock", face = "gasp" })
		b.look(0.1, 15, 0)
		s.glide({ -2.8, 1.2, -1.6 }, { -2.6, 1.2, -1.3 }, { 0.9, 3.0, -7.0 }, { 0.5, 3.0, -6.0 }, { fov = 54 })
		s.sfx(0.02, "whoosh")
	end)
	shot("s38", 165, 168, "Wyn runs down the dock toward us after the stone, young Gus reaching after him behind", function(s)
		s.set("dockout", "flash")
		-- F19: YWyn inside the beach StallC; now on the open dock, the end props (barrel/box/lamp) under the lens.
		-- F22: same framing as s37 and Gus's reach hidden behind Wyn. Now the HIGH wide one: the lens 6 studs up over
		-- the dock end looking back down the planks, Wyn running at us on the right (x ~0.7), Gus behind on the left
		-- (x ~0.15) turned 45 deg toward Wyn's path with his left arm straight out after him (the arm runs across the
		-- frame toward Wyn at shoulder height, his face 3/4 to us), the dock and shore filling the background.
		local w = s.add("YWyn", { pos = { -1.0, -5.6 }, face = "determined" })
		w.run(0, s.dur, { -1.0, -2.6 })
		local g = s.add("YGus", { pos = { 1.6, -6.2 }, yaw = 45, pose = "point_l", face = "scared" })
		g.walk(0.2, s.dur, { 1.5, -5.6 })
		g.face(0.5, "yell")
		s.glide({ -0.6, 6.4, 5.6 }, { -0.7, 6.0, 5.0 }, { 0.0, 2.4, -4.6 }, { -0.2, 2.4, -3.8 }, { fov = 48 })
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
		-- F21: near arm huge at the lens: 2 studs back, the sink to his knees in frame. F22: ~30% sky over the far
		-- shore: the lens a little higher (h 1.5), so the lake fills the top behind him
		s.push(g, 6.6, 5.6, { yaw = 15, h = 1.5 })
	end)
	shot("s40", 173, 176, "old Gus alone on the dock edge, sitting, a stone in his hand he will not throw", function(s)
		s.set("dockout")
		-- F21: static over all six frames, the near arm a block at the lens edge. F22: the face under the hat brim (the
		-- lens above him while he looked down, the hold pose's neck already 20 deg down) and 40% sky. Now the lens at his
		-- chest height (h -0.4), 3/4, closer (4.9 -> 4.3): he holds the stone in his lap, his chin kept up (look +6 / +18
		-- over the pose's neck), shakes his head and lifts his eyes out over the water.
		local g = s.add("Gus", { yaw = 180, pose = "hold", face = "sad", hold = "stone" })
		g.anim(-1, "sit", { drop = 1.2 })
		g.look(0, 0, 6) -- at the stone in his hand, face still to us
		g.face(0.3, "cry")
		g.shakeHead(0.35)
		g.look(0.6, -12, 18) -- chin up, out over the water
		-- round 4 (best-of review: "Gus in the bottom half, top half sky, stone unseen"): a high 3/4 lens looking down on
		-- him (5.3 over the planks, ~4.5 off his face) on the stone-hand side: the lake fills the whole backdrop (the
		-- horizon projects above the frame), his face in the upper third (v ~0.33), the stone in his lap low left
		-- (u ~0.28, v ~0.78). Projected
		s.glide({ -1.8, 5.3, -4.7 }, { -1.6, 5.15, -4.25 }, { -0.4, 1.9, 0 }, { -0.4, 1.95, 0 }, { fixed = true, fov = 60 })
	end)
	-- CLIMAX (team-climax, F19 review: "no action at 44-46 s, the stone never seen skimming away, a sign-only shot,
	-- plaza groups in a front-facing line, the hero's face behind his own arm at the end"). Rules used below:
	-- * the skip fx always leaves the dockout origin along +z (out over the lake): a lens that sees it must sit on the
	--   shore side looking out (behind the thrower, or in front of people who stand with their backs to the lake)
	-- * groups: rows at different depths, everyone turned ~30 deg off the lens toward someone off frame
	-- round 3 (F22: the mayor cut by the left edge, the kid hidden behind the sign). Planned by projection (the 4.2-stud
	-- board is half a 9:16 frame wide wherever it reads, so the three can't sit side by side at waist size): the lens
	-- from the town side at eye height, the mayor knees-up and whole (crossed arms ~3 studs wide, turned 15 deg toward
	-- the kid) in the middle, the board over his screen-left shoulder at head height (u 0.04-0.43), the kid trudging
	-- off along the sand in the clear right third (u 0.81-0.97, nothing in front of him), inland of the reeds and chair
	shot("s42", 177, 179, "So nobody did: the mayor smug under his NO SKIPPING sign, arms crossed, a kid sitting bored on the sand behind", function(s)
		-- round 5 (F24: "no mayor, the kid static head-down in the water": the beach set had become dock 2's deck, so FEET
		-- moved the mayor 6.5 out of frame and the kid stood at the water's edge). On the "sand" set (known dry sand, see
		-- K.sets): the lens along the bank at chest height, ~11 off the mayor. 9:16 projection: the board u 0.07-0.62,
		-- v 0.32-0.48 (whole, face-on); the mayor whole at the right (head u 0.73, v 0.30-0.37, feet v 0.75, crossed
		-- arms u 0.57-0.90, clear of the board's end); the kid sitting on the sand behind under the board (head u 0.48,
		-- v ~0.55, just under the board's bottom edge); water and the lake out to the left, the umbrella far behind
		s.set("sand")
		local m = s.add("Mayor", { pos = { 1.3, -0.6 }, yaw = 15, pose = "cross", face = "smug" })
		m.look(0, -8, 8) -- chin up
		m.nod(0.3)
		local k = s.add("Kid1", { pos = { -0.6, -4.6 }, yaw = -10, pose = "slump", face = "bored" })
		k.anim(-1, "sit", { drop = 2.0 })
		k.look(0, 0, 10) -- head up out of the slump, the face to us
		k.face(0.35, "sad")
		k.shakeHead(0.4)
		s.glide({ 0.2, 2.7, 10.5 }, { 0.15, 2.7, 10.0 }, { -0.3, 3.0, -2.0 }, { -0.3, 3.0, -2.0 }, { fixed = true, fov = 56 })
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
	-- ACTION, round 3 (F22: the stone passed ~3 studs from the lens at size 2.6: one blown-white frame, then a huge flat
	-- yellow blob). F21's wind-up on his face was better: a long lens out on the water ~15 studs in front of him, low
	-- (1.3 over the planks) and to his throwing side, so his face stays in frame through the wind-up and release (F21's
	-- slower 1.25 throw, release at 0.44 s) and the stone, a quarter of F22's size, skims low over the water in the lower
	-- half from his hand toward the lens and out at screen-right (~0.45-1.0 s), a ring where it touches. Projected.
	shot("s44", 184, 189, "the narrator winds up and throws at night, the small glowing stone skims low over the water toward the lens", function(s)
		s.set("dockout", "night")
		local sp = 1.25 -- release at 0.44 s
		-- camera pass 4 (F29 PROP: the stone dropped out of the bottom of the 34-deg frame 0.1 s after the release): a
		-- slower skim and a wider lens that tilts further down onto the water as he follows through: projected face top
		-- v 0.07-0.30, the stone in the lower third from 0.75 s to the end (~0.7 s)
		s.fx("skip", { t = -0.55 / sp, glow = true, speed = 5, size = 1.0 })
		local n = s.add("Narr", { pos = { -2.0, 0 }, face = "determined", hold = "stone" })
		n.clip(0, "throw", { speed = sp })
		n.hold(0.55 / sp, nil)
		n.face(0.55 / sp + 0.1, "grin")
		s.glide({ 4.5, 1.3, 13.0 }, { 4.3, 1.2, 12.4 }, { -1.7, 3.0, 0.3 }, { -0.9, 0.6, 3.6 }, { fixed = true, fov = 44 })
		s.sfx(0.55 / sp, "whoosh")
	end)
	-- round 3 (F22: lens ~10 studs off, bottom 40% paving, C1's face covered, faces blown by Finn's lantern): half the
	-- distance (mayor ~5.5 off) and a knee-height lens looking up. In a 9:16 frame a front figure that close is ~0.8 of
	-- the width and a low lens sinks every back-row head behind his shoulders (projected), so two people: the mayor
	-- big at screen-left, Bea a step behind at screen-right, both turned to screen-left toward the lake; no lantern
	-- near their faces (Finn and C1 left out: they could only stand hidden behind the mayor)
	shot("s45", 190, 194, "the town goes quiet in the dark plaza: the mayor big in front from a knee-high lens, Bea a step behind, both staring off toward the lake", function(s)
		s.set("plaza", "night")
		-- round 4 (best-of review: "Bea cut at the right edge, heavy tilt"): the lens up to chest height (2.6) and back
		-- to ~6.5 off the mayor, Bea 0.5 nearer the middle: mayor head u ~0.1-0.4 (face v ~0.35), Bea's head u ~0.58-0.82
		-- (face v ~0.40), both whole. Projected
		local m = s.add("Mayor", { pos = { 0.4, 2.8 }, yaw = -25, pose = "recoil", face = "shock" })
		local b = s.add("Bea", { pos = { -1.9, 0.9 }, yaw = -20, pose = "shock", face = "gasp" })
		m.look(0.15, -8, 5)
		b.look(0.25, -10, 5)
		b.jump(0.1, 0.5)
		-- camera pass 4 (F29: the Mayor's recoil forearms crossed his chin from the chest-high lens; HIDDEN Bea): the lens
		-- over head height, looking down past the raised forearms (a high angle, 16 deg; eye level would repeat s47's
		-- size + height): projected (R6 boxes) no face point of either covered; Mayor head u 0.30 v 0.39 (hat top 0.17),
		-- Bea u 0.72 v 0.36
		s.glide({ -0.3, 5.5, 10.0 }, { -0.3, 5.45, 9.4 }, { -0.6, 2.9, 0.6 }, nil, { fixed = true, fov = 62 })
	end)
	-- THE stone shot, round 3 (F22: the narrator tiny, blown white and cut off top-left; the stone a flat yellow disc).
	-- Reverse from ~22 studs out on the lake, low, nearly on the stone's lane: the narrator whole in the upper third
	-- (hair v 0.10, feet v 0.38, centre-left) in his follow-through, the small stone (size 1) skimming down the lower
	-- two thirds straight at us, a ring at z 9 and another at z 16 travelling toward the lens. Projected (water ~1.5
	-- under the planks); the stone ends ~5.5 studs off the lens, low right, never a frame-filling glow
	shot("s47", 195, 198, "It skipped ten times: reverse from the lake, the narrator whole in the upper third in his follow-through, the small glowing stone skimming toward us with a ring at every skip", function(s)
		s.set("dockout", "night")
		s.fx("skip", { t = 0.2, glow = true, speed = 11, size = 1.0 })
		local n = s.add("Narr", { pos = { -1.2, 0 }, yaw = -10, pose = "release", face = "shock" })
		n.look(0.15, -5, -14) -- following the stone out toward us
		n.face(0.6, "joy")
		s.glide({ 1.6, 1.0, 22.5 }, { 1.5, 0.9, 21.8 }, { -0.6, -1.0, 9 }, { -0.5, -1.1, 9.5 }, { fixed = true, fov = 48 })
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
		-- camera pass 4 (F29 PROP at mid-shot; F29 frames: Bea's shock arm swung up over the stone's spot between the
		-- heads): lens 1.2 higher and the look lower, so the far stone sits ~0.15 of the frame above both shoulder lines:
		-- projected stone u 0.50 v 0.40 -> 0.33, heads v ~0.5-0.56, Bea's arm top v ~0.54
		s.glide({ 0, 7.4, 9.5 }, { 0, 7.0, 8.6 }, { 0, -0.4, -14 }, nil, { fixed = true, fov = 62 })
		s.crash(0.05, 0.85)
		s.shake(0.06, t38, t38 + 0.25)
		s.sfx(0.05, "pop")
		s.sfx(t38, "impact", nil, 1)
	end)
	shot("s50", 201, 204, "the narrator, puzzled, hand to chin", function(s)
		s.set("dockout", "night")
		-- round 6 (F22-F25 "arms out stiff, no hand to chin", every take): the think POSE swung the right arm forward-up
		-- and OUT (hand 1.8 off his side at head height) and the left one out the other way. Now the kit's "ponder" clip
		-- (worked out on the R6 joints): right arm turned in across the chest, its end under his chin, left arm folded
		-- under it, rubbing; already on at the cut (starts -0.3). On "gone." the hand drops, the hands come up to the
		-- chest (recoil, inside his shoulders), the head snaps up to us in shock, a small crash in.
		-- Lens on his LEFT (side +1, 30 deg): the chin hand stands on the far side of the line to his face; 7.0 -> 6.6
		-- off his chest (past the kit's 6.5 arm fold, which would drop the hand), a 9:16 crop ~3.8 wide there: the
		-- whole silhouette (shoulders +-1.7) inside
		local tg = s.w(204) -- "gone."
		local n = s.add("Narr", { yaw = 180, pose = "cross", face = "confused" })
		n.clip(-0.3, "ponder", { dur = tg + 0.3 })
		n.look(0, -8, -6) -- chin down onto the hand, eyes off to his right
		n.look(0.2, -18, -2)
		n.pose(tg, "recoil")
		n.face(tg, "shock")
		n.look(tg, 12, 8) -- snaps up to us
		s.push(n, "CU", 3.0, { side = 1, yaw = 30, h = 0.7 }) -- round 3: a touch high (F22: top third black sky); engine pass: a CU (5.2 put both arms on the frame edges), hand at the chin in frame
		s.crash(tg, 0.9)
	end)
	shot("s51", 205, 209, "the narrator at the dock end looking back at us, the empty lake behind him", function(s)
		s.set("dockout", "night")
		-- round 6 (F25 "near-static, stiff arms, bare dock"): the lookaround clip moved only the head and the kit's
		-- resting-hands gesture held both arms out at the front lens. Now acting on the words: on "ticking" his right
		-- hand goes up beside his ear (kit "listen" clip) and his head turns hard to that side, listening; on "louder."
		-- he snaps back to us scared, hands up at the chest (recoil, inside his shoulders), a hop, shake and crash.
		-- The dock end behind him dressed: a crate (box) with a lit lantern on it to one side of him, a second lantern on
		-- the planks the other side (props only in this shot, on the planks at z 1.2-1.4 < the dock end at 3, x clear of
		-- the dock lamp at 3.8, 0.9). He faces (-0.34, -0.94) here, so the lens is ~8.4 off at (-2.9, -7.9);
		-- crate and lanterns ~1.9 each side of the line through him, 9-10 off the lens (crop ~5 wide there), not behind
		-- his legs
		local tt, tl = s.w(207), s.w(209) -- "ticking", "louder."
		local n = s.add("Narr", { yaw = 160, face = "suspicious" })
		n.look(0, 0, 2)
		n.clip(tt, "listen", { dur = tl - tt })
		n.look(tt, -55, 4)
		n.face(tt, "worried")
		n.pose(tl, "recoil")
		n.look(tl, 0, 6)
		n.face(tl, "scared")
		n.jump(tl, 0.3)
		s.prop("box", { pos = { 2.4, 1.2 }, y = 0.7, yaw = 15 })
		s.prop("lantern", { pos = { 2.3, 1.2 }, y = 1.65 })
		s.prop("lantern", { pos = { -1.6, 1.4 }, y = 0.2 })
		s.push(n, "MED", 6.2, { yaw = 0, h = 3.6 }) -- engine pass: high, the empty lake as the backdrop instead of sky
		s.crash(tl, 0.9)
		s.shake(0.05, tl, tl + 0.25)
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
		-- round 3 (F22: s52 and s54 the same framing): s52 is the low 3/4 from his other side, head and shoulders with
		-- the lantern; s54 is the tight high CU (eyes and tear only)
		s.push(g, 4.6, 4.0, { side = 1, yaw = 35, h = -0.5 })
		s.sfx(0.3, "tick", nil, -3)
	end)
	shot("s53", 222, 225, "Gus stares out at the water with his lantern and whispers, the narrator a step behind watching him", function(s)
		-- round 5 (F24: "reads as DAYLIGHT, skin blown white"): the round-4 lens hung 6 over the planks looking down at
		-- the lit deck and the shore's grass (night exposure is +1.15, so a lit ground backdrop reads as day) and a
		-- hidden fill 1.6 off his face blew it white. Now s52's look: the "dock" set (the lake behind them), the lens at
		-- chest height looking a touch up, so the black sky and dark lake fill the back; no extra fill (his lantern and
		-- the kit's soft night key light the faces). Gus at the dock end turned to the side, gazing out over the water
		-- past the lens (25 deg off it), the narrator a step behind him at screen-left watching him (21 deg off).
		-- 9:16 projection: Gus head u 0.63 v 0.33 (waist-up), the narrator's head u 0.24 v 0.40 clear of him, the
		-- lantern low left (u ~0.28, v 0.65), the horizon v ~0.52
		s.set("dock", "night")
		local g = s.add("Gus", { pos = { 0.4, 0.4 }, yaw = -55, pose = "lantern", face = "sad", hold = "lantern" })
		g.talk(0.2, s.dur - 0.2)
		g.look(0, 0, 6)
		local n = s.add("Narr", { pos = { -2.2, -0.9 }, yaw = "Gus", face = "worried" })
		n.look(0.5, 0, -4)
		s.glide({ 2.9, 3.6, 4.8 }, { 2.75, 3.6, 4.5 }, { -0.5, 3.7, -0.3 }, { -0.5, 3.7, -0.3 }, { fixed = true, fov = 52 })
		s.sfx(s.dur - 0.27, "swell", { length = 1.6, hi = 2000, f0 = 70 }, -2) -- dark swell into the gap before "Wyn."
	end)
	shot("s54", 226, 226, "PUNCH: Gus: Wyn. (lantern-lit)", function(s)
		-- round 5 (F24: "day-looking water, skin blown white"): no high lens over the lit water and no extra fill. A close
		-- head-and-shoulders from his right at eye level, a touch low (s52 is from his left), the dark lake and black sky
		-- behind him, his lantern and the soft night key on the face, a hard crash in on "Wyn."
		s.set("dock", "night")
		local g = s.add("Gus", { pos = { 0, 0 }, pose = "lantern", face = "cry", hold = "lantern" })
		g.look(0, -10, 8) -- chin up, eyes toward the lens
		s.glide({ -1.9, 4.2, 3.3 }, { -1.7, 4.25, 2.95 }, { 0, 4.4, 0 }, nil, { fixed = true, fov = 44 })
		s.crash(0.05, 0.92)
		s.sfx(0, "impact", { f0 = 36, hi = 1500 }, -1)
	end)
	shot("s55", 227, 229, "WIDE: morning on the beach, the narrator walking, a jogger passing", function(s)
		-- round 5 (F24: "small figures, jogger hidden", and on dock 2's planks): on the "sand" set, the lens inland ~8.5
		-- off and 4 up looking across the sand at the water (the cove and dock 1 behind, ~60 off). The narrator walks up
		-- the beach toward us in the left third (head u ~0.25, v 0.27, whole: feet v ~0.86, mid-size); the jogger runs
		-- along the wet sand 3 studs BEHIND him, left to right (u ~0.47 -> 0.95), never between him and the lens. Projected
		local n = s.add("Narr", { pos = { -0.4, 7.2 }, face = "happy" })
		n.walk(0, s.dur, { 0.6, 7.2 })
		n.look(0.25, 25, 0) -- glances off after the jogger
		local j = s.add("C3", { pos = { -2.6, 6.6 }, face = "happy" })
		j.run(0, s.dur, { -2.6, 3.6 })
		s.glide({ 8.5, 4.0, 6.0 }, { 8.2, 3.95, 5.9 }, { -1.0, 2.6, 6.2 }, { -1.0, 2.6, 6.0 }, { fixed = true, fov = 50 })
	end)
	shot("s56", 230, 236, "INS low: the bottle on the sand in the foreground, the narrator crouching to reach for it behind", function(s)
		-- round 6 (F25: "on dark dock planks at the water's edge, legs fill the frame, bottle behind his feet", FEET moved
		-- him 2.7): round 5 dropped the old s.set("beach", "morning") line and never wrote the new one, so the shot ran
		-- on the kit default set "beach" (= dock 2's deck since the game's #926, see K.sets) in the part's gold look; at
		-- z -16 that is past the deck's end in the water, so the FEET gate pulled him 2.7 toward the lens and his legs
		-- filled it. The set is named now; the layout below was planned on "sand" (open dry sand along the bank, the
		-- water ~7.5 off at -x, the shells dressing at z -15.2 round the bottle)
		s.set("sand", "morning")
		-- round 5 (F24: "legs fill the lens; the glass reads as stacked layers, on planks not sand"): the "sand" set
		-- (real sand, see K.sets), the bottle one solid opaque green body + neck + cork (no see-through layers). No
		-- crouch pose (R6 has no knees: crouch swings both legs out at the lens); he stands over it and bends down to reach
		-- (the pickup clip's waist bend, slowed so he is bent most of the shot), ~5.5 off a lens 1.15 over the sand
		-- looking along the bank (lens and actors on the same sand height). 9:16 projection: the bottle across the low
		-- foreground (u 0.1-0.65, v ~0.8) at his feet, his whole body behind it (bent head v ~0.17, feet v ~0.82)
		local n = s.add("Narr", { pos = { 0.9, -16.4 }, yaw = 25, face = "gasp" })
		n.clip(0.05, "pickup", { speed = 0.7 })
		n.look(0.1, 0, 12) -- eyes on the bottle, the face still up to the low lens
		n.face(0.7, "suspicious")
		s.fx("mid", { kind = "bottle", x = 0.1, z = -14.5, yaw = 30 })
		s.glide({ 0.3, 1.15, -10.4 }, { 0.3, 1.1, -10.8 }, { 0.4, 2.1, -15.7 }, { 0.4, 2.05, -15.7 }, { fixed = true, fov = 62 })
		s.sfx(0.1, "sparkle")
	end)
	shot("s57", 237, 240, "back in his room, the narrator holds the bottle up against the window, side-on", function(s)
		s.set("bedroom", "morning")
		-- round 5 (F24: "the bottle and arm cover his face in 3 of 6 frames"): the bottle is held up in the RIGHT hand
		-- (wave pose: arm up beside his head) and the round-4 lens stood on his right (side -1), so the arm and bottle
		-- were on the line to the face. Now the lens is on his LEFT (side +1): the raised arm and bottle stand beyond his
		-- head on the far side, his face turned only a little toward it (chin up, 45 deg off the lens at most)
		-- round 6 (F25: a flat grey frame): the lens on his left made the solver find the face covered and swing it
		-- yaw -90 x1.6 into the Bedroom model's wall. The cover was never the side: the wave pose turns the right arm IN
		-- (z +0.4), so the hand and bottle sat in front of his face from either side. Now (1) the kit's "peer" clip
		-- holds the bottle up and a little OUT at the right of his head (hand ~1.75 right, at the top of his head, 0.8
		-- forward; a box test on the R6 arm + bottle: both eyes and the mouth clear from this lens) and (2) the lens is
		-- PINNED (fixed glide) on F24's own push position, which filmed inside the room (window, desk and bed behind
		-- him; F24 SOLVE kept it, x1.00): MED 6.5 -> 5.4 at 40 deg to his right, h +0.3 = 8.77 -> 7.28 off his chest
		-- along (sin 40, cos 40) in set terms, at the same fov 54. No solver swing. On "note." he gasps and his eyes
		-- come from the bottle to us, a small crash in
		local tn = s.w(240) -- "note."
		local n = s.add("Narr", { pose = "hold", face = "confused", hold = "bottle" })
		n.clip(0.1, "peer")
		n.look(0.15, -25, 18) -- up at the bottle (high on his right, the lens side), face ~20 deg off the lens
		n.face(0.4, "suspicious")
		n.face(tn, "gasp")
		n.look(tn, -30, 6)
		-- camera pass 4 (F29 PROP bottle: the bottle lies level over the raised fist and its far end ran off the left
		-- edge, so its box corners were out): the same lens path slid 0.6 toward his right hand and 0.25 up, 4% further
		-- back: the bottle's far end ~0.2 further in (F29 frame: u -0.05 -> ~0.15), his face u ~0.65
		s.glide({ 6.47, 4.16, 6.89 }, { 5.47, 4.16, 5.70 }, { 0.6, 4.0, -0.1 }, { 0.6, 4.05, -0.1 }, { fixed = true, fov = 54 })
		s.crash(tn, 0.92)
	end)
	-- PROP TO LENS, round 3 (F22: the note beside him at his hand, level with his face). Held out in front of his chest
	-- (the give pose's right hand, ~(1.5, 2.86, 1.42), at its edge), ~3.4 studs off a higher lens: the whole note big
	-- in the lower-left (u 0.07-0.59, v 0.46-0.81), his face upper-right (u 0.75, v 0.29) clear of it. Projected
	-- (calibrated on the F22 frame); the note turned square to the lens
	shot("s58", 241, 243, "PROP TO LENS: the narrator holds the note out at us, Keep throwing. - W.M. big in the lower-left, his face upper-right", function(s)
		s.set("bedroom", "morning")
		local n = s.add("Narr", { pose = "give", face = "gasp" })
		n.look(0.2, 15, -12) -- reading it
		n.look(0.8, 0, 0)
		s.prop("letter", { pos = { 0.8, 1.8 }, y = 2.8, yaw = 26, scale = 0.95 })
		s.glide({ -0.62, 4.2, 4.85 }, { -0.6, 4.2, 4.62 }, { 0.8, 3.2, 0.4 }, nil, { fixed = true, fov = 68 })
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
		-- round 3 (F22: the note's left edge off frame and his hand over "W.M."): the note moved in toward his middle and
		-- half a stud in FRONT of the hold pose's hand (~(1.5, 2.3, 1.0), now behind its lower corner), smaller, the whole
		-- note in frame with the signature clear; his face upper-right. A slow pull back
		-- round 4 (best-of review: "face cut at the right edge early"): the lens 0.2 to his side and a little wider (72):
		-- his head u ~0.51-0.89 (face v ~0.29), the note u ~0.03-0.54 (v 0.42-0.75). Projected
		local n = s.add("Narr", { pose = "hold", face = "worried" })
		s.prop("letter", { pos = { 1.0, 1.45 }, y = 2.9, yaw = 22, scale = 0.95 })
		n.look(0, 10, -22)
		n.look(0.5, 0, 4)
		n.face(0.5, "scared")
		s.glide({ -0.05, 3.7, 4.6 }, { -0.12, 3.75, 4.9 }, { 0.62, 3.25, 0.4 }, nil, { fixed = true, fov = 72 })
	end)
	-- F19: a straight front-facing line (and Finn's face covered): three depths, interleaved so every head has its own
	-- gap, everyone turned 30 deg toward the narrator off frame, the lens square to the set so the bodies read 3/4
	shot("s61b", 250, 254, "the whole town in the plaza, staggered rows turned 3/4 toward the narrator off frame: the mayor jabbing in front, Finn tsking, a kid pointing behind", function(s)
		s.set("plaza", "morning")
		-- round 4 (best-of review: "the mayor's profile fills the lens and hides the crowd"): the lens ~1.3 back and 2.2
		-- up (5.4, looking down), the mayor waist-up on the LEFT third at 3/4 (52 deg to the lens), turned to screen-right
		-- toward the narrator off frame; his jab arm (the near right one, at chest height, under his face from this high
		-- lens) crosses the frame from the left edge to the middle. Behind over his shoulder, two rows: Finn (row 1,
		-- face u ~0.57) and the kid (row 2, u ~0.84), heads above the mayor's shoulder line, nothing in front of them.
		-- Projected: mayor face u ~0.30 v ~0.37. C2 left out (no clear spot in a 9:16 frame)
		local m = s.add("Mayor", { pos = { 1.3, 3.4 }, yaw = 60, face = "angry" })
		local f = s.add("Finn", { pos = { 0.0, 0.0 }, yaw = 35, pose = "cross", face = "suspicious" })
		local k = s.add("Kid1", { pos = { -2.05, -2.2 }, yaw = 30, face = "lookup" })
		m.clip(0.1, "jab")
		m.talk(0.2, s.dur - 0.2)
		f.clip(0.3, "tsk")
		k.emote(0.1, "point")
		s.glide({ 0.4, 5.5, 9.55 }, { 0.4, 5.3, 9.05 }, { 0.1, 3.0, 0.8 }, { 0.1, 3.0, 0.85 }, { fixed = true, fov = 58 })
	end)
	-- F19: the scratch clip put his arm over his face and the mayor out of frame: arms down, head-only lookaround,
	-- the mayor and Bea close behind him at two depths, both facing him
	shot("s61c", 255, 260, "the narrator unsure, glancing from face to face, the mayor and Bea staring at him from behind", function(s)
		s.set("plaza", "morning")
		-- round 3 (F22: the solver pulled out to x1.9 and up: three heads in a flat row in the top third over paving):
		-- a fixed chest-high lens 5.4 off; the narrator waist-up filling the lower frame, the mayor and Bea a clear step
		-- behind (1.9) at each shoulder, their heads beside his and just above his shoulder line (projected: narrator
		-- head u 0.51 v 0.39, mayor u 0.2, Bea u 0.82, both v 0.44). Both stay inside z -2.4 (the well's stones). The
		-- mayor's jab would reach the narrator's arm from here (CLIP), so he scowls arms crossed and talks; the jab is s61b's
		local n = s.add("Narr", { yaw = -15, face = "worried" })
		n.clip(0.15, "lookaround", { speed = 1.1 })
		local m = s.add("Mayor", { pos = { 1.6, -1.9 }, yaw = "Narr", pose = "cross", face = "angry" })
		m.talk(0.2, s.dur - 0.3)
		local b = s.add("Bea", { pos = { -1.5, -1.9 }, yaw = "Narr", face = "suspicious" })
		b.clip(0.3, "tsk")
		s.glide({ 0.1, 3.3, 5.4 }, { 0.1, 3.3, 5.0 }, { 0.05, 3.8, 0 }, nil, { fixed = true, fov = 62 })
	end)
	-- END (sets up the "Throw again? YES / NO" card drawn later in the TOP THIRD): sunset, the lake behind him, he
	-- tosses the stone up and catches it twice, then holds it out to us with a sly look. Nothing above ~5.4 studs
	-- (his hair) sits in the top third: the lens aims below his head and the toss peaks under it
	shot("s62", 261, nil, "END: at sunset on the dock the narrator tosses the stone and catches it, then holds it out to us with a sly look (top third kept clear for the end card)", function(s)
		-- engine pass 2 (F27 on "gold": "blue midday, not sunset"): the brief says sunset; the sunset look now parks the
		-- painted skybox and the kit's skin guard keeps his face peach (round 3's orange came from the old warm grade)
		s.set("dock", "sunset")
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
		-- camera pass 3 (F28: "small figure low in the frame, toss not readable"): nearer and narrower, aim lower so he sits
		-- higher. 9:16: face 0.19-0.23 of the height (was 0.13-0.17), head v 0.46 (top third still clear for the card),
		-- the stone u ~0.75-0.8 from the hand (v 0.78) to the top of the toss (v 0.46)
		s.glide({ 1.0, 3.8, 5.8 }, { 0.9, 3.8, 4.9 }, { 0.85, 4.2, 0.6 }, nil, { fixed = true, fov = 56 })
		s.sfx(0.75, "whoosh")
		s.sfx(1.2, "tick")
		s.sfx(1.7, "button") -- the end button right after "no."
	end)
	K.tail(1.8)
end
