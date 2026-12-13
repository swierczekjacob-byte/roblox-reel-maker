local list = {}
for _, e in ipairs(FACES) do table.insert(list, { e, false }) end
table.insert(list, { "blink", false })
for _, e in ipairs({ "neutral", "happy", "sad", "angry", "scared", "smug" }) do table.insert(list, { e, true }) end
local out = {}
for _, it in ipairs(list) do
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromScale(0.9, 0.9)
	f.Position = UDim2.fromScale(0.05, 0.05)
	FACE.draw(f, it[1], it[2])
	table.insert(out, '{"name":"' .. it[1] .. (it[2] and " (talk)" or "") .. '","f":' .. dump(f) .. "}")
end
print("[" .. table.concat(out, ",") .. "]")
