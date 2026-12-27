--!strict
-- What players open, tap and buy.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local A = require(ReplicatedStorage.Shared.settings.features.AnalyticsConfig)
local RateLimiter = require(script.Parent.Parent.net.RateLimiter)
local DataService = require(script.Parent.Parent.data.DataService)

local TelemetryState = require(script.Parent.TelemetryState)
local PlayerGroups = require(script.Parent.PlayerGroups)
local Funnels = require(script.Parent.Funnels)
local Milestones = require(script.Parent.Milestones)

local ShopEvents: any = {}

-- Client reports (AnalyticsReport)

local reportLimiter = RateLimiter.new(A.Report.PerSecond, A.Report.Burst)
ShopEvents.offerShownAt = {} :: { [Player]: { [string]: number } }

-- which offer a Sku belongs to (FlightRetry<price> keys share one offer)
local function offerOf(sku: string): string?
	if string.sub(sku, 1, 11) == "FlightRetry" then
		return "RetryRing"
	end
	return A.OfferBySku[sku]
end

local function validSku(sku: any): boolean
	return type(sku) == "string" and #sku <= 40 and (Config.Products[sku] ~= nil or Config.Passes[sku] ~= nil)
end

-- ShopPurchase step 1 (Opened) for a new buy flow
function ShopEvents.ShopOpened(player: Player, entry: string, sku: string?)
	local fields = PlayerGroups.Fields(player, sku or "None", entry)
	Funnels.FunnelStart(player, "ShopPurchase", nil, fields)
	Funnels.FunnelStep(player, "ShopPurchase", "Opened", fields)
end

-- ShopPurchase step 2 + Offer step 2 (a purchase prompt was shown for sku)
function ShopEvents.Prompted(player: Player, sku: string, entry: string?)
	local open = TelemetryState.sessions[player]
	local shop = open and open.ShopPurchase
	if not shop or shop.last >= 2 then
		ShopEvents.ShopOpened(player, entry or "Unknown", sku)
		shop = (TelemetryState.sessions[player] :: any).ShopPurchase
	end
	local fields =
		PlayerGroups.Fields(player, sku, (shop.fields and shop.fields[TelemetryState.CF1]) or entry or "Unknown")
	shop.fields = fields
	shop.sku = sku
	Funnels.FunnelStep(player, "ShopPurchase", "Prompted", fields)
	local offer = offerOf(sku)
	local offerSession = open and open.Offer
	if offer and offerSession and offerSession.offer == offer then
		Funnels.FunnelStep(player, "Offer", "Tapped")
	end
end

-- ShopPurchase step 3 + Offer step 3 + RobuxPurchase. isTest = a Studio / admin test receipt (Robux events skipped)
function ShopEvents.Purchased(player: Player, sku: string, price: number, isTest: boolean)
	local open = TelemetryState.sessions[player]
	local shop = open and open.ShopPurchase
	local entry = if shop and shop.fields then shop.fields[TelemetryState.CF1] else nil
	if isTest then
		if TelemetryState.IS_STUDIO and A.Debug.Print then
			print(`[Analytics] skipped Robux events for test receipt {sku} (ShopPurchase 3, {A.Economy.RobuxEvent})`)
		end
	else
		if not shop or (shop :: any).sku ~= sku or shop.last < 2 then
			-- no matching open flow: log 1-3 under a new session (a purchase is never lost)
			local e = A.EntryByOffer[offerOf(sku) or ""] or "Unknown"
			ShopEvents.ShopOpened(player, e, sku)
			ShopEvents.Prompted(player, sku, e)
			entry = e
		end
		Funnels.FunnelStep(player, "ShopPurchase", "Purchased")
		Milestones.RobuxPurchase(player, sku, price, entry)
	end
	local offer = offerOf(sku)
	local offerSession = open and open.Offer
	if offer and offerSession and (offerSession :: any).offer == offer then
		Funnels.FunnelStep(player, "Offer", "Purchased")
	end
end

-- Offer step 1 (server- or client-side). HUD cards: once per player per offer per OfferShownSeconds.
function ShopEvents.OfferShown(player: Player, offer: string, throttle: boolean?)
	if throttle then
		local now = os.clock()
		local at = ShopEvents.offerShownAt[player]
		if not at then
			at = {}
			ShopEvents.offerShownAt[player] = at
		end
		if now - (at[offer] or -math.huge) < A.OfferShownSeconds then
			return
		end
		at[offer] = now
	end
	local fields = PlayerGroups.Fields(player, offer)
	Funnels.FunnelStart(player, "Offer", nil, fields)
	local s = (TelemetryState.sessions[player] :: any).Offer
	s.offer = offer
	Funnels.FunnelStep(player, "Offer", "Shown", fields)
end

function ShopEvents.OfferTapped(player: Player, offer: string)
	local open = TelemetryState.sessions[player]
	local s: any = open and open.Offer
	if not s or s.offer ~= offer then
		ShopEvents.OfferShown(player, offer) -- tapped a card whose Shown was throttled away: a new showing
		s = (TelemetryState.sessions[player] :: any).Offer
	end
	Funnels.FunnelStep(player, "Offer", "Tapped")
	ShopEvents.ShopOpened(player, A.EntryByOffer[offer] or "Unknown")
end

-- Hatch step 1
function ShopEvents.HatchPanelOpened(player: Player, eggId: string)
	local fields = PlayerGroups.Fields(player, eggId)
	Funnels.FunnelStart(player, "Hatch", nil, fields)
	local s = (TelemetryState.sessions[player] :: any).Hatch
	s.egg = eggId
	Funnels.FunnelStep(player, "Hatch", "PanelOpened", fields)
end

-- Hatch steps 2-4 (HatchEgg can only be sent from the open panel, so a missing PanelOpened report = a rate-limited one)
function ShopEvents.HatchStep(player: Player, eggId: string, key: string, uids: { string }?)
	local open = TelemetryState.sessions[player]
	local s: any = open and open.Hatch
	if not s or s.egg ~= eggId then
		if key ~= "HatchPressed" then
			return
		end
		ShopEvents.HatchPanelOpened(player, eggId)
		s = (TelemetryState.sessions[player] :: any).Hatch
	end
	if uids then
		s.uids = s.uids or {}
		for _, uid in ipairs(uids) do
			s.uids[uid] = true
		end
	end
	Funnels.FunnelStep(player, "Hatch", key)
end

function ShopEvents.PetEquipped(player: Player, uid: string)
	Milestones.Milestone(player, "FirstPetEquipped")
	local open = TelemetryState.sessions[player]
	local s: any = open and open.Hatch
	if s and s.uids and s.uids[uid] then
		Funnels.FunnelStep(player, "Hatch", "Equipped")
	end
end

function ShopEvents.onReport(player: Player, key: any, a1: any, a2: any)
	if
		type(key) ~= "string"
		or not A.Report.Keys[key]
		or not DataService.Get(player)
		or not reportLimiter:Allow(player)
	then
		return
	end
	if key == "Platform" then
		if type(a1) == "string" and A.Platforms[a1] then
			TelemetryState.platform[player] = a1
		end
	elseif key == "ShopOpened" then
		if type(a1) == "string" and A.AllowedEntries[a1] then
			ShopEvents.ShopOpened(player, a1)
		end
	elseif key == "OfferShown" then
		if type(a1) == "string" and A.AllowedOffers[a1] then
			ShopEvents.OfferShown(player, a1, true)
		end
	elseif key == "OfferTapped" then
		if type(a1) == "string" and A.AllowedOffers[a1] then
			ShopEvents.OfferTapped(player, a1)
		end
	elseif key == "PromptedPurchase" then
		if validSku(a1) and (a2 == nil or (type(a2) == "string" and A.AllowedEntries[a2])) then
			ShopEvents.Prompted(player, a1, a2)
		end
	elseif key == "RebirthWindowOpened" then
		Milestones.Count(player, "RebirthWindowOpened")
	elseif key == "HatchPanelOpened" then
		if type(a1) == "string" and A.AllowedEggs[a1] then
			ShopEvents.HatchPanelOpened(player, a1)
		end
	elseif key == "SettingsOpened" then
		Milestones.Count(player, "SettingsOpened")
	end
end

return ShopEvents
