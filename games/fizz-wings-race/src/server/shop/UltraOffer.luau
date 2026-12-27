--!strict
-- The limited-time offer.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Formulas: any = require(ReplicatedStorage.Shared.logic.Formulas)
local DataService = require(script.Parent.Parent.data.DataService)
local StateService = require(script.Parent.Parent.data.StateService)

local ShopState = require(script.Parent.ShopState)

local UltraOffer = {}

-- ULTRA PACK offer
local function offerSeconds(): number
	return Formulas.Seconds(ShopState.ULTRA.OfferSeconds)
end

function UltraOffer.StartUltraOffer(player: Player)
	local now = os.time()
	local ok = DataService.Update(player, function(p)
		p.ultraOffer.lastShown = now
		return "ultraOffer"
	end)
	if ok then
		StateService.SetSession(player, "ultraOfferEnds", now + offerSeconds())
	end
end

function UltraOffer.checkUltra(player: Player)
	local profile = DataService.Get(player)
	local start = ShopState.sessionStart[player]
	if not profile or not start then
		return
	end
	local now = os.time()
	local ends = StateService.GetSession(player, "ultraOfferEnds")
	if type(ends) == "number" and ends > now then
		return -- running
	end
	local last = tonumber(profile.ultraOffer.lastShown) or 0
	local bought = tonumber(profile.ultraOffer.bought) or 0
	if last > 0 and bought ~= last and now < last + offerSeconds() then
		if ends ~= last + offerSeconds() then
			StateService.SetSession(player, "ultraOfferEnds", last + offerSeconds()) -- rejoined during an offer
		end
		return
	end
	if os.clock() - start < Formulas.Seconds(ShopState.ULTRA.FirstOfferAfterSeconds) then
		return
	end
	if last > 0 and now - last < Formulas.Seconds(ShopState.ULTRA.ReofferSeconds) then
		return
	end
	UltraOffer.StartUltraOffer(player)
end

return UltraOffer
