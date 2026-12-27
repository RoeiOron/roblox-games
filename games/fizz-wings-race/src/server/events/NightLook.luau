--!strict
-- Night light while the event is on, and the old light back after it.

local Lighting = game:GetService("Lighting")

local EventState = require(script.Parent.EventState)

local NightLook = {}

-- On / off
local LIGHT_KEYS = { "ClockTime", "Brightness", "Ambient", "OutdoorAmbient", "ExposureCompensation" }
local ATMO_KEYS = { "Color", "Decay", "Density", "Haze", "Glare" }

function NightLook.nightOn()
	if EventState.savedLighting then
		return
	end
	local saved: { [string]: any } = {}
	for _, key in ipairs(LIGHT_KEYS) do
		saved[key] = (Lighting :: any)[key];
		(Lighting :: any)[key] = EventState.H.Night[key]
	end
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmo then
		local a: { [string]: any } = {}
		for _, key in ipairs(ATMO_KEYS) do
			a[key] = (atmo :: any)[key];
			(atmo :: any)[key] = EventState.H.Night.Atmosphere[key]
		end
		saved.Atmosphere = a
	end
	-- one moon: the event's big brick moon only
	local sky = Lighting:FindFirstChildOfClass("Sky")
	if sky then
		saved.Sky = { MoonAngularSize = sky.MoonAngularSize, SunAngularSize = sky.SunAngularSize }
		sky.MoonAngularSize = EventState.H.Night.MoonAngularSize
		sky.SunAngularSize = EventState.H.Night.SunAngularSize
	end
	EventState.savedLighting = saved
end

function NightLook.nightOff()
	local saved = EventState.savedLighting
	if not saved then
		return
	end
	for _, key in ipairs(LIGHT_KEYS) do
		(Lighting :: any)[key] = saved[key]
	end
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if atmo and saved.Atmosphere then
		for _, key in ipairs(ATMO_KEYS) do
			(atmo :: any)[key] = saved.Atmosphere[key]
		end
	end
	local sky = Lighting:FindFirstChildOfClass("Sky")
	if sky and saved.Sky then
		sky.MoonAngularSize = saved.Sky.MoonAngularSize
		sky.SunAngularSize = saved.Sky.SunAngularSize
	end
	EventState.savedLighting = nil
end

return NightLook
