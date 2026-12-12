
-- ============================================================ load the part file + words
local partFn = require(ReplicatedStorage:WaitForChild("ReelShots")) :: any
local wordsMod = ReplicatedStorage:FindFirstChild("ReelWords")
local REC = ReelRec.build(partFn, wordsMod and require(wordsMod) :: any or nil, { warn = warn, poses = POSES, faces = FACES })
local SHOTS: { any } = REC.shots
