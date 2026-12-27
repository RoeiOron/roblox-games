--!strict
-- Throwing an empty box into the dumpster.

local TweenService = game:GetService("TweenService")

local Dumpster = {}

-- Dumpster
-- Binning something is a little underhand toss: the right arm swings back and forward, and the held
-- item leaves the hands in an arc, spinning, and drops into the open dumpster. The flying item is
-- server-owned physics, so every client sees it move smoothly.

local SWING_BACK = CFrame.Angles(math.rad(-35), 0, 0) -- wind-up, arm behind the hip
local SWING_FWD = CFrame.Angles(math.rad(110), 0, 0) -- follow-through, arm up in front
local RELEASE = 0.22 -- seconds from the prompt to the item leaving the hands (end of the wind-up)
local FLIGHT = 0.4 -- seconds in the air at point-blank; +0.01 s per stud of distance

-- the right shoulder joint and the property that poses it (Motor6D C0 or AnimationConstraint attachment)
local function shoulder(char: Model): (Instance?, string?, CFrame?)
	local arm = char:FindFirstChild("RightUpperArm")
	local joint = arm and arm:FindFirstChild("RightShoulder")
	if joint and joint:IsA("Motor6D") then
		local rest = joint:GetAttribute("RestC0")
		if typeof(rest) ~= "CFrame" then
			rest = joint.C0
			joint:SetAttribute("RestC0", rest)
		end
		return joint, "C0", rest :: CFrame
	elseif joint and joint:IsA("AnimationConstraint") and joint.Attachment0 then
		local att = joint.Attachment0 :: Attachment
		local rest = att:GetAttribute("RestCF")
		if typeof(rest) ~= "CFrame" then
			rest = att.CFrame
			att:SetAttribute("RestCF", rest)
		end
		return att, "CFrame", rest :: CFrame
	end
	return nil, nil, nil
end

local function armSwing(char: Model)
	local obj, prop, rest = shoulder(char)
	if not obj or not prop or not rest then
		return
	end
	local function tw(t: number, cf: CFrame, style: Enum.EasingStyle): Tween
		return TweenService:Create(obj, TweenInfo.new(t, style, Enum.EasingDirection.Out), { [prop] = cf })
	end
	local back = tw(RELEASE * 0.55, rest * SWING_BACK, Enum.EasingStyle.Quad)
	local fwd = tw(RELEASE * 0.45, rest * SWING_FWD, Enum.EasingStyle.Back)
	local home = tw(0.3, rest, Enum.EasingStyle.Quad)
	back.Completed:Once(function(s)
		if s == Enum.PlaybackState.Completed then
			fwd:Play()
		end
	end)
	fwd.Completed:Once(function(s)
		if s == Enum.PlaybackState.Completed then
			task.wait(0.08)
			home:Play()
		end
	end)
	back:Play()
end

-- the carried model leaves the character and flies into the dumpster mouth (target)
function Dumpster.toss(plr: Player, target: BasePart)
	local char = plr.Character
	local item = char and char:FindFirstChild("Carried")
	if not char or not item or not item:IsA("BasePart") then
		return
	end
	-- out of the character now, so Carry.set(nil) doesn't delete it; it rides along until release
	item.Name = "Thrown"
	armSwing(char)
	task.delay(RELEASE, function()
		if not item.Parent then
			return
		end
		for _, w in item:GetChildren() do
			if w:IsA("WeldConstraint") or w:IsA("Weld") then
				w:Destroy()
			end
		end
		local from = item.Position
		local spread = target.Size * Vector3.new(0.3, 0, 0.3)
		local to = target.Position + Vector3.new((math.random() - 0.5) * spread.X, 0, (math.random() - 0.5) * spread.Z)
		local t = FLIGHT + (to - from).Magnitude * 0.01
		local g = Vector3.new(0, -workspace.Gravity, 0)
		item.Anchored = false
		item.CanCollide = false
		item.Massless = false
		item.Parent = workspace
		item:SetNetworkOwner(nil)
		-- ballistic launch: lands on `to` after t seconds
		local v0 = (to - from - g * (0.5 * t * t)) / t
		item.AssemblyLinearVelocity = v0
		item.AssemblyAngularVelocity = Vector3.new(math.random(-8, 8), math.random(-8, 8), math.random(-8, 8))
		-- keeps falling through the mouth to the bottom (anchor's Depth attribute, set by tools/v11_dumpster),
		-- lies there with the other trash for a moment, then goes
		local depth = target:GetAttribute("Depth")
		local drop = (if type(depth) == "number" then depth else 3) - item.Size.Y / 2
		local vy = -(v0 + g * t).Y -- falling speed at the mouth
		local G = workspace.Gravity
		local extra = (-vy + math.sqrt(vy * vy + 2 * G * drop)) / G -- solves vy*s + G*s^2/2 = drop
		task.delay(t + extra, function()
			if not item.Parent then
				return
			end
			item.Anchored = true
			item.CFrame += Vector3.new(0, target.Position.Y - drop - item.Position.Y, 0)
			task.delay(3, function()
				item:Destroy()
			end)
		end)
	end)
end

return Dumpster
