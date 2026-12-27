--!strict
-- Client purchase helpers (no Init/Start). The server grants everything (MonetizationService); this only prompts.
--   Store.Owns(passKey) -> boolean                 replicated `passes` (bundles already expanded by the server)
--   Store.PromptPass(passKey)                       owned -> toast, Id 0 -> "COMING SOON!" (in Studio: free admin test purchase)
--   Store.PromptProduct(productKey)                 Id 0 -> "COMING SOON!" (in Studio: free admin test purchase); FinishTriple needs a clear
--                                                   this session (session `lastFinishWins`)
--   Store.PriceText(isPass, key) -> string          "R$149": the Roblox price once fetched, else the Config price
--   Store.FetchPrices(onDone?)                      GetProductInfo for every Id > 0, once, cached (async)
--   Store.BoostLeft(boostKey) -> number             seconds left on fizz2x / wins2x (0 = off)

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Formulas: any = require(ReplicatedStorage.Shared.logic.Formulas)
local PopupController = require(script.Parent.Parent.ui.PopupController)
local StateController = require(script.Parent.StateController)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local M = Config.Monetization
local localPlayer = Players.LocalPlayer

local Store = {}

local prices: { [string]: number } = {} -- "pass:Key" / "product:Key" -> Robux
local fetching = false
local fetched = false

-- Analytics: every purchase prompt is reported to the server (AnalyticsReport "PromptedPurchase", sku,
-- entry) with WHERE the buy flow was opened (AnalyticsConfig.AllowedEntries). Callers that know it
-- call Store.SetEntry(entry) right before; otherwise the entry comes from the Sku.
local entryNow: string? = nil
local entryAt = 0
local DEFAULT_ENTRY: { [string]: string } = {
	WinsTriple = "FinishTriple",
	RebirthSkip = "RebirthSkip",
	OfflineBoost = "OfflineClaim10x",
	DoubleFizz = "HudOffer2xFizz",
	TwoXWins = "HudOffer2xWins",
	AutoRebirth = "HudAutoOffer",
	TripleHatch = "HatchPanel",
	TitanBundle = "TitanPodium",
	ColaCatPet = "ExclusivePetPodium",
	HalloweenBundle = "EventShop",
}
local PREFIX_ENTRY: { { string } } = {
	{ "FlightRetry", "RetryRing" },
	{ "GearBottle", "BackpackRobux" },
	{ "GearWings", "BackpackRobux" },
	{ "FizzPack", "HudPack" },
	{ "WinsPack", "HudShop" },
	{ "TrainPad", "TrainingPad" },
}

function Store.SetEntry(entry: string)
	entryNow = entry
	entryAt = os.clock()
end

local function entryFor(key: string): string
	if entryNow and os.clock() - entryAt < 30 then
		return entryNow
	end
	if DEFAULT_ENTRY[key] then
		return DEFAULT_ENTRY[key]
	end
	for _, row in ipairs(PREFIX_ENTRY) do
		if string.sub(key, 1, #row[1]) == row[1] then
			return row[2]
		end
	end
	return "Unknown"
end

function Store.Report(key: string, a1: any?, a2: any?)
	local folder = ReplicatedStorage:FindFirstChild("Remotes")
	local remote = folder and folder:FindFirstChild("AnalyticsReport")
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer(key, a1, a2)
	end
end

local function validId(id: any): boolean
	return type(id) == "number" and id > 0
end

-- Studio only: an entry without a Creator Hub Id is "bought" for free through the admin test remote, so the buttons can be tried.
-- The server checks again (Studio + admin + Id 0). Live servers return false and the caller shows COMING SOON.
local function studioTestBuy(kind: string, key: string): boolean
	if not RunService:IsStudio() then
		return false
	end
	local folder = ReplicatedStorage:FindFirstChild("Remotes")
	local remote = if folder then folder:FindFirstChild("StudioTestBuy") else nil
	if not remote or not remote:IsA("RemoteEvent") then
		return false
	end
	(remote :: RemoteEvent):FireServer(kind, key)
	return true
end

function Store.Owns(passKey: string): boolean
	return Formulas.HasPass(StateController.GetValue("passes"), passKey)
end

function Store.PromptPass(passKey: string)
	local pass = Config.Passes[passKey]
	if not pass then
		return
	end
	if Store.Owns(passKey) then
		PopupController.Toast(UiKit.Fill(Config.Toasts.AlreadyOwned, { name = pass.Name }), "Default")
		return
	end
	if not validId(pass.Id) then
		if RunService:IsStudio() then
			Store.Report("PromptedPurchase", passKey, entryFor(passKey))
		end
		if not studioTestBuy("Pass", passKey) then
			PopupController.Toast(Config.Toasts.ComingSoon, "Default")
		end
		return
	end
	Store.Report("PromptedPurchase", passKey, entryFor(passKey))
	MarketplaceService:PromptGamePassPurchase(localPlayer, pass.Id)
end

function Store.PromptProduct(productKey: string)
	local product = Config.Products[productKey]
	if not product then
		return
	end
	if product.Kind == "Fizz" or product.Kind == "DoubleFizz" then
		local fizz = tonumber(StateController.GetValue("fizz")) or 0
		local rebirths = tonumber(StateController.GetValue("rebirths")) or 0
		if fizz >= Formulas.FizzCap(rebirths) then
			PopupController.Toast(Config.Toasts.PackBarFull, "Default") -- a bar fill would add nothing
			return
		end
	end
	if
		(product.Kind == "Wins" or product.Kind == "FinishTriple")
		and StateController.GetValue("paidRandomRestricted") == true
	then
		PopupController.Toast(Config.Toasts.NotAvailableHere, "Default") -- Paid random items policy
		return
	end
	if product.Kind == "FinishTriple" and (tonumber(StateController.GetValue("lastFinishWins")) or 0) <= 0 then
		PopupController.Toast(Config.Toasts.TripleNeedsFinish, "Default") -- the 3x pays on top of a clear you just made
		return
	end
	if not validId(product.Id) then
		if RunService:IsStudio() then
			Store.Report("PromptedPurchase", productKey, entryFor(productKey))
		end
		if not studioTestBuy("Product", productKey) then
			PopupController.Toast(Config.Toasts.ComingSoon, "Default")
		end
		return
	end
	Store.Report("PromptedPurchase", productKey, entryFor(productKey))
	MarketplaceService:PromptProductPurchase(localPlayer, product.Id)
end

function Store.PriceText(isPass: boolean, key: string): string
	local entry = if isPass then Config.Passes[key] else Config.Products[key]
	local price = prices[(if isPass then "pass:" else "product:") .. key] or (entry and entry.Price) or 0
	return string.format(Config.MapLabels.Price, Format.Comma(price))
end

local function fetchOne(isPass: boolean, key: string, id: number)
	local delay = M.RetryBaseDelay
	for attempt = 1, M.Retries do
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfo(
				id,
				if isPass then Enum.InfoType.GamePass else Enum.InfoType.Product
			)
		end)
		if ok and type(info) == "table" then
			local robux = tonumber(info.PriceInRobux)
			if robux then
				prices[(if isPass then "pass:" else "product:") .. key] = robux
			end
			return
		end
		if attempt < M.Retries then
			task.wait(delay)
			delay *= 2
		end
	end
end

function Store.FetchPrices(onDone: (() -> ())?)
	if fetched or fetching then
		if fetched and onDone then
			onDone()
		end
		return
	end
	fetching = true
	task.spawn(function()
		for key, pass in pairs(Config.Passes) do
			if validId(pass.Id) then
				fetchOne(true, key, pass.Id)
			end
		end
		for key, product in pairs(Config.Products) do
			if validId(product.Id) then
				fetchOne(false, key, product.Id)
			end
		end
		fetching = false
		fetched = true
		if onDone then
			onDone()
		end
	end)
end

function Store.BoostLeft(boostKey: string): number
	if boostKey == "server" then -- the server-wide boost (MonetizationService.StartServerBoost)
		return math.max(0, (tonumber(StateController.GetValue("serverBoostEnds")) or 0) - workspace:GetServerTimeNow())
	end
	local boosts = StateController.GetValue("boosts")
	local expiry = if type(boosts) == "table" then tonumber(boosts[boostKey]) or 0 else 0
	return math.max(0, expiry - workspace:GetServerTimeNow())
end

return Store
