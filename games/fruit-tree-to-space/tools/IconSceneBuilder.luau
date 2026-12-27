--!strict
-- Poses the character for the game's icon.

local B = {}
function B.Pose(p)
	local scene = workspace.IconScene
	local rig = scene.IconAvatar
	local Y, Z = p.Y or 140, p.Z or 3012
	-- big head first (keeps the neck joint right)
	local head = rig.Head
	local k = p.headScale or 1
	local orig = head:GetAttribute("OrigSize") or head.Size
	head:SetAttribute("OrigSize", orig)
	head.Size = orig * k
	for _, att in head:GetChildren() do
		if att:IsA("Attachment") then
			local o = att:GetAttribute("OrigPos") or att.Position
			att:SetAttribute("OrigPos", o)
			att.Position = o * k
		end
	end
	local hrp = rig.HumanoidRootPart
	local hrpY = Y + 2.5 + rig.Humanoid.HipHeight + hrp.Size.Y / 2
	rig:PivotTo(CFrame.new(p.x, hrpY, Z) * CFrame.Angles(0, math.rad(p.yaw), 0))
	local function chain(o, rot)
		local c = rig[o[1]]
		local j = c:FindFirstChild(o[2])
		c.CFrame = j.Attachment0.Parent.CFrame
			* j.Attachment0.CFrame
			* (rot or CFrame.identity)
			* j.Attachment1.CFrame:Inverse()
	end
	local function aim(upper, jn, target)
		local j = rig[upper][jn]
		local sh = (j.Attachment0.Parent.CFrame * j.Attachment0.CFrame).Position
		local d = (target - sh).Unit
		local up = -d
		local fwd = rig.UpperTorso.CFrame.LookVector
		local right = fwd:Cross(up).Unit
		local back = right:Cross(up).Unit
		rig[upper].CFrame = CFrame.fromMatrix(sh, right, up, back) * j.Attachment1.CFrame:Inverse()
	end
	chain({ "LowerTorso", "Root" }, p.rot.LowerTorso)
	for _, o in
		{
			{ "LeftUpperLeg", "LeftHip" },
			{ "LeftLowerLeg", "LeftKnee" },
			{ "LeftFoot", "LeftAnkle" },
			{ "RightUpperLeg", "RightHip" },
			{ "RightLowerLeg", "RightKnee" },
			{ "RightFoot", "RightAnkle" },
		}
	do
		chain(o, p.rot[o[1]])
	end
	chain({ "UpperTorso", "Waist" }, p.rot.UpperTorso)
	chain({ "Head", "Neck" }, p.rot.Head)
	if p.leftTarget then
		aim("LeftUpperArm", "LeftShoulder", p.leftTarget)
	else
		chain({ "LeftUpperArm", "LeftShoulder" }, p.rot.LeftUpperArm)
	end
	chain({ "LeftLowerArm", "LeftElbow" }, p.rot.LeftLowerArm)
	chain({ "LeftHand", "LeftWrist" }, p.rot.LeftHand)
	if p.rightTarget then
		aim("RightUpperArm", "RightShoulder", p.rightTarget)
	else
		chain({ "RightUpperArm", "RightShoulder" }, p.rot.RightUpperArm)
	end
	chain({ "RightLowerArm", "RightElbow" }, p.rot.RightLowerArm)
	chain({ "RightHand", "RightWrist" }, p.rot.RightHand)
	for _, acc in rig:GetChildren() do
		if acc:IsA("Accessory") then
			local h = acc.Handle
			local os = h:GetAttribute("OrigSize") or h.Size
			h:SetAttribute("OrigSize", os)
			h.Size = os * k
			local ha = h:FindFirstChildWhichIsA("Attachment")
			local o = ha:GetAttribute("OrigPos") or ha.Position
			ha:SetAttribute("OrigPos", o)
			ha.Position = o * k
			local target = head:FindFirstChild(ha.Name)
			if target then
				h.CFrame = head.CFrame * target.CFrame * ha.CFrame:Inverse()
			end
			h.Anchored = true
		end
	end
	return rig
end
return B
