--!strict
-- Starts a battle and tells its players.

local Match = require(script.Parent.Match)
local rng = Random.new()
local Track = require(script.Parent.Parent.analytics.Track)

local Remotes = require(script.Parent.Parent.Remotes)
local ActiveBattles = require(script.Parent.ActiveBattles)
local Journey = require(script.Parent.Parent.analytics.Journey)
local Results = require(script.Parent.Results)

local Battles = {}

function Battles.start(mode: string, spec: any, humans: { any }, seed: number)
	ActiveBattles.nextId += 1
	if spec.maps then -- multiplayer: pick one continent map
		spec = table.clone(spec)
		spec.mapId = spec.maps[rng:NextInteger(1, #spec.maps)]
	end
	local m = Match.new(ActiveBattles.nextId, mode, spec, humans, seed)
	m.onResult = function(p: Player, won: boolean, place: number?, slot: any?)
		Results.handle(m, p, won, place, slot)
	end
	ActiveBattles.list[ActiveBattles.nextId] = m
	for p, s in m.humans do
		ActiveBattles.byPlayer[p] = m
		Remotes.QueueStatus:FireClient(p, nil)
		Remotes.MatchStart:FireClient(p, m:startPayload(s))
		Journey.flags[p] = { mid = Journey.mid(p, m) }
		Track.step(p, "Battle", Journey.mid(p, m), 1, "Started")
	end
	return m
end

return Battles
