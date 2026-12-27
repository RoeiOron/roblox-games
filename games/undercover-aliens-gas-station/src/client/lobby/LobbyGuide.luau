--!strict
-- LobbyGuide: one obvious thing to do in the lobby.
--   * an animated chevron trail from the spawn pad to the SOLO pad, pulsing toward it
--   * a big PLAY sign over the SOLO pad: "START YOUR STATION" for new players, "CONTINUE - Day N - Ship n/5" for returners
--   * five ship-part lights above it that show how far along the saucer repair is (server LobbyExtras sets the attributes)
-- All parts are local (nothing replicates and nothing is saved in the place).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Lobby" then
	return nil
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.settings) :: any
local player = Players.LocalPlayer

local lobby = Workspace:WaitForChild("Lobby")
local spawnPart = lobby:WaitForChild("LobbySpawn") :: BasePart
local solo = lobby:WaitForChild("SoloZone") :: BasePart

local fx = Instance.new("Folder")
fx.Name = "LobbyGuide"
fx.Parent = Workspace

local GREEN = Color3.fromRGB(110, 255, 140)
local CYAN = Color3.fromRGB(90, 230, 255)

local function neon(size: Vector3, color: Color3, cf: CFrame, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Size = size
	p.CFrame = cf
	if shape then
		p.Shape = shape
	end
	p.Parent = fx
	return p
end

-- 1. the chevron trail
local floorY = spawnPart.Position.Y + 0.25
local from = Vector3.new(spawnPart.Position.X, floorY, spawnPart.Position.Z)
local to = Vector3.new(solo.Position.X, floorY, solo.Position.Z)
local dir = to - from
local dist = dir.Magnitude
local unit = dir.Unit
local CHEVRONS = 8
local trail: { { Part } } = {}
for i = 1, CHEVRONS do
	local at = from + unit * (dist * (0.14 + 0.62 * (i - 1) / (CHEVRONS - 1)))
	local base = CFrame.lookAt(at, at + unit)
	local L, ang = 3.2, math.rad(40)
	local center = Vector3.new(math.sin(ang) * L / 2, 0, math.cos(ang) * L / 2) -- back of the tip, to the left/right
	local left =
		neon(Vector3.new(0.55, 0.12, L), GREEN, base * CFrame.new(-center.X, 0, center.Z) * CFrame.Angles(0, -ang, 0))
	local right =
		neon(Vector3.new(0.55, 0.12, L), GREEN, base * CFrame.new(center.X, 0, center.Z) * CFrame.Angles(0, ang, 0))
	table.insert(trail, { left, right })
end

-- 2. the PLAY sign
-- (world-size sign: an AlwaysOnTop / pixel-size billboard did not draw over the SOLO dome)
local anchor = neon(Vector3.new(1, 1, 1), GREEN, CFrame.new(solo.Position.X, solo.Position.Y + 11, solo.Position.Z))
anchor.Transparency = 1
local gui = Instance.new("BillboardGui")
gui.Name = "PlaySign"
gui.Adornee = anchor
gui.Size = UDim2.fromScale(16, 5.6)
gui.AlwaysOnTop = false
gui.LightInfluence = 0
gui.Brightness = 2
gui.MaxDistance = 400
gui.Parent = anchor
local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0.62, 0)
title.BackgroundTransparency = 1
title.Font = Enum.Font.FredokaOne
title.TextScaled = true
title.Text = "▶ PLAY"
title.TextColor3 = GREEN
title.TextStrokeTransparency = 0
title.TextStrokeColor3 = Color3.fromRGB(10, 40, 20)
title.Parent = gui
local sub = Instance.new("TextLabel")
sub.Position = UDim2.fromScale(0, 0.64)
sub.Size = UDim2.new(1, 0, 0.3, 0)
sub.BackgroundTransparency = 1
sub.Font = Enum.Font.FredokaOne
sub.TextScaled = true
sub.Text = "STEP ON THE GREEN PAD"
sub.TextColor3 = Color3.new(1, 1, 1)
sub.TextStrokeTransparency = 0.2
sub.Parent = gui

-- 3. ship parts (lit = salvaged)
local max = Config.ShipPartsMax or 5
local lights: { Part } = {}
for i = 1, max do
	local x = (i - (max + 1) / 2) * 3.4
	local p = neon(
		Vector3.new(1.8, 1.8, 1.8),
		Color3.fromRGB(70, 80, 90),
		CFrame.new(solo.Position.X + x, solo.Position.Y + 17, solo.Position.Z),
		Enum.PartType.Ball
	)
	p.Transparency = 0.45
	local l = Instance.new("PointLight")
	l.Range = 10
	l.Brightness = 0
	l.Color = CYAN
	l.Parent = p
	table.insert(lights, p)
end

local function applyProgress()
	local has = player:GetAttribute("HasStation") == true
	local day = tonumber(player:GetAttribute("SavedDay")) or 1
	local ship = tonumber(player:GetAttribute("SavedShip")) or 0
	if has then
		title.Text = "▶ CONTINUE"
		sub.Text = string.format("DAY %d · SHIP REPAIR %d/%d", day, ship, max)
	else
		title.Text = "▶ PLAY"
		sub.Text = "FIX YOUR CRASHED SAUCER!"
	end
	for i, p in lights do
		local lit = i <= ship
		p.Color = if lit then CYAN else Color3.fromRGB(70, 80, 90)
		p.Transparency = if lit then 0.05 else 0.45
		local l = p:FindFirstChildOfClass("PointLight")
		if l then
			l.Brightness = if lit then 1.6 else 0
		end
	end
end

task.spawn(function()
	local t0 = os.clock()
	while player.Parent and player:GetAttribute("ProgressLoaded") ~= true and os.clock() - t0 < 15 do
		task.wait(0.25)
	end
	applyProgress()
	player:GetAttributeChangedSignal("SavedShip"):Connect(applyProgress)
end)

-- animation
RunService.Heartbeat:Connect(function()
	local t = os.clock()
	for i, pair in trail do
		-- a bright wave runs along the trail toward the pad
		local k = (t * 1.2 - i * 0.11) % 1.6
		local tr = if k < 0.4 then 0.9 - 0.85 * (1 - math.abs(k - 0.2) / 0.2) else 0.9
		for _, p in pair do
			p.Transparency = tr
		end
	end
	local pulse = 1 + math.sin(t * 3) * 0.04
	gui.Size = UDim2.fromScale(16 * pulse, 5.6 * pulse)
	for i, p in lights do
		p.CFrame = p.CFrame.Rotation
			+ Vector3.new(p.Position.X, solo.Position.Y + 17 + math.sin(t * 1.6 + i) * 0.35, p.Position.Z)
	end
end)

return nil
