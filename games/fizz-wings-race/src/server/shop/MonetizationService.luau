--!strict
-- The shop as other services see it: passes, purchases, offers and boosts.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config: any = require(ReplicatedStorage.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local StateService = require(script.Parent.Parent.data.StateService)

local ShopState = require(script.Parent.ShopState)
local Purchases = require(script.Parent.Purchases)
local NeedPacks = require(script.Parent.NeedPacks)
local UltraOffer = require(script.Parent.UltraOffer)
local ShopChecks = require(script.Parent.ShopChecks)

local ServerBoost = require(script.Parent.ServerBoost)

local Passes = require(script.Parent.Passes)
export type PassMultipliers = Passes.PassMultipliers

local MonetizationService = { Priority = 10 }

-- Lifecycle
function MonetizationService:Init()
	for key, pass in pairs(Config.Passes) do
		if ShopState.validId(pass.Id) then
			ShopState.passById[pass.Id] = key
		end
	end
	for key, product in pairs(Config.Products) do
		if ShopState.validId(product.Id) then
			ShopState.productById[product.Id] = key
		end
	end
	ShopChecks.auditProducts()
end

function MonetizationService:Start()
	local function onPlayerAdded(player: Player)
		if ShopState.owned[player] then
			return
		end
		ShopState.owned[player] = {}
		task.spawn(Passes.loadPasses, player)
		task.spawn(ShopChecks.checkPolicy, player)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in ipairs(Players:GetPlayers()) do
		onPlayerAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		ShopState.owned[player] = nil
		ShopState.sessionStart[player] = nil
		ShopState.lastAutoPrompt[player] = nil
	end)

	DataService.OnLoaded(function(player)
		ShopState.sessionStart[player] = os.clock()
		StateService.SetSession(player, "ultraOfferEnds", 0)
		StateService.SetSession(player, "serverBoostEnds", ShopState.serverBoostEnds) -- joined during a SERVER BOOST
		ShopState.publish(player) -- the snapshot carries passes (may still be loading; loadPasses publishes again)
		UltraOffer.checkUltra(player) -- shows an offer that was still running when they left
	end)

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(Passes.onPassPurchaseFinished)
	MarketplaceService.ProcessReceipt = Purchases.processReceipt
	RemoteService.Connect("NeedWins", NeedPacks.onNeedWins)
	if RunService:IsStudio() then
		RemoteService.Connect("StudioTestBuy", ShopChecks.onStudioTestBuy) -- never connected on live servers
	end

	task.spawn(function()
		while true do
			task.wait(ShopState.M.UltraCheckSeconds)
			for _, player in ipairs(Players:GetPlayers()) do
				task.spawn(UltraOffer.checkUltra, player)
			end
		end
	end)

	local ok, err = pcall(ShopChecks.registerAdmin)
	if not ok then
		warn(`[MonetizationService] Admin commands not registered: {err}`)
	end
end

MonetizationService.PassesChanged = ShopState.PassesChanged
MonetizationService.FlightRetryPaid = ShopState.FlightRetryPaid
MonetizationService.HasPass = Passes.HasPass
MonetizationService.GetOwnedPasses = Passes.GetOwnedPasses
MonetizationService.GetPassMultipliers = Passes.GetPassMultipliers
MonetizationService.SetPassOwned = Passes.SetPassOwned
MonetizationService.HandleReceipt = Purchases.HandleReceipt
MonetizationService.PickWinsPack = NeedPacks.PickWinsPack
MonetizationService.OfferWinsFor = NeedPacks.OfferWinsFor
MonetizationService.PickFizzPack = NeedPacks.PickFizzPack
MonetizationService.OfferFizzFor = NeedPacks.OfferFizzFor
MonetizationService.StartServerBoost = ServerBoost.StartServerBoost
MonetizationService.ServerBoostActive = ServerBoost.ServerBoostActive
MonetizationService.StartUltraOffer = UltraOffer.StartUltraOffer

return MonetizationService
