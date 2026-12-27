--!strict
-- Turns a carried stack into jump power and walking speed.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local MovementSettings = require(Shared.settings.Movement)

local MovementMath = {}

local function maxJump(rebirths: number): number
	return MovementSettings.MAX_JUMP + MovementSettings.MAX_JUMP_PER_REBIRTH * rebirths
end

function MovementMath.jumpPower(stack: number, rebirths: number): number
	return math.min(maxJump(rebirths), MovementSettings.BASE_JUMP + MovementSettings.JUMP_PER_PANCAKE * stack)
end

function MovementMath.weight(stack: number, carry: number, stolen: number): number
	return MovementSettings.WEIGHT_PER_PANCAKE * stack
		+ MovementSettings.WEIGHT_PER_CARRY * carry
		+ MovementSettings.STOLEN_SLOW * stolen
end

function MovementMath.walkSpeed(stack: number, carry: number, stolen: number): number
	return math.max(
		MovementSettings.MIN_WALKSPEED,
		MovementSettings.BASE_WALKSPEED - MovementMath.weight(stack, carry, stolen)
	)
end

return MovementMath
