--!strict
--[[
	QuestService — DAILY QUESTS.

	Every UTC day each player gets Config.Quests.PerDay goals picked from Config.Quests.Pool (the same
	pick all day: seeded by day + userId). Progress is read from the player's own data changes, so no
	other service has to call in:
	  Pick  = FruitCount goes up          Sell  = FruitCount drops from >0 to 0
	  Grow  = TreeLevel or TreeTier up    Play  = PlaySeconds today (minutes)
	  Hatch = total pets in Helpers up    Crate = CrateValue drops from >0 to 0 (collected)
	A finished quest pays at once (RewardMult x next upgrade price); all done = the bonus.
	Saved keys: QuestDay, Quests ("Key:progress:done,..."), QuestBonusDay. Client: Quests.
	SERVER ONLY: the client never reports progress.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local ItemService = require(script.Parent.Parent.gear.ItemService)

local QuestService = {}
local Q = Config.Quests
local notify: RemoteEvent? = nil

local function today(): number
	return Config.PlayDay(os.time())
end

local function petTotal(s: string): number
	local n = 0
	for _, c in string.gmatch(s or "", "[%w_]+:(%d+)") do
		n += tonumber(c) or 0
	end
	return n
end

local function encode(list): string
	local parts = {}
	for _, q in list do
		table.insert(parts, string.format("%s:%d:%d", q.key, q.prog, q.done and 1 or 0))
	end
	return table.concat(parts, ",")
end

-- today's set for this player (deterministic), skipping quests they can't do yet
local function pick(player: Player, day: number)
	local rng = Random.new(day * 7919 + player.UserId % 1000003)
	local hasPets = petTotal(DataService.Get(player, "Helpers")) > 0
	local pool = {}
	for _, q in Q.Pool do
		if not q.NeedPets or hasPets then
			table.insert(pool, q)
		end
	end
	for i = #pool, 2, -1 do
		local j = rng:NextInteger(1, i)
		pool[i], pool[j] = pool[j], pool[i]
	end
	local list = {}
	for i = 1, math.min(Q.PerDay, #pool) do
		table.insert(list, { key = pool[i].Key, prog = 0, done = false })
	end
	return list
end

local function ensureToday(player: Player)
	if not DataService.IsLoaded(player) then
		return
	end
	local d = today()
	if DataService.Get(player, "QuestDay") ~= d or DataService.Get(player, "Quests") == "" then
		DataService.Set(player, "QuestDay", d)
		DataService.Set(player, "Quests", encode(pick(player, d)))
	end
end

local function reward(player: Player, mult: number): number
	local cash = Config.PlaytimeCash(
		mult,
		math.max(1, DataService.Get(player, "TreeTier")),
		DataService.Get(player, "TreeLevel")
	)
	DataService.Add(player, "Coins", cash)
	return cash
end

-- add progress to one quest kind (or set it, for Play)
local function bump(player: Player, key: string, amount: number, absolute: boolean?)
	if not DataService.IsLoaded(player) then
		return
	end
	ensureToday(player)
	local list = Config.ParseQuests(DataService.Get(player, "Quests"))
	local changed, finished = false, {}
	for _, q in list do
		if q.key == key and not q.done then
			local def = Config.QuestByKey(key)
			local goal = def and def.Goal or 1
			local nv = absolute and math.max(q.prog, amount) or (q.prog + amount)
			nv = math.clamp(math.floor(nv), 0, goal)
			if nv ~= q.prog then
				q.prog = nv
				changed = true
				if nv >= goal then
					q.done = true
					table.insert(finished, def)
				end
			end
		end
	end
	if not changed then
		return
	end
	DataService.Set(player, "Quests", encode(list))
	for _, def in finished do
		local cash = reward(player, Q.RewardMult)
		if notify then
			notify:FireClient(
				player,
				string.format("📋 Quest done: %s! +$%s", string.format(def.Text, def.Goal), Config.Abbrev(cash))
			)
		end
	end
	-- all done today -> the bonus (once a day)
	local all = #list > 0
	for _, q in list do
		if not q.done then
			all = false
		end
	end
	if all and DataService.Get(player, "QuestBonusDay") ~= today() then
		DataService.Set(player, "QuestBonusDay", today())
		local cash = reward(player, Q.BonusMult)
		ItemService.Give(player, Q.BonusItem, 1)
		if notify then
			task.delay(1.5, function()
				if player.Parent then
					notify:FireClient(
						player,
						string.format(
							"🎉 All quests done! +$%s + a free drink. New quests tomorrow!",
							Config.Abbrev(cash)
						)
					)
				end
			end)
		end
	end
end

local function watch(player: Player)
	local last = {
		FruitCount = player:GetAttribute("FruitCount") or 0,
		TreeLevel = player:GetAttribute("TreeLevel") or 1,
		TreeTier = player:GetAttribute("TreeTier") or 0,
		Pets = petTotal(player:GetAttribute("Helpers") or ""),
		CrateValue = player:GetAttribute("CrateValue") or 0,
	}
	player:GetAttributeChangedSignal("FruitCount"):Connect(function()
		local now = player:GetAttribute("FruitCount") or 0
		if now > last.FruitCount then
			bump(player, "Pick", now - last.FruitCount)
		elseif now == 0 and last.FruitCount > 0 then
			bump(player, "Sell", 1)
		end
		last.FruitCount = now
	end)
	player:GetAttributeChangedSignal("TreeLevel"):Connect(function()
		local now = player:GetAttribute("TreeLevel") or 1
		if now > last.TreeLevel then
			bump(player, "Grow", 1)
		end
		last.TreeLevel = now
	end)
	player:GetAttributeChangedSignal("TreeTier"):Connect(function()
		local now = player:GetAttribute("TreeTier") or 0
		if now > last.TreeTier and last.TreeTier >= 1 then
			bump(player, "Grow", 1)
		end
		last.TreeTier = now
	end)
	player:GetAttributeChangedSignal("Helpers"):Connect(function()
		local now = petTotal(player:GetAttribute("Helpers") or "")
		if now > last.Pets then
			bump(player, "Hatch", now - last.Pets)
		end
		last.Pets = now
	end)
	player:GetAttributeChangedSignal("CrateValue"):Connect(function()
		local now = player:GetAttribute("CrateValue") or 0
		if now == 0 and last.CrateValue > 0 then
			bump(player, "Crate", 1)
		end
		last.CrateValue = now
	end)
	player:GetAttributeChangedSignal("PlaySeconds"):Connect(function()
		if (player:GetAttribute("PlayDay") or 0) == today() then
			bump(player, "Play", (player:GetAttribute("PlaySeconds") or 0) / 60, true)
		end
	end)
end

local function onPlayer(player: Player)
	for _ = 1, 120 do
		if DataService.IsLoaded(player) or not player.Parent then
			break
		end
		task.wait(0.5)
	end
	if not player.Parent or not DataService.IsLoaded(player) then
		return
	end
	ensureToday(player)
	watch(player)
end

function QuestService.Start(remotes: Folder)
	notify = remotes:FindFirstChild("Notify") :: RemoteEvent?
	Players.PlayerAdded:Connect(function(p)
		task.spawn(onPlayer, p)
	end)
	for _, p in Players:GetPlayers() do
		task.spawn(onPlayer, p)
	end
	-- a new UTC day while you play -> new quests
	task.spawn(function()
		while true do
			task.wait(60)
			for _, p in Players:GetPlayers() do
				ensureToday(p)
			end
		end
	end)
end

-- dev cmd: ("reset") new set now / ("bump", key, n)
function QuestService.Dev(player: Player, a: any, b: any, c: any)
	if a == "reset" then
		DataService.Set(player, "Quests", "")
		DataService.Set(player, "QuestBonusDay", 0)
		ensureToday(player)
	elseif a == "set" and typeof(b) == "string" then
		-- force these quests (comma separated keys)
		local list = {}
		for key in string.gmatch(b, "%a+") do
			if Config.QuestByKey(key) then
				table.insert(list, { key = key, prog = 0, done = false })
			end
		end
		DataService.Set(player, "QuestDay", today())
		DataService.Set(player, "Quests", encode(list))
	elseif a == "bump" and typeof(b) == "string" then
		bump(player, b, tonumber(c) or 1)
	end
	return DataService.Get(player, "Quests")
end

return QuestService
