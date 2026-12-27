--!strict
-- Daily reward and lucky wheel.

local Shop = require(script.Parent.Shop)

local DailyRewards = {}

-- DAILY REWARD: from the 2nd day in a row; day 2..7, then it loops back to the day-2 reward. Missing a
-- day restarts at day 2 (for players who already played before).
DailyRewards.DailyRewards = {
	{ kind = "Coins", n = 200 },
	{ kind = "Gems", n = 10 },
	{ kind = "Tokens", n = 25 },
	{ kind = "Coins", n = 400 },
	{ kind = "Gems", n = 20 },
	{ kind = "Pack", id = "Red" }, -- day 7: BIG SQUAD PACK
}

-- LUCKY WHEEL: from level Config.Unlocks.Wheel. One free spin a day after FreeAfter seconds of play
-- that day (UTC), extra spins 35 R$ (developer product). Slice size = chance (w out of 100). Rough
-- value per spin ~48 gems (35 R$ ~ 70 gems).
DailyRewards.Wheel = {
	product = 3719198995,
	robux = 35,
	FreeAfter = 30 * 60,
	slices = {
		{ kind = "Coins", n = 300, w = 22, color = Color3.fromRGB(250, 196, 40) },
		{ kind = "Gems", n = 15, w = 18, color = Color3.fromRGB(236, 72, 120) },
		{ kind = "Tokens", n = 30, w = 16, color = Color3.fromRGB(165, 95, 230) },
		{ kind = "Coins", n = 800, w = 12, color = Color3.fromRGB(245, 150, 40) },
		{ kind = "Gems", n = 40, w = 10, color = Color3.fromRGB(70, 200, 230) },
		{ kind = "Pack", id = "Red", w = 10, color = Color3.fromRGB(224, 69, 69) },
		{ kind = "Tokens", n = 100, w = 9, color = Color3.fromRGB(64, 140, 235) },
		{ kind = "Jackpot", id = "Orange", n = 300, w = 3, color = Color3.fromRGB(30, 30, 40) }, -- MEGA SQUAD PACK + 300 gems
	},
}
function DailyRewards.RewardText(r: any): string
	if r.kind == "Pack" then
		local p = Shop.Pack(r.id)
		return if p then p.name else "SQUAD PACK"
	end
	if r.kind == "Jackpot" then
		return "JACKPOT! MEGA PACK + " .. r.n .. " GEMS"
	end
	return r.n .. " " .. string.upper(r.kind)
end

return DailyRewards
