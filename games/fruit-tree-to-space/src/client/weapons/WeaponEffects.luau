--!strict
-- Puffs, texts, screen shake and booms.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local SkyTree = ReplicatedStorage:WaitForChild("SkyTree")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local remotes = SkyTree:WaitForChild("Remotes")
local weaponsFx = remotes:WaitForChild("WeaponsFx", 60) :: RemoteEvent
local camera = workspace.CurrentCamera

local WeaponView = require(script.Parent.WeaponView)
local WeaponMessage = require(script.Parent.WeaponMessage)
local Aiming = require(script.Parent.Aiming)

local WeaponEffects = {}

-- effects
function WeaponEffects.puff(pos: Vector3, color: Color3, n: number, size: number, speed: number)
	for _ = 1, n do
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = color
		local s = size * (0.6 + math.random() * 0.8)
		p.Size = Vector3.new(s, s, s)
		p.CFrame = CFrame.new(pos)
		p.Parent = workspace
		local dir = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5)
		dir = dir.Magnitude > 0.01 and dir.Unit or Vector3.yAxis
		local life = 0.5 + math.random() * 0.4
		TweenService:Create(
			p,
			TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{
				CFrame = CFrame.new(pos + dir * speed * (0.6 + math.random() * 0.6)),
				Size = p.Size * 1.8,
				Transparency = 1,
			}
		):Play()
		Debris:AddItem(p, life + 0.05)
	end
end
function WeaponEffects.popText(pos: Vector3, text: string, color: Color3, size: number)
	local a = Instance.new("Part")
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = false
	a.Transparency = 1
	a.Size = Vector3.new(0.2, 0.2, 0.2)
	a.CFrame = CFrame.new(pos)
	a.Parent = workspace
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromOffset(240, 70)
	g.LightInfluence = 0
	g.MaxDistance = 260
	g.Parent = a
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.FontFace = Config.FONT
	l.TextScaled = true
	l.Text = text
	l.TextColor3 = color
	l.Parent = g
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Parent = l
	local sc = Instance.new("UIScale")
	sc.Scale = 0.3
	sc.Parent = l
	TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = size }):Play()
	TweenService:Create(g, TweenInfo.new(1.2), { StudsOffset = Vector3.new(0, 4, 0) }):Play()
	task.delay(0.8, function()
		TweenService:Create(l, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		TweenService:Create(s, TweenInfo.new(0.4), { Transparency = 1 }):Play()
	end)
	Debris:AddItem(a, 1.4)
end
local function shake(power: number, secs: number)
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > secs then
			conn:Disconnect()
			return
		end
		local k = power * (1 - t / secs)
		camera.CFrame = camera.CFrame
			* CFrame.Angles((math.random() - 0.5) * 0.03 * k, (math.random() - 0.5) * 0.03 * k, 0)
	end)
end

local BOOM_SFX = "rbxassetid://9113475819"
weaponsFx.OnClientEvent:Connect(function(kind: string, a: any, b: any, c: any)
	if kind == "Boom" and typeof(a) == "Vector3" then
		local r = typeof(b) == "number" and b or 12
		-- a cartoon BOOM: a white flash ball, puffs of smoke, "BOOM!" (no fire)
		local ball = Instance.new("Part")
		ball.Shape = Enum.PartType.Ball
		ball.Anchored = true
		ball.CanCollide = false
		ball.CanQuery = false
		ball.Material = Enum.Material.Neon
		ball.Color = WeaponView.rgb(255, 250, 220)
		ball.Size = Vector3.new(2, 2, 2)
		ball.CFrame = CFrame.new(a)
		ball.Parent = workspace
		TweenService:Create(
			ball,
			TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = Vector3.new(r, r, r) * 1.4, Transparency = 1 }
		):Play()
		Debris:AddItem(ball, 0.4)
		WeaponEffects.puff(a, WeaponView.rgb(235, 235, 235), 14, r * 0.25, r * 0.7)
		WeaponEffects.puff(a, WeaponView.rgb(255, 220, 90), 6, r * 0.12, r * 0.9)
		WeaponEffects.popText(
			a + Vector3.new(0, 3, 0),
			Aiming.pick({ "BOOM!", "KABOOM!", "POW!" }),
			WeaponView.rgb(255, 220, 60),
			1.2
		)
		Aiming.sound(BOOM_SFX, a, 1, 1.1)
		local _, _, root = WeaponView.charParts()
		if root and (root.Position - a).Magnitude < r * 3 then
			shake(1, 0.4)
		end
	elseif kind == "Gust" and typeof(a) == "Vector3" and typeof(b) == "Vector3" then
		local range = typeof(c) == "number" and c or 40
		for i = 1, 10 do
			local p = Instance.new("Part")
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.Material = Enum.Material.ForceField
			p.Color = WeaponView.rgb(190, 235, 255)
			p.Size = Vector3.new(1.5, 1.5, 3)
			local side = Vector3.new(-b.Z, 0, b.X) * (math.random() - 0.5) * 3
			local from = a + side + Vector3.new(0, (math.random() - 0.5) * 2, 0)
			p.CFrame = CFrame.lookAt(from, from + b)
			p.Parent = workspace
			local to = from + b * range * (0.6 + math.random() * 0.4) + side * 2
			TweenService:Create(
				p,
				TweenInfo.new(0.45 + i * 0.02, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ CFrame = CFrame.lookAt(to, to + b), Size = Vector3.new(6, 6, 8), Transparency = 1 }
			):Play()
			Debris:AddItem(p, 0.6)
		end
		Aiming.sound(Aiming.pick(WeaponView.RC.Sfx.Throw), a, 0.9, 0.6)
	elseif kind == "Reset" then
		WeaponMessage.say("🔄 " .. tostring(a or "Someone") .. " reset the dummies")
	elseif kind == "Ping" and typeof(a) == "Vector3" then
		WeaponEffects.puff(a, WeaponView.rgb(170, 160, 150), 5, 0.5, 3)
		Aiming.sound(Aiming.pick(WeaponView.RC.Sfx.PunchHit), a, 0.4, 1.6)
	elseif kind == "Fuse" and typeof(a) == "Instance" and a:IsA("BasePart") then
		-- it blinks faster and faster
		local fuse = typeof(b) == "number" and b or 1.3
		local t0 = os.clock()
		local base = a.Color
		task.spawn(function()
			while a.Parent and os.clock() - t0 < fuse do
				local k = (os.clock() - t0) / fuse
				a.Color = (math.floor((os.clock() - t0) * (4 + 14 * k)) % 2 == 0) and WeaponView.rgb(255, 60, 60)
					or base
				task.wait()
			end
		end)
	end
end)

return WeaponEffects
