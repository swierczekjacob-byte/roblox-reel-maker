-- export.luau (lune): record a part file in the cloud, run the code checks, and write the timeline files the
-- cloud tools read (maker/): parts/<part>.shots.json = [{id, s, e, note}],
-- parts/<part>.cues.json = [{t, kind, params, gain_db, seed}] (seconds of the final timeline).
-- Usage (repo root): lune run kit/export.luau <game> <part>   e.g. lune run kit/export.luau skip-a-rock part1
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")

local game = process.args[1] or "skip-a-rock"
local part = process.args[2] or "part1"
local dir = "kit/"
local gdir = "games/" .. game .. "/"
local function load(path: string): any
	local src = fs.readFile(path)
	local luau = require("@lune/luau")
	return luau.load(src, { debugName = path })()
end
local ReelRec = load(dir .. "ReelRec.lua")
local partFn = load(gdir .. "parts/" .. part .. ".lua")
local wpath = gdir .. "parts/" .. part .. ".words.json"
local wj = fs.isFile(wpath) and serde.decode("json", fs.readFile(wpath)) or nil
local words = wj and (wj.words or wj) or nil
local warnings = 0
local REC = ReelRec.build(partFn, words, {
	warn = function(...)
		warnings += 1
		print("WARN", ...)
	end,
	poses = {}, faces = {},
})
local shots, cues = ReelRec.exports(REC)
-- extra checks: shot lengths, face/pose names, actor counts
local POSES = { rest = 1, wave = 1, point = 1, point_l = 1, cheer = 1, shock = 1, hands_head = 1, facepalm = 1, shrug = 1,
	cross = 1, think = 1, fists = 1, reach = 1, recoil = 1, slump = 1, hold = 1, phone = 1, give = 1, sit = 1,
	wind = 1, release = 1, fish = 1, crouch = 1, lantern = 1 }
local FACES = {}
for _, f in ipairs({ "neutral", "happy", "grin", "laugh", "joy", "shock", "gasp", "scared", "worried", "sad", "cry", "angry",
	"yell", "smug", "sly", "wink", "determined", "oops", "embarrassed", "love", "sleepy", "bored", "confused", "suspicious",
	"proud", "dizzy", "lookup", "talk" }) do
	FACES[f] = 1
end
local lens = {}
for _, s in ipairs(REC.shots) do
	table.insert(lens, s.dur)
	for _, A in ipairs(s.actors) do
		if not REC.cast[A.key] then
			warnings += 1
			print("WARN", s.id, "actor not in cast:", A.key)
		end
		for _, k in ipairs(A.poses) do
			if not POSES[k.v] then
				warnings += 1
				print("WARN", s.id, A.key, "unknown pose", k.v)
			end
		end
		local CLIPN = { talk = 1, throw = 1, pickup = 1, examine = 1, cry = 1, scratch = 1, beckon = 1, lookaround = 1,
			jab = 1, pump = 1, clap = 1, tsk = 1, slap_l = 1, creep = 1,
			ponder = 1, listen = 1, peer = 1 }
		for _, k in ipairs(A.clips or {}) do
			if k.v and not CLIPN[k.v] then
				warnings += 1
				print("WARN", s.id, A.key, "unknown clip", k.v)
			end
		end
		for _, k in ipairs(A.faces) do
			if not FACES[k.v] then
				warnings += 1
				print("WARN", s.id, A.key, "unknown face", k.v)
			end
		end
	end
	if not s.camMove then
		warnings += 1
		print("WARN", s.id, "no camera")
	end
end
table.sort(lens)
local total = REC.shots[#REC.shots].t1
print(string.format("%s: %d shots, %.2f s, %d words, median shot %.2f s, shortest %.2f s, %d cues, %d warnings",
	part, #REC.shots, total, #REC.words, lens[math.ceil(#lens / 2)], lens[1], #cues, warnings))
fs.writeFile(gdir .. "parts/" .. part .. ".shots.json", serde.encode("json", shots, true))
fs.writeFile(gdir .. "parts/" .. part .. ".cues.json", serde.encode("json", cues, true))
