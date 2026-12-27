--!strict
-- Flight rings that look like pumpkins during the event.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config: any = require(ReplicatedStorage.Shared.settings)

local EventState = require(script.Parent.EventState)

local PumpkinRings = {}

-- World: rings, hidden pumpkins, bats, lights
local ringSaved: { [BasePart]: Color3 } = {}
local ringExtras: { Instance } = {}

function PumpkinRings.pumpkinRingsOn()
	local courses = Workspace:FindFirstChild("FlightCourses")
	if not courses then
		return
	end
	for courseId, course in pairs(Config.Flight.Courses) do
		local model = course.World and courses:FindFirstChild(courseId)
		local rings = model and model:FindFirstChild("Rings")
		if not rings then
			continue
		end
		for i = EventState.H.Sources.RingEvery, #course.Rings, EventState.H.Sources.RingEvery do
			local ring = rings:FindFirstChild("Ring_" .. i)
			if not ring then
				continue
			end
			local center: Vector3? = nil
			local cf: CFrame? = nil
			for _, p in ipairs(ring:GetChildren()) do
				if p:IsA("BasePart") and not ringSaved[p] then
					ringSaved[p] = p.Color
					p.Color = if p.Name == "Corner"
						then EventState.H.Colors.Orange:Lerp(Color3.new(0, 0, 0), 0.25)
						else EventState.H.Colors.Orange
				end
			end
			if ring:IsA("Model") then
				cf = (ring :: Model):GetBoundingBox()
				center = (cf :: CFrame).Position
			end
			if center and cf then
				-- a little glowing pumpkin in the middle (visual only)
				local p = Instance.new("Part")
				p.Name = "RingPumpkin"
				p.Size = Vector3.new(2.6, 2.2, 2.6)
				p.CFrame = cf
				p.Color = EventState.H.Colors.Orange
				p.Material = Enum.Material.Neon
				p.Anchored = true
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
				p.CastShadow = false
				local stem = p:Clone()
				stem.Name = "Stem"
				stem.Size = Vector3.new(0.4, 0.7, 0.4)
				stem.CFrame = cf * CFrame.new(0, 1.4, 0)
				stem.Color = Color3.fromRGB(70, 120, 40)
				stem.Material = Enum.Material.Plastic
				stem.Parent = p
				p.Parent = ring
				table.insert(ringExtras, p)
			end
		end
	end
end

function PumpkinRings.pumpkinRingsOff()
	for p, color in pairs(ringSaved) do
		if p.Parent then
			p.Color = color
		end
	end
	table.clear(ringSaved)
	for _, inst in ipairs(ringExtras) do
		inst:Destroy()
	end
	table.clear(ringExtras)
end

return PumpkinRings
