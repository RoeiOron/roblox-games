--!strict
-- Background player-journey analytics. Nothing here is visible to players. Creator Hub > Analytics
--  * Custom events "LeftGame" (field 1 = where they were when they quit, 2 = level band, 3 = minutes band)
--    and "SessionEnd" (value = minutes; fields: battles band, result of the last battle, losses in a row)
--    and "BattleEnd" (value = seconds; fields: Won/Lost, mode, level band)
--  * Funnel "Battle" (every match): Started -> First Capture -> Half the Map -> Won -> Played Again
--  * Economy events for coins / gems / tokens (sources and sinks)
local AnalyticsService = game:GetService("AnalyticsService")

local Track = {}

local F1 = Enum.AnalyticsCustomFieldKeys.CustomField01.Name
local F2 = Enum.AnalyticsCustomFieldKeys.CustomField02.Name
local F3 = Enum.AnalyticsCustomFieldKeys.CustomField03.Name

local function safe(fn: () -> ())
	local ok, e = pcall(fn)
	if not ok then
		warn("[Track]", e)
	end
end

-- bands keep the number of distinct field values small (Roblox limits them)
function Track.levelBand(lv: number?): string
	local l = lv or 1
	if l <= 1 then
		return "L1"
	elseif l <= 3 then
		return "L2-3"
	elseif l <= 5 then
		return "L4-5"
	elseif l <= 10 then
		return "L6-10"
	elseif l <= 20 then
		return "L11-20"
	end
	return "L21+"
end
function Track.minutesBand(m: number): string
	if m < 1 then
		return "<1m"
	elseif m < 3 then
		return "1-3m"
	elseif m < 5 then
		return "3-5m"
	elseif m < 10 then
		return "5-10m"
	elseif m < 30 then
		return "10-30m"
	end
	return "30m+"
end
function Track.countBand(n: number): string
	if n <= 0 then
		return "0"
	elseif n == 1 then
		return "1"
	elseif n == 2 then
		return "2"
	elseif n <= 5 then
		return "3-5"
	end
	return "6+"
end

function Track.custom(p: Player, name: string, value: number?, f1: string?, f2: string?, f3: string?)
	safe(function()
		local fields = {}
		if f1 then
			fields[F1] = f1
		end
		if f2 then
			fields[F2] = f2
		end
		if f3 then
			fields[F3] = f3
		end
		AnalyticsService:LogCustomEvent(p, name, value or 1, fields)
	end)
end

function Track.step(p: Player, funnel: string, sessionId: string, step: number, stepName: string)
	safe(function()
		AnalyticsService:LogFunnelStepEvent(p, funnel, sessionId, step, stepName)
	end)
end

-- source = true when the player gains currency; ttype = Enum.AnalyticsEconomyTransactionType name
function Track.econ(
	p: Player,
	source: boolean,
	currency: string,
	amount: number,
	balance: number,
	ttype: string,
	sku: string?
)
	if amount <= 0 then
		return
	end
	safe(function()
		AnalyticsService:LogEconomyEvent(
			p,
			if source then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink,
			currency,
			math.floor(amount),
			math.floor(balance),
			ttype,
			sku
		)
	end)
end

Track.T = {
	Gameplay = Enum.AnalyticsEconomyTransactionType.Gameplay.Name,
	Shop = Enum.AnalyticsEconomyTransactionType.Shop.Name,
	IAP = Enum.AnalyticsEconomyTransactionType.IAP.Name,
	TimedReward = Enum.AnalyticsEconomyTransactionType.TimedReward.Name,
	Onboarding = Enum.AnalyticsEconomyTransactionType.Onboarding.Name,
}

return Track
