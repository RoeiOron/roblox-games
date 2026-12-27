--!strict
--[[
	the SKY CHANGES WITH HEIGHT.

	  Earth  (ground)          normal sunny day: the Lighting settings of the place
	  Sky    (~1000 studs up)  bright pastel air, lighter haze
	  Space  (~1675 studs up)  dusk, then a dark PURPLE night with stars

	It blends smoothly with YOUR camera's height, so climbing your tree slowly turns day into
	a purple space night, and dropping back down turns it back. Client-only: every player sees
	the sky of where THEY are. (Sky Weather adds its own tint on top: Weather.)
	All the numbers are in Config.SkyLook.
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local LOOK = Config.SkyLook

local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
local sky = Lighting:FindFirstChildOfClass("Sky")
local cc = Instance.new("ColorCorrectionEffect") -- our own: weather and the base look keep theirs
cc.Name = "SkyTreeAltitudeTint"
cc.Parent = Lighting

-- EARTH = how the place is set up in Studio (so the builders stay in control of the base look)
local EARTH = {
	ClockTime = Lighting.ClockTime,
	Brightness = Lighting.Brightness,
	Ambient = Lighting.Ambient,
	OutdoorAmbient = Lighting.OutdoorAmbient,
	Exposure = Lighting.ExposureCompensation,
	Density = atmosphere and atmosphere.Density or 0.3,
	AtmColor = atmosphere and atmosphere.Color or Color3.fromRGB(200, 225, 255),
	Decay = atmosphere and atmosphere.Decay or Color3.fromRGB(110, 150, 200),
	Haze = atmosphere and atmosphere.Haze or 0.5,
	Glare = atmosphere and atmosphere.Glare or 0,
	Tint = Color3.new(1, 1, 1),
	Saturation = 0,
	Stars = sky and sky.StarCount or 3000,
}
local SKY = LOOK.Sky
local SPACE = LOOK.Space

local function lerp(a, b, t)
	if typeof(a) == "Color3" then
		return a:Lerp(b, t)
	end
	return a + (b - a) * t
end
local function smooth(e0: number, e1: number, x: number): number
	local t = math.clamp((x - e0) / (e1 - e0), 0, 1)
	return t * t * (3 - 2 * t)
end

local function mix(y: number)
	-- 0 -> 1 between the bands in Config.SkyLook (heights in studs)
	local toSky = smooth(LOOK.SkyFrom, LOOK.SkyAt, y)
	local toSpace = smooth(LOOK.SpaceFrom, LOOK.SpaceAt, y)
	local v = {}
	for k, e in EARTH do
		local s = SKY[k] ~= nil and SKY[k] or e
		local p = SPACE[k] ~= nil and SPACE[k] or s
		v[k] = lerp(lerp(e, s, toSky), p, toSpace)
	end
	return v
end

local lastY: number? = nil
local function apply(y: number)
	if lastY and math.abs(y - lastY) < 2 then
		return -- barely moved: nothing to redo
	end
	lastY = y
	local v = mix(y)
	Lighting.ClockTime = v.ClockTime
	Lighting.Brightness = v.Brightness
	Lighting.Ambient = v.Ambient
	Lighting.OutdoorAmbient = v.OutdoorAmbient
	Lighting.ExposureCompensation = v.Exposure
	if atmosphere then
		atmosphere.Density = v.Density
		atmosphere.Color = v.AtmColor
		atmosphere.Decay = v.Decay
		atmosphere.Haze = v.Haze
		atmosphere.Glare = v.Glare
	end
	if sky then
		sky.StarCount = math.floor(v.Stars)
	end
	cc.TintColor = v.Tint
	cc.Saturation = v.Saturation
end

-- 10x a second is plenty (the change is slow), and cheap on phones
local acc = 0
RunService.RenderStepped:Connect(function(dt)
	acc += dt
	if acc < 0.1 then
		return
	end
	acc = 0
	local camera = workspace.CurrentCamera
	if camera then
		apply(camera.CFrame.Position.Y)
	end
end)

return nil
