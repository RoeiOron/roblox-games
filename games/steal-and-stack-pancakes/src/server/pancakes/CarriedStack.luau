--!strict
-- What a player carries, and how it changes their speed and jump.
-- Two lists: Stack (griddle pancakes, sold for coins) and Carry (bought or stolen, placed on the plate).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CarryingSettings = require(Shared.settings.Carrying)
local GriddleSettings = require(Shared.settings.Griddles)
local MovementSettings = require(Shared.settings.Movement)
local MovementMath = require(Shared.logic.MovementMath)
local PancakeKinds = require(Shared.logic.PancakeKinds)

local Server = script.Parent.Parent
local PlayerData = require(Server.data.PlayerData)
local Knockdown = require(Server.gear.Knockdown)
local Discoveries = require(Server.index.Discoveries)
local Quests = require(Server.quests.Quests)

local Remotes = ReplicatedStorage.Remotes
local Notify = Remotes.Notify :: RemoteEvent
local Sfx = Remotes.Sfx :: RemoteEvent

local CarriedStack = {}

CarriedStack.onGriddle = {} :: { [Player]: boolean } -- kept up to date by HotGriddles
CarriedStack.coolRequests = {} :: { [Player]: number } -- part of the heat bar to remove, read by HotGriddles

local function applyMovement(player: Player, session: PlayerData.Session, rebirths: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid then
		return
	end
	local frozen = Knockdown.isFrozen(character)
	local canJump = not frozen and not CarriedStack.onGriddle[player]
	humanoid.UseJumpPower = true
	humanoid.JumpPower = if canJump then MovementMath.jumpPower(#session.Stack, rebirths) else 0
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, canJump)
	humanoid.WalkSpeed = if frozen then 0 else MovementMath.walkSpeed(#session.Stack, #session.Carry, session.Stolen)
end

-- Call after every change to what a player carries.
function CarriedStack.refresh(player: Player)
	local session = PlayerData.getSession(player)
	local profile = PlayerData.getProfile(player)
	if not session or not profile then
		return
	end
	session.Stolen = math.clamp(session.Stolen, 0, #session.Carry)
	applyMovement(player, session, profile.Rebirths)
	player:SetAttribute("Weight", MovementMath.weight(#session.Stack, #session.Carry, session.Stolen))
	player:SetAttribute("Stolen", session.Stolen)
	PlayerData.syncStack(player)
end

local function reportDiscovery(player: Player, message: string, reward: number)
	Notify:FireClient(player, message:format(reward), "event")
	Sfx:FireClient(player, "discover")
	Quests.progress(player, "discover", 1)
end

-- A griddle pancake goes on the stack. Returns false if the stack is full.
function CarriedStack.give(player: Player, kind: string): boolean
	local session = PlayerData.getSession(player)
	if not session or #session.Stack >= CarryingSettings.MAX_STACK then
		return false
	end
	table.insert(session.Stack, kind)
	local tier, code = PancakeKinds.parse(kind)
	if code == "F" then
		CarriedStack.coolRequests[player] = (CarriedStack.coolRequests[player] or 0) + GriddleSettings.FROZEN_COOL
	end
	local reward = Discoveries.record(player, kind)
	if reward > 0 then
		PlayerData.sync(player)
		reportDiscovery(player, "NEW: " .. PancakeKinds.name(kind) .. " pancake discovered!  +%d coins", reward)
	end
	if tier >= 3 then
		Quests.progress(player, "high", 1)
	end
	if code and not PancakeKinds.isLegendary(kind) then
		Quests.progress(player, "mutant", 1)
	end
	return true
end

-- A bought or stolen pancake goes on top. Returns false if there is no room.
function CarriedStack.giveCarry(player: Player, kind: string, stolen: boolean?): boolean
	local session = PlayerData.getSession(player)
	if not session or #session.Carry >= CarryingSettings.MAX_ITEMS then
		return false
	end
	table.insert(session.Carry, kind)
	if stolen then
		session.Stolen += 1
	end
	local reward = Discoveries.record(player, kind)
	if reward > 0 then
		reportDiscovery(player, "NEW: " .. PancakeKinds.name(kind) .. " discovered!  +%d coins", reward)
	end
	local _, code = PancakeKinds.parse(kind)
	if code and not PancakeKinds.isLegendary(kind) then
		Quests.progress(player, "mutant", 1)
	end
	PlayerData.sync(player)
	return true
end

function CarriedStack.init()
	-- A freeze ended: players get their real speed back from what they carry, bots get a fixed one.
	Knockdown.thawed:Connect(function(character: Model)
		local player = Players:GetPlayerFromCharacter(character)
		if player then
			CarriedStack.refresh(player)
			return
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.WalkSpeed = 15
			humanoid.JumpPower = MovementSettings.BASE_JUMP
		end
	end)
end

return CarriedStack
