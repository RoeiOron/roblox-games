--!strict
-- Prize wheel for the race winner. Offer(player): rolls the prize on the server, sends the strip to
-- the client (remote PrizeSpinOffer), the client spins it and presses CLAIM (PrizeSpinClaim) - or the
-- server claims after AutoClaimSeconds / on leave.
-- The grant is idempotent: a pending record is removed before RewardsService.Grant runs.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config: any = require(ReplicatedStorage.Shared.settings)
local PS: any = require(ReplicatedStorage.Shared.settings.features.PrizeSpinConfig)
local Format: any = require(ReplicatedStorage.Shared.logic.Format)
local Formulas: any = require(ReplicatedStorage.Shared.logic.Formulas)
local DataService: any = require(script.Parent.Parent.data.DataService)
local RemoteService: any = require(script.Parent.Parent.net.RemoteService)

local PrizeSpinService = { Priority = 91 }

type Prize = { Id: string, Kind: string, Label: string, Icon: string, Tier: string, Reward: any }

local pending: { [Player]: { prize: Prize, token: number } } = {}
local tokenCounter = 0
local offerRemote: RemoteEvent
local claimRemote: RemoteEvent
local claimedAt: { [Player]: number } = {}

local function ensureRemote(name: string): RemoteEvent
	local folder = ReplicatedStorage:WaitForChild("Remotes")
	local r = folder:FindFirstChild(name)
	if not (r and r:IsA("RemoteEvent")) then
		r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = folder
	end
	return r :: RemoteEvent
end

local function labelFor(template: any, bracket: any, profile: any, ctx: any): (string, any)
	local mult = bracket.Mult
	local kind = template.Kind
	if kind == "Fizz" then
		local reward = { Kind = "Fizz", SecondsOfAuto = template.SecondsOfAuto * mult }
		local amount = Formulas.RewardAmount(reward, ctx, profile.fizz)
		return `{Format.Number(amount)} Fizz`, reward
	elseif kind == "Wins" then
		local reward = { Kind = "Wins", ZoneWinsTimes = template.ZoneWinsTimes * mult }
		local amount = Formulas.RewardAmount(reward, ctx, profile.fizz)
		return `{Format.Number(amount)} Wins`, reward
	elseif kind == "Egg" then
		local egg = Config.Eggs[bracket.Egg]
		local name = if egg and egg.Name then egg.Name else bracket.Egg
		return `Free {name}`, { Kind = "Egg", Egg = bracket.Egg }
	end
	local names = Config.Rewards.BoostNames
	return `{names[template.Boost] or template.Boost} {math.floor(template.Seconds / 60)}m`,
		{ Kind = "Boost", Boost = template.Boost, Seconds = template.Seconds }
end

local function buildPrizes(player: Player): { Prize }?
	local profile = DataService.Get(player)
	if not profile then
		return nil
	end
	local ShakeService: any = require(script.Parent.Parent.shaking.ShakeService)
	local ctx = ShakeService.BuildContext(player, profile)
	local bracket = PS.BracketFor(profile.rebirths or 0)
	local list: { Prize } = {}
	for _, t in ipairs(PS.Prizes) do
		local label, reward = labelFor(t, bracket, profile, ctx)
		table.insert(
			list,
			{
				Id = t.Id,
				Kind = t.Kind,
				Label = label,
				Icon = PS.TileIcons[t.Kind] or "🎁",
				Tier = t.Tier,
				Reward = reward,
				Weight = t.Weight,
			} :: any
		)
	end
	return list
end

local function roll(list: { any }): any
	local total = 0
	for _, p in ipairs(list) do
		total += p.Weight
	end
	local pick = math.random() * total
	for _, p in ipairs(list) do
		pick -= p.Weight
		if pick <= 0 then
			return p
		end
	end
	return list[1]
end

local function grant(player: Player, how: string?)
	local rec = pending[player]
	if not rec then
		return
	end
	pending[player] = nil -- removed first: a second claim does nothing
	pcall(function() -- analytics: RaceEvent 6 (Auto = the timer or leaving)
		require(script.Parent.Parent.race.RaceEventService).Step(player, "WheelClaimed", how or "Auto")
	end)
	local prize = rec.prize
	local RewardsService: any = require(script.Parent.RewardsService)
	local ok, text = RewardsService.Grant(player, prize.Reward, "RacePrize")
	if not ok and prize.Kind == "Fizz" then -- full bar: pay the same value in Wins instead
		ok, text = RewardsService.Grant(
			player,
			{
				Kind = "Wins",
				ZoneWinsTimes = 15 * PS.BracketFor((DataService.Get(player) or { rebirths = 0 }).rebirths or 0).Mult,
			},
			"RacePrize"
		)
	end
	if player.Parent then
		RemoteService.Fire(
			"Notify",
			player,
			if ok and text then text else (string.gsub(PS.Ui.Got :: string, "{label}", prize.Label)),
			"LevelUp"
		)
	end
end

-- Sends the wheel to the player (the strip is built client-side from the tiles list; the server decides the winner).
function PrizeSpinService.Offer(player: Player)
	if pending[player] or not player.Parent then
		return
	end
	local list = buildPrizes(player)
	if not list then
		return
	end
	local win = roll(list)
	tokenCounter += 1
	local token = tokenCounter
	pending[player] = { prize = win, token = token }
	local tiles = {}
	for _, p in ipairs(list) do
		table.insert(tiles, { id = p.Id, label = p.Label, icon = p.Icon, tier = p.Tier })
	end
	offerRemote:FireClient(player, { tiles = tiles, winner = win.Id, token = token })
	pcall(function() -- analytics: RaceEvent 5
		require(script.Parent.Parent.race.RaceEventService).Step(player, "WonWheel")
	end)
	task.delay(PS.SpinSeconds + PS.AutoClaimSeconds, function()
		local rec = pending[player]
		if rec and rec.token == token then
			grant(player, "Auto")
		end
	end)
end

function PrizeSpinService:Init()
	offerRemote = ensureRemote("PrizeSpinOffer")
	claimRemote = ensureRemote("PrizeSpinClaim")
end

function PrizeSpinService:Start()
	claimRemote.OnServerEvent:Connect(function(player: Player, token: any)
		local now = os.clock()
		if now - (claimedAt[player] or 0) < 0.5 then
			return
		end
		claimedAt[player] = now
		local rec = pending[player]
		if rec and rec.token == token then
			grant(player, "Manual")
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		grant(player) -- a winner who leaves still gets the prize
		claimedAt[player] = nil
	end)
end

return PrizeSpinService
