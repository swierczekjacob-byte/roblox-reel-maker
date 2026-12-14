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
