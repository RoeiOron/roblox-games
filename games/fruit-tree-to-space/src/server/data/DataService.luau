--!strict
--[[
	DataService: player data (coins, tree, basket, styles, tutorial...) and SAFE saving.

	v2 protects the save against the 3 classic Roblox data bugs

	1. A LOAD THAT FAILS never starts you on an empty save. We retry, and if Roblox's data
	   servers stay down we kick with a friendly message. (v1 gave you a fresh save, and the
	   next autosave wrote it OVER your real progress.)
	2. TWO SERVERS never use the same save at once: a SESSION LOCK. The save stores which
	   server owns it (_lock = {job, t}). Another server waits and asks the owner to let go
	   (_force); the owner sees that on its next autosave, saves and lets go. A lock that
	   hasn't been refreshed for LOCK_STALE seconds belongs to a crashed server and may be taken.
	3. ROBUX RECEIPTS: the last purchase ids live in the save (_receipts), so a retried receipt
	   is never granted twice (see MonetizationService.HandleReceipt).

	Every write is an UpdateAsync (read, check the lock, write: one atomic step), never SetAsync.

	SAVE FORMAT stays compatible with v1: the same flat table (Coins, TreeTier, ...) plus
	_lock, _force and _receipts, which v1 code simply ignores.

	STUDIO: saving needs Home > Game Settings > Security > "Enable Studio Access to API
	Services". When it's off, the game runs in NO-SAVE mode (a fresh player every Play,
	nothing written), handy for testing the tutorial.

	Every value is mirrored to a Player ATTRIBUTE so the client can display it. Attributes
	replicate server -> client, and only the server can change them.

	TYPES: each key's type is fixed by DEFAULT (number or string). Set() refuses any other
	type, like a typed struct in C. Lists are comma-separated strings (attributes can't hold
	tables).
]]

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)

local DataService = {}

local STORE_NAME = "SkyTree_v1"
local AUTOSAVE_SECONDS = 30 -- every autosave also refreshes our lock
local LOCK_STALE = 100 -- a lock not refreshed for this long = its server crashed
local FORCE_FRESH = 30 -- a "please let go" request older than this is ignored
local LOCK_WAIT = 120 -- how long a joining player waits for another server to let go
local ERROR_RETRIES = 5 -- DataStore errors in a row before we give up (and kick)
local RETRY_SECONDS = 6 -- Roblox allows 1 write per key every 6 s
local MAX_RECEIPTS = 30 -- purchase ids remembered per player
local SHUTDOWN_WAIT = 25 -- BindToClose has 30 s in total

-- This server's id. Live servers have a JobId; Studio Play doesn't, so we make one up.
local SESSION = if game.JobId ~= "" then game.JobId else "studio-" .. HttpService:GenerateGUID(false)

local store = nil
pcall(function()
	store = DataStoreService:GetDataStore(STORE_NAME)
end)

local DEFAULT = {
	Coins = 0,
	TreeTier = 0, -- 0 = no tree yet (new player), 1 = Apple ... 10 = Galaxy
	TreeLevel = 1, -- height level 1..5 of that tree
	SeedState = 2, -- first-tree flow: 2 = planted (a sapling: press E to grow it), 3 = done. You START with it planted; old saves at 0 / 1 move to 2 on join (PlantService)
	ClimbLevel = 0, -- how many COIN trails you own (Config.Gear ladder)
	Trail = "", -- boots you wear ("" = none)
	Exclusives = "", -- exclusive boots owned (comma separated), e.g. Golden Boots
	FruitCount = 0, -- fruit in the basket (not sold yet)
	FruitValue = 0, -- total sell value of the basket
	BagCapacity = Config.Bag.StartCapacity, -- how many fruit the basket holds
	BaseStyle = "Meadow", -- equipped plot style
	OwnedStyles = "Meadow", -- comma separated
	SeenHints = "", -- comma separated tutorial hints already shown
	Weapons = "", -- comma separated weapons bought with coins
	Weapon = "Bat", -- the weapon in slot 4
	HotbarOrder = "", -- the player's own order of the hotbar (SellBar, comma separated item keys)
	-- daily quests: the UTC day they were picked, "Key:progress:done...", and the day the all-3 bonus was
	-- paid
	QuestDay = 0,
	Quests = "",
	QuestBonusDay = 0,
	Layer = 1, -- highest floor unlocked (1 = Earth, 2 = Sky, 3 = Space)
	Items = "", -- drinks in your bag: "CashShake:2,ClimbSoda:1" (ItemService)
	-- Playtime Rewards are per DAY (PlaytimeService): the day number (UTC), seconds played
	-- that day, and the gifts already claimed that day ("1,2,5")
	PlayDay = 0,
	PlaySeconds = 0,
	PlayClaimed = "",
	Units = "", -- height units: "" = not chosen (by country), "metric", "imperial" (SettingsService)
	-- co-play (CoPlayService): likes your tree got, and whose trees you liked today
	TreeLikes = 0,
	LikesGiven = "",
	LikesDay = 0,
	-- daily login streak (StreakService): last day claimed (UTC day number) + streak length
	StreakDay = 0,
	Streak = 0,
	-- codes already redeemed ("RELEASE,SKYHIGH") + group reward taken (CodesService)
	Codes = "",
	GroupReward = 0,
	-- helpers + eggs (HelperService)
	Helpers = "", -- owned helpers "Ladybug:2,Monkey:1"
	EquippedHelpers = "", -- "Ladybug,Monkey" (max Config.HelperSlots, +2 with the pass)
	HelperLevels = "", -- level per helper type "Ladybug:2,Monkey:3" (missing = level 1)
	MysteryOpened = 0, -- Mystery Fruit cracked open, ever (0 = the first one comes faster)
	PetsFound = "", -- every helper you've EVER had "Ladybug,Snail" (the Index; never shrinks)
	CrateValue = 0, -- cash waiting in your crate
	EggCycle = 0, -- the egg restock number you last bought in
	EggBought = "", -- eggs bought in that restock "SproutEgg:2"
	GoldenBought = "", -- golden hatches in the current Golden Egg event "<its end time>:<n>"
	FloorsVisited = "Earth", -- floors you've stood on "Earth,Sky": unlocks their eggs (LayerService)
	EggsV3 = 0, -- 1 = this save was moved to Eggs
	LastSeen = 0, -- os.time() you were last in a server (offline helper earnings)
	-- plot decorations (DecorService)
	Decor = "", -- owned decorations "Bench:2,Gnome:1"
	DecorPlaced = "", -- what stands on each spot "1:Bench,4:Gnome" (spot numbers = Config.DecorSpots)
	DecorCycle = 0, -- the decor restock number you last bought in
	DecorBought = "", -- bought in that restock "Bench:1"
	-- rewarded video ads (AdRewardService): the day (UTC) + how many ads watched that day
	AdDay = 0,
	AdCount = 0,
	-- REPLANT (ReplantService): how many times you started over at the max tree (cash x1.5 each)
	Replants = 0,
	-- REPLANT 2.0 (ReplantService): Seeds for the Seed Shop, perks bought ("SkySteps:1,HeadStart:2"),
	-- your tree look ("" = Normal, Config.TreeLooks), Sky Steps switched off (1), and the one-time
	-- payout of Seeds for the Replants made before Replant 2.0 (1 = done)
	Seeds = 0,
	ReplantPerks = "",
	TreeLook = "",
	SkyStepsOff = 0,
	BasketStyle = "Classic", -- the basket style you wear (Config.BasketStyles key; BasketStyleService)
	BasketStylesOwned = "", -- Seeds basket styles bought ("Wicker,Picnic"); Robux ones are game passes
	StepStyle = "", -- Sky Steps block style ("" = not picked yet, "Default" = tree look color, or a Config.SkyStepStyles key)
	ReplantV2 = 0,
	-- sound settings (SettingsService, the / buttons): 1 = turned off
	MusicOff = 0,
	SfxOff = 0,
	-- x2 Climb pass switched off (1) + your climb speed limit in % (SettingsService)
	FastClimbOff = 0,
	ClimbSpeedPct = 100,
	-- FunnelService: 1 = this player started fresh after funnel tracking went live, so their steps count
	-- in the Creator Hub funnels. 0 = older save (not tracked).
	FunnelV1 = 0,
}

local MAX_STRING = 2000

-- data[player] = the values (Coins, TreeTier...). meta[player] = save bookkeeping.
-- meta.state: "active" -> "releasing" (final save running) -> "released".
--             "lost" = another server owns the save now: we must never write it again.
local data: { [Player]: { [string]: any } } = {}
local meta: { [Player]: any } = {}
local beforeRelease: { (Player) -> () } = {}

local function key(player: Player): string
	-- STUDIO-ONLY QA: ServerStorage attribute "TestSaveKey" (e.g. "qa_fresh_1") = play on a separate
	-- test save instead of your real one. Never used in a live server.
	if RunService:IsStudio() then
		local test = game:GetService("ServerStorage"):GetAttribute("TestSaveKey")
		if typeof(test) == "string" and test ~= "" then
			return test
		end
	end
	return "player_" .. player.UserId
end

local function refreshLeaderstats(player: Player)
	local ls = player:FindFirstChild("leaderstats")
	local d = data[player]
	if not ls or not d then
		return
	end
	-- StringValue so the leaderboard shows "1.5Qa" instead of a 19-digit number
	ls.Coins.Value = "$" .. Config.Abbrev(d.Coins)
	ls.Height.Value = d.TreeTier >= 1 and Config.HeightMeters(d.TreeTier, d.TreeLevel) or 0
	ls.Replants.Value = d.Replants
end

-- Studio without API access: run without saving instead of kicking the developer.
local function isNoAccessError(err: any): boolean
	if not RunService:IsStudio() then
		return false
	end
	local s = tostring(err)
	return s:find("StudioAccessToApisNotAllowed", 1, true) ~= nil or s:find("403", 1, true) ~= nil
end

-- LOCKING. Everything happens inside UpdateAsync, so "check the lock" and "write"
-- are one atomic step: two servers can never both think they own a save.
-- (The transform function must not yield: it only reads os.time() captured outside.)

-- Try to take the save for this server.
-- Returns "ok" + saved table | "locked" (another live server has it) | "noaccess" | "error" + message
local function claim(player: Player): (string, any)
	local now = os.time()
	local status, value = "error", nil
	local ok, err = pcall(function()
		store:UpdateAsync(key(player), function(old)
			old = if type(old) == "table" then old else {}
			local lock = old._lock
			local heldByOther = type(lock) == "table"
				and lock.job ~= SESSION
				and type(lock.t) == "number"
				and now - lock.t < LOCK_STALE
			if heldByOther then
				-- Another server is using this save right now. Ask it to let go (it checks
				-- _force on its next autosave), but don't take the save yet.
				status, value = "locked", nil
				old._force = { job = SESSION, t = now }
				return old
			end
			old._lock = { job = SESSION, t = now }
			old._force = nil
			status, value = "ok", old
			return old
		end)
	end)
	if not ok then
		if isNoAccessError(err) then
			return "noaccess", nil
		end
		return "error", err
	end
	return status, value
end

-- Write the player's current data. release = true gives the save back (leaving or shutdown).
-- Returns true when the data is safely stored.
local function write(player: Player, release: boolean): boolean
	local d, m = data[player], meta[player]
	if not d or not m or m.state == "lost" then
		return false
	end
	if m.noSave then
		return true -- Studio NO-SAVE mode: nothing is ever written
	end
	local now = os.time()
	local lost, pleaseLetGo = false, false
	local ok, err = pcall(function()
		store:UpdateAsync(key(player), function(old)
			old = if type(old) == "table" then old else {}
			local lock = old._lock
			if type(lock) == "table" and lock.job ~= SESSION then
				-- Another server took over (our lock went stale). Its copy wins: never overwrite it.
				lost = true
				return nil
			end
			lost = false
			for k in DEFAULT do
				old[k] = d[k]
			end
			old._receipts = m.receipts
			if release then
				old._lock = nil
				old._force = nil
				pleaseLetGo = false
			else
				old._lock = { job = SESSION, t = now }
				local f = old._force
				pleaseLetGo = type(f) == "table"
					and f.job ~= SESSION
					and type(f.t) == "number"
					and now - f.t < FORCE_FRESH
			end
			return old
		end)
	end)
	if not ok then
		warn("[DataService] Save failed for", player.Name, err)
		return false
	end
	if lost then
		m.state = "lost"
		warn("[DataService]", player.Name, "save was taken over by another server; this copy is no longer saved")
		player:Kick("Your save was opened in another server. Please rejoin!")
		return false
	end
	if pleaseLetGo and m.state == "active" then
		-- The same account is joining another server: hand the save over cleanly.
		task.defer(function()
			DataService.Remove(player)
			player:Kick("You joined the game from another server.")
		end)
	end
	return true
end

-- One save at a time per player (e.g. a receipt save waits for a running autosave).
local function withSaveSlot(m: any, fn: () -> boolean): boolean
	local t0 = os.clock()
	while m.saving and os.clock() - t0 < 20 do
		task.wait(0.1)
	end
	m.saving = true
	local ok, result = pcall(fn)
	m.saving = false
	if not ok then
		warn("[DataService] Save error:", result)
		return false
	end
	return result == true
end

-- LOAD

-- Returns true when the player's data is ready. false = the player left or was kicked, and
-- NOTHING was loaded, so nothing will ever be saved for them (no empty save can overwrite theirs).
function DataService.Load(player: Player): boolean
	local saved = nil
	local noSave = store == nil
	if not noSave then
		local started = os.clock()
		local errors = 0
		local told = false
		while true do
			local status, value = claim(player)
			if status == "ok" then
				saved = value
				break
			elseif status == "noaccess" then
				warn(
					"[DataService] Studio has no DataStore access (Game Settings > Security). NO-SAVE mode: nothing is saved."
				)
				noSave = true
				break
			elseif status == "locked" then
				if not told then
					told = true
					warn("[DataService]", player.Name, "is still in another server; asking it to save and let go...")
				end
				if os.clock() - started > LOCK_WAIT then
					player:Kick("Your save is still open in another server. Please rejoin in a minute!")
					return false
				end
			else
				errors += 1
				warn("[DataService] Load failed for", player.Name, value)
				if errors >= ERROR_RETRIES then
					player:Kick(
						"Roblox's save servers are busy, so your tree couldn't load. Your progress is safe, please rejoin in a minute!"
					)
					return false
				end
			end
			if player.Parent == nil then
				return false -- left while waiting (we never took the save)
			end
			task.wait(RETRY_SECONDS)
		end
	end

	local d = table.clone(DEFAULT)
	local receipts = {}
	if type(saved) == "table" then
		for k, default in DEFAULT do
			if type(saved[k]) == type(default) then
				d[k] = saved[k]
			end
		end
		if type(saved._receipts) == "table" then
			for _, id in saved._receipts do
				if type(id) == "string" then
					table.insert(receipts, id)
				end
			end
		end
	end
	-- old saves had 10 climb levels; the gear ladder may be shorter
	d.ClimbLevel = math.clamp(d.ClimbLevel, 0, Config.MaxClimbLevel)
	-- old saves had +1 basket steps (3, 5, 7...); round up to the doubling sizes (2/4/8)
	d.BagCapacity = Config.BagRoundUp(d.BagCapacity)

	if player.Parent == nil then
		-- Left during the load: give the save straight back, untouched.
		if not noSave then
			task.spawn(pcall, function()
				store:UpdateAsync(key(player), function(old)
					if type(old) == "table" and type(old._lock) == "table" and old._lock.job == SESSION then
						old._lock = nil
						return old
					end
					return nil
				end)
			end)
		end
		return false
	end

	data[player] = d
	meta[player] = { state = "active", receipts = receipts, noSave = noSave, saving = false }

	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local coins = Instance.new("StringValue")
	coins.Name = "Coins"
	coins.Parent = ls
	local height = Instance.new("IntValue")
	height.Name = "Height"
	height.Parent = ls
	local replants = Instance.new("IntValue")
	replants.Name = "Replants"
	replants.Parent = ls
	ls.Parent = player

	for k, v in d do
		player:SetAttribute(k, v)
	end
	refreshLeaderstats(player)
	player:SetAttribute("DataReady", true)
	return true
end

-- READ / WRITE VALUES (server code only)

function DataService.IsLoaded(player: Player): boolean
	local m = meta[player]
	return m ~= nil and m.state == "active"
end

function DataService.Get(player: Player, k: string): any
	local d = data[player]
	if d and d[k] ~= nil then
		return d[k]
	end
	return DEFAULT[k] or 0
end

-- The ONLY way to change player data. Server code only.
function DataService.Set(player: Player, k: string, value: any)
	local d = data[player]
	local default = DEFAULT[k]
	if not d or default == nil or type(value) ~= type(default) then
		return -- unknown key or wrong type: refuse
	end
	if type(value) == "number" and value ~= value then
		return -- NaN
	end
	if type(value) == "string" and #value > MAX_STRING then
		return
	end
	d[k] = value
	player:SetAttribute(k, value)
	refreshLeaderstats(player)
end

function DataService.Add(player: Player, k: string, amount: number)
	DataService.Set(player, k, DataService.Get(player, k) + amount)
end

-- Comma-separated list helpers ("Meadow,Desert")
function DataService.ListHas(player: Player, k: string, item: string): boolean
	for entry in string.gmatch(DataService.Get(player, k), "[^,]+") do
		if entry == item then
			return true
		end
	end
	return false
end

function DataService.ListAdd(player: Player, k: string, item: string)
	if item:find(",", 1, true) or DataService.ListHas(player, k, item) then
		return
	end
	local current = DataService.Get(player, k)
	DataService.Set(player, k, current == "" and item or current .. "," .. item)
end

-- ROBUX RECEIPTS (used by MonetizationService)

function DataService.HasReceipt(player: Player, purchaseId: string): boolean
	local m = meta[player]
	return m ~= nil and table.find(m.receipts, purchaseId) ~= nil
end

function DataService.AddReceipt(player: Player, purchaseId: string)
	local m = meta[player]
	if not m or table.find(m.receipts, purchaseId) then
		return
	end
	table.insert(m.receipts, purchaseId)
	while #m.receipts > MAX_RECEIPTS do
		table.remove(m.receipts, 1) -- forget the oldest
	end
end

-- SAVING

-- Save right now (after a Robux purchase). true = safely stored.
function DataService.SaveNow(player: Player): boolean
	local m = meta[player]
	if not m or m.state ~= "active" then
		return false
	end
	return withSaveSlot(m, function()
		return write(player, false)
	end)
end
DataService.Save = DataService.SaveNow -- old name, kept for older callers

-- fn(player) runs once, right before a player's FINAL save (leaving or server shutdown,
-- whichever comes first). Services use it to store last-second values (play time, last seen).
function DataService.BeforeRelease(fn: (Player) -> ())
	table.insert(beforeRelease, fn)
end

-- Final save + give the save back. Safe to call more than once (only the first call saves).
function DataService.Remove(player: Player)
	local m = meta[player]
	if m and m.state == "active" then
		m.state = "releasing"
		for _, fn in beforeRelease do
			local ok, err = pcall(fn, player)
			if not ok then
				warn("[DataService] BeforeRelease hook failed:", err)
			end
		end
		for _ = 1, 3 do
			local done = withSaveSlot(m, function()
				return write(player, true)
			end)
			if done or m.state == "lost" then
				break
			end
			task.wait(2)
		end
		if m.state ~= "lost" then
			m.state = "released"
		end
	end
	if meta[player] == m then
		data[player] = nil
		meta[player] = nil
	end
end

function DataService.Start()
	-- Autosave. It also keeps our lock fresh and answers "please let go" requests.
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_SECONDS)
			for player, m in meta do
				if m.state == "active" and not m.saving then
					task.spawn(withSaveSlot, m, function()
						return write(player, false)
					end)
				end
			end
		end
	end)
	-- Server shutdown: final save for everyone IN PARALLEL, then wait for all of them
	-- (one by one could run past the 30 s Roblox gives us).
	game:BindToClose(function()
		for player, m in meta do
			if m.state == "active" then
				task.spawn(DataService.Remove, player)
			end
		end
		local t0 = os.clock()
		while os.clock() - t0 < SHUTDOWN_WAIT do
			local busy = false
			for _, m in meta do
				if m.state == "active" or m.state == "releasing" then
					busy = true
					break
				end
			end
			if not busy then
				break
			end
			task.wait(0.2)
		end
	end)
end

return DataService
