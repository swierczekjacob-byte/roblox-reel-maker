
-- ============================================================ poses (R6 joint angles in radians)
-- x = raise forward / chin up, y = turn, z = out from the body (right side); R6MAP turns them into each joint's C0.
-- 18 poses. A pose holds until the next one; act() is a pose that goes back to what was held before.
local POSES = {
	"rest", "wave", "point", "point_l", "cheer", "shock", "hands_head", "facepalm", "shrug", "cross", "think", "fists",
	"reach", "recoil", "slump", "hold", "phone", "give", "sit", "lantern",
}
local P: { [string]: { [string]: { number } } } = {
	rest = { RightShoulder = { 0.05, 0, -0.1 }, LeftShoulder = { 0.05, 0, 0.1 } }, -- a little in: R6 arms read flared on camera (lane run R)
	wave = { RightShoulder = { 2.7, 0, 0.4 }, LeftShoulder = { 0.05, 0, -0.03 }, Neck = { 0.1, 0, 0 } },
	point = { RightShoulder = { 1.55, 0, 0.1 }, LeftShoulder = { 0.05, 0, -0.03 } },
	point_l = { LeftShoulder = { 1.55, 0, -0.1 }, RightShoulder = { 0.05, 0, 0.03 } },
	cheer = { RightShoulder = { 2.8, 0, 0.45 }, LeftShoulder = { 2.8, 0, -0.45 }, Neck = { 0.25, 0, 0 } },
	shock = { RightShoulder = { 0.9, 0, 0.85 }, LeftShoulder = { 0.9, 0, -0.85 }, Neck = { 0.12, 0, 0 }, Waist = { 0.12, 0, 0 } },
	hands_head = { RightShoulder = { 2.95, 0, 0.75 }, LeftShoulder = { 2.95, 0, -0.75 }, Neck = { -0.05, 0, 0 } },
	facepalm = { RightShoulder = { 2.35, 0, -0.5 }, LeftShoulder = { 0.05, 0, -0.03 }, Neck = { -0.3, 0, 0 } },
	shrug = { RightShoulder = { 0.45, 0, 1.0 }, LeftShoulder = { 0.45, 0, -1.0 }, Neck = { 0.05, 0, 0.15 } },
	cross = { RightShoulder = { 1.25, 0, -0.65 }, LeftShoulder = { 1.15, 0, 0.65 }, Neck = { 0.08, 0, 0 } },
	think = { RightShoulder = { 2.15, 0, -0.45 }, LeftShoulder = { 0.6, 0, 0.55 }, Neck = { 0.18, 0, 0.12 } },
	fists = { RightShoulder = { 1.3, 0, 0.2 }, LeftShoulder = { 1.3, 0, -0.2 }, Waist = { -0.08, 0, 0 } },
	reach = { RightShoulder = { 1.7, 0, 0 }, LeftShoulder = { 0.35, 0, 0 }, Waist = { -0.15, 0, 0 }, Neck = { 0.1, 0, 0 } },
	recoil = { RightShoulder = { 1.2, 0, 0.5 }, LeftShoulder = { 1.2, 0, -0.5 }, Waist = { 0.2, 0, 0 }, Neck = { -0.1, 0, 0 } },
	slump = { RightShoulder = { -0.05, 0, 0 }, LeftShoulder = { -0.05, 0, 0 }, Neck = { -0.45, 0, 0 }, Waist = { -0.18, 0, 0 } },
	hold = { RightShoulder = { 0.6, 0, -0.1 }, LeftShoulder = { 0.12, 0, 0 }, Neck = { -0.35, 0, 0 } },
	phone = { RightShoulder = { 1.9, 0, -0.35 }, LeftShoulder = { 0.1, 0, 0 }, Neck = { -0.4, 0, 0 } },
	lantern = { RightShoulder = { 0.55, 0, 0.12 }, LeftShoulder = { 0.05, 0, -0.03 } }, -- a lamp held out at the side, head up
	give = { RightShoulder = { 1.05, 0, -0.15 }, LeftShoulder = { 1.05, 0, 0.15 }, Neck = { -0.1, 0, 0 } },
	sit = { RightHip = { 1.57, 0, 0 }, LeftHip = { 1.57, 0, 0 }, RightShoulder = { 0.3, 0, 0 }, LeftShoulder = { 0.3, 0, 0 } },
	-- throw parts (Skip a Rock): wind up and release
	wind = { RightShoulder = { -0.5, 0, 0.85 }, LeftShoulder = { 1.0, 0, 0 }, Waist = { 0, 0.45, 0 }, RightHip = { 0.3, 0, 0 }, LeftHip = { -0.2, 0, 0 } },
	release = { RightShoulder = { 1.6, -0.4, 0 }, LeftShoulder = { -0.4, 0, 0 }, Waist = { -0.25, -0.6, 0 }, LeftHip = { 0.5, 0, 0 }, RightHip = { -0.3, 0, 0 } },
	fish = { RightShoulder = { 0.7, 0, -0.15 }, LeftShoulder = { 0.7, 0, 0.15 }, Neck = { -0.1, 0, 0 } },
	crouch = { RightHip = { 1.4, 0, 0 }, LeftHip = { 1.4, 0, 0 }, RightShoulder = { 0.5, 0, 0 }, LeftShoulder = { 0.3, 0, 0 }, Neck = { -0.35, 0, 0 } },
}
local DROP = { sit = 1.0, crouch = 1.0 } -- crouch 1.4 sank legs into the sand (gate review s56) -- poses that lower the body (studs); sit = on a 1-stud seat
