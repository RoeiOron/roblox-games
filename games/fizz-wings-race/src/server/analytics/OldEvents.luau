--!strict
-- Calls written before the analytics were redone, passed on under the new event names.

local AnalyticsService = game:GetService("AnalyticsService")

local TelemetryState = require(script.Parent.TelemetryState)
local PlayerGroups = require(script.Parent.PlayerGroups)
local Funnels = require(script.Parent.Funnels)
local EconomyEvents = require(script.Parent.EconomyEvents)
local Milestones = require(script.Parent.Milestones)

local OldEvents = {}

-- Old API (kept so every existing caller still works)
-- old Config.Funnel step -> onboarding step or milestone
local OLD_STEPS: { [string]: string } = {
	Joined = "Onboarding:Joined",
	FirstShake = "Milestone:FirstShake",
	FirstLaunch = "Milestone:FirstLaneLaunch",
	FirstBottle = "Milestone:FirstGearBought",
	FirstEgg = "Milestone:FirstEgg",
	Zone5 = "Milestone:LaneZone5",
	FirstRebirth = "Milestone:FirstRebirth",
}
function OldEvents.LogFunnel(player: Player, step: string)
	local target = OLD_STEPS[step]
	if not target then
		return
	end
	local kind, name = string.match(target, "^(%a+):(%w+)$")
	if kind == "Onboarding" then
		Funnels.Onboarding(player, name :: string)
	else
		Milestones.Milestone(player, name :: string)
	end
end

function OldEvents.HasLogged(player: Player, step: string): boolean
	local target = OLD_STEPS[step]
	local a = TelemetryState.analyticsOf(player)
	if not target or not a then
		return false
	end
	local kind, name = string.match(target, "^(%a+):(%w+)$")
	if kind == "Onboarding" then
		return a.onboarding[name :: string] == true
	end
	return a.milestones[name :: string] == true
end

-- old transaction names -> (transactionType, itemSku)
local OLD_TX: { [string]: { string } } = {
	Shake = { "Gameplay", "Shake" },
	Flight = { "Gameplay", "FlightAir" },
	FlightRings = { "Gameplay", "FlightRings" },
	FlightFinish = { "Gameplay", "LevelClear" },
	Rebirth = { "Gameplay", "RebirthReset" },
	Offline = { "TimedReward", "Offline" },
	Gift = { "TimedReward", "Gift" },
	Daily = { "TimedReward", "Daily" },
	Code = { "TimedReward", "Code" },
	RacePrize = { "Gameplay", "RaceWheel" },
	Bottle = { "Shop", "Bottle" },
	Wings = { "Shop", "Wings" },
	Egg = { "Shop", "Egg" },
	WinsPack = { "IAP", "WinsPack" },
	EventShop = { "Shop", "EventShop" },
}
function OldEvents.LogEconomy(
	player: Player,
	flow: string,
	currency: string,
	amount: number,
	endingBalance: number,
	transaction: string,
	itemSku: string?
)
	if currency == "Robux" then
		return -- Robux is logged once per real grant as the custom event RobuxPurchase (MonetizationService)
	end
	local map = OLD_TX[transaction]
	local txType = if map then map[1] else "Gameplay"
	local sku = itemSku or (if map then map[2] else transaction)
	EconomyEvents.Economy(player, flow, currency, amount, endingBalance, txType, sku)
end

function OldEvents.LogCustom(player: Player, name: string, value: number?)
	local f = PlayerGroups.Fields(player)
	TelemetryState.call("LogCustomEvent", `Custom {name} {value or 1}`, function()
		AnalyticsService:LogCustomEvent(player, name, value or 1, f)
	end)
end

return OldEvents
