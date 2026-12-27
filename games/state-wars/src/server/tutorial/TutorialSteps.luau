--!strict
-- Server side of the guided first battle: pauses, the waiting bot, saved progress.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local DataService = require(script.Parent.Parent.players.PlayerData)

local Remotes = require(script.Parent.Parent.Remotes)
local ActiveBattles = require(script.Parent.Parent.battle.ActiveBattles)
local Onboarding = require(script.Parent.Parent.analytics.Onboarding)
local Profiles = require(script.Parent.Parent.players.Profiles)

local TutorialSteps = {}

-- first-time guide (client Tutorial module): pause the guided match while a step is explained, release the
-- tutorial bot, log funnel steps, and save the lobby guides as done (upgrade / free pack / hero power)
local TUT_DONE: { [string]: number } = { mode = 7, squad = 8, up = 9, shop = 10, ab = 11 } -- key -> funnel step
Remotes.Tut.OnServerEvent:Connect(function(p: Player, what: any, arg: any)
	local prof = DataService.get(p)
	if not prof or typeof(what) ~= "string" then
		return
	end
	local m = ActiveBattles.byPlayer[p]
	if what == "pause" then
		if m and (m.tut or m.tutAb) and not m.ended then
			m.pauseUntil = if arg == true then os.clock() + Config.Tutorial.MaxPause else 0
		end
	elseif what == "bot" then
		if m and m.tut then
			m.botHold = false
		end
	elseif what == "step" then
		if typeof(arg) == "number" and arg >= 3 and arg <= 5 and not prof.Tut.match then
			Onboarding.step(p, arg)
		end
	elseif what == "done" then
		local step = if typeof(arg) == "string" then TUT_DONE[arg] else nil
		if step and not prof.Tut[arg] then
			prof.Tut[arg] = true
			Onboarding.step(p, step)
			Profiles.push(p)
		end
	end
end)

return TutorialSteps
