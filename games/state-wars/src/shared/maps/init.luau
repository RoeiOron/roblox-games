--!strict
-- Finds a map by its name. Maps sit in folders by where they are used:
-- campaign = one level each, free_for_all and teams = multiplayer, backdrops = the wider land
-- drawn around a level.

local Maps = {}

function Maps.load(name: string): any
	local map = script:FindFirstChild(name, true)
	return if map then require(map) :: any else nil
end

return Maps
