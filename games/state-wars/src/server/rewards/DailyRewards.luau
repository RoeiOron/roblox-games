--!strict
-- Daily reward and lucky wheel.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local DataService = require(script.Parent.Parent.players.PlayerData)
local rng = Random.new()
local Track = require(script.Parent.Parent.analytics.Track)

local Remotes = require(script.Parent.Parent.Remotes)
local ActiveBattles = require(script.Parent.Parent.battle.ActiveBattles)
local Profiles = require(script.Parent.Parent.players.Profiles)
local Cards = require(script.Parent.Parent.squad.Cards)

local DailyRewards = {}

-- DAILY REWARD + LUCKY WHEEL
local function utcDay(): number
	return os.time() // 86400
end
local function grantReward(prof: any, r: any): any
	local out: any = { kind = r.kind, n = r.n, id = r.id, text = Config.RewardText(r) }
	if r.kind == "Coins" then
		prof.Coins += r.n
	elseif r.kind == "Gems" then
		prof.Gems += r.n
	elseif r.kind == "Tokens" then
		prof.Tokens += r.n
	end
	if r.kind == "Coins" or r.kind == "Gems" or r.kind == "Tokens" then
		local pl = prof._player
		if pl then
			Track.econ(pl, true, r.kind, r.n, (prof :: any)[r.kind], Track.T.TimedReward, prof._rewardSku or "Reward")
		end
	elseif r.kind == "Pack" or r.kind == "Jackpot" then
		local pk = Config.Pack(r.id)
		if pk then
			out.pack = Cards.open(prof, pk)
		end
		if r.kind == "Jackpot" then
			prof.Gems += r.n
		end
	end
	return out
end
Remotes.Daily.OnServerEvent:Connect(function(p: Player)
	local prof = DataService.get(p)
	if not prof or prof.DailyPending <= 0 then
		return
	end
	local r = Config.DailyRewards[prof.DailyPending]
	prof.DailyPending = 0
	if r then
		prof._player, prof._rewardSku = p, "DailyReward"
		local res = grantReward(prof, r)
		prof._player, prof._rewardSku = nil, nil
		Track.custom(p, "DailyRewardClaimed", prof.Streak or 2)
		Remotes.Daily:FireClient(p, res)
		if res.pack then
			Remotes.PackOpened:FireClient(p, res.pack)
		end
	end
	Profiles.push(p)
	task.spawn(DataService.save, p)
end)
local lastSpin: { [Player]: number } = {}
Remotes.Spin.OnServerEvent:Connect(function(p: Player)
	local prof = DataService.get(p)
	if not prof or prof.Level < Config.Unlocks.Wheel or ActiveBattles.byPlayer[p] then
		return
	end
	local now = os.clock()
	if lastSpin[p] and now - lastSpin[p] < 3 then
		return
	end
	local day = utcDay()
	if prof.PlayDay ~= day then
		prof.PlayDay, prof.PlayToday = day, 0
	end
	if prof.PlayToday >= Config.Wheel.FreeAfter and prof.FreeSpinDay ~= day then
		prof.FreeSpinDay = day -- today's free spin
	elseif prof.Spins > 0 then
		prof.Spins -= 1 -- a bought spin
	else
		return
	end
	lastSpin[p] = now
	local total = 0
	for _, s in Config.Wheel.slices do
		total += s.w
	end
	local roll, acc, idx = rng:NextNumber(0, total), 0, #Config.Wheel.slices
	for i, s in Config.Wheel.slices do
		acc += s.w
		if roll <= acc then
			idx = i
			break
		end
	end
	prof._player, prof._rewardSku = p, "LuckyWheel"
	local res = grantReward(prof, Config.Wheel.slices[idx])
	prof._player, prof._rewardSku = nil, nil
	Track.custom(p, "WheelSpin", 1, Config.Wheel.slices[idx].kind)
	res.index = idx
	Remotes.Spin:FireClient(p, res) -- the client shows a won pack after the wheel stops
	Profiles.push(p)
	task.spawn(DataService.save, p)
end)
Players.PlayerRemoving:Connect(function(p: Player)
	lastSpin[p] = nil
end)
-- time played today (UTC): the free spin opens after Config.Wheel.FreeAfter seconds
task.spawn(function()
	while true do
		task.wait(5)
		local day = utcDay()
		for _, p in Players:GetPlayers() do
			local prof = DataService.get(p)
			if prof then
				if prof.PlayDay ~= day then
					prof.PlayDay, prof.PlayToday = day, 0
				end
				local before = prof.PlayToday
				prof.PlayToday += 5
				if before < Config.Wheel.FreeAfter and prof.PlayToday >= Config.Wheel.FreeAfter then
					Profiles.push(p)
				end
			end
		end
	end
end)

return DailyRewards
