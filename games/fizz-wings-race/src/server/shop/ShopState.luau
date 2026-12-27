--!strict
-- What the shop files share: owned passes, running boosts and product lookups.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Formulas: any = require(ReplicatedStorage.Shared.logic.Formulas)
local Signal = require(ReplicatedStorage.Shared.logic.Signal)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local StateService = require(script.Parent.Parent.data.StateService)

local ShopState: any = {}

ShopState.PassesChanged = Signal.new()
ShopState.FlightRetryPaid = Signal.new() -- (player) a FlightRetry<price> receipt was granted and saved

ShopState.M = Config.Monetization
ShopState.ULTRA = Config.UltraPack
ShopState.PROMPTS = Config.Prompts
ShopState.T = Config.Toasts
ShopState.BOOST_KEYS = { "fizz2x", "wins2x" }

ShopState.owned = {} :: { [Player]: { [string]: boolean } } -- raw owned pass keys (not expanded)
ShopState.sessionStart = {} :: { [Player]: number } -- os.clock() when the data loaded
ShopState.lastAutoPrompt = {} :: { [Player]: number }
ShopState.inProgress = {} :: { [string]: boolean } -- receipt ids being granted right now
ShopState.passById = {} :: { [number]: string }
ShopState.productById = {} :: { [number]: string }
ShopState.serverBoostEnds = 0 -- unix time the SERVER BOOST ends (2x Fizz for everyone on this server); not saved, this server only

-- Helpers
function ShopState.fill(template: string, values: { [string]: string }): string
	return (string.gsub(template, "{(%w+)}", function(key)
		return values[key]
	end))
end

function ShopState.notify(player: Player, text: string, kind: string)
	RemoteService.Fire("Notify", player, text, kind)
end

-- pcall with Config.Monetization.Retries tries; delay starts at RetryBaseDelay and doubles.
function ShopState.withRetries(label: string, fn: () -> any): (boolean, any)
	local delay = ShopState.M.RetryBaseDelay
	local lastError: any = nil
	for attempt = 1, ShopState.M.Retries do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastError = result
		if attempt < ShopState.M.Retries then
			task.wait(delay)
			delay *= 2
		end
	end
	warn(`[MonetizationService] {label} failed: {lastError}`)
	return false, lastError
end

function ShopState.validId(id: any): boolean
	return type(id) == "number" and id > 0
end

-- ShakeService requires this module, so it is required lazily (it is loaded long before any purchase).
function ShopState.contextFor(player: Player, profile: any): any
	local ShakeService: any = require(script.Parent.Parent.shaking.ShakeService)
	return ShakeService.BuildContext(player, profile)
end

function ShopState.expanded(player: Player): { [string]: boolean }
	return Formulas.ExpandPasses(ShopState.owned[player])
end

function ShopState.publish(player: Player)
	if player.Parent ~= Players or not ShopState.owned[player] then
		return
	end
	local set = ShopState.expanded(player)
	StateService.SetSession(player, "passes", set)
	player:SetAttribute(ShopState.M.VipAttribute, set.VIP == true)
	ShopState.PassesChanged:Fire(player, set)
end

return ShopState
