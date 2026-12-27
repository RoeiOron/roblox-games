--!strict
-- All game settings in one table. Each file in this folder holds one topic. A few steps at the end
-- change levels
-- after everything is loaded, so their order matters.

local TOPICS = {
	require(script.worlds.LobbyPoints),
	require(script.General),
	require(script.launch.Shaking),
	require(script.rewards.Rebirth),
	require(script.launch.Bottles),
	require(script.launch.LaunchSettings),
	require(script.launch.LaunchZones),
	require(script.pets.PetSettings),
	require(script.shop.ShopSettings),
	require(script.rewards.FreeRewards),
	require(script.rewards.Leaderboards),
	require(script.rewards.Badges),
	require(script.hud.RewardWindows),
	require(script.SoundList),
	require(script.Travel),
	require(script.Remotes),
	require(script.hud.Hud),
	require(script.Effects),
	require(script.launch.LaunchLane),
	require(script.PlayerSettings),
	require(script.Tutorial),
	require(script.hud.Console),
	require(script.hud.Loading),
	require(script.worlds.WorldPoints),
	require(script.worlds.Portals),
	require(script.worlds.StoneCaves),
	require(script.worlds.SandstoneCanyons),
	require(script.worlds.GiantToyRoom),
	require(script.worlds.TestCourse),
	require(script.flight.FlightGear),
	require(script.flight.FlightScreens),
	require(script.worlds.WorldHubs),
	require(script.worlds.LobbyMap),
	require(script.worlds.PortalLineMap),
	require(script.worlds.TunnelLobby),
	require(script.worlds.SkyMeadow),
	require(script.flight.Flight),
	require(script.flight.FreeFlight),
	require(script.flight.Retry),
	require(script.RaceEvent),
}

local Config: any = {}
for _, topic in TOPICS do
	for key, value in topic :: any do
		Config[key] = value
	end
end

require(script.worlds.LevelStretch)(Config) -- longer 2nd / 3rd levels per tier

-- RING POLICY: the cave levels keep every 2nd ring (and the last one), every ring is pulled towards
-- the middle of the tunnel and two kept rings never differ by more than Step sideways / up. Server,
-- client and the Edit-time builders all load this Config, so ring indexes agree everywhere;
-- CaveBuilder rebuilds the (fewer) rings from course.Rings. Enabled = false gives the old levels back
-- (rebuild the rings with CaveBuilder). The Test course (tutorial) is not touched.
Config.Flight.RingPolicy = {
	Enabled = true,
	Levels = { "L1", "L2", "L3", "L4", "L5", "L6", "L7", "L8", "L9" },
	KeepEvery = 2, -- keep ring 1, 3, 5 ... (+ the last): rings are ~116 studs apart instead of 58
	MaxR = 10, -- studs left / right of the tunnel centre
	MaxY = 8, -- studs above / below it
	StepR = 9, -- biggest sideways change between two kept rings (they are ~116 studs apart)
	StepY = 7,
}
do
	local P = Config.Flight.RingPolicy
	if P.Enabled then
		for _, id in ipairs(P.Levels) do
			local course = Config.Flight.Courses[id]
			if course and course.Rings and not course.RingsAll then
				local all = course.Rings
				local kept, map = {}, {}
				local prevR, prevY = 0, 0
				for i, r in ipairs(all) do
					if i % P.KeepEvery == 1 or i == #all then
						local rr = math.clamp(r[1], -P.MaxR, P.MaxR)
						local yy = math.clamp(r[2], -P.MaxY, P.MaxY)
						rr = prevR + math.clamp(rr - prevR, -P.StepR, P.StepR)
						yy = prevY + math.clamp(yy - prevY, -P.StepY, P.StepY)
						table.insert(kept, { math.floor(rr * 10 + 0.5) / 10, math.floor(yy * 10 + 0.5) / 10, r[3] })
						map[i] = #kept
						prevR, prevY = rr, yy
					end
				end
				course.RingsAll = all
				course.RingMap = map
				course.Rings = kept
			end
		end
	end
end

-- RACE EVENT: a big race for everyone every 15 minutes. Server: RaceEventService. Client:
-- RaceEventController.
-- The first finisher gets a prize wheel (Shared.PrizeSpinConfig, PrizeSpinService); every finisher is
-- teleported to the lobby spawn at once (no result card, no trophy pad).
Config.Flight.Courses.RACE1 = require(script.worlds.RaceMap)
-- the tutorial race has its own easy map (25% slower, big rings): settings/worlds/TutorialMap,
-- TourConfig.TutorialRace.Course
Config.Flight.Courses.TUT1 = require(script.worlds.TutorialMap)

return Config
