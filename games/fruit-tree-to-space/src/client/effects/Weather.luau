--!strict
--[[
	how SKY WEATHER looks and feels.

	Reads the Workspace attributes the server sets (WorldEventService):
	  Weather ("Rain", "" = clear), WeatherEnds, ServerLuckUntil
	and shows, only on this screen:
	  • particles around the camera (rain, snow, meteors, sparkles)
	  • a color tint on the world (+ lightning flashes in a Thunderstorm)
	  • chips under the Menu button: "Rain 3:12", "Server Luck x2 12:01",
	    "LUCKY SERVER" (a private server: Workspace attr LuckyServer) and "GOLD RUSH 9:59"
	    (GoldRushUntil, bought with Robux by someone in the server)
	Pure visuals: what actually changes (mutations, faster fruit) is decided by the server.
]]

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local INK = Color3.fromRGB(15, 15, 22)

-- Looks per event
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds" -- soft blob: squashed = a rain streak

local LOOKS = {
	Rain = {
		tint = Color3.fromRGB(200, 215, 240),
		bright = -0.05,
		-- Streak = stretched along the fall direction (round dots were barely visible)
		p = {
			Texture = SMOKE,
			Color = Color3.fromRGB(205, 225, 255),
			Size = 0.8,
			Speed = 90,
			Rate = 700,
			Life = 1.1,
			Spread = 4,
			Light = 0.5,
			Streak = true,
		},
	},
	-- dark sky + lightning flashes only, no falling rain
	Thunderstorm = { tint = Color3.fromRGB(175, 180, 210), bright = -0.12, flashes = true },
	Snow = {
		tint = Color3.fromRGB(225, 240, 255),
		bright = 0.03,
		p = { Color = Color3.new(1, 1, 1), Size = 0.45, Speed = 9, Rate = 160, Life = 7, Spread = 25, Rot = 60 },
	},
	Meteors = {
		tint = Color3.fromRGB(255, 225, 200),
		bright = 0,
		p = {
			Texture = FIRE,
			Color = Color3.fromRGB(255, 160, 60),
			Size = 3,
			Speed = 140,
			Rate = 8,
			Life = 2,
			Spread = 25,
			Light = 1,
		},
	},
	GoldenHour = {
		tint = Color3.fromRGB(255, 220, 160),
		bright = 0.05,
		p = {
			Texture = SPARKLE,
			Color = Color3.fromRGB(255, 210, 80),
			Size = 0.6,
			Speed = 6,
			Rate = 60,
			Life = 5,
			Spread = 40,
			Light = 1,
		},
	},
	RainbowStorm = {
		tint = Color3.fromRGB(255, 220, 255),
		bright = 0.05,
		hueCycle = true,
		p = {
			Texture = SPARKLE,
			Color = Color3.fromRGB(255, 120, 230),
			Size = 0.8,
			Speed = 20,
			Rate = 140,
			Life = 4,
			Spread = 30,
			Light = 1,
			rainbow = true,
		},
	},
	CosmicRain = {
		tint = Color3.fromRGB(205, 180, 255),
		bright = -0.05,
		p = {
			Texture = SPARKLE,
			Color = Color3.fromRGB(170, 120, 255),
			Size = 0.7,
			Speed = 30,
			Rate = 180,
			Life = 3,
			Spread = 15,
			Light = 1,
		},
	},
}

local tint = Instance.new("ColorCorrectionEffect")
tint.Name = "WeatherTint"
tint.Parent = Lighting

local emitterPart = Instance.new("Part")
emitterPart.Name = "WeatherEmitter"
emitterPart.Anchored = true
emitterPart.CanCollide = false
emitterPart.CanQuery = false
emitterPart.CanTouch = false
emitterPart.Transparency = 1
emitterPart.Size = Vector3.new(100, 1, 100) -- smaller area = denser where you look
emitterPart.Parent = camera
local emitter = Instance.new("ParticleEmitter")
emitter.EmissionDirection = Enum.NormalId.Bottom
emitter.Enabled = false
emitter.Parent = emitterPart

local current = ""
local look = nil

local function applyLook(name: string)
	current = name
	look = LOOKS[name]
	local goal = look and { TintColor = look.tint, Brightness = look.bright or 0 }
		or { TintColor = Color3.new(1, 1, 1), Brightness = 0 }
	TweenService:Create(tint, TweenInfo.new(2.5), goal):Play()
	if not (look and look.p) then -- (a look can be just a tint, e.g. Thunderstorm)
		emitter.Enabled = false
		return
	end
	local p = look.p
	emitter.Texture = p.Texture or SPARKLE
	emitter.Color = ColorSequence.new(p.Color)
	emitter.Size = NumberSequence.new(p.Size)
	emitter.Speed = NumberRange.new(p.Speed * 0.85, p.Speed * 1.15)
	emitter.Rate = p.Rate
	emitter.Lifetime = NumberRange.new(p.Life * 0.8, p.Life * 1.2)
	emitter.SpreadAngle = Vector2.new(p.Spread, p.Spread)
	emitter.RotSpeed = NumberRange.new(-(p.Rot or 0), p.Rot or 0)
	emitter.LightEmission = p.Light or 0
	emitter.Transparency =
		NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 0.4) })
	-- rain: tall thin streaks lined up with the fall; everything else: normal round particles
	emitter.Squash = NumberSequence.new(p.Streak and 3 or 0)
	emitter.Orientation = p.Streak and Enum.ParticleOrientation.VelocityParallel
		or Enum.ParticleOrientation.FacingCamera
	emitter.Enabled = true
end

-- Chips (in the left column list made by Menu)
local function makeChip(color: Color3): (Frame, TextLabel)
	local f = Instance.new("Frame")
	f.Size = UDim2.fromOffset(176, 40)
	f.LayoutOrder = 2
	f.BackgroundColor3 = color
	f.Visible = false
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = f
	local s = Instance.new("UIStroke")
	s.Color = INK
	s.Thickness = 3
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = f
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 175))
	g.Parent = f
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.new(1, -12, 1, -8)
	t.Position = UDim2.fromOffset(6, 4)
	t.FontFace = Config.FONT
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Parent = f
	local tc = Instance.new("UITextSizeConstraint")
	tc.MaxTextSize = 22
	tc.Parent = t
	local ts = Instance.new("UIStroke")
	ts.Color = INK
	ts.Thickness = 2.5
	ts.Parent = t
	return f, t
end
local weatherChip, weatherText = makeChip(Color3.fromRGB(90, 140, 230))
local luckChip, luckText = makeChip(Color3.fromRGB(60, 190, 90))
local luckyChip, luckyText = makeChip(Color3.fromRGB(40, 175, 80)) -- lucky private server
local rushChip, rushText = makeChip(Color3.fromRGB(240, 170, 30)) -- Gold Rush
luckyText.Text = "🍀 LUCKY SERVER x2"

task.spawn(function()
	local menu = player:WaitForChild("PlayerGui"):WaitForChild("SkyTreeMenu", 30)
	local list = menu and menu:WaitForChild("LeftColumn"):WaitForChild("HintChips", 30)
	if list then
		weatherChip.Parent = list
		luckChip.Parent = list
		luckyChip.Parent = list
		rushChip.Parent = list
	end
end)

local function clock(s: number): string
	s = math.max(0, math.ceil(s))
	return string.format("%d:%02d", math.floor(s / 60), s % 60)
end

-- Loop
local nextFlash = 0
RunService.RenderStepped:Connect(function()
	-- the emitter rides above the camera
	emitterPart.CFrame = CFrame.new(camera.CFrame.Position + Vector3.new(0, 45, 0))
	local t = os.clock()
	if look and look.hueCycle then
		tint.TintColor = Color3.fromHSV((t * 0.15) % 1, 0.15, 1)
		emitter.Color = ColorSequence.new(Color3.fromHSV((t * 0.3) % 1, 0.6, 1))
	end
	if look and look.flashes and t > nextFlash then
		nextFlash = t + Random.new():NextNumber(4, 9)
		tint.Brightness = 0.5
		TweenService:Create(tint, TweenInfo.new(0.35), { Brightness = look.bright }):Play()
	end
end)

task.spawn(function()
	while true do
		local name = workspace:GetAttribute("Weather") or ""
		if name ~= current then
			applyLook(name)
		end
		local now = workspace:GetServerTimeNow()
		local def = name ~= "" and Config.WeatherByName(name)
		weatherChip.Visible = def ~= nil and def ~= false
		if def then
			weatherChip.BackgroundColor3 = def.Color
			weatherText.Text = def.Display .. " " .. clock((workspace:GetAttribute("WeatherEnds") or now) - now)
		end
		local luckLeft = (workspace:GetAttribute("ServerLuckUntil") or 0) - now
		luckChip.Visible = luckLeft > 0
		if luckLeft > 0 then
			luckText.Text = string.format("🍀 Luck x%d %s", Config.ServerLuck.Multiplier, clock(luckLeft))
		end
		-- a private server is a LUCKY server (its perks are off where paid random items are
		-- restricted, so the chip only shows to players who get them)
		luckyChip.Visible = workspace:GetAttribute("LuckyServer") == true
			and player:GetAttribute("RandomItemsRestricted") == false
		local rushLeft = (workspace:GetAttribute("GoldRushUntil") or 0) - now
		rushChip.Visible = rushLeft > 0
		if rushLeft > 0 then
			rushText.Text = "💰 GOLD RUSH " .. clock(rushLeft)
		end
		task.wait(0.25)
	end
end)

return nil
