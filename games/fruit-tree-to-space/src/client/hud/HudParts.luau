--!strict
-- Small pieces the main screen is made of.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)

local HudParts = {}

HudParts.fmt = Config.Abbrev -- 1.5K, 2.3M, 4.1B ... Qa, Qi (shared formatter)

function HudParts.corner(parent: Instance, px: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, px)
	c.Parent = parent
end
function HudParts.stroke(parent: Instance, color: Color3, thickness: number)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
end

HudParts.gui = Instance.new("ScreenGui")
HudParts.gui.Name = "SkyTreeHUD"
HudParts.gui.ResetOnSpawn = false

return HudParts
