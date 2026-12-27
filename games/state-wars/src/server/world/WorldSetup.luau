--!strict
-- No avatars, and flat, even light so the map reads like a 2D board.

local Players = game:GetService("Players")

local WorldSetup = {}

Players.CharacterAutoLoads = false -- menu + top-down map, no avatars

-- flat, evenly lit 2D look: sun straight overhead, no shadows
local Lighting = game:GetService("Lighting")
Lighting.ClockTime = 12
Lighting.GlobalShadows = false
Lighting.Brightness = 1.5
Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 150)
Lighting.EnvironmentDiffuseScale = 0
Lighting.EnvironmentSpecularScale = 0
for _, fx in Lighting:GetChildren() do -- haze/bloom/blur wash out a top-down 2D map
	if fx:IsA("Atmosphere") then
		fx.Density = 0
		fx.Haze = 0
		fx.Glare = 0
	elseif fx:IsA("PostEffect") then
		fx.Enabled = false
	end
end

return WorldSetup
