--!strict
-- What a bot does all day: collect pancakes, buy one from the belt, carry them home, repeat.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ConveyorSettings = require(Shared.settings.Conveyor)
local WorldSettings = require(Shared.settings.World)
local BeltPath = require(Shared.logic.BeltPath)
local PancakeOdds = require(Shared.logic.PancakeOdds)

local Server = script.Parent.Parent
local BotPlate = require(Server.bots.BotPlate)
local BotStack = require(Server.bots.BotStack)

local BotRoutine = {}
local rng = Random.new()

type Bot = BotStack.Bot

local LEAVE_ON_GRIDDLE = 10 -- bots stop collecting below this, so real players always find pancakes

local function walkTo(bot: Bot, target: Vector3, timeout: number): boolean
	bot.humanoid:MoveTo(target)
	local t0 = os.clock()
	while os.clock() - t0 < timeout do
		if
			(Vector3.new(bot.root.Position.X, 0, bot.root.Position.Z) - Vector3.new(target.X, 0, target.Z)).Magnitude
			< 3
		then
			return true
		end
		if bot.humanoid.Health <= 0 then
			return false
		end
		task.wait(0.1)
	end
	return false
end

local function nearestPancake(from: Vector3): BasePart?
	local folder = workspace.Pancakes:FindFirstChild("Zone1")
	if not folder or #folder:GetChildren() < LEAVE_ON_GRIDDLE then
		return nil
	end
	local best, bestDistance = nil, math.huge
	for _, p in ipairs(folder:GetChildren()) do
		local distance = (p.Position - from).Magnitude
		if p:GetAttribute("Taken") == false and distance < bestDistance then
			best, bestDistance = p, distance
		end
	end
	return best
end

local function collect(bot: Bot)
	local want = rng:NextInteger(12, 24)
	local griddle = WorldSettings.GRIDDLE_CENTERS[1]
	walkTo(bot, griddle + Vector3.new(rng:NextNumber(-10, 10), 0, rng:NextNumber(-10, 10)), 14)
	local got, tries = 0, 0
	while got < want and tries < 40 do
		tries += 1
		local target = nearestPancake(bot.root.Position)
		if not target then
			task.wait(1)
		elseif walkTo(bot, target.Position, 6) and target.Parent and target:GetAttribute("Taken") == false then
			target:SetAttribute("Taken", true)
			target:Destroy()
			BotStack.add(bot, target:GetAttribute("Kind") :: string)
			got += 1
			task.wait(1.5) -- slower than a player
		end
	end
end

local function hopForward(bot: Bot)
	bot.root.AssemblyLinearVelocity = bot.root.CFrame.LookVector * 50 + Vector3.new(0, 6, 0)
	task.wait(0.6)
end

local function buyFromBelt(bot: Bot)
	local besideBelt = BeltPath.position(rng:NextNumber(0.15, 0.85), ConveyorSettings.TOP + 3)
	besideBelt += Vector3.new(besideBelt.X, 0, besideBelt.Z).Unit * (ConveyorSettings.WIDTH / 2 + 3)
	if not walkTo(bot, besideBelt, 30) then
		return
	end
	task.wait(rng:NextNumber(0.5, 1.5))
	local kind = PancakeOdds.rollForBelt(rng, 1, true)
	table.insert(bot.carry, kind)
	BotStack.add(bot, kind)
end

function BotRoutine.run(bot: Bot)
	BotPlate.claim(bot)
	while bot.model.Parent do
		collect(bot)
		if rng:NextNumber() < 0.3 then
			hopForward(bot)
		end
		if rng:NextNumber() < 0.8 then
			buyFromBelt(bot)
		end
		if bot.plate then
			walkTo(bot, bot.plate.Position + Vector3.new(0, 3, 0), 40)
			BotPlate.bank(bot, bot.plate)
			task.wait(rng:NextNumber(1, 3))
		else
			task.wait(2)
		end
	end
end

return BotRoutine
