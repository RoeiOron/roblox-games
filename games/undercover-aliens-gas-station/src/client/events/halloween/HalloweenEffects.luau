--!strict
-- HalloweenEffects: everything is DARK. No daylight, creepy slowed-down music, street lights and station lights that flicker,
-- go out for a while and ZAP. Local to each player; nothing is saved. Switch: ReplicatedStorage.Halloween.HalloweenConfig.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local H = require(ReplicatedStorage.Shared.halloween.HalloweenConfig) :: any
if not H.on() then
	return nil
end
local Config = require(ReplicatedStorage.Shared.settings) :: any
local player = Players.LocalPlayer

-- DARK WORLD
local atm = Lighting:FindFirstChildOfClass("Atmosphere")
local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
local rays = Lighting:FindFirstChildOfClass("SunRaysEffect")
local sky = Lighting:FindFirstChildOfClass("Sky")
local function dark()
	local gui = player:FindFirstChild("PlayerGui")
	local intro = gui and gui:FindFirstChild("Intro")
	if intro and (intro :: ScreenGui).Enabled then
		return -- the intro film sets its own lighting
	end
	-- a bright full-moon night: darker than day, but you can always see where you are going
	Lighting.ClockTime = 0
	Lighting.GeographicLatitude = -45 -- the big moon sits low behind the station, not straight overhead
	Lighting.Brightness = 0.78
	Lighting.Ambient = Color3.fromRGB(80, 93, 138)
	Lighting.OutdoorAmbient = Color3.fromRGB(95, 109, 159)
	Lighting.ExposureCompensation = -0.2
	Lighting.FogColor = Color3.fromRGB(34, 40, 78)
	Lighting.FogStart = 150
	Lighting.FogEnd = 1400
	if atm then
		atm.Color = Color3.fromRGB(95, 110, 170)
		atm.Decay = Color3.fromRGB(40, 36, 90)
		atm.Density = 0.22
		atm.Haze = 0.3
	end
	if cc then
		cc.TintColor = Color3.fromRGB(205, 220, 255)
		cc.Saturation = -0.05
		cc.Brightness = 0.02
	end
	if sky then
		-- no daytime skybox: black space with stars and a huge moon
		for _, f in { "Bk", "Dn", "Ft", "Lf", "Rt", "Up" } do
			(sky :: any)["Skybox" .. f] = ""
		end
		sky.MoonAngularSize = 70
		sky.SunAngularSize = 0
		sky.StarCount = 5000
		sky.CelestialBodiesShown = true
	end
	if rays then
		rays.Intensity = 0
	end
end
RunService.Heartbeat:Connect(dark) -- the station server moves the clock every second: we put the night back

-- CREEPY MUSIC: the radio's songs, slowed, pitched down, drowned in reverb
local function creepy(s: Instance)
	if not (s:IsA("Sound") and s.Name == "BackgroundMusic") then
		return
	end
	local snd = s :: Sound
	snd.PlaybackSpeed = 0.72
	local pitch = Instance.new("PitchShiftSoundEffect")
	pitch.Octave = 0.85
	pitch.Parent = snd
	local rev = Instance.new("ReverbSoundEffect")
	rev.DecayTime = 5
	rev.Density = 1
	rev.Diffusion = 1
	rev.DryLevel = -4
	rev.WetLevel = 2
	rev.Parent = snd
	local eq = Instance.new("EqualizerSoundEffect")
	eq.HighGain = -12
	eq.MidGain = -3
	eq.LowGain = 4
	eq.Parent = snd
end
SoundService.ChildAdded:Connect(creepy)
for _, c in SoundService:GetChildren() do
	creepy(c)
end

-- LIGHTS THAT FLICKER AND ZAP
local function zapSound(at: BasePart)
	if true then
		return -- no boom on the light zaps
	end
	local id = (Config.Sfx or {}).Boom
	if not id then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. tostring(id)
	s.Volume = 0.22
	s.PlaybackSpeed = 2.4 + math.random() * 0.6
	s.RollOffMaxDistance = 90
	s.Parent = at
	s:Play()
	task.delay(3, function()
		s:Destroy()
	end)
end
local function sparks(at: BasePart)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(150, 220, 255))
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.3, 0.7)
	e.Speed = NumberRange.new(8, 22)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Acceleration = Vector3.new(0, -30, 0)
	e.Rate = 0
	e.Parent = at
	e:Emit(14)
	task.delay(1.2, function()
		e:Destroy()
	end)
end

local flickers = 0
local function hauntLight(l: Light)
	local base = l.Brightness
	local part = l.Parent
	local mean = 6 + math.random() * 14 -- seconds between events, per light
	task.spawn(function()
		task.wait(math.random() * 8)
		while l.Parent do
			task.wait(mean * (0.4 + math.random()))
			local roll = math.random()
			if roll < 0.55 then
				-- quick stutter
				for _ = 1, math.random(2, 6) do
					l.Brightness = base * (0.1 + math.random() * 0.4)
					task.wait(0.03 + math.random() * 0.07)
					l.Brightness = base
					task.wait(0.03 + math.random() * 0.1)
				end
			elseif roll < 0.85 then
				-- goes out for a while, comes back with a pop
				l.Enabled = false
				task.wait(1 + math.random() * 4)
				l.Enabled = true
				l.Brightness = base * 1.6
				task.wait(0.08)
				l.Brightness = base
			else
				-- ZAP: blue flash, sparks, then dead for a moment
				if part and part:IsA("BasePart") then
					sparks(part)
					zapSound(part)
				end
				local c = l.Color
				l.Color = Color3.fromRGB(140, 210, 255)
				l.Brightness = base * 3
				task.wait(0.07)
				l.Enabled = false
				task.wait(0.15)
				l.Enabled = true
				l.Color = c
				l.Brightness = base
				task.wait(0.1)
				l.Enabled = false
				task.wait(0.6 + math.random() * 2.5)
				l.Enabled = true
			end
			flickers += 1
		end
	end)
end
local seen: { [Instance]: boolean } = {}
local function consider(d: Instance)
	if seen[d] or not d:IsA("Light") then
		return
	end
	seen[d] = true
	local light = d :: Light
	if light.Name == "LED" or (light.Parent and light.Parent.Name == "Lab Tube") then
		return
	end
	-- most lights misbehave, but not all: a few keep glowing so the place is never pitch black
	if math.random() < 0.7 then
		hauntLight(light)
	end
end
local function watch(root: Instance)
	for _, d in root:GetDescendants() do
		consider(d)
	end
	root.DescendantAdded:Connect(consider)
end
local function watchByName(n: string)
	local r = workspace:FindFirstChild(n)
	if r then
		watch(r)
	end
	workspace.ChildAdded:Connect(function(c)
		if c.Name == n then
			watch(c)
		end
	end)
end
watchByName("Station")
watchByName("Lobby")

-- CANDY counter: earned from trick-or-treaters and cobwebs, spent on event masks
do
	local gui = Instance.new("ScreenGui")
	gui.Name = "HalloweenCandy"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 3
	gui.Parent = player:WaitForChild("PlayerGui")
	local pill = Instance.new("TextLabel")
	pill.AnchorPoint = Vector2.new(0, 0.5)
	pill.Position = UDim2.new(0, 8, 0.64, 0) -- below the quest / ship / level panel
	pill.Size = UDim2.fromOffset(104, 38)
	pill.BackgroundColor3 = Color3.fromRGB(40, 22, 60)
	pill.BackgroundTransparency = 0.15
	pill.TextColor3 = Color3.fromRGB(255, 170, 60)
	pill.Font = Enum.Font.GothamBlack
	pill.TextSize = 22
	pill.Visible = false
	pill.Parent = gui
	Instance.new("UICorner", pill).CornerRadius = UDim.new(0.5, 0)
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 120, 20)
	stroke.Thickness = 2
	stroke.Parent = pill
	local last = 0
	local function refresh()
		local n = (player:GetAttribute("Candy") :: number?) or 0
		pill.Text = string.format("🍬 %d", n)
		pill.Visible = n > 0 or last > 0
		if n > last then
			pill.Size = UDim2.fromOffset(124, 44)
			game:GetService("TweenService")
				:Create(pill, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(104, 38) })
				:Play()
		end
		last = n
	end
	player:GetAttributeChangedSignal("Candy"):Connect(refresh)
	refresh()
end

return nil
