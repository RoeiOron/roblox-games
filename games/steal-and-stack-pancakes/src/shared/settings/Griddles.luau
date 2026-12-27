--!strict
-- Standing on a griddle heats you up; pancakes left on it burn away.

local GriddleSettings = {}

GriddleSettings.HOT_FROM_TIER = 1 -- first stage that is hot
GriddleSettings.HOT_TIME = 6 -- seconds before you burn and drop everything
GriddleSettings.HOT_TICK = 0.25
GriddleSettings.HOT_COOL_RATE = 2 -- you cool down this many times faster than you heat up
GriddleSettings.HOT_STUN = 2
GriddleSettings.HOT_LOCKOUT = 2 -- seconds before you can pick up what you just dropped
GriddleSettings.FROZEN_COOL = 0.35 -- part of the heat bar a Frozen pancake removes

GriddleSettings.BURN_AFTER = 40
GriddleSettings.BURN_ANIM = 4

return GriddleSettings
