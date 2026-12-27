--!strict
-- Robux purchases. Game passes are owned forever; products can be bought again and arrive as receipts.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EventSettings = require(Shared.settings.Events)
local GearSettings = require(Shared.settings.Gear)
local ShopSettings = require(Shared.settings.Shop)
local Format = require(Shared.logic.Format)
local GearMath = require(Shared.logic.GearMath)
local ShopMath = require(Shared.logic.ShopMath)

local Server = script.Parent.Parent
local PlayerData = require(Server.data.PlayerData)
local GearTools = require(Server.gear.GearTools)
local PlateLocks = require(Server.plates.PlateLocks)
local PlayerJoin = require(Server.players.PlayerJoin)
local LuckyDrops = require(Server.shop.LuckyDrops)
local Rebirth = require(Server.shop.Rebirth)
local VipTag = require(Server.shop.VipTag)
local WorldEvents = require(Server.world.WorldEvents)

local Remotes = ReplicatedStorage.Remotes
local Notify = Remotes.Notify :: RemoteEvent
local Sfx = Remotes.Sfx :: RemoteEvent
local BuyPassRemote = Remotes.BuyPass :: RemoteEvent

local Purchases = {}

type PassDef = { key: string, id: number, name: string }
type ProductDef = ShopSettings.ProductDef

local GEAR_PREFIX = "Gear_"
local DROP_REVEAL_TIME = 3.2

-- The passes from the shop settings, plus one for each special item.
local function listPasses(): { PassDef }
	local list: { PassDef } = {}
	for _, pass in ipairs(ShopSettings.GamePasses) do
		table.insert(list, { key = pass.key, id = pass.id, name = pass.name })
	end
	for _, gear in ipairs(GearSettings.List) do
		if gear.passId then
			table.insert(list, { key = GEAR_PREFIX .. gear.key, id = gear.passId, name = gear.name })
		end
	end
	return list
end
local PASSES = listPasses()

local function findBy(list: { any }, field: string, value: any): any?
	for _, item in ipairs(list) do
		if item[field] == value then
			return item
		end
	end
	return nil
end

-- game passes

local function grantPass(player: Player, key: string)
	local session = PlayerData.getSession(player)
	if not session or session.Passes[key] then
		return
	end
	session.Passes[key] = true
	player:SetAttribute("Pass_" .. key, true)
	if key == "VIP" then
		VipTag.give(player)
	end
	PlayerData.sync(player)
end

local function loadPasses(player: Player)
	PlayerData.waitUntilLoaded(player)
	for _, pass in ipairs(PASSES) do
		local ok, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
		end)
		if ok and owns then
			grantPass(player, pass.key)
		end
	end
end

local function promptPass(player: Player, pass: PassDef)
	local gear = if pass.key:sub(1, #GEAR_PREFIX) == GEAR_PREFIX
		then GearMath.byKey(pass.key:sub(#GEAR_PREFIX + 1))
		else nil
	local profile = PlayerData.getProfile(player)
	if gear and profile and profile.Rebirths < gear.rebirth then
		Notify:FireClient(player, ("%s %s unlocks at Rebirth %d"):format(gear.icon, gear.name, gear.rebirth), "info")
	elseif not PlayerData.hasPass(player, pass.key) then
		MarketplaceService:PromptGamePassPurchase(player, pass.id)
	end
end

-- products

local function giveCoins(player: Player, base: number): number
	local profile = PlayerData.getProfile(player)
	local amount = ShopMath.coinPackAmount(base, if profile then profile.Rebirths else 0)
	PlayerData.addCoins(player, amount)
	PlayerData.sync(player)
	return amount
end

local function giveTraps(player: Player, count: number)
	local profile = PlayerData.getProfile(player) :: any
	profile.Traps += count
	PlayerData.sync(player)
	GearTools.refresh(player)
	Notify:FireClient(
		player,
		("🍯 +%d Syrup Trap%s! You have %d"):format(count, if count == 1 then "" else "s", profile.Traps),
		"event"
	)
end

local function openPack(player: Player, product: ProductDef)
	if product.coins then
		giveCoins(player, product.coins)
	end
	for i, dropKey in ipairs(product.pack :: { string }) do
		local drop = findBy(ShopSettings.DevProducts, "key", dropKey)
		if drop then
			task.delay((i - 1) * DROP_REVEAL_TIME, LuckyDrops.open, player, drop)
		end
	end
	Notify:FireClient(player, ("%s %s opened - thanks for the support!"):format(product.icon, product.name), "event")
end

-- Products that do one special thing.
local SPECIAL: { [string]: (Player) -> () } = {
	InstantRestock = function(player)
		WorldEvents.restock(player.DisplayName)
	end,
	ServerLuck = function(player)
		WorldEvents.serverLuck(EventSettings.SERVER_LUCK_DURATION, player.DisplayName)
	end,
	LockNow = function(player)
		PlateLocks.forceLock(player, ShopSettings.LOCK_NOW_DURATION)
	end,
	InstantRebirth = Rebirth.apply,
	UnlockPlate = function(player)
		if not PlateLocks.breakNearbyLock(player) then
			Notify:FireClient(player, "That lock was already open - go grab!", "info")
		end
	end,
}

local function grantProduct(player: Player, product: ProductDef): boolean
	if not PlayerData.getProfile(player) then
		return false
	end
	if product.drop then
		LuckyDrops.open(player, product)
	elseif product.traps then
		giveTraps(player, product.traps)
	elseif product.pack then
		openPack(player, product)
	elseif product.coins then
		Notify:FireClient(
			player,
			("+$%s!  Thanks for the support"):format(Format.short(giveCoins(player, product.coins))),
			"event"
		)
	elseif SPECIAL[product.key] then
		SPECIAL[product.key](player)
	else
		return false
	end
	Sfx:FireClient(player, "buy")
	return true
end

-- Roblox repeats a receipt until it is told the product was granted, so remember what was already given.
local granted: { [string]: boolean } = {}

local function processReceipt(receipt: { [string]: any }): Enum.ProductPurchaseDecision
	local purchaseId = tostring(receipt.PurchaseId)
	if granted[purchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local product = findBy(ShopSettings.DevProducts, "id", receipt.ProductId)
	if not product then
		warn("[Purchases] unknown product", receipt.ProductId)
	end
	if not player or not product then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local ok, success = pcall(grantProduct, player, product)
	if ok and success then
		granted[purchaseId] = true
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

local function promptProduct(player: Player, product: ProductDef)
	if product.key == "LockNow" then
		return -- no longer sold
	end
	if product.key == "UnlockPlate" and not PlateLocks.nearLockedRival(player) then
		Notify:FireClient(player, "Stand at a locked base to break its lock", "bad")
		return
	end
	MarketplaceService:PromptProductPurchase(player, product.id)
end

function Purchases.init()
	PlayerJoin.onEach(loadPasses)
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(
		function(player: Player, passId: number, purchased: boolean)
			local pass = findBy(PASSES, "id", passId)
			if purchased and pass then
				grantPass(player, pass.key)
				Notify:FireClient(player, ("Thanks! %s unlocked"):format(pass.name), "event")
				Sfx:FireClient(player, "rebirth")
			end
		end
	)
	BuyPassRemote.OnServerEvent:Connect(function(player: Player, key: any)
		local pass = findBy(PASSES, "key", key)
		local product = findBy(ShopSettings.DevProducts, "key", key)
		if pass then
			promptPass(player, pass)
		elseif product then
			promptProduct(player, product)
		end
	end)
end

return Purchases
