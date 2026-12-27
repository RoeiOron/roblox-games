--!strict
-- Anim: small server-side animations for props (everyone sees them): move / turn an anchored model over time
-- with easing, fly it along an arc, and play a one-shot sound at a spot. Used for pouring jerry cans and
-- putting products on shelves one by one.

local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Anim = {}

local function ease(t: number): number -- smooth in/out
	return t * t * (3 - 2 * t)
end

-- move a model's pivot from a to b over dur seconds (yields); arc = height of a hop in the middle
function Anim.move(m: Model, a: CFrame, b: CFrame, dur: number, arc: number?)
	local t0 = os.clock()
	while m.Parent do
		local t = math.min((os.clock() - t0) / dur, 1)
		local e = ease(t)
		local cf = a:Lerp(b, e)
		if arc and arc ~= 0 then
			cf = cf + Vector3.new(0, arc * 4 * e * (1 - e), 0)
		end
		m:PivotTo(cf)
		if t >= 1 then
			break
		end
		RunService.Heartbeat:Wait()
	end
end

-- a one-shot sound at a position (an invisible anchor that cleans itself up)
function Anim.sound(at: Vector3, id: number, volume: number?, speed: number?, parent: Instance?)
	if id == 0 then
		return
	end
	local a = Instance.new("Part")
	a.Name = "SfxAnchor"
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = false
	a.CanTouch = false
	a.Transparency = 1
	a.Size = Vector3.new(0.2, 0.2, 0.2)
	a.CFrame = CFrame.new(at)
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. id
	s.Volume = volume or 0.5
	s.PlaybackSpeed = speed or 1
	s.RollOffMaxDistance = 60
	s.Parent = a
	a.Parent = parent or workspace
	s:Play()
	Debris:AddItem(a, 6)
end

-- anchor every part of a model and make it non-interactive (for props being animated)
function Anim.ghost(m: Model)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
end

return Anim
