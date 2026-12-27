--!strict
--[[
	SettingsService — small per-player settings: HEIGHT UNITS and SOUND (music / effects on-off).

	• Data key "Units": "" (not chosen yet) | "metric" | "imperial".
	• Player attribute "Imperial" (true/false) is what every client reads to format heights
	  (Config.FormatHeight). Not chosen yet -> decided by the player's country
	  (LocalizationService): US & co. = imperial (Config.ImperialCountries).
	• Remote "SetUnits" (boolean imperial): the m | ft switch on the HUD. Validated + rate limited.
	• Remote "SetSound" ("Music" | "Sfx", boolean on): the / buttons. Saved as data keys
	  MusicOff / SfxOff (1 = off), mirrored to attributes that Sounds reads.
]]

local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.DataService)

local SettingsService = {}

local lastSet: { [Player]: number } = {}

-- Call right after DataService.Load
function SettingsService.OnPlayerAdded(player: Player)
	local saved = DataService.Get(player, "Units")
	if saved == "imperial" or saved == "metric" then
		player:SetAttribute("Imperial", saved == "imperial")
		return
	end
	player:SetAttribute("Imperial", false) -- metric until we know the country
	task.spawn(function()
		local ok, region = pcall(function()
			return LocalizationService:GetCountryRegionForPlayerAsync(player)
		end)
		if ok and player.Parent and DataService.Get(player, "Units") == "" then
			player:SetAttribute("Imperial", Config.ImperialCountries[region] == true)
		end
	end)
end

local function setUnits(player: Player, imperial: any)
	if typeof(imperial) ~= "boolean" then
		return
	end
	local t = os.clock()
	if lastSet[player] and t - lastSet[player] < 0.3 then
		return
	end
	lastSet[player] = t
	DataService.Set(player, "Units", imperial and "imperial" or "metric")
	player:SetAttribute("Imperial", imperial)
end

local function setSound(player: Player, kind: any, on: any)
	if (kind ~= "Music" and kind ~= "Sfx") or typeof(on) ~= "boolean" then
		return
	end
	local t = os.clock()
	if lastSet[player] and t - lastSet[player] < 0.3 then
		return
	end
	lastSet[player] = t
	DataService.Set(player, kind .. "Off", on and 0 or 1)
end

-- x2 Climb on/off + climb speed %. Data keys FastClimbOff (1 = off) and ClimbSpeedPct (10-100, steps
-- of 10), mirrored to attributes that the HUD reads. Remote "SetClimb" ("X2", on) / ("Pct",
-- number).
local function setClimb(player: Player, kind: any, value: any)
	local t = os.clock()
	if lastSet[player] and t - lastSet[player] < 0.2 then
		return
	end
	lastSet[player] = t
	if kind == "X2" and typeof(value) == "boolean" then
		DataService.Set(player, "FastClimbOff", value and 0 or 1)
	elseif kind == "Pct" and typeof(value) == "number" and value == value then
		DataService.Set(player, "ClimbSpeedPct", math.clamp(math.floor(value / 10 + 0.5) * 10, 10, 100))
	end
end

function SettingsService.Start(remotes: Folder)
	local remote = Instance.new("RemoteEvent")
	remote.Name = "SetUnits"
	remote.Parent = remotes
	remote.OnServerEvent:Connect(setUnits)
	local sound = Instance.new("RemoteEvent")
	sound.Name = "SetSound"
	sound.Parent = remotes
	sound.OnServerEvent:Connect(setSound)
	local climb = Instance.new("RemoteEvent")
	climb.Name = "SetClimb"
	climb.Parent = remotes
	climb.OnServerEvent:Connect(setClimb)
	Players.PlayerRemoving:Connect(function(p)
		lastSet[p] = nil
	end)
end

return SettingsService
