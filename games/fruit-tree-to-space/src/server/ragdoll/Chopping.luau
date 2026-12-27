--!strict
-- What happens to a dummy's limb when it is hit with an axe.

local RagdollState = require(script.Parent.RagdollState)
local Health = require(script.Parent.Health)

local Chopping = {}

-- (Stage 4, the axe) a dummy's arm or leg pops off with a cartoon poof and grows back `regrow` s later.
-- The limb is only HIDDEN on the body (the joints stay); a loose copy flies off.
local LIMB_PARTS = {
	Head = { "Head" },
	LArm = { "LeftUpperArm", "LeftLowerArm", "LeftHand" },
	RArm = { "RightUpperArm", "RightLowerArm", "RightHand" },
	LLeg = { "LeftUpperLeg", "LeftLowerLeg", "LeftFoot" },
	RLeg = { "RightUpperLeg", "RightLowerLeg", "RightFoot" },
}
function Chopping.LimbOf(partName: string): string?
	return Health.LIMB[partName]
end
function Chopping.Chop(model: Model, limb: string, dir: Vector3, regrow: number?, killer: Player?): boolean
	local names = LIMB_PARTS[limb]
	if not names or model.Parent ~= RagdollState.dummyFolder or model:GetAttribute("Chopped_" .. limb) then
		return false
	end
	model:SetAttribute("Chopped_" .. limb, true)
	local loose = Instance.new("Model")
	loose.Name = "ChoppedLimb"
	local first: BasePart? = nil
	local hidden = {}
	for _, n in names do
		local p = model:FindFirstChild(n)
		if p and p:IsA("BasePart") then
			local c = p:Clone()
			for _, x in c:GetChildren() do
				if not (x:IsA("SpecialMesh") or x:IsA("SurfaceAppearance")) then
					x:Destroy()
				end
			end
			c.Anchored = false
			c.CanCollide = true
			c.CanQuery = false
			c.CanTouch = false
			c.Massless = false
			c.CollisionGroup = "Default"
			c.Parent = loose
			if first then
				local w = Instance.new("WeldConstraint")
				w.Part0 = first
				w.Part1 = c
				w.Parent = c
			else
				first = c
			end
			table.insert(hidden, { p, p.Transparency })
			p.Transparency = 1
		end
	end
	if not first then
		return false
	end
	loose.Parent = workspace
	local f = first :: BasePart
	f.AssemblyLinearVelocity = dir * 22 + Vector3.new(0, 28, 0)
	f.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 18
	RagdollState.fxRemote:FireAllClients("Poof", f.Position, false)
	game:GetService("Debris"):AddItem(loose, 8)
	if limb == "Head" then
		local head = model:FindFirstChild("Head")
		local face = head and head:FindFirstChild("BrainFace")
		if face and face:IsA("SurfaceGui") then
			face.Enabled = false
		end
	end
	Health.emit("Chopped", model, killer, { limb = limb })
	if limb == "Head" then
		Health.die(model, killer) -- no head, no dummy (until the reset)
	end
	task.delay(regrow or 0, function()
		if regrow and model.Parent then
			for _, h in hidden do
				if h[1].Parent then
					h[1].Transparency = h[2]
				end
			end
			model:SetAttribute("Chopped_" .. limb, nil)
			local at = model:FindFirstChild(names[1]) :: BasePart?
			if at then
				RagdollState.fxRemote:FireAllClients("Poof", at.Position, true) -- it grows back
			end
		end
	end)
	return true
end

return Chopping
