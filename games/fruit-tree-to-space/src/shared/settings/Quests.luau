--!strict
-- Daily quests.

local Quests = {}

-- DAILY QUESTS. 3 small goals a day (UTC day, like Playtime), picked from Pool per player + day
-- (QuestService). Each one pays RewardMult x your next upgrade price when done (automatic); all 3 =
-- Bonus (cash + a drink). "New quests tomorrow" is the reason to come back. Goal scales with nothing
-- on purpose: the reward scales with your tree instead (Config.PlaytimeCash).
Quests.Quests = {
	PerDay = 3,
	RewardMult = 0.6,
	BonusMult = 1.5,
	BonusItem = "CashShake",
	Pool = {
		{ Key = "Pick", Icon = "🍎", Text = "Pick %d fruit", Goal = 40 },
		{ Key = "Sell", Icon = "💰", Text = "Sell your basket %d times", Goal = 6 },
		{ Key = "Grow", Icon = "🌳", Text = "Grow your tree %d times", Goal = 2 },
		{ Key = "Play", Icon = "⏱️", Text = "Play for %d minutes", Goal = 10 },
		{ Key = "Hatch", Icon = "🥚", Text = "Hatch %d pets", Goal = 2 },
		{ Key = "Crate", Icon = "📦", Text = "Collect your pets' crate %d times", Goal = 2, NeedPets = true },
	},
}
function Quests.QuestByKey(key: string)
	for _, q in Quests.Quests.Pool do
		if q.Key == key then
			return q
		end
	end
	return nil
end
-- "Pick:12:0,Sell:6:1,Play:3:0" -> { {key, prog, done}, ... } (both sides read it)
function Quests.ParseQuests(s: string): { { key: string, prog: number, done: boolean } }
	local out = {}
	for key, prog, done in string.gmatch(s or "", "(%a+):(%d+):([01])") do
		if Quests.QuestByKey(key) then
			table.insert(out, { key = key, prog = tonumber(prog) or 0, done = done == "1" })
		end
	end
	return out
end

return Quests
