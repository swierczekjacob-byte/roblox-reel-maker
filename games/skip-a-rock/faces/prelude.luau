-- mock Roblox API for the offline face previewer
local ours = {}
type Model = any
type Frame = any
type BasePart = any
local Color3 = {}
function Color3.fromRGB(r, g, b) return { r = r / 255, g = g / 255, b = b / 255, __c = true } end
function Color3.new(r, g, b) return { r = r, g = g, b = b, __c = true } end
local Vector2 = { new = function(x, y) return { x = x, y = y } end }
local Vector3 = { new = function(x, y, z) return { x = x, y = y, z = z } end }
local UDim = { new = function(s, o) return { s = s, o = o } end }
local UDim2 = {
	fromScale = function(x, y) return { xs = x, xo = 0, ys = y, yo = 0 } end,
	new = function(a, b, c, d) return { xs = a, xo = b, ys = c, yo = d } end,
	fromOffset = function(x, y) return { xs = 0, xo = x, ys = 0, yo = y } end,
}
local Enum = setmetatable({}, { __index = function(_, k) return setmetatable({}, { __index = function(_, v) return k .. "." .. v end }) end })
local CFrame = { new = function() return {} end }
local Instance = {}
local function defaults(cls)
	local p = { ClassName = cls, Children = {} }
	if cls == "Frame" then
		p.AnchorPoint = { x = 0, y = 0 }
		p.Position = UDim2.fromScale(0, 0)
		p.Size = UDim2.fromScale(0, 0)
		p.BackgroundTransparency = 0
		p.BackgroundColor3 = Color3.new(0.64, 0.64, 0.64)
		p.Rotation = 0
		p.ClipsDescendants = false
		p.Visible = true
		p.ZIndex = 1
	elseif cls == "UIStroke" then
		p.Thickness = 1
		p.Color = Color3.new(0, 0, 0)
		p.Transparency = 0
	elseif cls == "UICorner" then
		p.CornerRadius = UDim.new(0, 8)
	end
	return p
end
local meta = {}
meta.__index = function(t, k)
	local p = rawget(t, "_p")
	if k == "GetChildren" then return function(self) local c = {} for i, v in ipairs(p.Children) do c[i] = v end return c end end
	if k == "Destroy" then return function(self) self.Parent = nil end end
	if k == "IsA" then return function(self, c) return p.ClassName == c end end
	if k == "ClearAllChildren" then return function(self) for _, c in ipairs(self:GetChildren()) do c.Parent = nil end end end
	return p[k]
end
meta.__newindex = function(t, k, v)
	local p = rawget(t, "_p")
	if k == "Parent" then
		if p.Parent then
			local cs = rawget(p.Parent, "_p").Children
			for i, c in ipairs(cs) do if c == t then table.remove(cs, i) break end end
		end
		p.Parent = v
		if v then table.insert(rawget(v, "_p").Children, t) end
		return
	end
	p[k] = v
end
function Instance.new(cls) return setmetatable({ _p = defaults(cls) }, meta) end
local function dump(o)
	local p = rawget(o, "_p")
	local parts = { '{"c":"' .. p.ClassName .. '"' }
	local function num(k, v) table.insert(parts, '"' .. k .. '":' .. string.format("%.5f", v)) end
	if p.ClassName == "Frame" then
		num("ax", p.AnchorPoint.x) num("ay", p.AnchorPoint.y)
		num("pxs", p.Position.xs) num("pxo", p.Position.xo) num("pys", p.Position.ys) num("pyo", p.Position.yo)
		num("sxs", p.Size.xs) num("sxo", p.Size.xo) num("sys", p.Size.ys) num("syo", p.Size.yo)
		num("bt", p.BackgroundTransparency) num("rot", p.Rotation) num("z", p.ZIndex)
		num("r", p.BackgroundColor3.r) num("g", p.BackgroundColor3.g) num("b", p.BackgroundColor3.b)
		table.insert(parts, '"clip":' .. tostring(p.ClipsDescendants))
		table.insert(parts, '"vis":' .. tostring(p.Visible))
	elseif p.ClassName == "UIStroke" then
		num("t", p.Thickness) num("tr", p.Transparency)
		num("r", p.Color.r) num("g", p.Color.g) num("b", p.Color.b)
	elseif p.ClassName == "UICorner" then
		num("rs", p.CornerRadius.s) num("ro", p.CornerRadius.o)
	end
	local kids = {}
	for _, c in ipairs(p.Children) do table.insert(kids, dump(c)) end
	table.insert(parts, '"k":[' .. table.concat(kids, ",") .. "]")
	return table.concat(parts, ",") .. "}"
end
