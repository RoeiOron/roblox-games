--!strict
-- What happens when a player joins and leaves.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local DataService = require(script.Parent.PlayerData)
local Track = require(script.Parent.Parent.analytics.Track)

local Remotes = require(script.Parent.Parent.Remotes)
local Friends = require(script.Parent.Friends)
local ActiveBattles = require(script.Parent.Parent.battle.ActiveBattles)
local Queues = require(script.Parent.Parent.matchmaking.Queues)
local Achievements = require(script.Parent.Achievements)
local Onboarding = require(script.Parent.Parent.analytics.Onboarding)
local Journey = require(script.Parent.Parent.analytics.Journey)
local Profiles = require(script.Parent.Profiles)
local Cards = require(script.Parent.Parent.squad.Cards)
local Teams = require(script.Parent.Parent.matchmaking.Teams)

local PlayerSession = {}

-- offline earnings: coins/hour from the Offline upgrade, capped
local function onJoin(p: Player)
	Journey.joined[p] = os.clock()
	local prof = DataService.load(p)
	-- joined from a friend's invite ("inv:<userId>" / "team:<userId>"): Cherry Twins for the inviter; team invites pop up
	local isNew = prof.LastSeen == 0
	if not prof.Tut.match then
		Onboarding.step(p, 1)
	end
	local okJ, jd = pcall(function()
		return p:GetJoinData()
	end)
	local ld = okJ and jd and jd.LaunchData
	if type(ld) == "string" then
		local kind, uid = string.match(ld, "^(%a+):(%d+)$")
		local inviter = uid and Players:GetPlayerByUserId(tonumber(uid) :: number)
		local iprof = inviter and DataService.get(inviter)
		if inviter and iprof then
			if isNew then
				Achievements.grant(inviter, iprof, "cherries")
			end
			if kind == "team" then
				task.delay(4, function()
					if p.Parent == Players and inviter.Parent == Players then
						Teams.ask(inviter, p)
					end
				end)
			end
		end
	end
	local perHour = 0
	for _, u in Config.Upgrades do
		if u.id == "Offline" then
			perHour = (prof.Upgrades.Offline or 0) * u.perLevel
		end
	end
	if prof.LastSeen > 0 and perHour > 0 then
		local hours = math.min(os.time() - prof.LastSeen, Config.OfflineMaxHours * 3600) / 3600
		local coins = math.floor(hours * perHour)
		if coins > 0 then
			prof.Coins += coins
			Remotes.Offline:FireClient(p, coins, hours)
		end
	end
	prof.LastSeen = os.time()
	-- daily reward: from the 2nd day in a row (a break restarts at the day-2 reward)
	do
		local day = os.time() // 86400
		if prof.LoginDay ~= day then
			if prof.LoginDay == day - 1 then
				prof.Streak += 1
			elseif prof.LoginDay > 0 then
				prof.Streak = 2
			else
				prof.Streak = 1
			end -- very first day: nothing yet
			prof.LoginDay = day
			if prof.Streak >= 2 then
				prof.DailyPending = (prof.Streak - 2) % #Config.DailyRewards + 1
			end
		end
	end
	-- level gifts for players already past those levels (once: only items they don't own yet)
	for lv, id in Config.LevelGifts do
		if prof.Level >= lv and not prof.Heroes[id] and Config.Item(id) then
			Cards.give(prof, id, 1)
			Remotes.PackOpened:FireClient(p, { pack = "Gift", cards = { { id = id, new = true, n = 1 } }, tokens = 0 })
		end
	end
	Profiles.push(p)
end
Players.PlayerAdded:Connect(onJoin)
for _, p in Players:GetPlayers() do
	task.spawn(onJoin, p)
end

Players.PlayerRemoving:Connect(function(p: Player)
	do -- journey: where they left from, and how the session went (before the match is detached below)
		local prof = DataService.get(p)
		local spot, how = Journey.leaveSpot(p, ActiveBattles.byPlayer[p])
		local mins = (os.clock() - (Journey.joined[p] or os.clock())) / 60
		Track.custom(p, "LeftGame", 1, spot, Track.levelBand(prof and prof.Level), Track.minutesBand(mins))
		Track.custom(p, "LeftAtLevel", (prof and prof.Level) or 1, "Level " .. tostring((prof and prof.Level) or 1)) -- exact campaign level when they quit
		if how then
			Track.custom(p, "LeftMidBattle", 1, how, spot)
		end
		Track.custom(
			p,
			"SessionEnd",
			math.floor(mins * 10 + 0.5) / 10,
			Track.countBand(Journey.battles[p] or 0),
			Journey.lastResult[p] or "NoBattle",
			Track.countBand(prof and prof.LossRow or 0)
		)
		for _, t in Journey do
			if type(t) == "table" and t ~= Journey.OK then
				t[p] = nil
			end
		end
	end
	Teams.leave(p)
	Teams.asks[p] = nil
	Friends.lists[p] = nil
	Queues.leave(p)
	local m = ActiveBattles.byPlayer[p]
	if m then
		m:detach(p)
	end
	ActiveBattles.byPlayer[p] = nil
	ActiveBattles.lastSend[p] = nil
	DataService.release(p)
end)

game:BindToClose(function()
	for _, p in DataService.all() do
		DataService.save(p)
	end
end)

return PlayerSession
