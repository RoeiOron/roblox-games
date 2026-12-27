--!strict
-- Hits between players who both agreed to fight.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local RC = Config.Ragdoll

local RagdollState = require(script.Parent.RagdollState)
local PunchStats = require(script.Parent.PunchStats)
local BodyControl = require(script.Parent.BodyControl)
local FallAndGetUp = require(script.Parent.FallAndGetUp)

local PlayerHits = {}

-- the bat on another PLAYER (Config.Ragdoll.BatPvP): they go limp, fly a bit, see who did it
PlayerHits.batSafe = {} -- [Player] = os.clock() until they can be hit again
function PlayerHits.batPlayer(
	attacker: Player,
	victim: Player,
	char: Model,
	part: BasePart,
	dir: Vector3,
	push: number?,
	up: number?,
	icon: string?
): boolean
	local P = RC.BatPvP
	local hum = char:FindFirstChildOfClass("Humanoid")
	if
		not (hum and hum.Health > 0)
		or BodyControl.isRagdolled(char)
		or os.clock() < (PlayerHits.batSafe[victim] or 0)
	then
		return false
	end
	PlayerHits.batSafe[victim] = os.clock() + P.Safe
	victim:SetAttribute("PvPHitAt", os.clock())
	local hitPos = part.Position - dir * 0.4
	RagdollState.fxRemote:FireAllClients("Hit", hitPos, dir, attacker.UserId, true)
	RagdollState.fxRemote:FireAllClients("Dizzy", char)
	FallAndGetUp.Ragdoll(char, dir * (push or P.Push) + Vector3.new(0, up or P.Up, 0), part, hitPos)
	BodyControl.say(victim, (icon or "🏏") .. " " .. attacker.DisplayName .. " bonked you!")
	local s = PunchStats.statsOf(attacker)
	s.pvp = (s.pvp or 0) + 1
	if s.pvp == 1 then
		PunchStats.logEvent(attacker, "PvP_FirstBatHit")
	end
	PunchStats.logEvent(victim, "PvP_GotBatted")
	return true
end
-- (WeaponService) any weapon on another player: the same rules as the bat (6 s safe after a hit)
function PlayerHits.PvPHit(
	attacker: Player,
	victim: Player,
	part: BasePart,
	dir: Vector3,
	push: number,
	up: number,
	icon: string?
): boolean
	local char = victim.Character
	if not (RC.BatPvP and RC.BatPvP.On) or victim == attacker or not char or not part:IsDescendantOf(char) then
		return false
	end
	return PlayerHits.batPlayer(attacker, victim, char, part, dir, push, up, icon)
end

return PlayerHits
