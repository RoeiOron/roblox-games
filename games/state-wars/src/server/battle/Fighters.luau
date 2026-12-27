--!strict
-- Turns a saved profile into a battle entry.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local DataService = require(script.Parent.Parent.players.PlayerData)

local Fighters = {}

local function itemLvl(prof: any, id: string?): number
	local h = prof and id and prof.Heroes[id]
	return if h then h.lvl else 1
end

function Fighters.forPlayer(p: Player)
	local prof = DataService.get(p)
	return {
		player = p,
		char = if prof then prof.Char else "",
		upgrades = if prof then prof.Upgrades else {},
		heroLvl = itemLvl(prof, prof and prof.Char),
		unit = if prof then prof.Unit else Config.DefaultUnit,
		unitLvl = itemLvl(prof, prof and prof.Unit),
		base = if prof then prof.Base else Config.DefaultBase,
		baseLvl = itemLvl(prof, prof and prof.Base),
		shape = if prof then prof.Shape else "Circle",
		trail = if prof then prof.Trail else "Dots",
		color = if prof then prof.Color else "Blue",
	}
end

return Fighters
