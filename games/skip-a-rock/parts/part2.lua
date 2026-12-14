-- ReelShots  (ModuleScript)  -- NOT part of the game: games/skip-a-rock/parts. Part 2 "The Last Skip": the page.
-- Header (cast, dressing, sets, skip/mid fx, helpers) copied from part1.lua (cb25c18) so Part 2 matches Part 1's
-- engine look; the skip fx takes two more params here: stop (studs out where it stops and floats, spinning) and
-- back (start this far out and skip back toward the dock).
-- Shots are keyed by WORD NUMBER (0-based) in ReelWords (parts/part1.words.lua, from the am_adam 1.4x take of
-- parts/part1.script.txt). A new take = regenerate the words,
-- every cut follows. API: kit/README.md.
-- Dec 13 review: shot grammar matched to @stickman.deadzone (2+ people ~37% of shots, props held out to the lens,
-- foreground layers, low lens for hero/punch, a little high for sad beats, no shot over 1.5 s but the end card).
return function(K: any)
	K.name("part2")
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
		local travel = t * speed
		local floating = p.stop ~= nil and travel > p.stop
		if floating then
			travel = p.stop
		end
		local k = travel / hop
		local dist = p.back and math.max(p.back - travel, 0) or travel
		local h = floating and (0.06 + 0.05 * math.sin(t * 5))
			or math.abs(math.sin(math.pi * k)) * 1.6 * math.max(0.35, 1 - k * 0.02) * math.max(1, sz * 0.6)
		local y = (t < 0.15 and not p.back) and (from.Y - (from.Y - W) * (t / 0.15)) or (W + 0.1 + h)
		local pos = from + out * dist
		-- flat, spinning about its own up axis, nose tipped up a touch like a real skimmer
		local cf = CFrame.lookAt(Vector3.new(pos.X, y + d * 0.16, pos.Z), Vector3.new(pos.X, y + d * 0.16, pos.Z) + out)
			* CFrame.Angles(math.rad(10), 0, 0)
			* CFrame.Angles(0, t * (floating and 40 or 25), 0)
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
				local rp = from + out * (p.back and (p.back - touchK * hop) or (touchK * hop))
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

	-- ================================================================ PART 2 SHOTS
	-- Shot grammar as Part 1 (refs @stickman.deadzone): a face on frame 0, ~1 s shots, 2 depths, props to the lens,
	-- a reaction close-up after every surprise. Camera set-ups reuse Part 1's filmed ones wherever the beat matches.
	-- Looks: the throw at sunset, the page scenes at dusk on the dock ("gold" is too blue for a throw the town gathers
	-- for), flashback "flash", the bedroom and Gus at the window at night.

	-- HOOK: frame 0 = his shocked face behind the soggy page held out at us, the night lake behind
	shot("s01", 0, 7, "HOOK: the narrator holds the soggy logbook page out at us on the dock at night, shocked face behind it", function(s)
		s.set("dock", "night")
		local n = s.add("Narr", { pose = "give", face = "shock" })
		s.prop("page", { pos = { 0.9, 1.9 }, y = 3.0, yaw = 22, scale = 0.8 })
		n.look(0.3, 15, -12)
		n.look(0.9, 0, 0)
		n.face(0.9, "gasp")
		s.glide({ -0.62, 4.2, 4.85 }, { -0.6, 4.2, 4.5 }, { 0.8, 3.2, 0.4 }, nil, { fixed = true, fov = 68 })
		s.crash(0.02, 0.88)
		s.shake(0.04, 0.02, 0.2)
		s.sfx(0.02, "impact")
	end)
	shot("s02", 8, 12, "the lake throws something back: the glowing stone skips BACK toward us over the night water", function(s)
		s.set("dockout", "night")
		s.fx("skip", { t = 0, glow = true, speed = 12, size = 2.4, back = 30 })
		lakeLow(s)
		s.sfx(0.1, "tick")
		s.sfx(0.7, "tick", nil, -3)
	end)
	shot("s03", 13, 18, "You told me to throw again: the narrator on his bed scrolling his phone, grinning at the comments", function(s)
		s.set("bedroom", "night")
		local n = s.add("Narr", { pose = "phone", face = "happy", hold = "phone" })
		n.look(0, 0, -14)
		n.face(0.5, "grin")
		n.nod(0.7)
		s.push(n, "MED", 5.0, { yaw = 25, h = 0.6 })
		s.sfx(0.3, "pop")
	end)
	shot("s04", 19, 21, "So I did: the narrator winds up and throws off the dock end at sunset", function(s)
		s.set("dock", "sunset")
		local n = s.add("Narr", { pose = "wind", face = "determined", hold = "stone" })
		n.clip(0.05, "throw", { speed = 1.2 })
		n.hold(0.4, nil)
		n.face(0.4, "grin")
		s.push(n, "MED", 5.2, { side = -1, yaw = 40, h = -0.6 })
		s.sfx(0.4, "whoosh")
	end)
	shot("s05", 22, 29, "the whole town came to watch: the crowd packed on the dock at sunset in staggered rows, leaning to look", function(s)
		s.set("dockout", "sunset")
		-- P2F1: yaw 180 turned them all away (backs to the lens); they face the lake = the lens
		local b = s.add("Bea", { pos = { -1.6, -0.4 }, yaw = -10, face = "gasp" })
		local f = s.add("Finn", { pos = { 1.5, -2.4 }, yaw = -5, face = "suspicious" })
		local k = s.add("Kid1", { pos = { -0.6, -4.6 }, yaw = 0, face = "joy" })
		local c = s.add("C2", { pos = { 2.2, -6.4 }, yaw = 5, face = "lookup" })
		local d = s.add("C1", { pos = { -2.4, -7.2 }, yaw = -5, face = "happy" })
		b.clip(0.1, "lookaround", { speed = 1.2 })
		f.pose(0.2, "cross")
		k.jump(0.3, 0.6)
		k.emote(0.35, "point")
		c.clip(0.2, "clap")
		d.emote(0.1, "wave")
		s.glide({ 0.4, 6.4, 7.6 }, { 0.3, 6.2, 7.0 }, { 0.0, 3.0, -3.6 }, nil, { fov = 56 })
	end)
	shot("s06", 30, 32, "Even the mayor: the mayor shoves through at the shore end of the dock, scowling", function(s)
		s.set("dockout", "sunset")
		local m = s.add("Mayor", { pos = { 0.4, -5.0 }, face = "angry" })
		local c = s.add("C3", { pos = { -2.0, -2.6 }, yaw = 150, face = "worried" })
		m.walk(0, s.dur, { 0.3, -2.6 })
		c.look(0.2, -40, 0)
		s.push(m, "MED", 5.6, { yaw = -20, h = 0.2 })
	end)
	shot("s07", 33, 35, "With a megaphone: the mayor whips up a red megaphone at us, low lens (crash)", function(s)
		s.set("dockout", "sunset")
		local m = s.add("Mayor", { pos = { 0.3, -2.6 }, pose = "point", face = "yell", hold = "megaphone" })
		m.talk(0.1, s.dur)
		m.look(0, 0, 6)
		s.push(m, "MCU", 4.2, { yaw = -25, h = -0.8, roll = 5 })
		s.crash(0.08, 0.86)
		s.sfx(0.08, "squeak")
	end)
	shot("s08", 36, 39, "The stone skipped once: out over the sunset lake, the stone skips away from the dock, a ring at each touch", function(s)
		-- P2F2: the narrator's back filled the frame from every lens tried: the lake alone (Part 1's lake glide)
		s.set("dockout", "sunset")
		s.fx("skip", { t = 0.3, glow = true, speed = 12, size = 2.2 })
		lake(s)
		s.sfx(s.w(39) - 0.05, "pop")
	end)
	shot("s09", 40, 40, "Twice: Kid1 close, bouncing with joy, the crowd behind", function(s)
		s.set("dockout", "sunset")
		local k = s.add("Kid1", { pos = { 0, -2.0 }, yaw = -10, face = "joy" })
		local b = s.add("Bea", { pos = { 1.8, -4.4 }, yaw = 5, face = "happy" })
		k.jump(0.02, 0.7)
		k.emote(0.05, "cheer")
		b.clip(0.1, "clap")
		s.push(k, "MCU", 4.4, { yaw = 10, h = 0.2 })
		s.crash(0.03, 0.9)
		s.sfx(0.03, "pop")
	end)
	shot("s10", 41, 43, "Then it stopped: far out on the sunset lake, the stone halts dead and floats, spinning", function(s)
		s.set("dockout", "sunset")
		s.fx("skip", { t = 1.6, glow = true, speed = 14, size = 3, stop = 30 })
		lake(s)
		s.sfx(s.w(43), "slide_down")
	end)
	shot("s11", 44, 50, "Right in the middle of the lake: the crowd's backs at the dock end, everyone frozen, the tiny stone floating far out", function(s)
		s.set("dockout", "sunset")
		s.fx("skip", { t = 9, glow = true, speed = 14, size = 3, stop = 30 })
		local n = s.add("Narr", { pos = { -1.2, -0.6 }, yaw = 10, face = "confused", away = true })
		local g = s.add("Gus", { pos = { 1.6, -1.6 }, yaw = -10, face = "worried", away = true })
		local k = s.add("Kid2", { pos = { -2.8, -3.2 }, yaw = 20, face = "scared", away = true })
		n.look(0.3, 20, 0)
		g.look(0.5, -15, 0)
		s.glide({ 0.1, 5.4, -8.6 }, { 0.1, 5.3, -8.0 }, { 0.2, 2.0, 24.0 }, nil, { fixed = true, fov = 52 })
	end)
	shot("s12", 51, 54, "It just floated there: low over the water, the stone floating and slowly spinning, rings fading round it", function(s)
		s.set("dockout", "sunset")
		s.fx("skip", { t = 9, glow = true, speed = 14, size = 1.2, stop = 12 })
		s.glide({ -1.0, 2.6, 4.5 }, { -0.9, 2.5, 5.5 }, { 0.0, 0.3, 14.0 }, nil, { fixed = true, fov = 40 })
		s.sfx(0.2, "sparkle")
	end)
	shot("s13", 55, 55, "Spinning: the narrator and Gus side by side, heads tilted, baffled", function(s)
		s.set("dock", "sunset")
		local n = s.add("Narr", { pos = { -1.3, 0 }, yaw = -10, face = "confused" })
		local g = s.add("Gus", { pos = { 1.5, -1.4 }, yaw = 10, face = "suspicious" })
		n.look(0, -12, 0)
		g.look(0, 12, 0)
		g.clip(0.05, "scratch")
		s.push({ 0.1, 4.0, -0.6 }, 6.0, 5.6, { yaw = 0, h = 0.2 })
	end)
	shot("s14", 56, 62, "Then it skipped all the way back: the glowing stone skipping back toward the dock, the narrator's shocked face in the foreground", function(s)
		s.set("dockout", "sunset")
		s.fx("skip", { t = 0, glow = true, speed = 13, size = 2.6, back = 32, x = 2 })
		local n = s.add("Narr", { pos = { -1.8, -1 }, yaw = 180, face = "shock" })
		n.act(0.2, "shock", 0.4)
		n.look(0.22, 40, 6)
		s.push(n, "MCU", 4.2, { yaw = 0, h = 2.2, roll = -5 })
		s.sfx(0.3, "tick")
		s.sfx(0.8, "tick", nil, -2)
	end)
	shot("s15", 63, 66, "Right to my feet: low on the planks, the stone skids in and stops at his shoes", function(s)
		s.set("dock", "sunset")
		local n = s.add("Narr", { pos = { 0, -0.6 }, face = "shock" })
		local st = s.prop("stone", { pos = { 0.5, 6.0 }, y = 0.15, yaw = 0, scale = 1.3 })
		st.move(0, { 0.3, 0.9 }, 0.45, 0.15)
		st.turn(0, 720, 0.6)
		n.jump(0.45, 0.4)
		s.glide({ 1.0, 0.9, 4.8 }, { 0.9, 0.9, 4.4 }, { 0.2, 1.0, 0.2 }, nil, { fixed = true, fov = 60 })
		s.sfx(0.45, "thud")
	end)
	shot("s16", 67, 73, "Stuck to it was a soggy page: he picks it up and peels a dripping page off the stone", function(s)
		s.set("dock", "sunset")
		local n = s.add("Narr", { pos = { -0.4, 1.4 }, yaw = 0, face = "confused" })
		local st = s.prop("stone", { pos = { -0.25, 2.7 }, y = 0.1, yaw = 0, scale = 1.2 })
		local tg = s.w(70)
		n.clip(math.max(tg - 0.45, 0), "pickup")
		st.hide(tg)
		n.hold(tg, "page")
		n.face(s.w(72), "gasp")
		s.push(n.chest(), 5.6, 5.0, { side = -1, yaw = 30, h = -0.3 })
		s.sfx(s.w(72), "splat")
	end)
	shot("s17", 74, 83, "Old Gus grabbed it so fast he dropped his hat: Gus lunges in and snatches the page out of his hand", function(s)
		s.set("dockout", "sunset")
		local n = s.add("Narr", { pos = { -0.6, -1.6 }, yaw = -115, pose = "give", face = "confused", hold = "page" })
		local g = s.add("Gus", { pos = { 1.6, 0.4 }, yaw = 200, face = "shock" })
		n.look(0, -35, 4)
		g.move(s.w(76) - 0.2, { 1.0, -0.6 }, 0.25)
		n.hold(s.w(77), nil)
		g.hold(s.w(77), "page")
		g.pose(s.w(77), "hold")
		n.face(s.w(78), "shock")
		n.act(s.w(78), "recoil", 0.3)
		g.jump(s.w(81), 0.3)
		s.glide({ 0.0, 4.8, -8.8 }, { 0.0, 4.75, -8.2 }, { 0.3, 3.6, 0.0 }, nil, { fixed = true, fov = 52 })
		s.sfx(s.w(77), "whoosh")
		s.crash(s.w(77), 0.9)
	end)
	shot("s18", 84, 88, "This is from our logbook: close on Gus at dusk, holding the page up beside his face, eyes wide", function(s)
		s.set("dock", "sunset")
		local g = s.add("Gus", { pose = "hold", face = "shock", hold = "page" })
		g.talk(0.05, s.dur - 0.1)
		g.look(0.05, 10, -10)
		g.face(0.6, "sad")
		s.push(g, "MCU", 4.2, { yaw = 20, h = 0.3 })
	end)
	shot("s19", 89, 94, "Forty years ago, he and Wyn: young Gus and Wyn on the beach, grinning, a notebook between them", function(s)
		s.set("beach", "flash")
		local b = s.add("YWyn", { pos = { -1.4, 2.6 }, yaw = -30, face = "laugh", hold = "page" })
		local a = s.add("YGus", { pos = { 1.2, 0.6 }, yaw = 50, face = "grin" })
		b.clip(0, "talk")
		b.talk(0, s.dur)
		b.look(0.05, -25, 0)
		a.emote(0, "laugh")
		a.nod(0.15)
		s.glide({ -0.5, 4.0, 8.6 }, { -0.5, 3.9, 8.0 }, { 0, 3.6, 1.3 }, nil, { fov = 56 })
		s.sfx(0.05, "whoosh")
	end)
	shot("s20", 95, 101, "wrote down every throw they ever made: Wyn throws in the background, young Gus scribbling in the logbook in front", function(s)
		s.set("dockout", "flash")
		s.fx("skip", { t = 0.5, speed = 13, size = 1.5, x = 1.5 })
		local w = s.add("YWyn", { pos = { 1.4, 1.2 }, yaw = -60, pose = "wind", face = "determined", hold = "stone" })
		local g = s.add("YGus", { pos = { -1.6, -1.6 }, yaw = 140, pose = "hold", face = "happy", hold = "page" })
		w.clip(0.05, "throw", { speed = 1.1 })
		w.hold(0.45, nil)
		g.look(0, 0, -14)
		g.clip(0.6, "examine", { speed = 1.6 })
		g.nod(1.2)
		s.glide({ -3.6, 5.2, -9.4 }, { -3.4, 5.0, -8.8 }, { 0.0, 3.0, 0.0 }, nil, { fixed = true, fov = 56 })
	end)
	shot("s21", 102, 110, "The night Wyn vanished, the logbook vanished with him: young Wyn runs down the dock at night clutching the logbook", function(s)
		s.set("dock", "night")
		local w = s.add("YWyn", { pos = { 0, -2.4 }, face = "determined", hold = "page" })
		w.run(0, s.dur * 0.85, { 0.4, 3.6 })
		w.face(s.dur * 0.6, "worried")
		s.glide({ 1.4, 2.0, 10.0 }, { 1.3, 2.0, 9.2 }, { 0.2, 2.8, 1.0 }, nil, { fixed = true, fov = 58 })
		s.sfx(0.1, "riser", { length = 1.2 })
	end)
	shot("s22", 111, 116, "The page was dated that night: PROP TO LENS: Gus holds the page out at us, the date line big, his face behind", function(s)
		s.set("dock", "sunset")
		local g = s.add("Gus", { pose = "give", face = "sad" })
		g.look(0.2, 15, -12)
		g.look(0.9, 0, 0)
		s.prop("page", { pos = { 0.8, 1.8 }, y = 2.8, yaw = 26, scale = 0.95 })
		s.glide({ -0.62, 4.2, 4.85 }, { -0.6, 4.2, 4.62 }, { 0.8, 3.2, 0.4 }, nil, { fixed = true, fov = 68 })
	end)
	shot("s23", 117, 121, "One line at the bottom: over Gus's shoulder the narrator leans in to read it", function(s)
		s.set("dock", "sunset")
		local n = s.add("Narr", { pos = { 0, 1.2 }, yaw = 0, face = "suspicious" })
		local g = s.add("Gus", { pos = { 0, -2.2 }, yaw = 180, pose = "hold", face = "sad", hold = "page", away = true })
		n.look(0, 0, -12)
		n.move(0.2, { 0, 0.8 }, 0.6)
		ots(s, 1.2, -2.2, 1)
	end)
	shot("s24", 122, 123, "INSERT: Thirty-eight skips: the page's last line big in frame (crash)", function(s)
		s.set("dock", "sunset")
		local g = s.add("Gus", { pos = { -0.6, 1.6 }, yaw = -20, pose = "give", face = "shock" })
		s.prop("page", { pos = { 1.41, 2.73 }, y = 2.9, yaw = 41, scale = 1.1 })
		g.look(0, 0, -10)
		s.glide({ 3.0, 4.0, 4.13 }, { 2.79, 3.88, 3.95 }, { 0.8, 3.4, 2.4 }, nil, { fov = 66, fixed = true })
		s.crash(0.05, 0.85)
		s.sfx(0.05, "impact")
	end)
	shot("s24b", 124, 127, "The same as mine: close on the narrator, it lands on him, 38 was HIS number too (Part 1)", function(s)
		s.set("dock", "sunset")
		local n = s.add("Narr", { pos = { 0, 0 }, yaw = 10, face = "shock" })
		local g = s.add("Gus", { pos = { 2.4, -2.6 }, yaw = -25, face = "worried", hold = "page" })
		n.look(0, -10, -6)
		n.look(s.w(127), 0, 0)
		n.face(s.w(127), "gasp")
		n.act(s.w(127), "shock", 0.5)
		s.push(n, "MCU", 4.4, { yaw = -15, h = 0.2 })
		s.crash(s.w(127), 0.9)
		s.sfx(s.w(127), "boom")
	end)
	shot("s24c", 128, 130, "And under it: the page again, the lens drops to the bottom line", function(s)
		s.set("dock", "sunset")
		local g = s.add("Gus", { pos = { -0.6, 1.6 }, yaw = -20, pose = "give", face = "shock" })
		s.prop("page", { pos = { 1.41, 2.73 }, y = 2.9, yaw = 41, scale = 1.1 })
		g.look(0, 0, -10)
		s.glide({ 2.79, 4.1, 3.95 }, { 2.79, 3.7, 3.95 }, { 0.8, 3.6, 2.4 }, { 0.8, 3.1, 2.4 }, { fov = 60, fixed = true })
		s.sfx(0.05, "slide_down", nil, -3)
	end)
	shot("s25", 131, 133, "It's still going: the narrator and Gus snap their heads to each other, then out at the lake", function(s)
		s.set("dock", "sunset")
		local n = s.add("Narr", { pos = { -1.3, 0 }, yaw = 20, face = "shock" })
		local g = s.add("Gus", { pos = { 1.5, -1.4 }, yaw = -20, face = "shock", hold = "page" })
		n.look(0.05, -40, 0)
		g.look(0.05, 40, 0)
		n.look(0.6, 0, 0)
		g.look(0.6, 0, 0)
		n.face(0.6, "scared")
		s.push({ 0.1, 4.0, -0.6 }, 6.0, 5.4, { yaw = 0, h = 0.2 })
		s.sfx(0.6, "tick")
	end)
	shot("s25b", 134, 140, "Forty years, and Wyn's stone never stopped: a glowing stone skipping on and on out over the sunset lake, out of sight", function(s)
		s.set("dockout", "sunset")
		s.fx("skip", { t = 0, glow = true, speed = 16, size = 2.4 })
		lake(s)
		s.sfx(0.1, "tick")
		s.sfx(s.w(140), "tick", nil, 2)
	end)
	shot("s26", 141, 146, "The mayor tore it in half: the mayor snatches the page and rips it, Gus reaching out behind", function(s)
		s.set("dockout", "sunset")
		local m = s.add("Mayor", { pos = { -0.4, -1.4 }, yaw = 160, pose = "hold", face = "angry", hold = "page" })
		local g = s.add("Gus", { pos = { 2.0, -3.6 }, yaw = 150, face = "worried" })
		local tear = s.w(143)
		m.hold(tear, "halfR")
		local hl = s.prop("halfL", { pos = { -1.8, 0.2 }, y = 3.2, yaw = 200, scale = 1.4 })
		hl.hide(0)
		hl.show(tear)
		hl.move(tear, { -1.9, 0.0 }, 0.25, 3.1)
		m.act(tear, "recoil", 0.3)
		g.face(tear, "shock")
		g.act(tear + 0.05, "reach", 0.5)
		s.push(m, "MED", 5.6, { yaw = 25, h = 0.4 })
		s.sfx(tear, "zip")
		s.crash(tear, 0.9)
	end)
	shot("s27", 147, 150, "No skipping. No pages: the mayor yells through the megaphone, low hero angle, crash on each line", function(s)
		s.set("dockout", "sunset")
		local m = s.add("Mayor", { pos = { 0.3, -2.6 }, pose = "point", face = "yell", hold = "megaphone" })
		m.talk(0, s.dur)
		m.look(0, 0, 6)
		s.push(m, "MCU", 4.0, { yaw = 25, h = -0.9, roll = -5 })
		s.crash(0.02, 0.88)
		s.crash(s.w(149), 0.88)
		s.shake(0.05, 0.02, 0.2)
		s.sfx(0.02, "squeak")
		s.sfx(s.w(149), "squeak", nil, -2)
	end)
	shot("s28", 151, 152, "Go home: the crowd scatters back up the dock toward us, Kid1 running past the lens", function(s)
		-- P2F2: they stood past the dock end (dock set: the planks end ~3 behind the origin) and FEET dropped them in
		-- the lake: all on the planks now, running toward the shore-side lens
		s.set("dock", "sunset")
		local k = s.add("Kid1", { pos = { -1.4, -1.2 }, face = "scared" })
		local b = s.add("Bea", { pos = { 1.5, -2.4 }, face = "worried" })
		local c = s.add("C2", { pos = { -0.2, -2.8 }, face = "oops" })
		k.run(0, s.dur, { -1.8, 3.6 })
		b.walk(0, s.dur, { 1.7, 0.6 })
		c.walk(0, s.dur, { -0.1, 0.2 })
		s.glide({ 0.6, 4.2, 9.4 }, { 0.6, 4.1, 8.8 }, { 0.0, 3.0, -1.0 }, nil, { fixed = true, fov = 58 })
	end)
	shot("s29", 153, 159, "Then he slipped on the wet planks: the mayor stomps toward us down the dock, his feet fly up", function(s)
		-- P2F1: side-on low lens = a black silhouette against the sunset: now he walks toward a 3/4 lens, lit side on
		s.set("dock", "sunset")
		local m = s.add("Mayor", { pos = { -0.6, -2.4 }, face = "angry", hold = "megaphone" })
		local slip = s.w(155)
		m.walk(0, slip, { -0.2, 0.4 })
		m.face(slip, "shock")
		m.jump(slip, 1.0)
		m.act(slip, "shock", 0.6)
		m.hold(slip + 0.1, nil)
		-- P2F3: it flew up past the lens side and covered his face: now it leaves from his hand side, up and BACK
		local mg = s.prop("megaphone", { pos = { 1.0, -0.4 }, y = 4.0, yaw = 30, scale = 1 })
		mg.hide(0)
		mg.show(slip + 0.1)
		mg.move(slip + 0.1, { 2.6, -3.0 }, 0.5, 6.5)
		mg.turn(slip + 0.1, 400, 0.6)
		s.push(m, "MED", 6.0, { yaw = 30, h = 0.4 })
		s.sfx(slip, "slide_up")
	end)
	shot("s30", 160, 164, "and fell in the lake: a big splash off the dock side, Kid1 and Bea burst out laughing at it", function(s)
		-- P2F1: lens on the shore side looking out = backs/silhouettes. Lens out over the water looking back at the dock;
		-- the splash in the foreground water at the dock's side, the two laughing on the planks behind it
		s.set("dock", "sunset")
		local k = s.add("Kid1", { pos = { -1.4, 0.4 }, yaw = -20, face = "laugh" })
		local b = s.add("Bea", { pos = { 1.6, -1.6 }, yaw = -30, face = "laugh" })
		s.poof(0.15, { -5.6, 2.0 })
		k.emote(0.3, "laugh")
		b.emote(0.35, "laugh")
		k.jump(0.4, 0.5)
		s.push({ 0.0, 3.2, -0.4 }, 7.0, 6.4, { yaw = 20, h = 0.6 })
		s.sfx(0.15, "splat", nil, 3)
	end)
	shot("s31", 165, 170, "That night, the ticking was back: the narrator in bed at night jolts awake, looking round", function(s)
		s.set("bedroom", "night")
		local n = s.add("Narr", { pose = "slump", face = "sleepy" })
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
	shot("s32", 171, 171, "PUNCH: Louder. (crash on his face)", function(s)
		s.set("bedroom", "night")
		local n = s.add("Narr", { face = "scared" })
		s.push(n, "MCU", 4.4, { yaw = -10, roll = -6 })
		s.crash(0.05, 0.82)
		s.shake(0.05, 0.05, 0.3)
		s.sfx(0.02, "tock")
	end)
	shot("s33", 172, 177, "I taped the page back together: at his desk lamp, both halves pressed together, held out at us", function(s)
		s.set("bedroom", "night")
		local n = s.add("Narr", { pose = "give", face = "determined" })
		s.prop("halfL", { pos = { 0.4, 1.8 }, y = 2.8, yaw = 26, scale = 0.95 })
		s.prop("halfR", { pos = { 1.1, 1.5 }, y = 2.8, yaw = 26, scale = 0.95 })
		n.look(0.2, 15, -12)
		n.face(0.8, "happy")
		s.glide({ -0.62, 4.2, 4.85 }, { -0.6, 4.2, 4.5 }, { 0.8, 3.2, 0.4 }, nil, { fixed = true, fov = 68 })
		s.sfx(0.7, "zip")
	end)
	shot("s34", 178, 183, "On the back was a map: PROP TO LENS: he turns the taped page round, the map side to us, and gasps", function(s)
		-- P2F1: the held map hung upside down (the grip turns with the arm): a free prop held out to the lens, as s01
		s.set("bedroom", "night")
		local n = s.add("Narr", { pose = "give", face = "confused" })
		local pg = s.prop("page", { pos = { 0.9, 1.9 }, y = 3.0, yaw = 22, scale = 0.8 })
		local mp = s.prop("map", { pos = { 0.9, 1.9 }, y = 3.0, yaw = 22, scale = 0.8 })
		local flip = s.w(181)
		mp.hide(0)
		pg.turn(flip - 0.2, 112, 0.2)
		pg.hide(flip)
		mp.show(flip)
		n.look(0.2, 15, -12)
		n.face(s.w(183), "gasp")
		n.look(s.w(183), 0, 0)
		s.glide({ -0.9, 4.0, 5.2 }, { -0.8, 4.0, 4.8 }, { 0.8, 3.3, 0.4 }, nil, { fixed = true, fov = 64 })
		s.sfx(flip, "whoosh", nil, -4)
		s.sfx(s.w(183), "sparkle")
	end)
	shot("s35", 184, 197, "Our lake. The river. Then a line running off the edge: INSERT: the map fills the frame, the lens sliding up it", function(s)
		-- P2F3: 40% of the frame from s34's line. Now the map alone, big and square on to a straight-on lens, and the lens
		-- slides from the Pond at the bottom to the line running off the top edge
		s.set("bedroom", "night")
		s.prop("map", { pos = { 0, 0 }, y = 3.0, yaw = 0, scale = 1.6 })
		s.glide({ 0, 2.35, 2.2 }, { 0, 3.65, 2.2 }, { 0, 2.35, 0 }, { 0, 3.65, 0 }, { fixed = true, fov = 50 })
		s.sfx(s.w(185), "pop", nil, -6)
		s.sfx(s.w(187), "pop", nil, -6)
	end)
	shot("s36", 198, 205, "Seven circles on it. One was crossed out: the narrator scratches his head, puzzled, the map in his other hand", function(s)
		s.set("bedroom", "night")
		local n = s.add("Narr", { pose = "hold", face = "confused" })
		n.look(0, 10, -12)
		n.clip(0.2, "scratch")
		n.face(s.w(204), "suspicious")
		s.push(n, "MCU", 4.4, { yaw = -25, h = 0.4 })
	end)
	shot("s37", 206, 206, "PUNCH: Ours. (crash on his face)", function(s)
		s.set("bedroom", "night")
		local n = s.add("Narr", { face = "shock" })
		s.push(n, "MCU", 4.0, { yaw = 15, roll = 6 })
		s.crash(0.03, 0.82)
		s.sfx(0.03, "impact")
	end)
	shot("s38", 207, 213, "At midnight, Gus knocked on my window: the narrator spins round in his dark room at the knock", function(s)
		s.set("bedroom", "night")
		local n = s.add("Narr", { yaw = 30, face = "scared" })
		local kn = s.w(210)
		n.turn(kn + 0.05, -40)
		n.jump(kn, 0.4)
		n.face(kn, "shock")
		s.push(n, "MED", 5.4, { yaw = -30, h = 0.6 })
		s.sfx(kn, "bonk")
		s.sfx(kn + 0.22, "bonk", nil, -2)
	end)
	shot("s39", 214, 219, "He had his old throwing bag: Gus outside in the dark street with a lantern, the bag over his shoulder", function(s)
		s.set("street", "night")
		local g = s.add("Gus", { pos = { 0, 0 }, pose = "hold", face = "determined", hold = "lantern" })
		s.prop("bag", { pos = { -1.25, 0.4 }, y = 2.6, yaw = 0, scale = 1 })
		g.look(0, 0, 8)
		g.nod(0.6)
		s.push(g, "MED", 5.4, { yaw = 25, h = 0.2 })
	end)
	shot("s40", 220, 226, "If you're going, you're not going alone: close on Gus, lantern-lit, talking straight at us", function(s)
		s.set("street", "night")
		local g = s.add("Gus", { pose = "hold", face = "determined", hold = "lantern" })
		g.talk(0.05, s.dur - 0.1)
		g.nod(s.w(224))
		g.face(s.w(226), "happy")
		s.push(g, "MCU", 4.0, { yaw = 15, h = 0.2 })
	end)
	shot("s41", 227, 230, "Then I noticed something: the narrator at the window, eyes narrowing", function(s)
		s.set("bedroom", "night")
		local n = s.add("Narr", { face = "suspicious" })
		n.look(0.2, 0, -14)
		s.push(n, "MCU", 4.4, { yaw = -20, h = 0.6 })
		s.sfx(0.1, "riser", { length = 1.0 })
	end)
	shot("s42", 231, 240, "two stones in his bag, one for him: Gus holds a plain stone out to us on his palm", function(s)
		-- P2F1 PROP: Part 1 s62's filmed numbers exactly (the stone on the give hand, lens nearer and narrower)
		s.set("street", "night")
		local g = s.add("Gus", { pose = "give", face = "determined" })
		s.prop("stone", { pos = { 1.5, 1.42 }, y = 2.7, yaw = 90, scale = 1.25 })
		g.look(0.3, 15, -10)
		g.look(1.0, 0, 0)
		s.glide({ 1.0, 3.8, 5.8 }, { 0.9, 3.8, 4.9 }, { 0.85, 4.2, 0.6 }, nil, { fixed = true, fov = 56 })
		s.sfx(0.2, "pop")
	end)
	shot("s43", 241, 246, "And one with the letters W.M.: Gus lifts the second stone, W.M. glowing on it, close (crash)", function(s)
		-- P2F1: the insert lens sat on top of the stone. Same set-up as s42 with the W.M. stone (its letters are a
		-- billboard now, so they always read), pushed in on "W.M."
		s.set("street", "night")
		local g = s.add("Gus", { pose = "give", face = "sad" })
		s.prop("wmstone", { pos = { 1.5, 1.42 }, y = 2.75, yaw = 90, scale = 1.1 })
		g.look(0, 15, -10)
		s.glide({ 0.4, 3.8, 4.6 }, { 0.8, 3.5, 3.6 }, { 1.5, 3.0, 1.42 }, nil, { fixed = true, fov = 54 })
		s.crash(s.w(245), 0.85)
		s.sfx(s.w(245), "boom")
	end)
	shot("s44", 247, 252, "So tomorrow, we follow the river: dawn, the narrator and Gus walk off down the street side by side, bag and stone", function(s)
		s.set("street", "morning")
		local n = s.add("Narr", { pos = { -1.3, 1.0 }, yaw = "back", face = "determined", hold = "stone", away = true })
		local g = s.add("Gus", { pos = { 1.4, 1.0 }, yaw = "back", face = "determined", hold = "lantern", away = true })
		n.walk(0, s.dur, { -1.3, -3.6 })
		g.walk(0, s.dur, { 1.4, -3.6 })
		n.look(0.6, 30, 0)
		s.glide({ 0.0, 4.6, 7.4 }, { 0.0, 4.4, 6.6 }, { 0.0, 3.0, -2.0 }, nil, { fov = 58 })
	end)
	shot("s45", 253, nil, "END: Should I bring the mayor? The mayor sits on the dock edge dripping wet, glaring at us (top third clear for the card)", function(s)
		-- P2F1: chest-up, the sit never read. Full figure, seated on a bench prop at the dock end, lens back and low
		s.set("dock", "morning")
		s.prop("bench", { pos = { 0, -0.2 }, yaw = 0 })
		local m = s.add("Mayor", { pos = { 0, 0 }, pose = "cross", face = "angry" })
		m.anim(-1, "sit", { drop = 0.5 })
		m.look(0.2, 0, 6)
		m.face(1.0, "embarrassed")
		m.shakeHead(1.2)
		m.face(1.6, "angry")
		s.glide({ 0.6, 3.0, 8.6 }, { 0.55, 3.0, 7.8 }, { 0.0, 2.2, 0.0 }, nil, { fixed = true, fov = 56 })
		s.sfx(0.6, "pop", nil, -8)
		s.sfx(s.dur - 0.3, "button")
	end)
	K.tail(1.8)
end
