--!strict
-- Syrup traps: a sticky puddle on your own plate that freezes the first thief who steps in it.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local GearSettings = require(Shared.settings.Gear)
local PlateSettings = require(Shared.settings.Plates)
local Characters = require(Shared.logic.Characters)

local Server = script.Parent.Parent
local PlayerData = require(Server.data.PlayerData)
local GearTools = require(Server.gear.GearTools)
local Knockdown = require(Server.gear.Knockdown)
local Plates = require(Server.plates.Plates)

local Remotes = ReplicatedStorage.Remotes
local Notify = Remotes.Notify :: RemoteEvent
local Sfx = Remotes.Sfx :: RemoteEvent

local SyrupTraps = {}

local STUCK_COLOR = Color3.fromRGB(200, 130, 40)
local traps: { [Player]: { BasePart } } = {} -- oldest first

local function trapsOf(player: Player): { BasePart }
	local list = traps[player] or {}
	traps[player] = list
	return list
end

local function buildPuddle(position: Vector3, gear: GearSettings.GearDef): BasePart
	local trap = Instance.new("Part")
	trap.Name = "SyrupTrap"
	trap.Shape = Enum.PartType.Cylinder
	trap.Size = Vector3.new(0.3, 7, 7)
	trap.Color = gear.color
	trap.Material = Enum.Material.Neon
	trap.Transparency = 0.25
	trap.Anchored = true
	trap.CanCollide = false
	trap.CanQuery = false
	trap.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	trap.Parent = workspace
	return trap
end

local function arm(trap: BasePart, player: Player, list: { BasePart })
	local armed = true
	trap.Touched:Connect(function(hit: BasePart)
		local character = hit.Parent :: Model?
		local victim = character and Players:GetPlayerFromCharacter(character)
		if not armed or not character or not victim or victim == player then
			return
		end
		if Knockdown.isDown(character) or Knockdown.isProtected(character) then
			return
		end
		armed = false
		Knockdown.freeze(character, GearSettings.TRAP_FREEZE_TIME, STUCK_COLOR)
		Notify:FireClient(
			victim,
			("🍯 Stuck in %s's syrup trap for %ds!"):format(player.DisplayName, GearSettings.TRAP_FREEZE_TIME),
			"bad"
		)
		Notify:FireClient(player, ("🍯 %s stepped in your trap!"):format(victim.DisplayName), "good")
		Sfx:FireAllClients("trap", victim)
		local index = table.find(list, trap)
		if index then
			table.remove(list, index)
		end
		task.delay(0.5, function()
			trap:Destroy()
		end)
	end)
end

local function useOne(player: Player)
	local profile = PlayerData.getProfile(player)
	if not profile then
		return
	end
	profile.Traps = math.max(0, profile.Traps - 1)
	PlayerData.sync(player)
	if profile.Traps == 0 then
		Notify:FireClient(player, "That was your last Syrup Trap - get more in the Robux shop", "info")
		GearTools.refresh(player)
	else
		GearTools.showTrapCount(player)
	end
end

-- Returns false if it can't be placed here; then the trap is not used up.
function SyrupTraps.place(player: Player, gear: GearSettings.GearDef): boolean
	local root = Characters.livingRoot(player)
	local plate = Plates.plateOf[player]
	if not root then
		return false
	end
	if
		not plate
		or (plate.Position - root.Position).Magnitude > PlateSettings.RADIUS + GearSettings.TRAP_RANGE_FROM_PLATE
	then
		Notify:FireClient(player, "Traps only work on YOUR plate - stand on it first", "bad")
		return false
	end
	local list = trapsOf(player)
	while #list >= GearSettings.TRAP_MAX do
		(table.remove(list, 1) :: BasePart):Destroy()
	end
	local trap = buildPuddle(Vector3.new(root.Position.X, plate.Position.Y + 0.7, root.Position.Z), gear)
	table.insert(list, trap)
	Debris:AddItem(trap, GearSettings.TRAP_LIFETIME)
	arm(trap, player, list)
	Sfx:FireClient(player, "buy")
	useOne(player)
	return true
end

-- Destroys other players' traps around a point. Returns how many.
function SyrupTraps.smash(attacker: Player, center: Vector3, range: number): number
	local smashed = 0
	for owner, list in pairs(traps) do
		for i = #list, 1, -1 do
			local trap = list[i]
			if owner ~= attacker and trap.Parent and (trap.Position - center).Magnitude <= range then
				trap:Destroy()
				table.remove(list, i)
				smashed += 1
			end
		end
	end
	return smashed
end

function SyrupTraps.init()
	Players.PlayerRemoving:Connect(function(player)
		for _, trap in ipairs(traps[player] or {}) do
			trap:Destroy()
		end
		traps[player] = nil
	end)
end

return SyrupTraps
