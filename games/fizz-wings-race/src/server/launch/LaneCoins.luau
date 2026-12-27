--!strict
-- Coins and rings in the air. The server decides what was picked up.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local DataService = require(script.Parent.Parent.data.DataService)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local TelemetryService = require(script.Parent.Parent.analytics.TelemetryService)
local LC: any = require(ReplicatedStorage.Shared.settings.features.LaneConfig) -- lane air minigame (steer, coins, rings)

local LaunchState = require(script.Parent.LaunchState)
type Runtime = LaunchState.Runtime

local Pads = require(script.Parent.Pads)

local LaneCoins = {}

-- Coins / rings: pick-ups are decided here from the server-moved position (the client only draws them)
function LaneCoins.collectAir(player: Player, air: any, position: Vector3, alpha: number)
	for _, coin in ipairs(air.coins) do
		if not coin.got and (coin.pos - position).Magnitude <= LC.CoinRadius then
			coin.got = true
			air.coinsGot += 1
			RemoteService.Fire("LaneAir", player, { kind = "Coin", id = coin.id, n = air.coinsGot })
		end
	end
	for _, ring in ipairs(air.rings) do
		if not ring.done and alpha >= ring.alpha - LC.RingWindow then
			if (ring.pos - position).Magnitude <= LC.RingRadius then
				ring.done = true
				air.mult += ring.mult - 1
				RemoteService.Fire("LaneAir", player, { kind = "Ring", id = ring.id, mult = air.mult })
			elseif alpha > ring.alpha + LC.RingWindow then
				ring.done = true
				RemoteService.Fire("LaneAir", player, { kind = "RingMiss", id = ring.id })
			end
		end
	end
end

-- Landing: pay the coins (Fizz, obeys the cap) and the ring bonus (extra Wins on this launch)
function LaneCoins.awardAir(player: Player, rt: Runtime)
	local air = rt.air
	rt.air = nil
	local profile = DataService.Get(player)
	if not air or not profile then
		return
	end
	local fizzGain, extraWins, gained = 0, 0, 0
	if air.coinsGot > 0 then
		fizzGain = air.coinsGot * LC.CoinShakes * Formulas.FizzPerShake(Pads.context(player, profile, rt.worldId))
	end
	local pending = rt.pending
	if air.mult > 1 and pending then
		extraWins = math.floor(pending.wins * (air.mult - 1) + 0.5)
	end
	if fizzGain > 0 or extraWins > 0 then
		DataService.Update(player, function(p)
			if fizzGain > 0 then
				local before = p.fizz
				p.fizz = Formulas.ClampFizz(p.fizz, fizzGain, p.rebirths)
				gained = p.fizz - before
				p.totalFizzEarned += gained
			end
			if extraWins > 0 then
				p.wins += extraWins
				p.totalWinsEarned += extraWins
			end
		end)
		if pending then
			pending.wins += extraWins
		end
		if gained > 0 then
			TelemetryService.LogEconomy(player, "Source", "Fizz", gained, profile.fizz, "LaneCoins")
		end
	end
	local text = (
		string.gsub(string.gsub(LC.Ui.Summary, "{coins}", tostring(air.coinsGot)), "{total}", tostring(#air.coins))
	)
	text = (string.gsub(text, "{fizz}", Format.Number(gained)))
	if extraWins > 0 then
		text ..= (string.gsub(
			string.gsub(LC.Ui.Bonus, "{mult}", tostring(air.mult)),
			"{wins}",
			Format.Number(extraWins)
		))
	end
	RemoteService.Fire("LaneAir", player, { kind = "End" })
	RemoteService.Fire("Notify", player, text, "Good")
end

return LaneCoins
