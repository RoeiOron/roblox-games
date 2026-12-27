--!strict
-- Using gear. The client sends only the key of what it used; owning it, holding it and the cooldown are checked here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local GearSettings = require(Shared.settings.Gear)
local GearMath = require(Shared.logic.GearMath)

local Server = script.Parent.Parent
local PlayerData = require(Server.data.PlayerData)
local FlyingPancake = require(Server.gear.FlyingPancake)
local GearTools = require(Server.gear.GearTools)
local Knockdown = require(Server.gear.Knockdown)
local PanSwing = require(Server.gear.PanSwing)
local RollingPin = require(Server.gear.RollingPin)
local SyrupTraps = require(Server.gear.SyrupTraps)
local SyrupVortex = require(Server.gear.SyrupVortex)
local PlayerJoin = require(Server.players.PlayerJoin)

local Remotes = ReplicatedStorage.Remotes
local BumpRemote = Remotes.Bump :: RemoteEvent

local Gear = {}

-- What each kind of gear does. Returning false means it could not be used, so there is no cooldown.
local USE: { [string]: (Player, GearSettings.GearDef) -> boolean? } = {
	pan = PanSwing.knock,
	tazer = PanSwing.stun,
	freeze = PanSwing.stun,
	trap = SyrupTraps.place,
	vortex = SyrupVortex.use,
	fly = FlyingPancake.use,
	slam = RollingPin.use,
}

local readyAt: { [Player]: { [string]: number } } = {}

local function isHolding(character: Model, key: string): boolean
	local held = character:FindFirstChildOfClass("Tool")
	return held ~= nil and held:GetAttribute("GearKey") == key
end

local function use(player: Player, key: any)
	local gear = if type(key) == "string" then GearMath.byKey(key) else nil
	local character = player.Character
	local timers = readyAt[player]
	if not gear or not character or not timers or not PlayerData.getSession(player) then
		return
	end
	if not isHolding(character, gear.key) or not GearTools.owns(player, gear.key) or Knockdown.isDown(character) then
		return
	end
	local now = os.clock()
	if (timers[gear.key] or 0) > now then
		return
	end
	timers[gear.key] = now + gear.cooldown
	if USE[gear.kind](player, gear) == false then
		timers[gear.key] = 0
	end
end

local function onPlayer(player: Player)
	readyAt[player] = {}
	local function giveTools()
		task.wait(0.6) -- the backpack is emptied while a character spawns
		GearTools.refresh(player, true)
	end
	player.CharacterAdded:Connect(giveTools)
	if player.Character then
		task.spawn(giveTools)
	end
	for _, gear in ipairs(GearSettings.List) do
		if gear.passId then
			player:GetAttributeChangedSignal("Pass_Gear_" .. gear.key):Connect(function()
				GearTools.refresh(player)
			end)
		end
	end
end

function Gear.init()
	SyrupTraps.init()
	PlayerJoin.onEach(onPlayer)
	Players.PlayerRemoving:Connect(function(player)
		readyAt[player] = nil
	end)
	BumpRemote.OnServerEvent:Connect(use)
end

return Gear
