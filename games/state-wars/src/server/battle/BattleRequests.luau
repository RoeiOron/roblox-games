--!strict
-- What a player may ask for around a battle: play, leave, send troops, use the ability.
-- Every request is checked here before it reaches the battle.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local DataService = require(script.Parent.Parent.players.PlayerData)
local Track = require(script.Parent.Parent.analytics.Track)

local Remotes = require(script.Parent.Parent.Remotes)
local ActiveBattles = require(script.Parent.ActiveBattles)
local Queues = require(script.Parent.Parent.matchmaking.Queues)
local Onboarding = require(script.Parent.Parent.analytics.Onboarding)
local Journey = require(script.Parent.Parent.analytics.Journey)
local Fighters = require(script.Parent.Fighters)
local Results = require(script.Parent.Results)
local Battles = require(script.Parent.Battles)
local Teams = require(script.Parent.Parent.matchmaking.Teams)

local BattleRequests = {}

Remotes.Play.OnServerEvent:Connect(function(p: Player, mode: any)
	if typeof(mode) ~= "string" or ActiveBattles.byPlayer[p] then
		return
	end
	do -- journey: pressed play again soon after a battle
		local le = Journey.lastEnd[p]
		if mode ~= "CANCEL" and le and os.clock() - le.t < 180 then
			if le.won then
				Track.step(p, "Battle", le.mid, 5, "Played Again")
			else
				Track.custom(p, "RetryAfterLoss", 1)
			end
			Journey.lastEnd[p] = nil
		end
	end
	Queues.leave(p)
	if mode == "CANCEL" then
		Remotes.QueueStatus:FireClient(p, nil)
	elseif mode == "SOLO" then
		local prof = DataService.get(p)
		local spec = Config.Level(if prof then prof.Level else 1)
		if prof and not prof.Tut.match and prof.Level == 1 then -- guided first battle: easier map, held bot
			local T = Config.Tutorial
			spec.tut = true
			spec.neutral, spec.botStart, spec.botProd, spec.botAggro, spec.botThink =
				T.neutral, T.botStart, T.botProd, T.botAggro, T.botThink
			Onboarding.step(p, 2)
		elseif prof and not prof.Tut.ab and prof.Char ~= "" then -- first battle with a hero: show the power button
			spec.tutAb = true
		end
		local s = Results.lossStreak[p]
		if s and s.level == spec.level then -- lost here before: ease this try
			local ease = 1 - Config.ComebackEase * math.min(s.n, Config.ComebackMax)
			spec.botStart = math.max(5, math.floor(spec.botStart * ease + 0.5))
			spec.botProd *= ease
			spec.botThink /= ease
			spec.neutral = math.max(5, math.floor(spec.neutral * (1 + ease) / 2 + 0.5))
		end
		Battles.start("SOLO", spec, { Fighters.forPlayer(p) }, spec.seed)
	elseif Queues.queues[mode] then
		local q = Queues.queues[mode]
		table.insert(q.players, p)
		if mode == "TVT" and Teams.parties[p] then -- the whole team queues together
			for _, m2 in Teams.parties[p].members do
				if m2 ~= p and not ActiveBattles.byPlayer[m2] and m2.Parent == Players then
					Queues.leave(m2)
					table.insert(q.players, m2)
				end
			end
		end
		if not q.startAt then
			q.startAt = os.clock() + Config.FillWait
		end
	end
end)

Remotes.Leave.OnServerEvent:Connect(function(p: Player)
	local m = ActiveBattles.byPlayer[p]
	if m then
		if m.mode == "SOLO" and m.level and not m.ended then -- quitting a level counts as a loss for the comeback help
			local s = Results.lossStreak[p]
			if s and s.level == m.level then
				s.n += 1
			else
				Results.lossStreak[p] = { level = m.level, n = 1 }
			end
		end
		m:detach(p)
		ActiveBattles.byPlayer[p] = nil
	end
end)

Remotes.Send.OnServerEvent:Connect(function(p: Player, fromIds: any, toId: any, pct: any)
	local m = ActiveBattles.byPlayer[p]
	if not m or m.ended then
		return
	end
	local s = m.humans[p]
	if not s then
		return
	end
	local now = os.clock()
	if ActiveBattles.lastSend[p] and now - ActiveBattles.lastSend[p] < Config.SendRateLimit then
		return
	end
	ActiveBattles.lastSend[p] = now
	if typeof(fromIds) ~= "table" or typeof(toId) ~= "number" or toId ~= toId or toId % 1 ~= 0 then
		return
	end
	if #fromIds > #m.regions then
		return
	end
	local clean = {}
	for _, v in ipairs(fromIds) do
		if typeof(v) == "number" and v == v and v % 1 == 0 then
			clean[#clean + 1] = v
		end
	end
	m:send(s, clean, toId, if pct == 0.5 then 0.5 else 1)
end)

Remotes.Ability.OnServerEvent:Connect(function(p: Player)
	local m = ActiveBattles.byPlayer[p]
	if not m or m.ended then
		return
	end
	local s = m.humans[p]
	if s then
		m:useAbility(s)
	end
end)

return BattleRequests
