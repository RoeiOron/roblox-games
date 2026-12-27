--!strict
-- Card colours and small pieces used on the pet pages.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local player = Players.LocalPlayer

local PetCards = {}

PetCards.INK = Color3.fromRGB(15, 15, 22)
PetCards.rgb = Color3.fromRGB

function PetCards.attr(n: string): any
	return player:GetAttribute(n)
end

-- card colors per rarity (bright, like the cards in top pet games)
local CARD = {
	Common = { PetCards.rgb(140, 225, 90), PetCards.rgb(40, 160, 40) },
	Uncommon = { PetCards.rgb(70, 215, 255), PetCards.rgb(20, 120, 235) },
	Rare = { PetCards.rgb(205, 110, 255), PetCards.rgb(120, 40, 215) },
	Epic = { PetCards.rgb(255, 230, 70), PetCards.rgb(255, 150, 20) },
	Legendary = { PetCards.rgb(255, 95, 80), PetCards.rgb(200, 25, 35) },
	Secret = { PetCards.rgb(255, 130, 235), PetCards.rgb(110, 60, 235) },
	Exclusive = { PetCards.rgb(255, 205, 80), PetCards.rgb(230, 40, 110) }, -- Robux pets: gold -> hot pink
}
PetCards.RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, PetCards.rgb(255, 90, 90)),
	ColorSequenceKeypoint.new(0.2, PetCards.rgb(255, 190, 60)),
	ColorSequenceKeypoint.new(0.4, PetCards.rgb(110, 230, 110)),
	ColorSequenceKeypoint.new(0.6, PetCards.rgb(80, 180, 255)),
	ColorSequenceKeypoint.new(0.8, PetCards.rgb(170, 110, 255)),
	ColorSequenceKeypoint.new(1, PetCards.rgb(255, 110, 220)),
})
function PetCards.foundSet(): { [string]: boolean }
	local t = {}
	for k in string.gmatch(PetCards.attr("PetsFound") or "", "[^,]+") do
		t[k] = true
	end
	return t
end

-- UI helpers
function PetCards.corner(p: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = p
end
function PetCards.stroke(p: Instance, color: Color3, t: number)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = t
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
	return s
end
function PetCards.gradient(p: Instance, top: Color3, bottom: Color3)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(top, bottom)
	g.Parent = p
	return g
end
-- a card's background in its rarity colors (Secret = a rainbow)
function PetCards.rarityGradient(p: Instance, rarity: string)
	if rarity == "Secret" then
		local g = Instance.new("UIGradient")
		g.Rotation = 35
		g.Color = PetCards.RAINBOW
		g.Parent = p
		return g
	end
	local c = CARD[rarity] or CARD.Common
	return PetCards.gradient(p, c[1], c[2])
end
function PetCards.label(parent: Instance, text: string, size: UDim2, pos: UDim2, max: number, color: Color3?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.FontFace = Config.FONT
	l.TextScaled = true
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.Text = text
	l.ZIndex = 4
	l.Parent = parent
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = max
	c.Parent = l
	local s = Instance.new("UIStroke")
	s.Color = PetCards.INK
	s.Thickness = 2.5
	s.Parent = l
	return l
end
function PetCards.button(
	parent: Instance,
	text: string,
	color: Color3,
	size: UDim2,
	pos: UDim2,
	max: number?
): (TextButton, TextLabel)
	local b = Instance.new("TextButton")
	b.Text = ""
	b.AutoButtonColor = true
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = color
	b.ZIndex = 4
	b.Parent = parent
	PetCards.corner(b, 12)
	PetCards.stroke(b, PetCards.INK, 3)
	local shine = Instance.new("Frame") -- top highlight (LEGO plastic look)
	shine.BackgroundColor3 = Color3.new(1, 1, 1)
	shine.BackgroundTransparency = 0.75
	shine.Size = UDim2.new(1, -10, 0.35, 0)
	shine.Position = UDim2.fromOffset(5, 3)
	shine.ZIndex = 4
	shine.Parent = b
	PetCards.corner(shine, 8)
	local l = PetCards.label(b, text, UDim2.new(1, -10, 1, -8), UDim2.fromOffset(5, 4), max or 26)
	l.ZIndex = 5
	return b, l
end
function PetCards.clock(s: number): string
	s = math.max(0, math.ceil(s))
	return string.format("%d:%02d", math.floor(s / 60), s % 60)
end
-- a Golden Egg = its normal egg model painted gold (light/dark gold keeps its shape readable)
function PetCards.goldify(m: Instance)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			local _, _, v = d.Color:ToHSV()
			d.Color = Color3.fromHSV(0.13, 0.78, math.clamp(0.6 + v * 0.4, 0, 1))
			d.Material = Enum.Material.SmoothPlastic
			if d:IsA("MeshPart") then
				pcall(function()
					d.TextureID = ""
				end)
			end
		elseif d:IsA("SurfaceAppearance") or d:IsA("Decal") or d:IsA("Texture") then
			d:Destroy()
		end
	end
end
function PetCards.studs(parent: Instance) -- glossy top highlight (plastic / LEGO look)
	local s = Instance.new("Frame")
	s.BackgroundColor3 = Color3.new(1, 1, 1)
	s.BackgroundTransparency = 0.82
	s.Size = UDim2.new(1, -12, 0.3, 0)
	s.Position = UDim2.fromOffset(6, 4)
	s.ZIndex = 2
	s.Parent = parent
	PetCards.corner(s, 10)
end

return PetCards
