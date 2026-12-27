--!strict
-- The pancakes on a bot's head. Players' stacks are drawn on each client; a bot's are real parts welded to it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local PancakeSettings = require(Shared.settings.Pancakes)
local PancakeKinds = require(Shared.logic.PancakeKinds)
local PancakeLook = require(Shared.visuals.PancakeLook)

local Server = script.Parent.Parent
local LoosePancakes = require(Server.pancakes.LoosePancakes)

local BotStack = {}

export type Bot = {
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	head: BasePart,
	stack: { BasePart }, -- everything on the head, bottom to top
	carry: { string }, -- the bought pancakes, which are the top ones
	plate: BasePart?,
	slots: { string }, -- what is on the bot's plate
}

local MIN_STACK_TO_KNOCK = 8

local function makePancake(kind: string, index: number): BasePart
	local color, material, scale = PancakeKinds.style(kind)
	local p = Instance.new("Part")
	p.Name = kind
	p.Shape = Enum.PartType.Cylinder
	local d = PancakeSettings.RADIUS * 2 * scale
	p.Size = Vector3.new(PancakeSettings.THICKNESS * scale, d, d)
	p.Color = PancakeKinds.tone(color, index)
	p.Material = material
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	PancakeLook.addPicture(p, kind)
	return p
end

function BotStack.add(bot: Bot, kind: string)
	local i = #bot.stack + 1
	local p = makePancake(kind, i)
	-- A small offset per pancake makes the tower look stacked by hand.
	local offset = CFrame.new(
		math.sin(i * 12.9898) * 0.08,
		0.75 + (i - 0.5) * PancakeSettings.THICKNESS,
		math.cos(i * 78.233) * 0.08
	)
	p.CFrame = bot.head.CFrame * offset * CFrame.Angles(0, i * 0.7, 0) * CFrame.Angles(0, 0, math.rad(90))
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = bot.head
	weld.Part1 = p
	weld.Parent = p
	p.Parent = bot.model
	table.insert(bot.stack, p)
end

function BotStack.clear(bot: Bot)
	for _, p in ipairs(bot.stack) do
		p:Destroy()
	end
	table.clear(bot.stack)
	table.clear(bot.carry)
end

-- Returns how many pancakes fell. A bot with only a few is left alone.
function BotStack.knock(bot: Bot, count: number, attacker: Player?): number
	if #bot.stack < MIN_STACK_TO_KNOCK and #bot.carry == 0 then
		return 0
	end
	local dropped = 0
	while dropped < count do
		local p = table.remove(bot.stack)
		if not p then
			break
		end
		p:Destroy()
		local isCarry = table.remove(bot.carry) ~= nil
		LoosePancakes.dropLoose(p.Name, bot.root.Position + Vector3.new(0, 3 + dropped * 0.4, 0), isCarry)
		dropped += 1
	end
	if dropped > 0 then
		local dir = bot.root.CFrame.LookVector
		local attackerCharacter = attacker and attacker.Character
		if attackerCharacter then
			local away = bot.root.Position - attackerCharacter:GetPivot().Position
			if away.Magnitude > 0.1 then
				dir = Vector3.new(away.X, 0, away.Z).Unit
			end
		end
		bot.root.AssemblyLinearVelocity = dir * 28 + Vector3.new(0, 14, 0)
	end
	return dropped
end

return BotStack
