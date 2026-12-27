--!strict
-- One daytime lighting + post-processing recipe for the whole place (Config.Lighting).
-- Run in Edit (Command Bar):  require(script.Parent.LightingKit).Apply()        -> applies Config.Lighting
--                             require(script.Parent.LightingKit).Snapshot()     -> the current values as text (to keep / compare)
-- The previous values are saved first as attributes on Lighting ("LookPrev_<key>"), so Restore() puts them back.
-- Events (Halloween night, EventService) still override ClockTime / Brightness / Ambient / OutdoorAmbient / Exposure / Atmosphere
-- at runtime and restore these values when they end; post-processing (grading, bloom, sun rays) stays from here.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.settings)

local LightingKit = {}

local PROPS = {
	"Technology",
	"ClockTime",
	"GeographicLatitude",
	"Brightness",
	"Ambient",
	"OutdoorAmbient",
	"ColorShift_Top",
	"ColorShift_Bottom",
	"EnvironmentDiffuseScale",
	"EnvironmentSpecularScale",
	"ExposureCompensation",
	"GlobalShadows",
	"ShadowSoftness",
}

local EFFECTS: { [string]: { string } } = {
	Atmosphere = { "Density", "Offset", "Color", "Decay", "Glare", "Haze" },
	ColorCorrectionEffect = { "Enabled", "Brightness", "Contrast", "Saturation", "TintColor" },
	BloomEffect = { "Enabled", "Intensity", "Size", "Threshold" },
	SunRaysEffect = { "Enabled", "Intensity", "Spread" },
}

local function effect(className: string, name: string): Instance
	local found = Lighting:FindFirstChild(name)
	if found and found.ClassName == className then
		return found
	end
	local any = Lighting:FindFirstChildOfClass(className :: any)
	if any then
		return any
	end
	local made = Instance.new(className :: any)
	made.Name = name
	made.Parent = Lighting
	return made
end

local function encode(v: any): any
	if typeof(v) == "EnumItem" then
		return tostring(v)
	end
	return v
end

local function decode(key: string, v: any): any
	if type(v) == "string" and string.sub(v, 1, 5) == "Enum." then
		local enumName, item = string.match(v, "^Enum%.(%w+)%.(%w+)$")
		if enumName and item then
			return (Enum :: any)[enumName][item]
		end
	end
	return v
end

-- the current values as one line per property (for the docs / to compare)
function LightingKit.Snapshot(): string
	local out = {}
	for _, key in ipairs(PROPS) do
		-- pcall: some properties (Technology) are not readable from every context (the Studio MCP plugin)
		local ok, v = pcall(function()
			return (Lighting :: any)[key]
		end)
		table.insert(out, `{key} = {if ok then tostring(v) else "?"}`)
	end
	for className, keys in pairs(EFFECTS) do
		local e = Lighting:FindFirstChildOfClass(className :: any)
		if e then
			for _, key in ipairs(keys) do
				table.insert(out, `{className}.{key} = {tostring((e :: any)[key])}`)
			end
		else
			table.insert(out, `{className}: none`)
		end
	end
	local sky = Lighting:FindFirstChildOfClass("Sky")
	table.insert(out, `Sky: {if sky then sky.Name else "none"}`)
	return table.concat(out, "\n")
end

-- apply Config.Lighting (saving the previous values once as attributes on Lighting)
function LightingKit.Apply(): string
	local C: any = Config.Lighting
	if not C then
		return "Config.Lighting missing"
	end
	for _, key in ipairs(PROPS) do
		if C[key] ~= nil then
			if Lighting:GetAttribute("LookPrev_" .. key) == nil then
				Lighting:SetAttribute("LookPrev_" .. key, encode((Lighting :: any)[key]))
			end
			(Lighting :: any)[key] = C[key]
		end
	end
	for className, keys in pairs(EFFECTS) do
		local spec = C[className]
		if spec then
			local e = effect(className, spec.Name or className)
			for _, key in ipairs(keys) do
				if spec[key] ~= nil then
					local attr = `LookPrev_{className}_{key}`
					if Lighting:GetAttribute(attr) == nil then
						Lighting:SetAttribute(attr, encode((e :: any)[key]))
					end
					(e :: any)[key] = spec[key]
				end
			end
		end
	end
	return LightingKit.Snapshot()
end

-- put the values from before the first Apply() back
function LightingKit.Restore(): string
	for _, key in ipairs(PROPS) do
		local v = Lighting:GetAttribute("LookPrev_" .. key)
		if v ~= nil then
			pcall(function()
				(Lighting :: any)[key] = decode(key, v)
			end)
			Lighting:SetAttribute("LookPrev_" .. key, nil)
		end
	end
	for className, keys in pairs(EFFECTS) do
		local e = Lighting:FindFirstChildOfClass(className :: any)
		for _, key in ipairs(keys) do
			local attr = `LookPrev_{className}_{key}`
			local v = Lighting:GetAttribute(attr)
			if v ~= nil and e then
				pcall(function()
					(e :: any)[key] = v
				end)
				Lighting:SetAttribute(attr, nil)
			end
		end
	end
	return LightingKit.Snapshot()
end

return LightingKit
