--!strict
-- Numbers for analytics.

local PunchStats = {}

-- punch-test numbers (Creator Hub → Analytics → Custom events), per play session:
--   PunchTest_Saw (came near the dummies) · PunchTest_FirstPunch (landed a first punch)
--   at leave: PunchTest_Punches / PunchTest_Knockdowns / PunchTest_SecondsNear (value = the count)
--   CustomField01 = the tree you're on ("Tree 1" = a new player)
local AnalyticsService = game:GetService("AnalyticsService")
PunchStats.stats = {} -- [Player] = { saw, punches, knocks, near, grabs, toyHits }
PunchStats.spawnedAt = {} -- [Player] = os.clock() of the last spawn (you appear at the World Tree for a moment)
function PunchStats.logEvent(player: Player, name: string, value: number?)
	local fields = {
		[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = "Tree "
			.. tostring(player:GetAttribute("TreeTier") or "?"),
	}
	pcall(AnalyticsService.LogCustomEvent, AnalyticsService, player, name, value or 1, fields)
end
function PunchStats.statsOf(player: Player)
	local s = PunchStats.stats[player]
	if not s then
		s = { saw = false, punches = 0, knocks = 0, near = 0, grabs = 0, toyHits = 0 }
		PunchStats.stats[player] = s
	end
	return s
end

return PunchStats
