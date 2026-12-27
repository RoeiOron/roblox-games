--!strict
-- What happens when the bottle is shaken too long, and the way back to the pads.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local DataService = require(script.Parent.Parent.data.DataService)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local MapService = require(script.Parent.Parent.world.MapService)
local Ragdoll = require(script.Parent.Ragdoll)
local L = Config.Launch
local FX = Config.LaunchFx

local LaunchState = require(script.Parent.LaunchState)
type LaunchResult = LaunchState.LaunchResult

type Runtime = LaunchState.Runtime

local Pads = require(script.Parent.Pads)
local Payout = require(script.Parent.Payout)

local Explosion = {}

-- Explode
function Explosion.explode(player: Player, rt: Runtime, charge: number)
	local profile = DataService.Get(player)
	local root = rt.root
	local character = root and root.Parent
	if not profile or not root or not (character and character:IsA("Model")) then
		Pads.reset(player, rt)
		return
	end
	local wins = Formulas.ExplodeWins(Pads.context(player, profile, rt.worldId))
	local result = Payout.payout(player, "Explode", 1, 0, wins, false)

	local blast = Instance.new("Explosion")
	blast.Position = root.Position
	blast.BlastRadius = FX.ExplosionRadius
	blast.BlastPressure = 0
	blast.DestroyJointRadiusPercent = 0
	blast.ExplosionType = Enum.ExplosionType.NoCraters
	blast.Parent = workspace

	LaunchState.setState(player, rt, "exploded")
	Ragdoll.Apply(character, nil)
	RemoteService.FireAll(
		"LaunchFx",
		{ kind = "Explode", userId = player.UserId, position = root.Position, charge = charge }
	)
	RemoteService.Fire("LaunchResult", player, result)

	local token = rt.token
	task.delay(L.ExplodeRagdollSeconds, function()
		if rt.token ~= token or rt.state ~= "exploded" or not rt.pad then
			return
		end
		Ragdoll.Restore(character)
		if rt.standCFrame then
			Pads.placeCharacter(rt, rt.standCFrame)
		end
		rt.readyAt = os.clock() + L.PadCooldownSeconds
		LaunchState.setState(player, rt, "pad") -- still on the pad, still frozen: try again
	end)
end

-- Flight
function Explosion.returnPlayer(player: Player, rt: Runtime, toPad: boolean)
	if rt.state ~= "landed" then
		return
	end
	local lastPad = rt.lastPad
	Pads.reset(player, rt)
	local _, humanoid, root = LaunchState.liveCharacter(player)
	if not humanoid or not root then
		return
	end
	rt.humanoid, rt.root = humanoid, root
	if toPad and lastPad and lastPad.Parent and not LaunchState.occupant[lastPad] then
		Pads.occupy(player, rt, lastPad, humanoid, root)
		return
	end
	local spawnPart = MapService.GetSpawnPoint(Config.SpawnPoints.LaunchPads)
	if spawnPart then
		local offset = Vector3.new(LaunchState.rng:NextNumber(-L.ReturnSpread, L.ReturnSpread), 0, 0)
		local position = Vector3.new(
			spawnPart.Position.X,
			LaunchState.topOf(spawnPart) + LaunchState.rootOffset(humanoid, root),
			spawnPart.Position.Z
		) + offset
		Pads.placeCharacter(rt, CFrame.lookAt(position, position + LaunchState.LANE_DIRECTION))
	end
end

return Explosion
