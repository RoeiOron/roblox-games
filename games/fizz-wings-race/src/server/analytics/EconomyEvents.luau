--!strict
-- Earning and spending. Small amounts are added up and sent together.

local AnalyticsService = game:GetService("AnalyticsService")

local TelemetryState = require(script.Parent.TelemetryState)
local PlayerGroups = require(script.Parent.PlayerGroups)

local EconomyEvents = {}

-- Economy (Gameplay sources batched; everything else at once)
local FLOW: { [string]: Enum.AnalyticsEconomyFlowType } = {
	Source = Enum.AnalyticsEconomyFlowType.Source,
	Sink = Enum.AnalyticsEconomyFlowType.Sink,
}
local TX: { [string]: string } = {}
for _, item in ipairs(Enum.AnalyticsEconomyTransactionType:GetEnumItems()) do
	TX[item.Name] = item.Name
end

local function sendEconomy(
	player: Player,
	flow: string,
	currency: string,
	amount: number,
	balance: number,
	txType: string,
	sku: string,
	fields: { [string]: string }
)
	TelemetryState.call(
		"LogEconomyEvent",
		`Economy {flow} {currency} {math.floor(amount)} bal={math.floor(balance)} {txType} {sku} {TelemetryState.describe(
			fields
		)}`,
		function()
			AnalyticsService:LogEconomyEvent(player, FLOW[flow], currency, amount, balance, txType, sku, fields)
		end
	)
end

function EconomyEvents.flushEconomy(player: Player)
	local list = TelemetryState.economy[player]
	if not list then
		return
	end
	TelemetryState.economy[player] = {}
	for key, b in pairs(list) do
		local flow, currency, txType, sku = string.match(key, "^([^|]*)|([^|]*)|([^|]*)|(.*)$")
		if flow and b.amount > 0 then
			sendEconomy(
				player,
				flow,
				currency :: string,
				b.amount,
				b.balance,
				txType :: string,
				sku :: string,
				b.fields
			)
		end
	end
end

function EconomyEvents.Economy(
	player: Player,
	flow: string,
	currency: string,
	amount: number,
	endingBalance: number?,
	txType: string,
	sku: string?,
	fields: { [string]: string }?,
	now: boolean? -- true = log at once even when it is a Gameplay source (a level reward)
)
	if not FLOW[flow] or type(amount) ~= "number" or amount ~= amount or amount <= 0 or amount == math.huge then
		return
	end
	local tx = TX[txType] or "Gameplay"
	local balance = if type(endingBalance) == "number"
			and endingBalance == endingBalance
			and endingBalance >= 0
			and endingBalance ~= math.huge
		then endingBalance
		else 0
	local f = fields or PlayerGroups.Fields(player, TelemetryState.levelOf[player] or "None")
	local item = sku or "None"
	if flow == "Source" and tx == "Gameplay" and not now then -- many per second: summed, flushed every FlushSeconds
		local list = TelemetryState.economy[player]
		if not list then
			list = {}
			TelemetryState.economy[player] = list
		end
		local key = `{flow}|{currency}|{tx}|{item}`
		local b = list[key]
		if b then
			b.amount += amount
			b.balance = balance
			b.fields = f
		else
			list[key] = { amount = amount, balance = balance, fields = f }
		end
		return
	end
	sendEconomy(player, flow, currency, amount, balance, tx, item, f)
end

return EconomyEvents
