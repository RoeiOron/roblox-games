--!strict
-- Who may hit whom, and what a punch does.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local RC = Config.Ragdoll
local A = RC.Anims

local RagdollState = require(script.Parent.RagdollState)
local Health = require(script.Parent.Health)
local PunchStats = require(script.Parent.PunchStats)
local BodyControl = require(script.Parent.BodyControl)
local FallAndGetUp = require(script.Parent.FallAndGetUp)

local Punching = {}

-- ✔who may hit whom
local function pvpOn(player: Player?): boolean
	return player ~= nil and player:GetAttribute("PvP") == true
end

-- everything `attacker` may hit, with a position: { {model, player?, pos} }
local function targetsFor(attacker: Player): { any }
	local list = {}
	for _, d in RagdollState.dummies do
		local t = d.Parent and BodyControl.torsoOf(d)
		if t then
			table.insert(list, { model = d, player = nil, pos = t.Position })
		end
	end
	if pvpOn(attacker) then
		for _, other in Players:GetPlayers() do
			if other ~= attacker and pvpOn(other) and other.Character then
				local t = BodyControl.torsoOf(other.Character)
				if t then
					table.insert(list, { model = other.Character, player = other, pos = t.Position })
				end
			end
		end
	end
	return list
end

local function addStun(model: Model, amount: number): number
	local now = os.clock()
	local s = RagdollState.stun[model]
	local v = 0
	if s then
		v = math.max(0, s.v - (now - s.t) * RC.Fist.StunDecay)
	end
	v += amount
	RagdollState.stun[model] = { v = v, t = now }
	return v
end

-- a hit that doesn't knock them down: a flinch + a step back
function Punching.flinch(model: Model, dir: Vector3)
	local victim = Players:GetPlayerFromCharacter(model)
	if victim then
		RagdollState.remote:FireClient(victim, "Flinch", dir)
		return
	end
	if model:GetAttribute("GettingUp") then
		return
	end
	local root = BodyControl.rootOf(model)
	local hum = model:FindFirstChildOfClass("Humanoid")
	BodyControl.playSlice(model, "Flinch", A.Flinch.From, A.Flinch.To, A.Flinch.Speed, 0.25)
	if root and hum then
		hum:MoveTo(root.Position)
		root.AssemblyLinearVelocity = dir * RC.Fist.FlinchPush + Vector3.new(0, 3, 0)
	end
	model:SetAttribute("NextMove", os.clock() + 1.5)
end

-- the attacker's Fists landed on `target` (their client saw the fist touch it)
function Punching.punchHit(player: Player, target: any, partName: any)
	local char = player.Character
	local root = char and BodyControl.rootOf(char)
	if not root or BodyControl.isRagdolled(char) or RagdollState.grabs[player] then
		return
	end
	if typeof(target) ~= "Instance" or not target:IsA("Model") or target == char then
		return
	end
	local isDummy = target.Parent == RagdollState.dummyFolder
	local victim = Players:GetPlayerFromCharacter(target)
	if not isDummy and not (victim and pvpOn(player) and pvpOn(victim)) then
		return
	end
	local part = typeof(partName) == "string" and target:FindFirstChild(partName) or nil
	if not (part and part:IsA("BasePart")) or part.Name == "HumanoidRootPart" then
		part = BodyControl.torsoOf(target)
	end
	if not part then
		return
	end
	if (part.Position - root.Position).Magnitude > RC.Fist.Reach + RC.Fist.Range + 3 then
		return
	end
	local to = part.Position - root.Position
	local dir = Vector3.new(to.X, 0, to.Z)
	dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
	local hitPos = part.Position - dir * 0.4
	if isDummy then
		local st = PunchStats.statsOf(player)
		st.punches += 1
		if st.punches == 1 then
			PunchStats.logEvent(player, "PunchTest_FirstPunch")
		end
	end
	if victim then
		victim:SetAttribute("PvPHitAt", os.clock())
	end
	local downed = BodyControl.isRagdolled(target)
	local s = addStun(target, RC.Fist.Stun)
	-- a punch in the face = down at once
	local faceHit = isDummy and RC.HeadKO and part.Name == "Head" and not downed
	local strong = downed or faceHit or s >= RC.Fist.KnockAt
	if Health.BR then
		Health.bruise(target, part, faceHit and Health.BR.Head or Health.BR.Punch)
	end
	if isDummy and Health.HP then
		Health.damage(target, faceHit and Health.HP.Face or Health.HP.Punch, player)
	end
	RagdollState.fxRemote:FireAllClients("Hit", hitPos, dir, player.UserId, strong)
	if faceHit then
		RagdollState.fxRemote:FireAllClients("Dizzy", target)
	end
	if isDummy then
		Health.emit(
			"Hit",
			target,
			player,
			{ part = part.Name, limb = Health.LIMB[part.Name], strong = strong, face = faceHit, down = downed }
		)
	end
	if strong then
		RagdollState.stun[target] = nil
		if isDummy and not downed then
			PunchStats.statsOf(player).knocks += 1
		end
		local J = dir * RC.Fist.Push + Vector3.new(0, RC.Fist.Up, 0)
		FallAndGetUp.Ragdoll(target, downed and J * 0.6 or J, part, hitPos)
	else
		Punching.flinch(target, dir)
		if isDummy and Health.LIMB[part.Name] then
			RagdollState.fxRemote:FireAllClients("Hurt", target, Health.LIMB[part.Name]) -- it holds where it hurts
		end
	end
end

function Punching.shockwave(byPlayer: Player, pos: Vector3, radius: number)
	local R = radius * RC.Shockwave.RadiusMult
	for _, t in targetsFor(byPlayer) do
		local to = t.pos - pos
		local flat = Vector3.new(to.X, 0, to.Z)
		local d = flat.Magnitude
		if d <= R and math.abs(to.Y) < R + 6 then
			local k = 1 - 0.5 * (d / R)
			local out = d > 0.5 and flat.Unit or Vector3.new(1, 0, 0)
			local impulse = out * RC.Shockwave.Out * k + Vector3.new(0, RC.Shockwave.Up * k, 0)
			if t.player then
				t.player:SetAttribute("PvPHitAt", os.clock())
				FallAndGetUp.Ragdoll(t.model, impulse)
			else
				local st = RagdollState.active[t.model]
				if not (st and st.grabbedBy) then
					FallAndGetUp.Ragdoll(t.model, impulse)
				end
			end
		end
	end
end

return Punching
