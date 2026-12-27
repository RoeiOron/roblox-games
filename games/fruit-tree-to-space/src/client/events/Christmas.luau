--!strict
--[[
	the Christmas look, client side. Config.Christmas.
	  • a light snowfall around your camera (only on the Earth floor: never in the sky / space, and it
	    thins out on phones). Not a weather event: the Snowfall event still comes on top sometimes.
	  • a spiral of bulbs up every plot's tree (local parts, rebuilt when the tree grows)
	  • every "XmasBulb" blinks (the World Tree's from ChristmasService too)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local X = Config.Christmas
if not (X and X.On) then
	return nil
end

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local phone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- snowfall: a wide flat emitter that follows the camera, 40 studs above it
local S = X.Snowfall
local sky = Instance.new("Part")
sky.Name = "XmasSnow"
sky.Anchored = true
sky.CanCollide = false
sky.CanQuery = false
sky.CanTouch = false
sky.Transparency = 1
sky.Size = Vector3.new(150, 1, 150)
sky.Parent = camera
local pe = Instance.new("ParticleEmitter")
pe.Color = ColorSequence.new(Color3.new(1, 1, 1))
pe.LightEmission = 0.4
pe.Size = NumberSequence.new(S.Size)
pe.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.1, 0.1),
	NumberSequenceKeypoint.new(0.85, 0.2),
	NumberSequenceKeypoint.new(1, 1),
})
pe.Lifetime = NumberRange.new(S.Life * 0.8, S.Life)
pe.Speed = NumberRange.new(S.Speed * 0.7, S.Speed)
pe.SpreadAngle = Vector2.new(20, 20)
pe.RotSpeed = NumberRange.new(-60, 60)
pe.Rotation = NumberRange.new(0, 360)
pe.Acceleration = Vector3.new(1.5, -1, 0.8) -- a soft drift
pe.EmissionDirection = Enum.NormalId.Bottom
pe.Rate = phone and S.RatePhone or S.Rate
pe.Parent = sky

RunService.RenderStepped:Connect(function()
	local p = camera.CFrame.Position
	sky.CFrame = CFrame.new(p.X, p.Y + 40, p.Z)
	local on = p.Y < (S.MaxY or 900)
	if pe.Enabled ~= on then
		pe.Enabled = on
	end
end)

-- lights up every plot's tree (local parts under the camera: nothing to replicate)
local P = X.PlotTreeLights
local holder = Instance.new("Folder")
holder.Name = "XmasPlotLights"
holder.Parent = camera
local built: { [Instance]: { folder: Folder, key: string } } = {}

local function bulb(parent: Instance, pos: Vector3, i: number)
	local b = Instance.new("Part")
	b.Name = "XmasBulb"
	b.Shape = Enum.PartType.Ball
	b.Size = Vector3.new(P.Size, P.Size, P.Size)
	b.Material = Enum.Material.Neon
	b.Color = X.BulbColors[(i - 1) % #X.BulbColors + 1]
	b:SetAttribute("Group", (i - 1) % 3)
	b.Anchored = true
	b.CanCollide = false
	b.CanQuery = false
	b.CanTouch = false
	b.CastShadow = false
	b.Position = pos
	b.Parent = parent
end

local function buildPlot(plot: Instance)
	local c = plot:GetAttribute("Center")
	local r, base, h =
		plot:GetAttribute("TrunkRadius"), plot:GetAttribute("TrunkBottomY"), plot:GetAttribute("TreeHeight")
	local old = built[plot]
	if typeof(c) ~= "Vector3" or not (r and base and h) or (plot:GetAttribute("TreeTier") or 0) < 1 then
		if old then
			old.folder:Destroy()
			built[plot] = nil
		end
		return
	end
	local top = math.min(h - 4, P.MaxHeight)
	local key = string.format("%.1f|%.1f|%.0f", r, base, top)
	if old and old.key == key then
		return
	end
	if old then
		old.folder:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = plot.Name
	local R = r + 0.5
	local rise = P.Pitch / (math.pi * 2)
	local step = P.Spacing / R
	local a, y, i = 0, 3, 0
	while y < top and i < 220 do
		i += 1
		bulb(f, Vector3.new(c.X + math.cos(a) * R, base + y, c.Z + math.sin(a) * R), i)
		a += step
		y += step * rise
	end
	f.Parent = holder
	built[plot] = { folder = f, key = key }
end

local pending: { [Instance]: boolean } = {}
local function queue(plot: Instance)
	if pending[plot] then
		return
	end
	pending[plot] = true
	task.delay(1, function()
		pending[plot] = nil
		if plot.Parent then
			buildPlot(plot)
		elseif built[plot] then
			built[plot].folder:Destroy()
			built[plot] = nil
		end
	end)
end
local function watchPlot(plot: Instance)
	for _, a in { "TreeHeight", "TrunkRadius", "TrunkBottomY", "TreeTier", "Center" } do
		plot:GetAttributeChangedSignal(a):Connect(function()
			queue(plot)
		end)
	end
	queue(plot)
end
task.spawn(function()
	local plots = workspace:WaitForChild("SkyTreePlots", 120)
	if not plots then
		return
	end
	for _, p in plots:GetChildren() do
		watchPlot(p)
	end
	plots.ChildAdded:Connect(watchPlot)
	plots.ChildRemoved:Connect(queue)
end)

-- blink: one group of three is dim at a time, it walks along
local function allBulbs(): { BasePart }
	local list = {}
	for _, b in holder:GetDescendants() do
		if b:IsA("BasePart") then
			table.insert(list, b)
		end
	end
	local wt = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("WorldTree")
	local xl = wt and wt:FindFirstChild("XmasLights")
	for _, b in xl and xl:GetChildren() or {} do
		if b:IsA("BasePart") and b.Name == "XmasBulb" then
			table.insert(list, b)
		end
	end
	return list
end
task.spawn(function()
	local tick = 0
	while true do
		task.wait(X.BlinkEvery or 0.7)
		tick = (tick + 1) % 3
		for _, b in allBulbs() do
			local dim = b:GetAttribute("Group") == tick
			local m = dim and Enum.Material.SmoothPlastic or Enum.Material.Neon
			if b.Material ~= m then
				b.Material = m
			end
		end
	end
end)
local _ = player

return nil
