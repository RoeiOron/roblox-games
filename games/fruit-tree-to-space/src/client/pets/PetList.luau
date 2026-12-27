--!strict
-- Which pets every player has out.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)

-- State
type Pet = { [string]: any }
type Group = { sig: string, pets: { Pet }, mode: string, plot: Model? }

local PetWorld = require(script.Parent.PetWorld)
local PetBody = require(script.Parent.PetBody)

local PetList = {}

PetList.byOwner = {} :: { [Player]: Group }

local function fruitColor(owner: Player): Color3
	local tier = math.clamp(owner:GetAttribute("TreeTier") or 1, 1, #Config.Trees)
	return Config.Trees[tier].FruitColor
end

local function newPet(owner: Player, key: string): Pet
	local h = Config.Helpers[key]
	local m, root, rest = PetBody.buildModel(key)
	m.Parent = PetWorld.folder
	local ball = PetBody.plainPart("CarriedFruit", Vector3.one * 1.1, fruitColor(owner), Enum.PartType.Ball)
	ball.Transparency = 1
	ball.CastShadow = false
	ball.Parent = m
	return {
		key = key,
		h = h,
		move = h.Move or "Walk",
		model = m,
		root = root,
		rest = rest,
		ball = ball,
		height = m:GetAttribute("Height") or 3,
		pos = nil,
		vel = Vector3.zero,
		yaw = 0,
		turnRate = 0,
		phase = PetWorld.rng:NextNumber(0, PetWorld.TAU),
		seed = PetWorld.rng:NextNumber(0, 100),
		path = {},
		task = "idle",
		timer = PetWorld.rng:NextNumber(0.3, 1.5),
		carrying = false,
		groundY = nil,
		nextRay = 0,
		onTrunk = false,
		trunkAngle = 0,
		trunkR = nil,
		nextTrunkRay = 0,
		happy = 0,
		faceTarget = nil,
	}
end

function PetList.setCarrying(pet: Pet, on: boolean, owner: Player?)
	pet.carrying = on
	pet.ball.Transparency = on and 0 or 1
	if on and owner then
		pet.ball.Color = fruitColor(owner)
	end
end

function PetList.setMode(g: Group, mode: string)
	g.mode = mode
	for _, pet in g.pets do
		pet.path = {}
		pet.task = "idle"
		pet.timer = PetWorld.rng:NextNumber(0.2, 1)
		pet.onTrunk = false
		PetList.setCarrying(pet, false)
	end
end

local function rebuild(owner: Player, sig: string)
	local g = PetList.byOwner[owner]
	-- reuse helpers that are still equipped (no pop when you equip one more)
	local pool: { [string]: { Pet } } = {}
	if g then
		for _, pet in g.pets do
			pool[pet.key] = pool[pet.key] or {}
			table.insert(pool[pet.key], pet)
		end
	end
	local pets = {}
	for key in string.gmatch(sig, "[^,]+") do
		if Config.Helpers[key] then
			local reuse = pool[key] and table.remove(pool[key])
			table.insert(pets, reuse or newPet(owner, key))
		end
	end
	for _, list in pool do
		for _, pet in list do
			pet.model:Destroy()
		end
	end
	PetList.byOwner[owner] = { sig = sig, pets = pets, mode = g and g.mode or "off", plot = g and g.plot }
end

local function clear(owner: Player)
	local g = PetList.byOwner[owner]
	if g then
		for _, pet in g.pets do
			pet.model:Destroy()
		end
		PetList.byOwner[owner] = nil
	end
end

local function plotOf(player: Player): Model?
	local plots = workspace:FindFirstChild("SkyTreePlots")
	if not plots then
		return nil
	end
	for _, p in plots:GetChildren() do
		if p:GetAttribute("OwnerId") == player.UserId then
			return p
		end
	end
	return nil
end

-- twice a second: who has which helpers, which plot is theirs
task.spawn(function()
	while true do
		PetWorld.refreshRayFilter()
		for _, player in Players:GetPlayers() do
			local sig = player:GetAttribute("EquippedHelpers") or ""
			local g = PetList.byOwner[player]
			if not g or g.sig ~= sig then
				rebuild(player, sig)
			end
			PetList.byOwner[player].plot = plotOf(player)
		end
		for player in PetList.byOwner do
			if not player.Parent then
				clear(player)
			end
		end
		task.wait(0.5)
	end
end)
Players.PlayerRemoving:Connect(clear)

return PetList
