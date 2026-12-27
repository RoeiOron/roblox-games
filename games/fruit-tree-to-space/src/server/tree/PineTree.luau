--!strict
-- Builds the pine tree.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)

local PineTree = {}

-- CHRISTMAS PINES: the Earth-floor trees become pointy snowy pines
local function decorPart(p: BasePart, parent: Instance)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.CollisionGroup = "TreeDecor"
	p.Parent = parent
end

function PineTree.isPine(tier: number): boolean
	local X = Config.Christmas
	return X ~= nil
		and X.On == true
		and X.Pine ~= nil
		and X.Pine.On == true
		and Config.LayerOfTier ~= nil
		and Config.LayerOfTier(tier) == 1
end

-- one ring of boughs around the trunk axis (template space: the axis is x = z = 0)
local function pineRing(
	parent: Instance,
	y: number,
	inner: number,
	outer: number,
	ring: number,
	tier: number,
	low: number
)
	local PN = Config.Christmas.Pine
	local L = outer - inner
	if L < 2 then
		return
	end
	local n = math.clamp(math.floor(2 * math.pi * outer / 10 + 0.5), 6, 12)
	local T = math.clamp(L * 0.3, 2, 6)
	local w = 2 * math.pi * ((inner + outer) / 2) / n * 0.78
	local off = (ring % 2) * (math.pi / n)
	local model = Instance.new("Model")
	model.Name = "PineRing"
	local fruitColor = PN.FruitColors[tier] or PN.FruitColors[1]
	for k = 1, n do
		local a = off + (k - 1) / n * math.pi * 2
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local mid = out * (inner + L / 2) + Vector3.new(0, y, 0)
		local cf = CFrame.lookAt(mid, mid + out) * CFrame.Angles(math.rad(-PN.Droop), 0, 0)
		local b = Instance.new("WedgePart")
		b.Name = "PineBough"
		b.Size = Vector3.new(w, T, L)
		b.CFrame = cf
		b.Color = PN.Greens[(k + ring) % #PN.Greens + 1]
		b.Material = Enum.Material.Grass
		decorPart(b, model)
		if low < PN.SnowBelow and (k + ring) % 2 == 0 then
			-- snow on every 2nd bough: a smaller wedge lying just over the bough's slope
			local s = 0.75
			local snow = Instance.new("WedgePart")
			snow.Name = "PineSnow"
			snow.Size = Vector3.new(w * 0.86, T * s, L * s)
			snow.CFrame = cf * CFrame.new(0, 0.22 - T * (1 - s) / 2, -L * (1 - s) / 2)
			snow.Color = Config.Christmas.Snow
			snow.Material = Enum.Material.Snow
			decorPart(snow, model)
		end
		if low < PN.BaublesBelow and (k + ring) % 3 == 0 then
			-- a bauble on the tip: the tree's own fruit colour, or gold
			local ball = Instance.new("Part")
			ball.Name = "PineBauble"
			ball.Shape = Enum.PartType.Ball
			ball.Size = Vector3.new(1.5, 1.5, 1.5)
			ball.CFrame = cf * CFrame.new(0, -T * 0.5 - 0.5, -L / 2 + 0.9)
			ball.Color = (k % 2 == 0) and fruitColor or Color3.fromRGB(255, 205, 60)
			ball.Material = Enum.Material.Foil
			decorPart(ball, model)
		end
	end
	model.Parent = parent
end

-- the whole pine: rings from low on the trunk to the top, wide at the bottom and pointy at the top
function PineTree.buildPine(
	decorParent: Instance,
	crownParent: Instance,
	tier: number,
	radius: number,
	bottom: number,
	H: number
)
	local PN = Config.Christmas.Pine
	local spacing = math.max(PN.Spacing, H / 45)
	local first = math.max(PN.MinFirst, H * PN.FirstFrac)
	local reach = math.clamp(H * PN.RadiusFrac, PN.RadiusMin, PN.RadiusMax)
	local inner = radius + PN.Gap
	local ring = 0
	local y = first
	while y < H - 4 do
		local f = (y - first) / math.max(1, H - first) -- 0 at the lowest ring, 1 at the top
		local outer = inner + 2 + reach * (1 - f) ^ 0.9
		ring += 1
		pineRing(decorParent, bottom + y, inner, outer, ring, tier, y)
		y += spacing
	end
	-- on top (rides up with the crown when the tree grows)
	local top = bottom + H
	local star = Instance.new("Part")
	star.Name = "PineStar"
	star.Shape = Enum.PartType.Ball
	star.Size = Vector3.new(2.4, 2.4, 2.4)
	star.Position = Vector3.new(0, top + 5, 0)
	star.Color = Color3.fromRGB(255, 215, 70)
	star.Material = Enum.Material.Neon
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromScale(16, 16)
	g.LightInfluence = 0
	g.MaxDistance = 2500
	g.Parent = star
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.TextScaled = true
	t.Text = "⭐"
	t.Parent = g
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 220, 120)
	light.Range = 24
	light.Brightness = 1.6
	light.Parent = star
	decorPart(star, crownParent)
end

return PineTree
