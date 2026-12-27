--!strict
-- Checks the product list on start, the rules of the player's country, and the admin commands.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config: any = require(ReplicatedStorage.Shared.settings)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local StateService = require(script.Parent.Parent.data.StateService)
local TelemetryService = require(script.Parent.Parent.analytics.TelemetryService)

local ShopState = require(script.Parent.ShopState)
local Passes = require(script.Parent.Passes)
local Purchases = require(script.Parent.Purchases)
local ServerBoost = require(script.Parent.ServerBoost)
local UltraOffer = require(script.Parent.UltraOffer)

local ShopChecks = {}

-- Policy
function ShopChecks.auditProducts()
	for key, product in pairs(Config.Products) do
		if not ShopState.M.DeterministicKinds[product.Kind] then
			warn(
				`[MonetizationService] Product {key} has Kind "{product.Kind}": only fixed rewards may be sold for Robux`
			)
		end
	end
end

function ShopChecks.checkPolicy(player: Player)
	local ok, info = ShopState.withRetries("GetPolicyInfoForPlayerAsync", function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	if player.Parent ~= Players then
		return
	end
	-- Wins can be bought (Wins Packs) and spent on eggs (random pets) = paid random items, indirectly.
	-- Restricted players get no Wins Pack prompts (server: OfferWinsFor, client: Store.PromptProduct).
	-- If the policy lookup fails, the safe answer (restricted) is used.
	local restricted = true
	if ok and type(info) == "table" then
		restricted = info.ArePaidRandomItemsRestricted == true
	end
	StateService.SetSession(player, "paidRandomRestricted", restricted)
end

-- Admin test commands
local function findKey(map: { [string]: any }, wanted: string?): string?
	local lower = string.lower(wanted or "")
	for key in pairs(map) do
		if string.lower(key) == lower then
			return key
		end
	end
	return nil
end

function ShopChecks.registerAdmin()
	local AdminService: any = require(script.Parent.Parent.admin.AdminService)
	AdminService.RegisterCommand("pass", function(player: Player, args: { string })
		local key = findKey(Config.Passes, args[1])
		if not key then
			return "Usage: /pass PassKey [off] (see Config.Passes)"
		end
		local on = string.lower(args[2] or "") ~= "off"
		Passes.SetPassOwned(player, key, on)
		return `{key} {if on then "ON" else "OFF"} (this session only)`
	end)
	AdminService.RegisterCommand("buy", function(player: Player, args: { string })
		local key = findKey(Config.Products, args[1])
		if not key then
			return "Usage: /buy ProductKey [receiptId] (see Config.Products)"
		end
		local receipt = ShopState.M.TestReceiptPrefix .. (args[2] or HttpService:GenerateGUID(false))
		local decision = Purchases.HandleReceipt(player, key, receipt)
		return `{key}: {decision.Name}`
	end)
	AdminService.RegisterCommand("serverboost", function(player: Player, args: { string })
		local seconds = tonumber(args[1]) or Config.Products.ServerBoost.Seconds
		ServerBoost.StartServerBoost(player, seconds)
		return `SERVER BOOST +{seconds}s`
	end)
	AdminService.RegisterCommand("ultra", function(player: Player)
		UltraOffer.StartUltraOffer(player)
		return "ULTRA PACK offer started"
	end)
end

-- Studio only: an admin "buys" a product / pass that has no Creator Hub Id yet, so the buttons can be tried for free.
function ShopChecks.onStudioTestBuy(player: Player, kind: any, key: any)
	if not RunService:IsStudio() or not RemoteService.Is.String(kind, 10) or not RemoteService.Is.String(key, 40) then
		return
	end
	local AdminService: any = require(script.Parent.Parent.admin.AdminService)
	if not AdminService.IsAdmin(player) then
		return
	end
	if kind == "Product" then
		local productKey = findKey(Config.Products, key)
		if productKey and not ShopState.validId(Config.Products[productKey].Id) then
			Purchases.HandleReceipt(
				player,
				productKey,
				ShopState.M.TestReceiptPrefix .. HttpService:GenerateGUID(false)
			)
		end
	elseif kind == "Pass" then
		local passKey = findKey(Config.Passes, key)
		if
			passKey
			and not ShopState.validId(Config.Passes[passKey].Id)
			and Passes.SetPassOwned(player, passKey, true)
		then
			ShopState.notify(
				player,
				ShopState.fill(ShopState.T.PassUnlocked, { name = Config.Passes[passKey].Name }),
				"Good"
			)
			TelemetryService.Purchased(player, passKey, Config.Passes[passKey].Price, true) -- a Studio test buy: Robux events skipped
		end
	end
end

return ShopChecks
