--!strict
--[[
	REPLANT 2.0 tree looks (Config.TreeLooks). Every Replant unlocks a new
	look for ALL your trees (pick it in the Replant window's Tree Looks tab). TreeService.Build
	paints each freshly built tree:
	  Golden  : gold bark, gold-leaf foliage (Foil)
	  Crystal : icy blue bark, frosty foliage (Ice)
	  Rainbow : rainbow bands from the roots to the top
	Every part keeps how light or dark it was, so the tree's own shape and details still show.
	Not painted: the sky props, see-through parts, water and glass. Neon parts stay neon.
	Plus sparkles over the top in the look's colors, and Replants on the tree label (Stars).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)

local TreeLooks = {}

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"

-- 0 = dark .. 1 = light (how light a part's own color is)
local function lightness(c: Color3): number
	return math.clamp((0.299 * c.R + 0.587 * c.G + 0.114 * c.B) * 1.4, 0, 1)
end

-- is this part inside a folder called `name` (below `top`)?
local function inside(p: Instance, name: string, top: Instance): boolean
	local node = p.Parent
	while node and node ~= top do
		if node.Name == name then
			return true
		end
		node = node.Parent
	end
	return false
end

local SKIP = {
	[Enum.Material.Water] = true,
	[Enum.Material.Glass] = true,
	[Enum.Material.ForceField] = true,
}
-- the pond's water stays water in the Rainbow look (gold / ice water look right, rainbow water doesn't)
local WATER = { Liquid = true, Ripple = true }

function TreeLooks.Apply(tree: Model, lookKey: string?)
	local look = Config.LookByKey(lookKey)
	if not look or look.Key == "Normal" then
		return
	end
	local sky = tree:FindFirstChild("Sky")
	local bottom = tree:GetAttribute("TrunkBottomY") or tree:GetPivot().Position.Y
	local height = math.max(1, tree:GetAttribute("Height") or 100)
	for _, p in tree:GetDescendants() do
		if
			p:IsA("BasePart")
			and p.Transparency < 0.5
			and not SKIP[p.Material]
			and not (sky and p:IsDescendantOf(sky))
			and not (look.Key == "Rainbow" and WATER[p.Name])
		then
			local L = lightness(p.Color)
			local trunk = inside(p, "Trunk", tree)
			local foliage: Enum.Material? = nil
			if look.Key == "Golden" then
				p.Color = Color3.fromHSV(trunk and 0.11 or 0.125, trunk and 0.78 or 0.62, 0.62 + 0.38 * L)
				foliage = Enum.Material.Foil
				if trunk then
					p.Material = Enum.Material.Foil -- shiny gold bark, the planks keep their stripes
				end
			elseif look.Key == "Crystal" then
				p.Color = Color3.fromHSV(trunk and 0.58 or 0.53, trunk and 0.42 or 0.32, 0.62 + 0.38 * L)
				foliage = Enum.Material.Ice
			else -- Rainbow: bands by height
				local f = math.clamp((p.Position.Y - bottom) / height, 0, 1)
				p.Color = Color3.fromHSV((0.3 + f * 1.6) % 1, trunk and 0.5 or 0.65, 0.55 + 0.45 * L) -- green at the roots
			end
			if foliage and not trunk and p.Material ~= Enum.Material.Neon then
				p.Material = foliage
			end
		end
	end

	-- sparkles drifting over the top of the tree
	local stand = tree:FindFirstChild("TopStand")
	if stand and stand:IsA("BasePart") then
		local e = Instance.new("ParticleEmitter")
		e.Name = "LookSparkles"
		e.Texture = SPARKLE
		if look.Key == "Rainbow" then
			e.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)),
				ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 230, 90)),
				ColorSequenceKeypoint.new(0.66, Color3.fromRGB(90, 220, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 120, 255)),
			})
		else
			e.Color = ColorSequence.new(look.Color)
		end
		e.LightEmission = 1
		e.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.4, 2.4),
			NumberSequenceKeypoint.new(1, 0),
		})
		e.Transparency = NumberSequence.new(0.1)
		e.Lifetime = NumberRange.new(1.4, 2.4)
		e.Rate = 10
		e.Speed = NumberRange.new(2, 5)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Shape = Enum.ParticleEmitterShape.Box
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		e.Parent = stand
	end
	tree:SetAttribute("Look", look.Key)
end

-- Replants in front of the tree's name on its label ("2  Galaxy Tree · Lv 5")
function TreeLooks.Stars(tree: Model, replants: number?)
	if (replants or 0) <= 0 then
		return
	end
	local anchor = tree:FindFirstChild("LabelAnchor")
	local gui = anchor and anchor:FindFirstChild("Label")
	local label = gui and gui:FindFirstChildOfClass("TextLabel")
	if label then
		local prefix = string.format("⭐%d  %s", replants, label:GetAttribute("Prefix") or "")
		label:SetAttribute("Prefix", prefix)
		label.Text = prefix .. Config.FormatHeight(label:GetAttribute("HeightStuds") or 0)
	end
end

return TreeLooks
