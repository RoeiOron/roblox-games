--!strict
-- Loads, holds and saves player progress. A profile is saved; a session lives only on this server.
-- Clients never change these numbers: they read the attributes that sync() writes on the player.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local EconomySettings = require(Shared.settings.Economy)
local PlateSettings = require(Shared.settings.Plates)
local SavingSettings = require(Shared.settings.Saving)
local ServerHopSettings = require(Shared.settings.ServerHop)
local PancakeKinds = require(Shared.logic.PancakeKinds)
local PancakePrices = require(Shared.logic.PancakePrices)
local PlateMath = require(Shared.logic.PlateMath)
local RebirthMath = require(Shared.logic.RebirthMath)

local Server = script.Parent.Parent
local Profile = require(Server.data.Profile)
local PlayerJoin = require(Server.players.PlayerJoin)
local HopTicket = require(Server.servers.HopTicket)

local Remotes = ReplicatedStorage.Remotes
local Notify = Remotes.Notify :: RemoteEvent

local STORE_NAME = "StackAPancake_v2"
local storeOk, store = pcall(function()
	return DataStoreService:GetDataStore(STORE_NAME)
end)
if not storeOk then
	warn("[PlayerData] DataStore unavailable (" .. tostring(store) .. ") - progress will NOT save this session")
	store = nil
end

type PlayerProfile = Profile.Profile
export type Session = {
	Stack: { string }, -- griddle pancakes on the head, bottom to top
	Carry: { string }, -- bought and stolen pancakes, on top of the stack
	Stolen: number, -- how many of Carry were stolen
	ImmuneUntil: number, -- os.clock
	LastGrab: number,
	PlateLockedUntil: number, -- os.time
	ManualLockReadyAt: number, -- os.time
	Loaded: boolean, -- false when the save could not be read; then nothing is written over it
	Passes: { [string]: boolean },
	FriendBonus: number,
}

local PlayerData = {}
local profiles: { [Player]: PlayerProfile } = {}
local sessions: { [Player]: Session } = {}

local function saveKey(player: Player): string
	return "p_" .. player.UserId
end

local function withRetry(fn: () -> any, attempts: number): (boolean, any)
	local ok, result
	for i = 1, attempts do
		ok, result = pcall(fn)
		if ok then
			return true, result
		end
		warn(("[PlayerData] attempt %d failed: %s"):format(i, tostring(result)))
		task.wait(1.5 * i)
	end
	return false, result
end

function PlayerData.getProfile(player: Player): PlayerProfile?
	return profiles[player]
end

function PlayerData.getSession(player: Player): Session?
	return sessions[player]
end

-- Waits until a player's save is in. Every system that reacts to a join needs this first.
function PlayerData.waitUntilLoaded(player: Player)
	local startedAt = os.clock()
	while not sessions[player] and os.clock() - startedAt < 15 do
		task.wait(0.1)
	end
end

function PlayerData.hasPass(player: Player, key: string): boolean
	local s = sessions[player]
	return s ~= nil and s.Passes[key] == true
end

-- income

-- Coins per second from the pancakes on a plate, before any bonus.
function PlayerData.plateIncome(p: PlayerProfile): number
	local v = 0
	for _, kind in ipairs(p.Slots) do
		v += PancakePrices.income(kind)
	end
	return v
end

-- Every coin bonus except rebirths: 2x pass, VIP and friends on the server.
function PlayerData.coinMultiplier(player: Player): number
	local s = sessions[player]
	if not s then
		return 1
	end
	local m = 1 + s.FriendBonus
	if s.Passes.DoubleCoins then
		m *= 2
	end
	if s.Passes.VIP then
		m *= EconomySettings.VIP_COIN_MULT
	end
	return m
end

function PlayerData.incomeRate(player: Player): number
	local p = profiles[player]
	if not p then
		return 0
	end
	return PlayerData.plateIncome(p)
		* PlateMath.incomeMultiplier(p.Upgrades.Plate)
		* RebirthMath.incomeMultiplier(p.Rebirths)
		* PlayerData.coinMultiplier(player)
end

-- what the client sees

local function setLeaderstat(player: Player, name: string, value: number)
	local leaderstats = player:FindFirstChild("leaderstats")
	local stat = leaderstats and leaderstats:FindFirstChild(name) :: IntValue?
	if stat then
		stat.Value = value
	end
end

local function hasLegendary(s: Session): boolean
	for _, kind in ipairs(s.Carry) do
		if PancakeKinds.isLegendary(kind) then
			return true
		end
	end
	return false
end

-- The stack changes many times a second, so it has its own small update.
function PlayerData.syncStack(player: Player)
	local s = sessions[player]
	if not s then
		return
	end
	local onHead = table.clone(s.Stack)
	table.move(s.Carry, 1, #s.Carry, #onHead + 1, onHead)
	player:SetAttribute("Stack", #s.Stack)
	player:SetAttribute("Carry", #s.Carry)
	player:SetAttribute("StackData", table.concat(onHead, ","))
	player:SetAttribute("Legendary", hasLegendary(s))
	setLeaderstat(player, "Stack", #s.Stack)
end

local function countKeys(map: { [string]: any }): number
	local n = 0
	for _ in pairs(map) do
		n += 1
	end
	return n
end

local function sortedKeys(map: { [string]: any }): { string }
	local keys = {}
	for k in pairs(map) do
		table.insert(keys, k)
	end
	table.sort(keys)
	return keys
end

function PlayerData.sync(player: Player)
	local p = profiles[player]
	local s = sessions[player]
	if not p or not s then
		return
	end
	player:SetAttribute("Coins", math.floor(p.Coins))
	player:SetAttribute("CoinMult", PlayerData.coinMultiplier(player))
	player:SetAttribute("PassiveRate", PlayerData.incomeRate(player))
	player:SetAttribute("Rebirths", p.Rebirths)
	player:SetAttribute("RebirthCost", RebirthMath.cost(p.Rebirths))
	player:SetAttribute("BalanceLevel", p.Upgrades.Balance)
	player:SetAttribute("PlateLevel", p.Upgrades.Plate)
	player:SetAttribute("PlateCapacity", PlateMath.slotsFor(p))
	player:SetAttribute("Banked", #p.Slots)
	player:SetAttribute("SlotsData", table.concat(p.Slots, ","))
	player:SetAttribute("PlateLockedUntil", s.PlateLockedUntil)
	player:SetAttribute("GearOwned", table.concat(sortedKeys(p.Gear), ","))
	player:SetAttribute("Traps", p.Traps)
	player:SetAttribute("IndexCount", countKeys(p.Index))
	player:SetAttribute("IndexTotal", #PancakeKinds.all())
	player:SetAttribute("FeedbackAt", p.FeedbackAt)
	PlayerData.syncStack(player)
	setLeaderstat(player, "Coins", math.floor(p.Coins))
	setLeaderstat(player, "Rebirths", p.Rebirths)
end

function PlayerData.addCoins(player: Player, amount: number)
	local p = profiles[player]
	if not p then
		return
	end
	p.Coins += amount
	player:SetAttribute("Coins", math.floor(p.Coins))
	setLeaderstat(player, "Coins", math.floor(p.Coins))
end

-- joining

local function dailyReward(player: Player, p: PlayerProfile)
	local day = os.time() // 86400
	if p.LastDailyDay == day then
		return
	end
	if p.LastDailyDay == day - 1 then
		p.DailyStreak += 1
	else
		p.DailyStreak = 1
	end
	p.LastDailyDay = day
	local idx = ((p.DailyStreak - 1) % #EconomySettings.DAILY_REWARDS) + 1
	local reward = EconomySettings.DAILY_REWARDS[idx]
	-- Wait until game passes are known, so VIP can double it.
	task.delay(4, function()
		if not profiles[player] then
			return
		end
		if PlayerData.hasPass(player, "VIP") then
			reward *= 2
		end
		p.Coins += reward
		PlayerData.sync(player)
		Notify:FireClient(
			player,
			("Daily reward: day %d streak  +%d coins%s"):format(
				p.DailyStreak,
				reward,
				if PlayerData.hasPass(player, "VIP") then " (VIP x2)" else ""
			),
			"event"
		)
	end)
end

local function offlineEarnings(player: Player, p: PlayerProfile)
	local away = math.clamp(os.time() - p.LastOnline, 0, EconomySettings.OFFLINE_CAP)
	local earned = math.floor(away * PlayerData.incomeRate(player))
	if earned > 0 then
		p.Coins += earned
		task.delay(1, function()
			Notify:FireClient(
				player,
				("Welcome back! Your plate earned %d coins while you were away."):format(earned),
				"good"
			)
		end)
	end
end

local function createLeaderstats(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	for _, name in ipairs({ "Coins", "Rebirths", "Stack" }) do
		local v = Instance.new("IntValue")
		v.Name = name
		v.Parent = leaderstats
	end
	leaderstats.Parent = player
end

local function load(player: Player)
	-- A player moved here from another server: give that server time to finish saving.
	if HopTicket.arrivedByHop(player) then
		task.wait(ServerHopSettings.LOAD_DELAY)
	end
	local ok, data = false, nil
	if store then
		ok, data = withRetry(function()
			return store:GetAsync(saveKey(player))
		end, 3)
		if not ok then
			warn("[PlayerData] load failed for", player.Name, "- temporary profile, saving disabled")
		end
	end
	local profile = if ok then Profile.reconcile(data) else Profile.default()
	profiles[player] = profile
	sessions[player] = {
		Stack = {},
		Carry = {},
		Stolen = 0,
		ImmuneUntil = 0,
		LastGrab = 0,
		PlateLockedUntil = os.time() + PlateSettings.JOIN_LOCK,
		ManualLockReadyAt = 0,
		Loaded = ok,
		Passes = {},
		FriendBonus = 0,
	}
	offlineEarnings(player, profile)
	dailyReward(player, profile)
	createLeaderstats(player)
	PlayerData.sync(player)
end

-- saving

local function save(player: Player): boolean
	local p = profiles[player]
	local s = sessions[player]
	if not p or not s or not s.Loaded or not store then
		return false
	end
	p.LastOnline = os.time()
	local snapshot = table.clone(p)
	local ok = withRetry(function()
		store:UpdateAsync(saveKey(player), function()
			return snapshot
		end)
		return true
	end, 3)
	return ok
end

local function saveEveryone()
	local pending = 0
	for _, player in ipairs(Players:GetPlayers()) do
		pending += 1
		task.spawn(function()
			save(player)
			pending -= 1
		end)
	end
	local deadline = os.clock() + 25 -- Roblox closes the server after 30 seconds
	while pending > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end

function PlayerData.init()
	PlayerJoin.onEach(load)
	Players.PlayerRemoving:Connect(function(player)
		save(player)
		profiles[player] = nil
		sessions[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(SavingSettings.AUTOSAVE_INTERVAL)
			for _, player in ipairs(Players:GetPlayers()) do
				task.spawn(save, player)
			end
		end
	end)
	game:BindToClose(function()
		if not RunService:IsStudio() then
			saveEveryone()
		end
	end)
end

return PlayerData
