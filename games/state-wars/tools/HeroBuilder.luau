--!strict
local Players = game:GetService("Players")
local HeroBuilder = {}
-- Builds a Roblox avatar from a HumanoidDescription, poses it, attaches accessories and freezes it
-- into a static, joint-free statue (for the lobby podium, cards and ViewportFrame portraits).
function HeroBuilder.build(desc: HumanoidDescription, name: string, pose: { [string]: CFrame }?): Model
	local m = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	m.Name = name
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart
	local placed = { [root] = true }
	local joints = {}
	for _, j in m:GetDescendants() do
		if j:IsA("AnimationConstraint") or j:IsA("Motor6D") then
			table.insert(joints, j)
		end
	end
	local changed = true
	while changed do
		changed = false
		for _, j in joints do
			local a0, a1, p0, p1, c0, c1
			if j:IsA("Motor6D") then
				p0, p1, c0, c1 = j.Part0, j.Part1, j.C0, j.C1
			else
				a0, a1 = j.Attachment0, j.Attachment1
				if a0 and a1 then
					p0, p1, c0, c1 = a0.Parent, a1.Parent, a0.CFrame, a1.CFrame
				end
			end
			if p0 and p1 and placed[p0] and not placed[p1] then
				local extra = (pose and pose[j.Name]) or CFrame.identity
				p1.CFrame = p0.CFrame * c0 * extra * c1:Inverse()
				placed[p1] = true
				changed = true
			end
		end
	end
	for _, a in m:GetChildren() do
		if a:IsA("Accessory") then
			local h = a:FindFirstChild("Handle") :: BasePart?
			local att = h and h:FindFirstChildWhichIsA("Attachment")
			if h and att then
				for _, p in m:GetDescendants() do
					if p:IsA("Attachment") and p.Name == att.Name and p.Parent ~= h and p.Parent.Parent == m then
						h.CFrame = p.WorldCFrame * att.CFrame:Inverse()
						break
					end
				end
			end
		end
	end
	for _, d in m:GetDescendants() do
		if
			d:IsA("JointInstance")
			or d:IsA("Constraint")
			or d:IsA("NoCollisionConstraint")
			or d:IsA("WeldConstraint")
			or d:IsA("Attachment")
			or d:IsA("LuaSourceContainer")
		then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	return m
end
return HeroBuilder
