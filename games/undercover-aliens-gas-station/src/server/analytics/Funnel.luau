--!strict
-- Funnel: the new-player journey for Creator Hub -> Analytics -> Funnels (onboarding funnel).
-- Roblox counts each player once per step, so returning players don't skew it; we also skip
-- repeats per server. Steps tied to the station's quest chain are logged for the station's OWNER only
-- (the save that runs the tutorial); lobby / arrival / intro steps are logged for everyone.
-- Never fails the game: every call is wrapped in pcall.

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")

local Funnel = {}

-- step order = the funnel's order on the dashboard. Renumbering splits the data: set the dashboard's
-- date range to start at the update. renumbered once for the new tutorial order: open + serve now come
-- before the order.
local STEPS: { { string } } = {
	{ "lobby", "Joined lobby" },
	{ "station", "Arrived at station" },
	{ "intro", "Finished intro" },
	{ "open", "Opened the store" },
	{ "sale", "Served 3 customers" },
	{ "order", "Ordered stock" },
	{ "pickup", "Picked up a box" },
	{ "stock", "Stocked a shelf" },
	{ "refill", "Poured fuel" },
	{ "fuel", "Refueled 2 cars" },
	{ "day1", "Finished day 1" },
	{ "trash", "Analysed trash" },
	{ "goo", "Scrubbed goo" },
	{ "day2", "Started day 2" },
	{ "day3", "Started day 3" },
	{ "day5", "Started day 5" },
	{ "day10", "Started day 10" },
}
local index: { [string]: number } = {}
for i, s in STEPS do
	index[s[1]] = i
end

-- quest chain key (Objectives) -> funnel step, logged when that quest is completed
local QUEST: { [string]: string } = {
	order = "order",
	pickup = "pickup",
	stock = "stock",
	refill = "refill",
	open = "open",
	sale = "sale",
	fuel = "fuel",
	dayEnd = "day1",
	trash = "trash",
	goo = "goo",
}
local DAYS: { [number]: string } = { [2] = "day2", [3] = "day3", [5] = "day5", [10] = "day10" }

local done: { [Player]: { [number]: boolean } } = {}
local owner: Player? = nil

function Funnel.step(plr: Player?, key: string)
	local n = index[key]
	if not plr or not plr.Parent or not n then
		return
	end
	local mine = done[plr]
	if not mine then
		mine = {}
		done[plr] = mine
	end
	if mine[n] then
		return
	end
	mine[n] = true
	plr:SetAttribute("FunnelLast", STEPS[n][2]) -- for testing: the last step logged for this player
	local ok, err = pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(plr, n, STEPS[n][2])
	end)
	if not ok then
		warn("[Funnel] step failed:", key, err)
	end
end

-- one-off events (Analytics -> Custom events), e.g. "IntroSkipped"
function Funnel.event(plr: Player?, name: string, value: number?)
	if not plr or not plr.Parent then
		return
	end
	local ok, err = pcall(function()
		AnalyticsService:LogCustomEvent(plr, name, value or 1)
	end)
	if not ok then
		warn("[Funnel] event failed:", name, err)
	end
end

-- station steps go to the owner
function Funnel.setOwner(plr: Player?)
	owner = plr
end

function Funnel.questDone(questKey: string)
	if questKey == "wreck" then
		Funnel.event(owner, "SalvageDone") -- not a funnel step: steps can't be renumbered
	end
	local k = QUEST[questKey]
	if k then
		Funnel.step(owner, k)
	end
end

function Funnel.dayStarted(day: number)
	local k = DAYS[day]
	if k then
		Funnel.step(owner, k)
	end
end

Players.PlayerRemoving:Connect(function(plr)
	done[plr] = nil
end)

return Funnel
