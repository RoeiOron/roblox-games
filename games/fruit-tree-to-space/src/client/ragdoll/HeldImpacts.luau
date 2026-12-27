--!strict
-- Hitting things with what you hold.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local RC = Config.Ragdoll
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local remote = remotes:WaitForChild("Ragdoll") :: RemoteEvent

local RagdollState = require(script.Parent.RagdollState)

local HeldImpacts = {}

-- My computer runs the body I hold (and for a few seconds after I let go), so I see its crashes first
--   SLAM: a limb going >= MinSpeed that suddenly loses >= MinDelta studs/s (and at least 40% of its speed)
--   SWAT: the body I hold, swung fast, touches another dummy
-- The server checks it was mine and does the damage (RagdollService "Slam" / "Swat").
local IM = RC.Impact
local watched: { [Model]: { untilT: number, v: { [BasePart]: Vector3 }, lastSlam: number, swatted: { [Model]: number } } } =
	{}
local lastHeld: Model? = nil
local function watchBody(d: Model, secs: number)
	local w = watched[d]
	if not w then
		w = { untilT = 0, v = {}, lastSlam = 0, swatted = {} }
		watched[d] = w
	end
	w.untilT = math.max(w.untilT, os.clock() + secs)
end
local swatParams = OverlapParams.new()
swatParams.FilterType = Enum.RaycastFilterType.Include
RunService.Heartbeat:Connect(function()
	if not IM then
		return
	end
	local now = os.clock()
	local cur = RagdollState.holding and RagdollState.holding.dummy
	if cur and cur.Parent then
		watchBody(cur, IM.Watch)
		lastHeld = cur
	elseif lastHeld then
		watchBody(lastHeld, IM.Watch)
		lastHeld = nil
	end
	for d, w in watched do
		if not d.Parent or now > w.untilT then
			watched[d] = nil
			continue
		end
		local bestDv, bestPart = 0, nil
		for _, p in RagdollState.bodyParts(d) do
			local v = p.AssemblyLinearVelocity
			local prev = w.v[p]
			w.v[p] = v
			if prev then
				local sp = prev.Magnitude
				if sp >= IM.MinSpeed and v.Magnitude < sp * 0.6 then
					local dv = (prev - v).Magnitude
					if dv > bestDv then
						bestDv, bestPart = dv, p
					end
				end
			end
		end
		if bestPart and bestDv >= IM.MinDelta and now - w.lastSlam >= IM.Cooldown then
			w.lastSlam = now
			remote:FireServer("Slam", d, bestPart.Name, math.min(bestDv, 250))
		end
		-- swung into another dummy
		if cur == d then
			local t = RagdollState.torsoOf(d)
			local folder = workspace:FindFirstChild("RagdollDummies")
			if t and folder and t.AssemblyLinearVelocity.Magnitude >= IM.SwatSpeed then
				local others = {}
				for _, o in folder:GetChildren() do
					if o ~= d and o:IsA("Model") and now - (w.swatted[o] or 0) > IM.SwatCooldown then
						table.insert(others, o)
					end
				end
				if #others > 0 then
					swatParams.FilterDescendantsInstances = others
					for _, p in workspace:GetPartBoundsInRadius(t.Position, IM.SwatRadius, swatParams) do
						local o = p.Parent
						if o and o:IsA("Accessory") then
							o = o.Parent
						end
						if o and o:IsA("Model") and o.Parent == folder and o ~= d then
							w.swatted[o] = now
							remote:FireServer("Swat", d, o, t.AssemblyLinearVelocity)
							break
						end
					end
				end
			end
		end
	end
end)

return HeldImpacts
