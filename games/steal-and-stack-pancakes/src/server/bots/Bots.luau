--!strict
-- Adds bots to a quiet server and removes them as real players join. They never touch player saves.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local BotSettings = require(Shared.settings.Bots)

local Server = script.Parent.Parent
local BotPlate = require(Server.bots.BotPlate)
local BotRoutine = require(Server.bots.BotRoutine)
local BotStack = require(Server.bots.BotStack)

local Bots = {}

type Bot = BotStack.Bot

-- Public Roblox accounts whose avatars the bots wear, and the names shown above them.
local LOOKS = {
	{ userId = 1, name = "pancake_pro" },
	{ userId = 156, name = "syrupqueen" },
	{ userId = 261, name = "xXflipXx" },
	{ userId = 20, name = "ButterBoi" },
	{ userId = 2, name = "stackmaster" },
}

local folder: Folder
local bots: { [number]: Bot } = {} -- by index in LOOKS

local function createModel(userId: number): Model?
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromUserId(userId)
	end)
	if not ok then -- the avatar could not be loaded: use a plain one
		ok, model = pcall(function()
			return Players:CreateHumanoidModelFromDescription(
				Instance.new("HumanoidDescription"),
				Enum.HumanoidRigType.R15
			)
		end)
	end
	return if ok then model else nil
end

local function add(i: number)
	local model = createModel(LOOKS[i].userId)
	if not model then
		return
	end
	model.Name = "🤖 " .. LOOKS[i].name -- the robot makes clear this is not a real player
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayName = model.Name
	humanoid.WalkSpeed = 15
	model.Parent = folder
	local a = i / #LOOKS * math.pi * 2
	model:PivotTo(CFrame.new(math.cos(a) * 12, 4, math.sin(a) * 12))
	local bot: Bot = {
		model = model,
		humanoid = humanoid,
		root = model:WaitForChild("HumanoidRootPart") :: BasePart,
		head = model:WaitForChild("Head") :: BasePart,
		stack = {},
		carry = {},
		plate = nil,
		slots = {},
	}
	bots[i] = bot
	task.spawn(BotRoutine.run, bot)
end

local function remove(i: number)
	local bot = bots[i]
	bots[i] = nil
	BotPlate.release(bot)
	bot.model:Destroy()
end

local function firstFree(): number?
	for i = 1, #LOOKS do
		if not bots[i] then
			return i
		end
	end
	return nil
end

local function lastUsed(): number?
	for i = #LOOKS, 1, -1 do
		if bots[i] then
			return i
		end
	end
	return nil
end

-- One step towards the right number of bots. Returns true when there is nothing left to do.
local function adjust(): boolean
	local want = math.clamp(BotSettings.FILL_TO - #Players:GetPlayers(), 0, math.min(BotSettings.MAX, #LOOKS))
	local have = 0
	for _ in pairs(bots) do
		have += 1
	end
	local free, used = firstFree(), lastUsed()
	if have < want and free then
		add(free)
	elseif have > want and used then
		remove(used)
	end
	return have == want
end

function Bots.knockPancakes(model: Model, count: number, attacker: Player?): number
	for _, bot in pairs(bots) do
		if bot.model == model then
			return BotStack.knock(bot, count, attacker)
		end
	end
	return 0
end

function Bots.targets(): { { model: Model, root: BasePart } }
	local targets = {}
	for _, bot in pairs(bots) do
		if bot.model.Parent and bot.humanoid.Health > 0 then
			table.insert(targets, { model = bot.model, root = bot.root })
		end
	end
	return targets
end

function Bots.init()
	BotPlate.init()
	if BotSettings.FILL_TO <= 0 or (BotSettings.STUDIO_ONLY and not RunService:IsStudio()) then
		return
	end
	task.spawn(function()
		task.wait(3) -- let the griddles fill first
		folder = Instance.new("Folder")
		folder.Name = "Bots"
		folder.Parent = workspace
		while true do
			task.wait(if adjust() then 5 else 1)
		end
	end)
end

return Bots
