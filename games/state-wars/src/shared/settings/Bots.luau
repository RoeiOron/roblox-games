--!strict
-- How the computer players decide.

local Bots = {}

-- Bots
Bots.BotMinSend = 5
Bots.BotSafety = 1.1 -- send only if troops > needed * this
Bots.BotMaxSources = 3
Bots.BotAbilityChance = 0.25 -- chance per think to fire a ready ability

return Bots
