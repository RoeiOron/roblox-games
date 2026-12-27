--!strict
-- Cobwebs: spooky webs gather in the ceiling corners of the shop. Press E to clear one (tiny tidy bonus + a little candy).
-- New ones grow back over time so there is always something to dust.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Game" then
	return nil
end
if not require(ReplicatedStorage.Shared.halloween.HalloweenConfig).on() then
	return nil
end
local Debris = game:GetService("Debris")
local Candy = require(script.Parent.Candy)
local Util = require(script.Parent.Parent.Parent.util.Util)
local station = workspace:WaitForChild("Station")
local floor = station:WaitForChild("Building"):WaitForChild("SalesFloor") :: BasePart
local rng = Random.new()
local folder = Instance.new("Folder")
folder.Name = "HalloweenWebs"
folder.Parent = station

local WHITE = Color3.fromRGB(235, 235, 240)
local function strand(m: Model, a: Vector3, b: Vector3, thick: number)
	local p = Instance.new("Part")
	local len = (b - a).Magnitude
	p.Size = Vector3.new(thick, thick, len)
	p.CFrame = CFrame.lookAt((a + b) / 2, b)
	p.Color = WHITE
	p.Material = Enum.Material.SmoothPlastic
	p.Transparency = 0.3
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = m
end

-- a web hanging from `apex` (ceiling corner), fan opening downwards in the plane facing `inward`
local function makeWeb(apex: Vector3, inward: Vector3): Model
	local m = Instance.new("Model")
	m.Name = "Cobweb"
	local right = inward:Cross(Vector3.yAxis).Unit
	local L = rng:NextNumber(4, 5.5)
	local rays = 7
	local dirs: { Vector3 } = {}
	for i = 0, rays - 1 do
		local ang = math.rad(-62 + i * (124 / (rays - 1)))
		local d = (Vector3.new(0, -1, 0) * math.cos(ang) + right * math.sin(ang)).Unit
		dirs[i + 1] = d
		strand(m, apex, apex + d * L, 0.07)
	end
	for _, r in { 0.35, 0.62, 0.9 } do
		for i = 1, rays - 1 do
			-- slightly sagging rings
			local a = apex + dirs[i] * L * r
			local b = apex + dirs[i + 1] * L * r
			strand(m, a, (a + b) / 2 + Vector3.new(0, -0.25 * L * r * 0.2, 0), 0.05)
			strand(m, (a + b) / 2 + Vector3.new(0, -0.25 * L * r * 0.2, 0), b, 0.05)
		end
	end
	-- a little spider on a thread
	local sp = apex + Vector3.new(0, -L * 0.55, 0) + right * rng:NextNumber(-0.8, 0.8)
	strand(m, apex, sp, 0.03)
	local s = Instance.new("Part")
	s.Shape = Enum.PartType.Ball
	s.Size = Vector3.new(0.55, 0.55, 0.55)
	s.Position = sp
	s.Color = Color3.fromRGB(10, 10, 12)
	s.Anchored, s.CanCollide, s.CanQuery, s.CanTouch, s.CastShadow = true, false, false, false, false
	s.Parent = m
	for i = 1, 4 do
		local sd = if i % 2 == 0 then 1 else -1
		strand(m, sp, sp + right * sd * 0.5 + Vector3.new(0, -0.3 + (i // 3) * 0.3, 0) + inward * 0.1 * sd, 0.04)
	end
	-- invisible hit-box for the prompt
	local hit = Instance.new("Part")
	hit.Name = "Hit"
	hit.Size = Vector3.new(3, L * 0.8, 3)
	hit.Position = apex + Vector3.new(0, -L * 0.4, 0)
	hit.Transparency = 1
	hit.Anchored, hit.CanCollide, hit.CanQuery, hit.CanTouch, hit.CastShadow = true, false, true, false, false
	hit.Parent = m
	m.PrimaryPart = hit
	return m
end

local spots: { { apex: Vector3, inward: Vector3, web: Model? } } = {}
local function ceilingAt(x: number, z: number): number?
	local hit = workspace:Raycast(Vector3.new(x, floor.Position.Y + 3, z), Vector3.new(0, 40, 0))
	return if hit then hit.Position.Y else nil
end
do
	local hx, hz = floor.Size.X / 2 - 1.2, floor.Size.Z / 2 - 1.2
	local c = floor.Position
	local list = {
		{ -hx, -hz, 1, 1 },
		{ hx, -hz, -1, 1 },
		{ -hx, hz, 1, -1 },
		{ hx, hz, -1, -1 },
		{ 0, -hz, 0, 1 },
		{ -hx, 0, 1, 0 },
		{ hx, 0, -1, 0 },
		{ hx * 0.5, -hz, 0, 1 },
		{ -hx * 0.5, -hz, 0, 1 },
	}
	for _, s in list do
		local x, z = c.X + s[1], c.Z + s[2]
		local y = ceilingAt(x, z)
		if y then
			local inward = Vector3.new(s[3], 0, s[4])
			inward = if inward.Magnitude > 0 then inward.Unit else Vector3.new(0, 0, 1)
			table.insert(spots, { apex = Vector3.new(x, y - 0.15, z), inward = inward, web = nil })
		end
	end
end

local function grow(spot: any)
	local web = makeWeb(spot.apex, spot.inward)
	web.Parent = folder
	spot.web = web
	local hit = web.PrimaryPart :: BasePart
	local prompt = Util.prompt(hit, "Clear cobweb", "Spooky cobweb", 0.4)
	prompt.Triggered:Connect(function(plr)
		if not web.Parent then
			return
		end
		spot.web = nil
		-- poof of dust
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Color = ColorSequence.new(WHITE)
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 3.5) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(0.6, 1.1)
		e.Speed = NumberRange.new(2, 6)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Rate = 0
		e.Parent = hit
		e:Emit(18)
		Util.tidy(plr)
		Candy.add(plr, 1)
		for _, d in web:GetChildren() do
			if d:IsA("BasePart") and d ~= hit then
				d:Destroy()
			end
		end
		prompt:Destroy()
		Debris:AddItem(web, 1.3)
	end)
end

for _, s in spots do
	if rng:NextNumber() < 0.75 then
		grow(s)
	end
end
task.spawn(function()
	while true do
		task.wait(rng:NextNumber(20, 40))
		local empty = {}
		for _, s in spots do
			if not s.web then
				table.insert(empty, s)
			end
		end
		if #empty > 0 then
			grow(empty[rng:NextInteger(1, #empty)])
		end
	end
end)

return nil
