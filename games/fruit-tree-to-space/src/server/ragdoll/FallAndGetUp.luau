--!strict
-- Going limp and getting up again.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local RC = Config.Ragdoll
local A = RC.Anims

local RagdollState = require(script.Parent.RagdollState)
local Health = require(script.Parent.Health)
local BodyControl = require(script.Parent.BodyControl)

local FallAndGetUp: any = {}

-- stop a get-up that's playing (knocked over again)
function FallAndGetUp.cancelGetUp(model: Model)
	if model:GetAttribute("GettingUp") then
		model:SetAttribute("GettingUp", nil)
		model:SetAttribute("GetUpId", (model:GetAttribute("GetUpId") or 0) + 1)
		local root = BodyControl.rootOf(model)
		if root and not Players:GetPlayerFromCharacter(model) then
			root.Anchored = false
		end
	end
end

-- knock a body over. Already down: re-push it (players: their client pushes)
function FallAndGetUp.Ragdoll(model: Model, impulse: Vector3?, hitPart: BasePart?, hitPos: Vector3?): boolean
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = BodyControl.rootOf(model)
	if not (hum and root) or hum.Health <= 0 or not model:IsDescendantOf(workspace) then
		return false
	end
	local owner = Players:GetPlayerFromCharacter(model)
	local st = RagdollState.active[model]
	-- a Tree Thief shrugs off hits until its poise breaks (BullyService decides); a K.O. always goes
	-- through
	if not st and model:GetAttribute("Boss") and not model:GetAttribute("KO") then
		local resist = RagdollState.api.BossResist
		if resist and resist(model, impulse) then
			return false
		end
	end
	if st then
		st.restAt = nil
		if impulse then
			if owner then
				RagdollState.remote:FireClient(owner, "State", true, impulse, hitPart and hitPart.Name)
			elseif not st.grabbedBy then
				BodyControl.shove(model, impulse, hitPart, hitPos)
			end
		end
		return true
	end
	FallAndGetUp.cancelGetUp(model)
	BodyControl.Prepare(model)
	st = { start = os.clock(), owner = owner, saved = {}, props = {}, fric = {}, restAt = nil, grabbedBy = nil }
	RagdollState.active[model] = st
	if not owner then
		BodyControl.stopTracks(model)
	end
	BodyControl.loosen(model, st)
	model:SetAttribute("Ragdolled", true)
	if owner then
		BodyControl.setOwner(model, owner)
		RagdollState.remote:FireClient(owner, "State", true, impulse or Vector3.zero, hitPart and hitPart.Name)
	else
		if model:GetAttribute("IsDummy") then
			Health.emit("Down", model)
		end
		hum:ChangeState(Enum.HumanoidStateType.Physics)
		BodyControl.setOwner(model, nil)
		if impulse then
			BodyControl.shove(model, impulse, hitPart, hitPos)
			if impulse.Magnitude > 20 then
				BodyControl.sfx(model, RC.Sfx.Grunt, 0.55, model:FindFirstChild("Head") :: BasePart?)
			end
		end
	end
	return true
end

FallAndGetUp.rayParams = RaycastParams.new()
FallAndGetUp.rayParams.FilterType = Enum.RaycastFilterType.Exclude
FallAndGetUp.rayParams.RespectCanCollide = true

function FallAndGetUp.ignoreList(): { Instance }
	local list: { Instance } = { RagdollState.dummyFolder }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	return list
end

-- where to stand the root so the get-up animation's first (lying) frame matches the body
local function getUpPose(root: BasePart, hum: Humanoid, lower: BasePart): (string, CFrame)
	local faceUp = lower.CFrame.LookVector.Y > 0
	local spine = lower.CFrame.UpVector -- hips -> head
	local flat = Vector3.new(spine.X, 0, spine.Z)
	if flat.Magnitude < 0.2 then
		flat = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	end
	if flat.Magnitude < 0.05 then
		flat = Vector3.new(0, 0, -1)
	end
	flat = flat.Unit
	local key = faceUp and "GetUpBack" or "GetUpFront"
	local a = A[key]
	local look = faceUp and -flat or flat -- face up: the head lies behind the root; face down: in front
	local rot = CFrame.lookAt(Vector3.zero, look)
	FallAndGetUp.rayParams.FilterDescendantsInstances = FallAndGetUp.ignoreList()
	local hit = workspace:Raycast(lower.Position + Vector3.new(0, 2, 0), Vector3.new(0, -12, 0), FallAndGetUp.rayParams)
	local gy = hit and hit.Position.Y or (lower.Position.Y - 0.6)
	local rootY = gy + hum.HipHeight + root.Size.Y / 2
	local off = rot:VectorToWorldSpace(Vector3.new(a.Hips.X, 0, a.Hips.Z))
	local at = Vector3.new(lower.Position.X, rootY, lower.Position.Z) - off
	return key, CFrame.lookAt(at, at + look)
end

function FallAndGetUp.getUp(model: Model)
	local st = RagdollState.active[model]
	if not st or model:GetAttribute("Dead") then
		return -- (the dead stay down until the reset)
	end
	if st.grabbedBy then
		FallAndGetUp.releaseGrab(st.grabbedBy, false)
	end
	RagdollState.active[model] = nil
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = BodyControl.rootOf(model)
	local lower = (model:FindFirstChild("LowerTorso") or BodyControl.torsoOf(model)) :: BasePart?
	local key, cf
	if hum and root and lower then
		key, cf = getUpPose(root, hum, lower)
	end
	if st.owner then
		BodyControl.tighten(model, st)
		model:SetAttribute("Ragdolled", nil)
		BodyControl.setOwner(model, st.owner)
		RagdollState.remote:FireClient(st.owner, "State", false, nil, nil, key == "GetUpBack")
		return
	end
	if not (hum and root and key and cf) then
		BodyControl.tighten(model, st)
		model:SetAttribute("Ragdolled", nil)
		return
	end
	-- a dummy: stand the root where the anim's lying pose matches the body, then play the get-up
	local a = A[key]
	local id = (model:GetAttribute("GetUpId") or 0) + 1
	model:SetAttribute("GetUpId", id)
	model:SetAttribute("GettingUp", true)
	root.Anchored = true
	root.CFrame = cf
	local tr = BodyControl.track(model, key)
	if tr then
		tr:Play(0, 1, a.Speed)
		tr.TimePosition = a.From
	end
	BodyControl.tighten(model, st)
	model:SetAttribute("Ragdolled", nil)
	task.delay((a.To - a.From) / a.Speed, function()
		if not model.Parent or model:GetAttribute("GetUpId") ~= id or RagdollState.active[model] then
			return
		end
		-- the clip ends with the hips a bit off the root: move the root there so nothing jumps
		root.CFrame = root.CFrame * CFrame.new(0, 0, a.EndZ or 0)
		if tr then
			tr:Stop(0.05)
		end
		root.Anchored = false
		hum:ChangeState(Enum.HumanoidStateType.Running)
		model:SetAttribute("GettingUp", nil)
		BodyControl.setOwner(model, nil)
		local idle = RagdollState.idleTracks[model]
		if idle then
			idle:Play(0.3)
		end
		-- back on its feet: it holds the spot that hurts most
		local sore = model:GetAttribute("IsDummy") and Health.worstLimb(model)
		if sore then
			RagdollState.fxRemote:FireAllClients("Hurt", model, sore, true)
		end
		if model:GetAttribute("IsDummy") then
			Health.emit("Up", model)
		end
	end)
end
FallAndGetUp.GetUp = FallAndGetUp.getUp

return FallAndGetUp
