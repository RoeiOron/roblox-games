--!strict
-- The shape of a saved profile, and how an older save is brought up to date.
-- Field names are saved data: renaming one would erase it for every player.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EconomySettings = require(Shared.settings.Economy)

export type Upgrades = { Speed: number, Balance: number, Plate: number }
export type Quest = { id: string, goal: number, progress: number, done: boolean, reward: number }
export type Profile = {
	Coins: number,
	Upgrades: Upgrades,
	Tower: { [string]: number }, -- from an earlier version; kept so those saves still load
	Slots: { string }, -- pancakes on the plate, in slot order
	Index: { [string]: boolean }, -- discovered kinds
	Rebirths: number,
	DailyStreak: number,
	LastDailyDay: number,
	TotalBanked: number,
	LastOnline: number,
	FirstJoin: number,
	QuestDay: number,
	Quests: { Quest },
	Bumps: number, -- successful hits
	Robbed: number, -- pancakes stolen
	Pan: string, -- from an earlier version
	Gear: { [string]: boolean }, -- pans bought this visit
	Traps: number,
	FeedbackAt: number, -- time of the last feedback note, 0 = never
}

local Profile = {}

function Profile.default(): Profile
	return {
		Coins = EconomySettings.START_COINS,
		Upgrades = { Speed = 0, Balance = 0, Plate = 0 },
		Tower = {},
		Slots = {},
		Index = {},
		Rebirths = 0,
		DailyStreak = 0,
		LastDailyDay = 0,
		TotalBanked = 0,
		LastOnline = os.time(),
		FirstJoin = os.time(),
		QuestDay = 0,
		Quests = {},
		Bumps = 0,
		Robbed = 0,
		Pan = "Starter",
		Traps = 0,
		FeedbackAt = 0,
		Gear = {},
	}
end

function Profile.reconcile(data: any): Profile
	local p = Profile.default()
	if type(data) ~= "table" then
		return p
	end
	for k, v in pairs(p) do
		if data[k] ~= nil and type(data[k]) == type(v) then
			(p :: any)[k] = data[k]
		end
	end
	-- An old save may miss some upgrades.
	local up = Profile.default().Upgrades
	for k in pairs(up) do
		if type(data.Upgrades) == "table" and type(data.Upgrades[k]) == "number" then
			(up :: any)[k] = data.Upgrades[k]
		end
	end
	p.Upgrades = up
	local quests = {}
	if type(data.Quests) == "table" then
		for _, q in ipairs(data.Quests) do
			if type(q) == "table" and type(q.id) == "string" and type(q.goal) == "number" then
				table.insert(quests, {
					id = q.id,
					goal = q.goal,
					progress = tonumber(q.progress) or 0,
					done = q.done == true,
					reward = tonumber(q.reward) or 0,
				})
			end
		end
	end
	p.Quests = quests
	local slots = {}
	if type(data.Slots) == "table" then
		for _, k in ipairs(data.Slots) do
			if type(k) == "string" and k ~= "" then
				table.insert(slots, k)
			end
		end
	end
	p.Slots = slots
	-- Pans last one visit: everyone starts with the free one and earns the rest again.
	p.Gear = {}
	return p
end

return Profile
