--!strict
--[[
	StreakService — DAILY LOGIN STREAK (a 7-day calendar, Config.Streak).

	• Saved: StreakDay (UTC day number of the last claim), Streak (how many days in a row).
	• Join on the day after your last claim -> next day is ready. Missed a day -> Day 1 again.
	• Attributes for the client popup (Streak): StreakReady (bool), StreakNext (1..),
	  StreakResetAt (Unix time of the next day).

	SERVER-SIDE VALIDATION (remote "ClaimStreak", no arguments): only when ready, once a day,
	the reward is chosen here.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local RewardUtil = require(script.Parent.RewardUtil)

local StreakService = {}

local notify: RemoteEvent?
local loaded: { [Player]: boolean } = {}

local function today(): number
	return Config.PlayDay(os.time())
end

-- recompute the attributes from saved data (also handles midnight while you play)
local function refresh(player: Player)
	local day, last, streak = today(), DataService.Get(player, "StreakDay"), DataService.Get(player, "Streak")
	local ready = last ~= day
	local nextDay = (last == day - 1) and streak + 1 or 1
	if not ready then
		nextDay = streak
	end
	player:SetAttribute("StreakReady", ready)
	player:SetAttribute("StreakNext", nextDay)
	player:SetAttribute("StreakResetAt", (day + 1) * 86400)
end

local function claim(player: Player)
	if not loaded[player] then
		return
	end
	refresh(player)
	if not player:GetAttribute("StreakReady") then
		return -- already claimed today
	end
	local nextDay = player:GetAttribute("StreakNext")
	local rewards = Config.Streak.Rewards
	local r = rewards[((nextDay - 1) % #rewards) + 1]
	DataService.Set(player, "StreakDay", today())
	DataService.Set(player, "Streak", nextDay)
	local got = RewardUtil.Grant(player, r)
	refresh(player)
	if notify then
		notify:FireClient(player, string.format("🔥 Day %d streak! %s", nextDay, got))
	end
end

function StreakService.OnPlayerAdded(player: Player)
	loaded[player] = true
	-- a BRAND-NEW player gets no Daily Streak popup on day 1 (the first minutes stay clear for Grow). Day
	-- 1 is claimed quietly instead (its small cash reward goes in), so tomorrow the calendar opens on Day
	-- 2. Brand new = never claimed + no tree yet + never replanted.
	if
		DataService.Get(player, "StreakDay") == 0
		and DataService.Get(player, "Streak") == 0
		and (DataService.Get(player, "TreeTier") or 0) == 0
		and (DataService.Get(player, "Replants") or 0) == 0
	then
		DataService.Set(player, "StreakDay", today())
		DataService.Set(player, "Streak", 1)
		RewardUtil.Grant(player, Config.Streak.Rewards[1])
	end
	refresh(player)
end

-- STUDIO TEST HOOK: pretend the last claim was `daysAgo` days ago
function StreakService.DevSet(player: Player, daysAgo: number, streak: number)
	DataService.Set(player, "StreakDay", today() - daysAgo)
	DataService.Set(player, "Streak", streak)
	refresh(player)
end

function StreakService.Start(remotes: Folder)
	notify = remotes:WaitForChild("Notify") :: RemoteEvent
	local remote = Instance.new("RemoteEvent")
	remote.Name = "ClaimStreak"
	remote.Parent = remotes
	local last: { [Player]: number } = {}
	remote.OnServerEvent:Connect(function(player)
		local t = os.clock()
		if last[player] and t - last[player] < 1 then
			return
		end
		last[player] = t
		claim(player)
	end)
	Players.PlayerRemoving:Connect(function(p)
		loaded[p] = nil
		last[p] = nil
	end)
	-- midnight UTC while playing: the next day becomes ready
	task.spawn(function()
		while true do
			task.wait(60)
			for p in loaded do
				if p.Parent then
					refresh(p)
				end
			end
		end
	end)
end

return StreakService
