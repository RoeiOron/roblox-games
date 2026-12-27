--!strict
-- Lighting and sky. It is always daytime.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local WorldSettings = require(Shared.settings.World)

local Sky = {}
local rgb = Color3.fromRGB

function Sky.build()
	Lighting.ClockTime = 13.5
	Lighting.Brightness = 2.6
	Lighting.Ambient = rgb(110, 100, 95)
	Lighting.OutdoorAmbient = rgb(135, 125, 120)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.6
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.3
	Lighting.ExposureCompensation = 0.1
	for _, child in ipairs(Lighting:GetChildren()) do
		child:Destroy()
	end
	-- No Atmosphere: it would put fog over the painted clouds.
	local sky = Instance.new("Sky")
	sky.SkyboxFt = "rbxassetid://" .. WorldSettings.SKYBOX.ft
	sky.SkyboxBk = "rbxassetid://" .. WorldSettings.SKYBOX.bk
	sky.SkyboxLf = "rbxassetid://" .. WorldSettings.SKYBOX.lf
	sky.SkyboxRt = "rbxassetid://" .. WorldSettings.SKYBOX.rt
	sky.SkyboxUp = "rbxassetid://" .. WorldSettings.SKYBOX.up
	sky.SkyboxDn = "rbxassetid://" .. WorldSettings.SKYBOX.dn
	sky.CelestialBodiesShown = false
	sky.StarCount = 0
	sky.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.45
	bloom.Size = 28
	bloom.Threshold = 1.1
	bloom.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Saturation = 0.18
	cc.Contrast = 0.08
	cc.TintColor = rgb(255, 248, 238)
	cc.Parent = Lighting
	local rays = Instance.new("SunRaysEffect")
	rays.Intensity = 0.08
	rays.Spread = 0.6
	rays.Parent = Lighting
end

return Sky
