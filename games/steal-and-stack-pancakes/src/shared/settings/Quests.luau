--!strict
-- Daily quests. The three goals are for 0, 1-2 and 3+ rebirths.

local QuestSettings = {}

QuestSettings.PER_DAY = 3
QuestSettings.Pool = {
	{ id = "bank", name = "Bank %d pancakes", goals = { 60, 150, 300 }, reward = 150 },
	{ id = "bump", name = "Slap %d rivals", goals = { 3, 6, 10 }, reward = 200 },
	{ id = "grab", name = "Rob %d pancakes from plates", goals = { 10, 25, 50 }, reward = 200 },
	{ id = "discover", name = "Discover %d new kind(s)", goals = { 1, 2, 3 }, reward = 250 },
	{ id = "high", name = "Pick up %d Syrup-or-better pancakes", goals = { 10, 25, 50 }, reward = 200 },
	{ id = "mutant", name = "Pick up %d mutated pancakes", goals = { 3, 6, 12 }, reward = 250 },
}

return QuestSettings
