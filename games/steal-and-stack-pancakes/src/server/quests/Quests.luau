--!strict
-- Three daily quests per player. Other systems report progress; this one counts it and pays.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local QuestSettings = require(Shared.settings.Quests)

local Server = script.Parent.Parent
local PlayerData = require(Server.data.PlayerData)
local Profile = require(Server.data.Profile)
local PlayerJoin = require(Server.players.PlayerJoin)

local Remotes = ReplicatedStorage.Remotes
local Notify = Remotes.Notify :: RemoteEvent
local Sfx = Remotes.Sfx :: RemoteEvent

local Quests = {}

local function today(): number
	return os.time() // 86400
end

local function goalTier(rebirths: number): number
	if rebirths >= 3 then
		return 3
	elseif rebirths >= 1 then
		return 2
	end
	return 1
end

-- Seeded by day and player, so rejoining can't be used to reroll the quests.
local function generate(player: Player, profile: Profile.Profile)
	local day = today()
	local rng = Random.new(day * 7919 + player.UserId)
	local pool = table.clone(QuestSettings.Pool)
	local list: { Profile.Quest } = {}
	local tier = goalTier(profile.Rebirths)
	for _ = 1, math.min(QuestSettings.PER_DAY, #pool) do
		local i = rng:NextInteger(1, #pool)
		local def = table.remove(pool, i)
		if def then
			table.insert(list, {
				id = def.id,
				goal = def.goals[tier],
				progress = 0,
				done = false,
				reward = def.reward * (1 + profile.Rebirths),
			})
		end
	end
	profile.Quests = list
	profile.QuestDay = day
end

local function sync(player: Player)
	local profile = PlayerData.getProfile(player)
	if not profile then
		return
	end
	local out = {}
	for _, q in ipairs(profile.Quests) do
		local def
		for _, d in ipairs(QuestSettings.Pool) do
			if d.id == q.id then
				def = d
			end
		end
		table.insert(out, {
			id = q.id,
			name = if def then def.name:format(q.goal) else q.id,
			goal = q.goal,
			progress = q.progress,
			done = q.done,
			reward = q.reward,
		})
	end
	player:SetAttribute("QuestsData", HttpService:JSONEncode(out))
end

local function ensureToday(player: Player)
	local profile = PlayerData.getProfile(player)
	if not profile then
		return
	end
	if profile.QuestDay ~= today() or #profile.Quests == 0 then
		generate(player, profile)
		task.delay(6, function()
			if PlayerData.getProfile(player) then
				Notify:FireClient(player, "New daily quests! Open the quest card to see them.", "event")
			end
		end)
	end
	sync(player)
end

function Quests.progress(player: Player, id: string, amount: number)
	local profile = PlayerData.getProfile(player)
	if not profile or amount <= 0 then
		return
	end
	if profile.QuestDay ~= today() then
		generate(player, profile)
	end
	local changed = false
	for _, q in ipairs(profile.Quests) do
		if q.id == id and not q.done then
			q.progress = math.min(q.goal, q.progress + amount)
			changed = true
			if q.progress >= q.goal then
				q.done = true
				PlayerData.addCoins(player, q.reward)
				Notify:FireClient(player, ("Quest complete!  +%d coins"):format(q.reward), "event")
				Sfx:FireClient(player, "discover")
			end
		end
	end
	if changed then
		sync(player)
	end
end

function Quests.init()
	PlayerJoin.onEach(function(player: Player)
		PlayerData.waitUntilLoaded(player)
		ensureToday(player)
	end)
	-- Players who stay past midnight get the new quests without rejoining.
	task.spawn(function()
		while true do
			task.wait(60)
			for _, p in ipairs(Players:GetPlayers()) do
				local profile = PlayerData.getProfile(p)
				if profile and profile.QuestDay ~= today() then
					ensureToday(p)
				end
			end
		end
	end)
end

return Quests
