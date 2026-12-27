--!strict
-- Looks: each player's alien look (shared/Looks), saved in DataStore "AlienLook_v1" by user id,
-- so the look made in the lobby's Disguise Lab follows the player to every station.
-- Without DataStore access (Studio without API access) looks live for the session only.
--
-- Shop: face stickers (masks) and skin colours outside Looks.FreeMasks / FreeSkins are unlocked one by one for
-- Config.LookItemPrice through ONE Developer Product (Config.LookProductId). The record also keeps
--   owned    = { masks = {...}, skins = {...} }   what this player unlocked
--   receipts = { PurchaseId... }                    last purchases granted (ProcessReceipt is idempotent)
--   credits  = n                                    paid unlocks whose item was lost (e.g. left mid-purchase):
--                                                   the next locked item they tap is unlocked with one
-- The client only ever asks; the server picks what's owned, and a look wearing a locked item is refused.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Looks = require(ReplicatedStorage.Shared.Looks)
local Config = require(ReplicatedStorage.Shared.settings) :: any

local LookService = {}

local STORE_NAME = "AlienLook_v1"
local MAX_RECEIPTS = 50
local store: DataStore? = nil
do
	local ok, ds = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = ds
	else
		warn("[LookService] DataStore unavailable, looks are session-only:", ds)
	end
end

type Extra = { owned: Looks.Owned, receipts: { string }, credits: number }

local looks: { [Player]: Looks.Look } = {}
local previews: { [Player]: Looks.Look } = {} -- lab preview of a locked mask / skin: shown on the character, never saved
local extra: { [Player]: Extra } = {}
local loaded: { [Player]: boolean } = {}
local dirty: { [Player]: boolean } = {}
local loadFailed: { [Player]: boolean } = {} -- the saved look couldn't be read: never overwrite it
local pending: { [Player]: { kind: string, idx: number } } = {} -- the item a purchase prompt is for
local changed = Instance.new("BindableEvent")
LookService.Changed = changed.Event -- (player, look)

local remotes = ReplicatedStorage:FindFirstChild("Remotes")
if not remotes then
	local f = Instance.new("Folder")
	f.Name = "Remotes"
	f.Parent = ReplicatedStorage
	remotes = f
end
assert(remotes)
local shopRemote = remotes:FindFirstChild("LookShop") :: RemoteEvent?
if not shopRemote then
	local r = Instance.new("RemoteEvent")
	r.Name = "LookShop"
	r.Parent = remotes
	shopRemote = r
end
local LookShop = shopRemote :: RemoteEvent

local function retry<T>(fn: () -> T): (boolean, T?)
	for attempt = 1, 3 do
		local ok, res = pcall(fn)
		if ok then
			return true, res
		end
		if attempt < 3 then
			task.wait(attempt)
		end
	end
	return false, nil
end

local function blankExtra(): Extra
	return { owned = { masks = {}, skins = {} }, receipts = {}, credits = 0 }
end

local function publishOwned(plr: Player)
	local e = extra[plr]
	if e then
		plr:SetAttribute("LookOwned", HttpService:JSONEncode(e.owned))
		plr:SetAttribute("LookCredits", e.credits)
	end
end

-- a look may only wear what the player owns: locked picks fall back to what they had (or the default)
local function allowed(plr: Player, look: Looks.Look, prev: Looks.Look?): Looks.Look
	if RunService:IsStudio() and workspace:GetAttribute("StudioAllLooks") == true then
		return look -- Studio-only test hook: wear any mask / skin (visual checks)
	end
	local e = extra[plr]
	local owned = e and e.owned
	local d = prev or Looks.default()
	if not Looks.owns(owned, "mask", look.mask) then
		look.mask = if Looks.owns(owned, "mask", d.mask) then d.mask else 1
	end
	if not Looks.owns(owned, "skin", look.skin) then
		look.skin = if Looks.owns(owned, "skin", d.skin) then d.skin else 1
	end
	return look
end

function LookService.get(plr: Player): Looks.Look
	return previews[plr] or looks[plr] or Looks.default()
end

-- try on a locked mask / skin in the lab: only the character shows it, nothing is stored
function LookService.preview(plr: Player, raw: any)
	previews[plr] = Looks.sanitize(raw)
end
function LookService.clearPreview(plr: Player)
	previews[plr] = nil
end

function LookService.isLoaded(plr: Player): boolean
	return loaded[plr] == true
end

function LookService.set(plr: Player, raw: any)
	previews[plr] = nil
	local look = allowed(plr, Looks.sanitize(raw), looks[plr])
	looks[plr] = look
	dirty[plr] = true
	changed:Fire(plr, look)
end

-- the stored record = the look's fields + owned / receipts / credits. Writes merge with what's stored, so a
-- purchase saved by ProcessReceipt is never lost to an older look save.
local function merge(old: any, plr: Player): any
	local rec: any = {}
	local look = looks[plr]
	local e = extra[plr] or blankExtra()
	if look then
		for k, v in look :: any do
			rec[k] = v
		end
	elseif type(old) == "table" then
		for k, v in Looks.sanitize(old) :: any do
			rec[k] = v
		end
	end
	local oldOwned = Looks.sanitizeOwned(type(old) == "table" and old.owned)
	local owned = Looks.sanitizeOwned({
		masks = table.move(oldOwned.masks, 1, #oldOwned.masks, #e.owned.masks + 1, table.clone(e.owned.masks)),
		skins = table.move(oldOwned.skins, 1, #oldOwned.skins, #e.owned.skins + 1, table.clone(e.owned.skins)),
	})
	rec.owned = owned
	local receipts = table.clone(e.receipts)
	if type(old) == "table" and type(old.receipts) == "table" then
		for _, id in old.receipts do
			if type(id) == "string" and not table.find(receipts, id) then
				table.insert(receipts, id)
			end
		end
	end
	while #receipts > MAX_RECEIPTS do
		table.remove(receipts, 1)
	end
	rec.receipts = receipts
	rec.credits = e.credits
	return rec
end

local function save(plr: Player): boolean
	if not store or not looks[plr] or loadFailed[plr] then
		return false
	end
	local ok = retry(function()
		return (store :: DataStore):UpdateAsync("u" .. plr.UserId, function(old)
			return merge(old, plr)
		end)
	end)
	if ok then
		dirty[plr] = nil
	else
		warn("[LookService] save failed for", plr.Name)
	end
	return ok
end

-- a free unlock (crew level reward): one credit = the next locked mask/skin they tap. false = not loaded yet
function LookService.grantCredit(plr: Player): boolean
	local e = extra[plr]
	if not e or not loaded[plr] or loadFailed[plr] then
		return false
	end
	e.credits = math.min(100, e.credits + 1)
	publishOwned(plr)
	dirty[plr] = true
	task.spawn(save, plr)
	return true
end

local function load(plr: Player)
	local look = Looks.default()
	local e = blankExtra()
	if store then
		local ok, data = retry(function()
			return (store :: DataStore):GetAsync("u" .. plr.UserId)
		end)
		if ok and data ~= nil then
			look = Looks.sanitize(data)
			if type(data) == "table" then
				e.owned = Looks.sanitizeOwned((data :: any).owned)
				if type((data :: any).receipts) == "table" then
					for _, id in (data :: any).receipts do
						if type(id) == "string" then
							table.insert(e.receipts, id)
						end
					end
				end
				local c = (data :: any).credits
				e.credits = if type(c) == "number" and c == c then math.clamp(math.floor(c), 0, 100) else 0
			end
		elseif not ok then
			loadFailed[plr] = true
			warn("[LookService] couldn't load the look of", plr.Name, "- edits this session won't be saved")
		end
	end
	if plr.Parent then
		extra[plr] = extra[plr] or e
		looks[plr] = allowed(plr, looks[plr] or look, nil)
		loaded[plr] = true
		publishOwned(plr)
		changed:Fire(plr, looks[plr])
	end
end

-- unlock one item for a player (purchase, credit, or Studio test) and wear it straight away
local function unlock(plr: Player, kind: string, idx: number)
	local e = extra[plr] or blankExtra()
	extra[plr] = e
	local list = if kind == "mask" then e.owned.masks else e.owned.skins
	if not table.find(list, idx) then
		table.insert(list, idx)
	end
	publishOwned(plr)
	local look = table.clone(looks[plr] or Looks.default())
	if kind == "mask" then
		look.mask = idx
	else
		look.skin = idx
	end
	LookService.set(plr, look)
end

-- event masks (server/events/halloween): grant one (optionally put it on). Returns true once it is saved.
function LookService.grant(plr: Player, kind: string, idx: number, wear: boolean): boolean
	if not loaded[plr] or loadFailed[plr] then
		return false
	end
	if wear then
		unlock(plr, kind, idx)
	else
		local e = extra[plr] or blankExtra()
		extra[plr] = e
		local list = if kind == "mask" then e.owned.masks else e.owned.skins
		if not table.find(list, idx) then
			table.insert(list, idx)
		end
		publishOwned(plr)
		dirty[plr] = true
	end
	return if store then save(plr) else true
end
function LookService.isLoadedFor(plr: Player): boolean
	return loaded[plr] == true and not loadFailed[plr]
end

local function validItem(kind: any, idx: any): boolean
	if kind ~= "mask" and kind ~= "skin" then
		return false
	end
	local n = if kind == "mask" then #Looks.Masks else #Looks.Skins
	return type(idx) == "number" and idx == idx and idx % 1 == 0 and idx >= 1 and idx <= n
end

local lastAsk: { [Player]: number } = {}
LookShop.OnServerEvent:Connect(function(plr: Player, kind: any, idx: any)
	if not validItem(kind, idx) or not loaded[plr] then
		return
	end
	local now = os.clock()
	if now - (lastAsk[plr] or 0) < 0.5 then
		return
	end
	lastAsk[plr] = now
	local e = extra[plr]
	if not e or Looks.owns(e.owned, kind, idx) then
		return
	end
	local gate = kind == "mask" and Looks.Masks[idx] and Looks.Masks[idx].gate
	if gate then
		-- Halloween event masks: group / candy / Robux, handled by server/events/halloween/MaskShop
		local ok, shop = pcall(function()
			return require(script.Parent.Parent.events.halloween.MaskShop)
		end)
		if ok and shop then
			task.spawn(shop.tap, plr, idx)
		else
			LookShop:FireClient(plr, { msg = "This mask isn't available right now." })
		end
		return
	end
	if e.credits > 0 then
		e.credits -= 1
		unlock(plr, kind, idx)
		task.spawn(save, plr)
		return
	end
	if Config.LookProductId == 0 then
		if RunService:IsStudio() then
			unlock(plr, kind, idx) -- testing in Studio before the product exists
		else
			LookShop:FireClient(plr, { msg = "The shop opens soon!" })
		end
		return
	end
	pending[plr] = { kind = kind, idx = idx }
	MarketplaceService:PromptProductPurchase(plr, Config.LookProductId)
end)

-- the only ProcessReceipt in the game (Developer Products: the look unlock)
-- other developer products (Boosts: the Saucer Repair Kit) register here: there can only be one ProcessReceipt
local receiptHandlers: { [number]: (any) -> Enum.ProductPurchaseDecision } = {}
function LookService.onReceipt(productId: number, fn: (any) -> Enum.ProductPurchaseDecision)
	receiptHandlers[productId] = fn
end

MarketplaceService.ProcessReceipt = function(info: any): Enum.ProductPurchaseDecision
	local other = receiptHandlers[info.ProductId]
	if other then
		return other(info)
	end
	local plr = Players:GetPlayerByUserId(info.PlayerId)
	if not plr or info.ProductId ~= Config.LookProductId or not loaded[plr] or loadFailed[plr] then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local e = extra[plr] :: Extra
	local id = tostring(info.PurchaseId)
	if table.find(e.receipts, id) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local want = pending[plr]
	pending[plr] = nil
	table.insert(e.receipts, id)
	local gave: { kind: string, idx: number }? = nil
	if want and not Looks.owns(e.owned, want.kind, want.idx) then
		gave = want
		unlock(plr, want.kind, want.idx)
	else
		e.credits += 1 -- nothing waiting (or already owned): keep it as a credit for the next locked item
		publishOwned(plr)
	end
	if store and not save(plr) then
		-- not saved: undo everything so Roblox retries the receipt later (it then lands as a credit)
		table.remove(e.receipts, table.find(e.receipts, id))
		if gave then
			local list = if gave.kind == "mask" then e.owned.masks else e.owned.skins
			local at = table.find(list, gave.idx)
			if at then
				table.remove(list, at)
			end
			LookService.set(plr, looks[plr]) -- falls back to an owned item
		else
			e.credits -= 1
		end
		publishOwned(plr)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

Players.PlayerAdded:Connect(load)
for _, p in Players:GetPlayers() do
	task.spawn(load, p)
end
Players.PlayerRemoving:Connect(function(plr)
	if dirty[plr] then
		save(plr)
	end
	previews[plr], looks[plr], extra[plr], loaded[plr], dirty[plr], loadFailed[plr], pending[plr], lastAsk[plr] =
		nil, nil, nil, nil, nil, nil, nil
end)
game:BindToClose(function()
	for _, p in Players:GetPlayers() do
		if dirty[p] then
			task.spawn(save, p)
		end
	end
	task.wait(2)
end)
-- save edits every 20 s so a crash never loses a finished look
task.spawn(function()
	while true do
		task.wait(20)
		for p in dirty do
			task.spawn(save, p)
		end
	end
end)

return LookService
