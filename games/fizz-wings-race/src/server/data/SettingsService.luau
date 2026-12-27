--!strict
-- Server side of the SetSetting remote. The key must exist in Config.DefaultSettings and the value
-- must have the same type as its default; anything else is ignored. Saved in profile.settings and
-- replicated like every profile field.
--   SettingsService.Set(player, key, value) -> boolean
--   SettingsService.CompleteTutorial(player) -> boolean remote TutorialDone: profile.tutorialDone = true
-- Admin: /tutorial puts tutorialDone back to false (the tutorial runs again on this client)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config: any = require(ReplicatedStorage.Shared.settings)
local DataService = require(script.Parent.DataService)
local TelemetryService = require(script.Parent.Parent.analytics.TelemetryService)
local RemoteService = require(script.Parent.Parent.net.RemoteService)

local SettingsService = { Priority = 12 }

function SettingsService.Set(player: Player, key: any, value: any): boolean
	if not RemoteService.Is.String(key, 32) then
		return false
	end
	local default = Config.DefaultSettings[key]
	if default == nil or typeof(value) ~= typeof(default) then
		return false
	end
	if typeof(value) == "number" and not RemoteService.Is.Number(value) then
		return false
	end
	if key == "music" and value == false then
		TelemetryService.Milestone(player, "MusicTurnedOff")
	end
	return DataService.Update(player, function(p)
		if p.settings[key] == value then
			return
		end
		p.settings[key] = value
		return "settings"
	end)
end

function SettingsService.CompleteTutorial(player: Player): boolean
	return DataService.Update(player, function(p)
		if p.tutorialDone == true then
			return
		end
		p.tutorialDone = true
		return "tutorialDone"
	end)
end

function SettingsService:Init() end

function SettingsService:Start()
	RemoteService.Connect("SetSetting", function(player, key: any, value: any)
		SettingsService.Set(player, key, value)
	end)
	RemoteService.Connect("TutorialDone", function(player, what: any)
		if what == "ready" then -- the client's loading screen is gone: start the tutorial race (TutorialRaceService)
			require(script.Parent.Parent.race.TutorialRaceService).Ready(player)
			return
		end
		SettingsService.CompleteTutorial(player)
	end)

	local AdminService: any = require(script.Parent.Parent.admin.AdminService)
	AdminService.RegisterCommand("tutorial", function(player: Player)
		DataService.Update(player, function(p)
			p.tutorialDone = false
			return "tutorialDone"
		end)
		return "Tutorial restarts (it finishes at once if every step is already done: /reset first)"
	end)
end

return SettingsService
