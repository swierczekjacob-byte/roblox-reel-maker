
-- ============================================================ small helpers
local function smooth(a: number): number
	a = math.clamp(a, 0, 1)
	return a * a * (3 - 2 * a)
end
local jointCache: { [Model]: any } = {}
local function joints(rig: Model): any
	local j = jointCache[rig]
	if not j then
		j = rigJoints(rig)
		jointCache[rig] = j
	end
	return j
end
