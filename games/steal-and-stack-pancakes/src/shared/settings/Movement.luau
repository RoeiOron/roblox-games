--!strict
-- Walking, jumping and how much a carried stack slows you down.

local MovementSettings = {}

-- Jump power grows with the stack on your head: BASE_JUMP + JUMP_PER_PANCAKE * stack, up to a limit.
-- Height in studs is about power^2 / (2 * 196.2):  67 -> 11,  92 -> 22,  135 -> 46,  175 -> 78
MovementSettings.BASE_JUMP = 50
MovementSettings.JUMP_PER_PANCAKE = 1.7
MovementSettings.MAX_JUMP = 150
MovementSettings.MAX_JUMP_PER_REBIRTH = 25

MovementSettings.BASE_WALKSPEED = 16
MovementSettings.MIN_WALKSPEED = 6

-- Only stolen pancakes slow you down: a buyer walks home at full speed, a thief can be caught.
MovementSettings.WEIGHT_PER_PANCAKE = 0 -- speed lost per griddle pancake
MovementSettings.WEIGHT_PER_CARRY = 0 -- speed lost per bought pancake
MovementSettings.STOLEN_SLOW = 5 -- speed lost per stolen pancake

return MovementSettings
