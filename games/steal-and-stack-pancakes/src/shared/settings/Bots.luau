--!strict
-- Bots keep a quiet server from feeling empty. They leave as real players join.

local BotSettings = {}

BotSettings.FILL_TO = 4 -- add bots until this many players are in (0 = never)
BotSettings.MAX = 2
BotSettings.STUDIO_ONLY = false

return BotSettings
