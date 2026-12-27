--!strict
-- The server writes a player's numbers as attributes. This reads them and tells windows when they change.

local Players = game:GetService("Players")

local PlayerStats = {}

local player = Players.LocalPlayer

function PlayerStats.number(name: string): number
	return tonumber(player:GetAttribute(name)) or 0
end

function PlayerStats.text(name: string): string
	local value = player:GetAttribute(name)
	return if type(value) == "string" then value else ""
end

-- Lists are sent as text with commas.
function PlayerStats.list(name: string): { string }
	local text = PlayerStats.text(name)
	return if text == "" then {} else string.split(text, ",")
end

function PlayerStats.ownsPass(key: string): boolean
	return player:GetAttribute("Pass_" .. key) == true
end

-- Runs a function now, and again every time one of these attributes changes.
function PlayerStats.watch(names: { string }, refresh: () -> ())
	for _, name in ipairs(names) do
		player:GetAttributeChangedSignal(name):Connect(refresh)
	end
	refresh()
end

return PlayerStats
