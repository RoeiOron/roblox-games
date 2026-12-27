--!strict
-- Which portals exist and how many rebirths they need.

local WorldPoints = require(script.Parent.WorldPoints)

local Portals = {}

-- PORTAL LINE: the lobby's spine is ONE LONG LINE of numbered portals, one per tunnel level
-- (Config.Flight.PortalLine). The three tier gates (lobby -> tier hub cave -> floating start islands)
-- retire while it is on; their data stays here for a revert.
Portals.PORTAL_LINE = false -- SOFT LAUNCH: off for the first publish; flip back (+ LobbyBuilder.Build) for the "NEW WORLDS" update
Portals.TIER_PORTALS = true -- SOFT LAUNCH: 5 big rebirth-gated tier portals at the foot of the soda ridge (tools/TierPortals), 3 races each
Portals.TIER_GATES = {
	{
		World = "W1",
		Angle = 36,
		Theme = "Stone",
		Color = WorldPoints.rgb(96, 214, 255),
		Sub = "🌻 3 RACES · THE BACKYARD GARDEN",
	},
	{
		World = "W2",
		Angle = 0,
		Theme = "Sand",
		Color = WorldPoints.rgb(255, 176, 64),
		Sub = "🏖️ 3 RACES · SUNNY BEACH",
	},
	{
		World = "W3",
		Angle = -36,
		Theme = "Toy",
		Color = WorldPoints.rgb(255, 122, 200),
		Sub = "🧸 3 RACES · THE GIANT TOY ROOM",
	},
}
-- SOFT LAUNCH tier portals (TierPortals builder). Angle: degrees from north round the ridge centre (+ = left of the spawn's view). Rebirths = needed to enter.
-- Layout: W1 / W2 stand on short side branches right beside the spawn (At = lobby-local position, Face
-- = the point the gate looks at; their Angle is only the approximate direction for decor), W3 / W4 /
-- W5 fan out from the end of the trunk road north of the spawn (Lobby.Junction) on the R116 arc at +38
-- / 0 / -38 degrees.
-- Rebirths 0 / 8 / 20 / 30 / 40: the Economy pace (bottle prices = 0.8 x the bar cap of rebirth 6 / 10 / 14 / 18 / 22 / 26 for bottles 3..8; L4 recommends
-- bottle 4 = r10, L7 bottle 7 = r22): a tier opens about 2 rebirths before its first level's bottle is affordable.
-- W4 / W5 have no Flight.Worlds row yet: those two portals are sealed "COMING SOON" until the 6 new races exist.
Portals.TIER_PORTAL_GATES = {
	{
		World = "W1",
		Angle = 72,
		At = Vector3.new(90, 0, 6),
		Face = Vector3.new(0, 0, 6),
		Theme = "Stone",
		Color = WorldPoints.rgb(190, 110, 255),
		Rebirths = 0,
		Title = "BACKYARD GARDEN",
		Sub = "🌻 3 RACES · GIANT GARDEN",
	},
	{
		World = "W2",
		Angle = -72,
		At = Vector3.new(-90, 0, 6),
		Face = Vector3.new(0, 0, 6),
		Theme = "Sand",
		Color = WorldPoints.rgb(255, 190, 70),
		Rebirths = 5,
		Title = "SUNNY BEACH",
		Sub = "🏖️ 3 RACES · SANDY SHORE",
	},
	-- A LONG trunk road from the spawn hub north to the junction; W3 left, W5 straight ahead, W4 right of
	-- it (Junction = true: their path starts at Lobby.Junction). The Titan (right) and the exclusive pet
	-- podium (left) stand beside the trunk.
	{
		World = "W3",
		Angle = 38,
		At = Vector3.new(78, 0, 146),
		Face = Vector3.new(0, 0, 104),
		Junction = true,
		Theme = "Toy",
		Color = WorldPoints.rgb(255, 110, 200),
		Rebirths = 20,
		Title = "GIANT TOY ROOM",
		Sub = "🧸 3 RACES · TOY ROOM",
	},
	{
		World = "W4",
		Angle = -38,
		At = Vector3.new(-78, 0, 146),
		Face = Vector3.new(0, 0, 104),
		Junction = true,
		Theme = "Ice",
		Color = WorldPoints.rgb(120, 220, 255),
		Rebirths = 30,
		Title = "FROZEN PEAKS",
		Sub = "❄️ 3 RACES · ICE WORLD",
	},
	{
		World = "W5",
		Angle = 0,
		At = Vector3.new(0, 0, 178),
		Face = Vector3.new(0, 0, 104),
		Junction = true,
		Theme = "Magma",
		Color = WorldPoints.rgb(255, 90, 40),
		Rebirths = 40,
		Title = "MAGMA CORE",
		Sub = "🌋 3 RACES · VOLCANO",
	},
}

return Portals
