--!strict
-- Keeps the griddles filled and sets up every character that carries pancakes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local PancakeSettings = require(Shared.settings.Pancakes)

local Server = script.Parent.Parent
local PlayerData = require(Server.data.PlayerData)
local Burning = require(Server.pancakes.Burning)
local CarriedStack = require(Server.pancakes.CarriedStack)
local LoosePancakes = require(Server.pancakes.LoosePancakes)
local Luck = require(Server.pancakes.Luck)
local Pickup = require(Server.pancakes.Pickup)
local PlayerJoin = require(Server.players.PlayerJoin)

local Remotes = ReplicatedStorage.Remotes
local Notify = Remotes.Notify :: RemoteEvent

local Pancakes = {}

local rng = Random.new()
local griddleFolders: { Folder } = {}

local function spawnOnGriddle(i: number): boolean
	local tier = PancakeSettings.Tiers[i]
	local zone = workspace.Zones:FindFirstChild("Zone" .. i)
	if not zone or #griddleFolders[i]:GetChildren() >= tier.maxPancakes then
		return false
	end
	local centerX = zone:GetAttribute("CenterX") :: number
	local centerZ = zone:GetAttribute("CenterZ") :: number
	local y = (zone:GetAttribute("SpawnY") :: number) + PancakeSettings.THICKNESS / 2
	-- The square root spreads pancakes evenly; without it they crowd the middle.
	local r = (tier.radius - 1.8) * math.sqrt(rng:NextNumber())
	local a = rng:NextNumber(0, math.pi * 2)
	local kind = tostring(i) .. (Luck.rollMutation() or "")
	local part = Pickup.create(kind, Vector3.new(centerX + math.cos(a) * r, y, centerZ + math.sin(a) * r))
	part.Parent = griddleFolders[i]
	Burning.schedule(part)
	return true
end

local function fill(i: number)
	while spawnOnGriddle(i) do
	end
end

function Pancakes.fillGriddles()
	for i = 1, #PancakeSettings.Tiers do
		fill(i)
	end
end

local function folder(name: string, parent: Instance): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function onCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if not humanoid then
		return
	end
	task.defer(CarriedStack.refresh, player)
	humanoid.Died:Connect(function()
		local session = PlayerData.getSession(player)
		if session and #session.Stack > 0 then
			local n = #session.Stack
			LoosePancakes.dropFromStack(player, n, 3)
			Notify:FireClient(player, ("You fell! %d pancakes are on the floor."):format(n), "bad")
		end
	end)
end

function Pancakes.init()
	local pancakes = folder("Pancakes", workspace)
	folder("Dropped", pancakes)
	for i, tier in ipairs(PancakeSettings.Tiers) do
		griddleFolders[i] = folder("Zone" .. i, pancakes)
		task.spawn(function()
			fill(i)
			while true do
				task.wait(tier.spawnEvery)
				spawnOnGriddle(i)
			end
		end)
	end

	PlayerJoin.onEach(function(player: Player)
		PlayerData.waitUntilLoaded(player)
		if player.Character then
			onCharacter(player, player.Character)
		end
		player.CharacterAdded:Connect(function(character)
			onCharacter(player, character)
		end)
	end)
end

return Pancakes
