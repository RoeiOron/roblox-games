--!strict
-- Personal levels, kept in every crew.

local Crew = {}

-- Personal progress
--   * XP = dollars a player personally brings in, in ANY crew. Level n needs CrewLevelXp * n * (n-1) XP
--     (25 -> Lv2 $50, Lv3 $150, Lv5 $500, Lv10 $2,250, Lv20 $9,500). Shown over the head with the rank title.
--   * every CrewLevelReward levels: one free disguise unlock (a Looks credit: next locked mask/skin they tap)
--   * helping in someone else's station: CrewHelperShare of what you personally earn there is banked and paid
--     into YOUR station's cash the next time you host a shift
Crew.CrewLevelXp = 25
Crew.CrewLevelMax = 60
Crew.CrewLevelReward = 2
Crew.CrewHelperShare = 0.5

return Crew
