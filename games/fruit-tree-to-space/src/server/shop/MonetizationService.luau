--!strict
--[[
	MonetizationService — the ONE place that talks to MarketplaceService (Robux).

	Developer Products (can be bought many times, e.g. a cash pack):
	  Roblox calls MarketplaceService.ProcessReceipt on the SERVER after the player pays.
	  We look up the handler for that ProductId, give the item, and return
	  PurchaseGranted. If we return NotProcessedYet, Roblox retries later (so a crash
	  never eats the player's Robux). Only ONE script may set ProcessReceipt -> it lives here.
	  SAFE RECEIPTS (HandleReceipt): the PurchaseId is stored in the player's save, and we
	  save BEFORE telling Roblox "granted". So a crash can't eat a purchase, and a retried
	  receipt can't be granted twice.

	Game Passes (bought once, e.g. a Robux base style):
	  PromptGamePassPurchaseFinished tells us when it's bought; UserOwnsGamePassAsync
	  tells us on join if they already own it.

	SERVER-SIDE VALIDATION: the client never says "I bought X". It only asks to OPEN the
	purchase window; Roblox itself confirms the payment to the server.

	Id 0 = the product/pass isn't created on the Creator Dashboard yet. In Studio we
	grant it for free so we can test the whole flow; in a live game we refuse.
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)

local MonetizationService = {}

type Handler = (Player) -> boolean?
local productHandlers: { [number]: Handler } = {}
local passHandlers: { [number]: Handler } = {}

function MonetizationService.RegisterProduct(id: number, handler: Handler)
	if id > 0 then
		productHandlers[id] = handler
	end
end

function MonetizationService.RegisterPass(id: number, handler: Handler)
	if id > 0 then
		passHandlers[id] = handler
	end
end

function MonetizationService.PromptProduct(player: Player, id: number, handler: Handler)
	if id > 0 then
		MarketplaceService:PromptProductPurchase(player, id)
	elseif RunService:IsStudio() then
		handler(player) -- TEST ONLY: no product id yet
	end
end

function MonetizationService.PromptPass(player: Player, id: number, handler: Handler)
	if id > 0 then
		MarketplaceService:PromptGamePassPurchase(player, id)
	elseif RunService:IsStudio() then
		handler(player) -- TEST ONLY: no pass id yet
	end
end

function MonetizationService.OwnsPass(player: Player, id: number): boolean
	if id <= 0 then
		return false
	end
	-- Studio-only test switch: ServerStorage attribute NoPassesTest = true -> play like a player who owns
	-- nothing (the game's creator otherwise "owns" every pass)
	if RunService:IsStudio() and game:GetService("ServerStorage"):GetAttribute("NoPassesTest") then
		return false
	end
	local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, id)
	return ok and owns == true
end

-- NAMED PASSES (Config.GamePasses: FastClimb, X2Cash, RainbowTrail)
-- Owning one sets the player attribute "Pass_<Key>" = true. Only the server sets it,
-- so every system just checks player:GetAttribute("Pass_X2Cash") etc.
-- It is NOT saved in DataService: Roblox itself remembers who owns a pass, we ask
-- again on every join (UserOwnsGamePassAsync).
local grantedCallbacks: { [string]: { (Player) -> () } } = {}

-- Run `cb(player)` whenever someone gets pass `key` (bought now or owned on join)
function MonetizationService.OnPassGranted(key: string, cb: (Player) -> ())
	grantedCallbacks[key] = grantedCallbacks[key] or {}
	table.insert(grantedCallbacks[key], cb)
end

function MonetizationService.HasPass(player: Player, key: string): boolean
	return player:GetAttribute("Pass_" .. key) == true
end

local function grantNamed(player: Player, key: string): boolean
	if MonetizationService.HasPass(player, key) then
		return true
	end
	player:SetAttribute("Pass_" .. key, true)
	for _, cb in grantedCallbacks[key] or {} do
		task.spawn(cb, player)
	end
	return true
end

-- Ask Roblox which passes this player already owns (call on join)
function MonetizationService.LoadPasses(player: Player)
	for key, pass in Config.GamePasses do
		if MonetizationService.OwnsPass(player, pass.Id) then
			grantNamed(player, key)
		end
	end
	-- grants after this = bought in this server (BasketStyleService wears a new style at once)
	player:SetAttribute("PassesLoaded", true)
end

-- Optional per-pass check (e.g. don't sell a 16 basket to someone who already carries 32)
local passCanBuy: { [string]: (Player) -> boolean } = {}
function MonetizationService.SetPassCanBuy(key: string, canBuy: (Player) -> boolean)
	passCanBuy[key] = canBuy
end

-- Open the purchase window for pass `key` (validated: must exist in Config)
function MonetizationService.PromptNamedPass(player: Player, key: string)
	local pass = Config.GamePasses[key]
	if not pass or MonetizationService.HasPass(player, key) then
		return
	end
	if passCanBuy[key] and not passCanBuy[key](player) then
		return
	end
	MonetizationService.PromptPass(player, pass.Id, function(p)
		return grantNamed(p, key)
	end)
end

-- NAMED PRODUCTS (Config.ProductInfo: CashSmall/Medium/Big, ServerLuck). The Shop asks
-- with BuyProduct(key); the handler is registered by the service that owns the item.
local namedProductHandlers: { [string]: Handler } = {}
local namedProductCanBuy: { [string]: (Player) -> boolean } = {}

-- canBuy (optional): refuse to even open the window (e.g. basket already at max)
function MonetizationService.RegisterNamedProduct(key: string, handler: Handler, canBuy: ((Player) -> boolean)?)
	namedProductHandlers[key] = handler
	namedProductCanBuy[key] = canBuy
	MonetizationService.RegisterProduct(Config.Products[key] or 0, handler)
end

-- RECEIPTS (Developer Products). Roblox calls this, and RETRIES it (even in a later
-- server) until we answer PurchaseGranted. The order matters:
--   1. already granted? (PurchaseId in the save) -> just make sure it's saved
--   2. grant the item (in memory)
--   3. remember the PurchaseId + SAVE NOW
--   4. only then PurchaseGranted. If the save failed we say NotProcessedYet: Roblox retries,
--      and step 1 stops a double grant on this server.
function MonetizationService.HandleReceipt(receipt): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local handler = productHandlers[receipt.ProductId]
	if not player or not handler or not DataService.IsLoaded(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- try again later (e.g. next join)
	end
	local purchaseId = tostring(receipt.PurchaseId)
	if DataService.HasReceipt(player, purchaseId) then
		-- a retry of a purchase we already gave: don't give it again
		if DataService.SaveNow(player) then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local ok, result = pcall(handler, player)
	if not ok or result == false then
		warn("[Monetization] Could not grant product", receipt.ProductId, result)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	DataService.AddReceipt(player, purchaseId)
	if DataService.SaveNow(player) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	warn("[Monetization] Granted but not saved yet, Roblox will retry:", receipt.ProductId)
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

-- ℹShow the item's INFO CARD (client BuyInfo) instead of opening Roblox's window straight
-- away: the player reads what they get, then presses BUY (-> BuyPass / BuyProduct). kind: "Pass" |
-- "Product" | "Style". Falls back to the old direct prompt before Start.
local infoRemote: RemoteEvent? = nil
function MonetizationService.ShowInfo(player: Player, kind: string, key: string)
	if kind == "Pass" then
		local pass = Config.GamePasses[key]
		if not pass or MonetizationService.HasPass(player, key) then
			return
		end
		if passCanBuy[key] and not passCanBuy[key](player) then
			return
		end
	end
	if infoRemote then
		infoRemote:FireClient(player, kind, key)
	elseif kind == "Pass" then
		MonetizationService.PromptNamedPass(player, key)
	end
end

function MonetizationService.Start(remotes: Folder?)
	for key, pass in Config.GamePasses do
		MonetizationService.RegisterPass(pass.Id, function(p)
			return grantNamed(p, key)
		end)
	end
	if remotes then
		-- server -> client: "show the info card for this item" (ShowInfo)
		infoRemote = Instance.new("RemoteEvent")
		infoRemote.Name = "BuyInfo"
		infoRemote.Parent = remotes

		-- client -> server: "please open the purchase window for pass <key>"
		local buyPass = Instance.new("RemoteEvent")
		buyPass.Name = "BuyPass"
		buyPass.Parent = remotes
		local last: { [Player]: number } = {}
		buyPass.OnServerEvent:Connect(function(player, key)
			if typeof(key) ~= "string" or not Config.GamePasses[key] then
				return
			end
			local now = os.clock()
			if last[player] and now - last[player] < 1 then
				return
			end
			last[player] = now
			MonetizationService.PromptNamedPass(player, key)
		end)
		Players.PlayerRemoving:Connect(function(p)
			last[p] = nil
		end)

		-- client -> server: "please open the purchase window for product <key>"
		local buyProduct = Instance.new("RemoteEvent")
		buyProduct.Name = "BuyProduct"
		buyProduct.Parent = remotes
		local lastP: { [Player]: number } = {}
		buyProduct.OnServerEvent:Connect(function(player, key)
			if typeof(key) ~= "string" or not namedProductHandlers[key] or Config.Products[key] == nil then
				return -- SERVER-SIDE: only products we know about
			end
			local now = os.clock()
			if lastP[player] and now - lastP[player] < 1 then
				return
			end
			lastP[player] = now
			local canBuy = namedProductCanBuy[key]
			if canBuy and not canBuy(player) then
				return
			end
			MonetizationService.PromptProduct(player, Config.Products[key], namedProductHandlers[key])
		end)
		Players.PlayerRemoving:Connect(function(p)
			lastP[p] = nil
		end)
	end
	MarketplaceService.ProcessReceipt = MonetizationService.HandleReceipt

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		local handler = passHandlers[passId]
		if purchased and handler then
			handler(player)
		end
	end)
end

return MonetizationService
