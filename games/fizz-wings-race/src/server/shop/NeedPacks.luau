--!strict
-- Offers the smallest pack that covers what the player is missing.

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Formulas: any = require(ReplicatedStorage.Shared.logic.Formulas)
local DataService = require(script.Parent.Parent.data.DataService)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local StateService = require(script.Parent.Parent.data.StateService)
local TelemetryService = require(script.Parent.Parent.analytics.TelemetryService)

local ShopState = require(script.Parent.ShopState)

local NeedPacks = {}

-- Smart prompts
local function winsPacksBySize(): { string }
	local keys: { string } = {}
	for key, product in pairs(Config.Products) do
		if product.Kind == "Wins" then
			table.insert(keys, key)
		end
	end
	table.sort(keys, function(a, b)
		return Config.Products[a].Size < Config.Products[b].Size
	end)
	return keys
end

function NeedPacks.PickWinsPack(player: Player, missing: number): string?
	local profile = DataService.Get(player)
	if not profile or missing <= 0 then
		return nil
	end
	local ctx = ShopState.contextFor(player, profile)
	for _, key in ipairs(winsPacksBySize()) do
		if
			Formulas.WinsPackAmount(
				ctx,
				profile.fizz,
				Config.Products[key].Size,
				Config.Products[key].Cover,
				Config.Products[key].Times
			) >= missing
		then
			return key
		end
	end
	return nil
end

function NeedPacks.OfferWinsFor(player: Player, cost: number): string?
	local profile = DataService.Get(player)
	local start = ShopState.sessionStart[player]
	if not profile or not start or type(cost) ~= "number" then
		return nil
	end
	local missing = cost - profile.wins
	if missing <= 0 then
		return nil
	end
	if StateService.GetSession(player, "paidRandomRestricted") == true then
		return nil -- Wins buy eggs (random pets), so no Wins offers where paid random items are restricted
	end
	local clock = os.clock()
	if clock - start < Formulas.Seconds(ShopState.PROMPTS.NoAutoPromptFirstSeconds) then
		return nil
	end
	local last = ShopState.lastAutoPrompt[player]
	if last and clock - last < Formulas.Seconds(ShopState.PROMPTS.MinSecondsBetweenAuto) then
		return nil
	end
	local key = NeedPacks.PickWinsPack(player, missing)
	local product = key and Config.Products[key]
	if not product or not ShopState.validId(product.Id) then
		return nil -- nothing covers it, or the product has no Creator Hub ID yet
	end
	ShopState.lastAutoPrompt[player] = clock
	ShopState.notify(
		player,
		ShopState.fill(ShopState.T.WinsOffer, { missing = Format.Number(missing), name = product.Name }),
		"Default"
	)
	TelemetryService.Prompted(player, key :: string, "SmartWinsPrompt")
	local ok, err = pcall(function()
		MarketplaceService:PromptProductPurchase(player, product.Id)
	end)
	if not ok then
		warn(`[MonetizationService] PromptProductPurchase {key}: {err}`)
	end
	return key
end

-- Fizz Packs are bar fills (CapFraction x the cap, never more than the room left in the bar). Bottles cost Fizz, so a missing
-- amount can be covered by the smallest pack that is big enough.
local function fizzPacksBySize(): { string }
	local keys: { string } = {}
	for key, product in pairs(Config.Products) do
		if product.Kind == "Fizz" then
			table.insert(keys, key)
		end
	end
	table.sort(keys, function(a, b)
		return (Config.Products[a].CapFraction or 1) < (Config.Products[b].CapFraction or 1)
	end)
	return keys
end

function NeedPacks.PickFizzPack(player: Player, missing: number): string?
	local profile = DataService.Get(player)
	if not profile or missing <= 0 then
		return nil
	end
	local ctx = ShopState.contextFor(player, profile)
	local room = math.max(0, Formulas.FizzCap(profile.rebirths) - profile.fizz)
	for _, key in ipairs(fizzPacksBySize()) do
		local amount = math.min(
			Formulas.FizzPackAmount(ctx, Config.Products[key].CapFraction or 1, Config.Products[key].LevelShare),
			room
		)
		if amount >= missing then
			return key
		end
	end
	return nil
end

function NeedPacks.OfferFizzFor(player: Player, cost: number): string?
	local profile = DataService.Get(player)
	local start = ShopState.sessionStart[player]
	if not profile or not start or type(cost) ~= "number" then
		return nil
	end
	local missing = cost - profile.fizz
	if missing <= 0 then
		return nil
	end
	local clock = os.clock()
	if clock - start < Formulas.Seconds(ShopState.PROMPTS.NoAutoPromptFirstSeconds) then
		return nil
	end
	local last = ShopState.lastAutoPrompt[player]
	if last and clock - last < Formulas.Seconds(ShopState.PROMPTS.MinSecondsBetweenAuto) then
		return nil
	end
	local key = NeedPacks.PickFizzPack(player, missing)
	local product = key and Config.Products[key]
	if not product or not ShopState.validId(product.Id) then
		return nil -- nothing covers it (the bar can't hold that much yet), or the product has no Creator Hub ID yet
	end
	ShopState.lastAutoPrompt[player] = clock
	ShopState.notify(
		player,
		ShopState.fill(ShopState.T.FizzOffer, { missing = Format.Number(missing), name = product.Name }),
		"Default"
	)
	TelemetryService.Prompted(player, key :: string, "SmartFizzPrompt")
	local ok, err = pcall(function()
		MarketplaceService:PromptProductPurchase(player, product.Id)
	end)
	if not ok then
		warn(`[MonetizationService] PromptProductPurchase {key}: {err}`)
	end
	return key
end

-- NeedWins(kind, id, count): the client could not afford something (it does not send the request then).
-- The server works out the price itself; the client only says what it wanted.
function NeedPacks.onNeedWins(player: Player, kind: any, id: any, count: any)
	if
		kind == "Egg"
		and RemoteService.Is.String(id, 40)
		and RemoteService.Is.Integer(count, 1, Config.TripleHatchCount)
	then
		local egg = Formulas.GetEgg(id)
		if egg and not egg.Currency and (count == 1 or count == Config.TripleHatchCount) then -- event eggs: never a Robux offer
			NeedPacks.OfferWinsFor(player, egg.Price * count)
		end
	elseif kind == "Bottle" and RemoteService.Is.Integer(id, 1, #Config.Bottles) and not Config.Bottles[id].Event then
		NeedPacks.OfferWinsFor(player, Config.Bottles[id].Price) -- bottles cost Wins
	end
end

return NeedPacks
