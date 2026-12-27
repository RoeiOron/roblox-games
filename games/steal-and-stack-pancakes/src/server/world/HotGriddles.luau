--!strict
-- Standing on a griddle fills a heat bar. When it is full you burn: everything falls and you are knocked over.
-- It turns collecting into a choice: grab one more, or get off in time.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local GriddleSettings = require(Shared.settings.Griddles)
local PancakeSettings = require(Shared.settings.Pancakes)
local Characters = require(Shared.logic.Characters)

local Server = script.Parent.Parent
local PlayerData = require(Server.data.PlayerData)
local Knockdown = require(Server.gear.Knockdown)
local CarriedStack = require(Server.pancakes.CarriedStack)
local LoosePancakes = require(Server.pancakes.LoosePancakes)

local Remotes = ReplicatedStorage.Remotes
local Notify = Remotes.Notify :: RemoteEvent
local Sfx = Remotes.Sfx :: RemoteEvent

local HotGriddles = {}
local heat: { [Player]: number } = {}

local HIP_HEIGHT = 3

-- The stage of the griddle under a player. Being in the air above it counts too, so jumping doesn't cool you.
local function griddleUnder(root: BasePart): number?
	for i, tier in ipairs(PancakeSettings.Tiers) do
		local zone = workspace.Zones:FindFirstChild("Zone" .. i)
		if zone then
			local dx = root.Position.X - (zone:GetAttribute("CenterX") :: number)
			local dz = root.Position.Z - (zone:GetAttribute("CenterZ") :: number)
			local feet = root.Position.Y - HIP_HEIGHT - (zone:GetAttribute("SpawnY") :: number)
			if dx * dx + dz * dz <= tier.radius * tier.radius and feet > -2 and feet < 16 then
				return i
			end
		end
	end
	return nil
end

local function randomDir(): Vector3
	local a = math.random() * math.pi * 2
	return Vector3.new(math.cos(a), 0, math.sin(a))
end

local function burn(player: Player, character: Model, root: BasePart)
	local session = PlayerData.getSession(player)
	if not session then
		return
	end
	local n = #session.Stack
	if n > 0 then
		LoosePancakes.dropFromStack(player, n, GriddleSettings.HOT_LOCKOUT)
	end
	Knockdown.knockOver(character, GriddleSettings.HOT_STUN, root.Position - randomDir() * 2)
	Notify:FireClient(player, ("🔥 TOO HOT! You burned and dropped %d pancakes"):format(n), "bad")
	Sfx:FireAllClients("burn", player)
end

local function setHeat(player: Player, value: number)
	heat[player] = math.max(0, value)
	player:SetAttribute("Heat", math.clamp(value / GriddleSettings.HOT_TIME, 0, 1))
end

local function heatTick(player: Player)
	local character = player.Character
	local root = Characters.livingRoot(player)
	if not character or not root then
		return
	end
	local current = heat[player] or 0
	local cooled = CarriedStack.coolRequests[player]
	if cooled then
		CarriedStack.coolRequests[player] = nil
		current = math.max(0, current - cooled * GriddleSettings.HOT_TIME)
		setHeat(player, current)
	end

	local tier = griddleUnder(root)
	local isOn = tier ~= nil
	if isOn ~= (CarriedStack.onGriddle[player] == true) then
		CarriedStack.onGriddle[player] = isOn
		CarriedStack.refresh(player) -- no jumping on griddles
	end

	if tier and tier >= GriddleSettings.HOT_FROM_TIER then
		current += GriddleSettings.HOT_TICK
		if current >= GriddleSettings.HOT_TIME then
			setHeat(player, 0)
			burn(player, character, root)
		else
			setHeat(player, current)
		end
	elseif current > 0 then
		setHeat(player, current - GriddleSettings.HOT_TICK * GriddleSettings.HOT_COOL_RATE)
	end
end

function HotGriddles.init()
	task.spawn(function()
		while true do
			task.wait(GriddleSettings.HOT_TICK)
			for _, player in ipairs(Players:GetPlayers()) do
				heatTick(player)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		heat[player] = nil
		CarriedStack.onGriddle[player] = nil
	end)
end

return HotGriddles
