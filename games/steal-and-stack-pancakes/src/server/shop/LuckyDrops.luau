--!strict
-- Lucky drops: one random pancake from a list with public odds.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ShopSettings = require(Shared.settings.Shop)
local PancakeKinds = require(Shared.logic.PancakeKinds)
local PancakePrices = require(Shared.logic.PancakePrices)

local Server = script.Parent.Parent
local Banking = require(Server.plates.Banking)

local Remotes = ReplicatedStorage.Remotes
local Notify = Remotes.Notify :: RemoteEvent
local DropResultRemote = Remotes.DropResult :: RemoteEvent

local LuckyDrops = {}
local rng = Random.new()

local function roll(items: { ShopSettings.DropItem }): string
	local total = 0
	for _, item in ipairs(items) do
		total += item.chance
	end
	local r = rng:NextNumber() * total
	for _, item in ipairs(items) do
		r -= item.chance
		if r <= 0 then
			return item.kind
		end
	end
	return items[1].kind
end

-- The pancake is granted before the client plays the reveal, so leaving early loses nothing.
function LuckyDrops.open(player: Player, product: ShopSettings.ProductDef)
	local kind = roll(product.drop :: { ShopSettings.DropItem })
	local where = Banking.grantKind(player, kind)
	DropResultRemote:FireClient(player, product.key, kind, where)
	local rarity = PancakePrices.rarity(kind)
	if rarity == "SECRET" or rarity == "LEGENDARY" then
		Notify:FireAllClients(
			("🎁 %s opened a %s and got %s!"):format(player.DisplayName, product.name, PancakeKinds.name(kind)),
			"event"
		)
	end
end

return LuckyDrops
