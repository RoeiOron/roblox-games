--!strict
-- Which passes a player owns and what they multiply.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Formulas: any = require(ReplicatedStorage.Shared.logic.Formulas)
local TelemetryService = require(script.Parent.Parent.analytics.TelemetryService)

export type PassMultipliers = {
	fizz: number, -- Formulas.PassFizzMult
	wins: number, -- Formulas.PassWinsMult
	autoShakesPerSecond: number, -- Formulas.AutoShakesPerSecond
	petSlots: number, -- Formulas.PetSlots
	tripleHatch: boolean,
	vip: boolean,
}

local ShopState = require(script.Parent.ShopState)

local Passes = {}

-- Passes
function Passes.HasPass(player: Player, name: string): boolean
	return ShopState.expanded(player)[name] == true
end

function Passes.GetOwnedPasses(player: Player): { [string]: boolean }
	return ShopState.expanded(player)
end

function Passes.GetPassMultipliers(player: Player): PassMultipliers
	local set = ShopState.expanded(player)
	return {
		fizz = Formulas.PassFizzMult(set),
		wins = Formulas.PassWinsMult(set),
		autoShakesPerSecond = Formulas.AutoShakesPerSecond(set),
		petSlots = Formulas.PetSlots(set),
		tripleHatch = set.TripleHatch == true,
		vip = set.VIP == true,
	}
end

function Passes.SetPassOwned(player: Player, name: string, value: boolean): boolean
	if Config.Passes[name] == nil or player.Parent ~= Players then
		return false
	end
	local set = ShopState.owned[player]
	if not set then
		set = {}
		ShopState.owned[player] = set
	end
	if (set[name] == true) ~= value then
		set[name] = if value then true else nil
		ShopState.publish(player)
	end
	return true
end

local function ownsOnRoblox(player: Player, name: string): boolean?
	local pass = Config.Passes[name]
	if not ShopState.validId(pass.Id) then
		return nil
	end
	local ok, has = ShopState.withRetries(`UserOwnsGamePassAsync {name}`, function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.Id)
	end)
	return if ok then has == true else nil
end

function Passes.loadPasses(player: Player)
	local set = ShopState.owned[player]
	if not set then
		return
	end
	for name in pairs(Config.Passes) do
		if ownsOnRoblox(player, name) then
			set[name] = true
		end
		if player.Parent ~= Players then
			return
		end
	end
	ShopState.publish(player)
end

function Passes.onPassPurchaseFinished(player: Player, passId: number, purchased: boolean)
	local name = ShopState.passById[passId]
	if not name or not ShopState.owned[player] then
		return
	end
	local has: boolean? = purchased
	if not purchased then
		has = ownsOnRoblox(player, name) -- re-check (e.g. bought on the website, or already owned)
	end
	if has and not ShopState.owned[player][name] then
		Passes.SetPassOwned(player, name, true)
		ShopState.notify(player, ShopState.fill(ShopState.T.PassUnlocked, { name = Config.Passes[name].Name }), "Good")
		if purchased then
			TelemetryService.Purchased(player, name, Config.Passes[name].Price, false)
		end
	end
end

return Passes
