-- ReelShots  (ModuleScript)  -- games/skip-a-rock/parts: the CAST SHEET. Every pose and every face once, on our cast,
-- for the clip check (spec: each pose/face checked once on the cast sheet). Film it with Mode = "stills".
-- Needs no ReelWords: it makes its own one-word-per-second list.
return function(K: any)
	K.name("castsheet")
	K.look("day")
	K.cast({ Narr = "Narrator", Gus = "Gus", YWyn = "YoungWyn", Mayor = "Mayor", Bea = "Bea", Kid2 = "Kid2" })
	K.hideNpcs({ "Gus", "Puddle", "Bea", "Finn" })
	local POSES = { "rest", "wave", "point", "point_l", "cheer", "shock", "hands_head", "facepalm", "shrug", "cross",
		"think", "fists", "reach", "recoil", "slump", "hold", "phone", "give", "sit", "wind", "release", "fish", "crouch", "lantern" }
	local FACES = { "neutral", "happy", "grin", "laugh", "joy", "shock", "gasp", "scared", "worried", "sad", "cry", "angry",
		"yell", "smug", "sly", "wink", "determined", "oops", "embarrassed", "love", "sleepy", "bored", "confused", "suspicious",
		"proud", "dizzy", "lookup", "talk" }
	local words = {}
	local n = math.max(#POSES, math.ceil(#FACES / 2)) + 1
	for i = 1, n do
		table.insert(words, { w = "w" .. i, s = (i - 1) * 1.0, e = (i - 1) * 1.0 + 0.8 })
	end
	K.words(words)
	local cast = { "Narr", "Gus", "YWyn", "Mayor", "Bea", "Kid2" }
	for i = 1, n - 1 do
		local pose = POSES[(i - 1) % #POSES + 1]
		local f1 = FACES[((i - 1) * 2) % #FACES + 1]
		local f2 = FACES[((i - 1) * 2 + 1) % #FACES + 1]
		local a = cast[(i - 1) % #cast + 1]
		local b = cast[i % #cast + 1]
		K.shot(string.format("c%02d_%s", i, pose), i - 1, i - 1, pose .. " / " .. f1 .. " + " .. f2, function(s)
			s.set("plaza")
			local A = s.add(a, { pos = { -3.0, 0 }, yaw = 12, pose = pose, face = f1, hold = (pose == "hold" or pose == "phone") and (pose == "phone" and "phone" or "stone") or nil })
			local B = s.add(b, { pos = { 3.0, 0 }, yaw = -12, pose = pose, face = f2 })
			s.track(A, B, 13)
		end)
	end
	K.tail(1.0)
end
