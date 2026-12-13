local JOINT_BY_PART = {
	Head = "Neck", UpperTorso = "Waist", LowerTorso = "Root",
	RightUpperArm = "RightShoulder", LeftUpperArm = "LeftShoulder", RightLowerArm = "RightElbow", LeftLowerArm = "LeftElbow",
	RightHand = "RightWrist", LeftHand = "LeftWrist", RightUpperLeg = "RightHip", LeftUpperLeg = "LeftHip",
	RightLowerLeg = "RightKnee", LeftLowerLeg = "LeftKnee",
	-- R6 (the top story reels' rig: one block per limb, no elbows/knees)
	Torso = "Waist", ["Right Arm"] = "RightShoulder", ["Left Arm"] = "LeftShoulder", ["Right Leg"] = "RightHip", ["Left Leg"] = "LeftHip",
}
-- R6 Motor6D C0 frames are turned, so the R15-style values (x = raise forward / chin up, y = turn, z = out from the
-- body for the right side) are remapped per joint (worked out from the R6 C0 matrices)
local R6MAP = {
	-- z sign (Dec 13 fix): about the joint's X axis (forward for the right arm, backward for the left), a positive
	-- angle swings the hanging arm toward the torso, so "out" is -z on the right and +z on the left (lane run R2: the
	-- old map turned every "out" in and every "in" out, so rest arms flared)
	RightShoulder = function(x: number, y: number, z: number): CFrame
		return CFrame.Angles(-z, y, x)
	end,
	LeftShoulder = function(x: number, y: number, z: number): CFrame
		return CFrame.Angles(z, y, -x)
	end,
	RightHip = function(x: number, y: number, z: number): CFrame
		return CFrame.Angles(-z, y, x)
	end,
	LeftHip = function(x: number, y: number, z: number): CFrame
		return CFrame.Angles(z, y, -x)
	end,
	Neck = function(x: number, y: number, z: number): CFrame
		return CFrame.Angles(-x, z, y)
	end,
	Waist = function(x: number, y: number, z: number): CFrame -- RootJoint turns the whole body: half strength
		return CFrame.Angles(-x * 0.5, z * 0.5, y * 0.5)
	end,
}
local jointLogged: { [Model]: boolean } = {}
local function rigJoints(rig: Model): { [string]: any }
	local hum0 = rig:FindFirstChildOfClass("Humanoid")
	local isR6 = hum0 ~= nil and hum0.RigType == Enum.HumanoidRigType.R6
	local out = {}
	local seen = {}
	for _, d in ipairs(rig:GetDescendants()) do
		if d:IsA("Motor6D") then
			local p1 = d.Part1
			local name = (p1 and JOINT_BY_PART[p1.Name]) or d.Name
			out[name] = { kind = "m", inst = d, c0 = d.C0, r6 = isR6 }
			table.insert(seen, "M:" .. d.Name .. ">" .. (p1 and p1.Name or "?"))
		elseif d:IsA("AnimationConstraint") then
			local a0 = d.Attachment0
			local a1 = d.Attachment1
			local p1 = a1 and a1.Parent
			local name = (p1 and JOINT_BY_PART[p1.Name]) or d.Name
			if a0 and not out[name] then
				out[name] = { kind = "a", inst = a0, c0 = a0.CFrame }
			end
			table.insert(seen, "A:" .. d.Name .. ">" .. (p1 and p1.Name or "?"))
		end
	end
	for name, j in pairs(out) do
		j.name = name
	end
	if not jointLogged[rig] then
		jointLogged[rig] = true
		log("joints", rig.Name, #seen, table.concat(seen, " "))
	end
	return out
end
local function setJoint(j: any, x: number, y: number, z: number)
	if j.kind == "a" then
		j.inst.CFrame = j.c0 * CFrame.Angles(x, y, z)
	elseif j.r6 and R6MAP[j.name] then
		j.inst.C0 = j.c0 * R6MAP[j.name](x, y, z)
	else
		j.inst.C0 = j.c0 * CFrame.Angles(x, y, z)
	end
end
