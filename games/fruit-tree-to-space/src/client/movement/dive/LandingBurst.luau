--!strict
-- Coins and confetti where you land.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local camera = workspace.CurrentCamera
local D = Config.Dive

local Tunnels = require(script.Parent.Tunnels)
type Dive = Tunnels.Dive

local DiveReward = require(script.Parent.DiveReward)

local LandingBurst = {}

-- Landing burst in the world: gold coins + confetti cubes + a shockwave. Simple hand-made
-- physics on anchored local parts (no collisions to fight). After ~0.8 s every coin turns into
-- a screen coin that flies into the money pill.
local CONFETTI = {
	Color3.fromRGB(255, 80, 200),
	Color3.fromRGB(80, 220, 255),
	Color3.fromRGB(255, 230, 60),
	Color3.fromRGB(150, 90, 255),
	Color3.fromRGB(90, 240, 120),
}
function LandingBurst.landingBurst(pos: Vector3, groundY: number, coins: number, drop: number)
	local rng = Random.new()
	local bits = {}
	local n = math.clamp(math.floor(D.LandCoins * (0.6 + math.min(drop / 1500, 0.8))), 10, 34)
	for i = 1, n + 14 do
		local isCoin = i <= n
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		if isCoin then
			p.Shape = Enum.PartType.Cylinder
			p.Size = Vector3.new(0.6, 3.6, 3.6)
			p.Material = Enum.Material.Neon
			p.Color = Color3.fromRGB(255, 196, 40)
		else
			p.Size = Vector3.one * rng:NextNumber(0.9, 1.6)
			p.Material = Enum.Material.Neon
			p.Color = CONFETTI[rng:NextInteger(1, #CONFETTI)]
		end
		p.CFrame = CFrame.new(pos)
		p.Parent = workspace
		local ang = rng:NextNumber(0, math.pi * 2)
		local out = rng:NextNumber(14, 34)
		table.insert(bits, {
			part = p,
			coin = isCoin,
			pos = pos + Vector3.new(0, 1, 0),
			vel = Vector3.new(math.cos(ang) * out, rng:NextNumber(28, 52), math.sin(ang) * out),
			spin = isCoin and Vector3.new(0, rng:NextNumber(6, 12), 0) -- coins spin on edge: their faces flash
				or Vector3.new(rng:NextNumber(-9, 9), rng:NextNumber(-9, 9), rng:NextNumber(-9, 9)),
			rot = isCoin and CFrame.Angles(0, rng:NextNumber(0, 6), math.rad(90)) -- standing up, facing out
				or CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0),
		})
	end
	-- shockwave ring on the ground
	local wave = Instance.new("Part")
	wave.Shape = Enum.PartType.Cylinder
	wave.Anchored = true
	wave.CanCollide, wave.CanQuery, wave.CanTouch, wave.CastShadow = false, false, false, false
	wave.Material = Enum.Material.Neon
	wave.Color = Color3.fromRGB(255, 230, 120)
	wave.Transparency = 0.2
	wave.Size = Vector3.new(0.2, 2, 2)
	wave.CFrame = CFrame.new(pos.X, groundY + 0.3, pos.Z) * CFrame.Angles(0, 0, math.rad(90))
	wave.Parent = workspace
	TweenService
		:Create(wave, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { Size = Vector3.new(0.2, 36, 36), Transparency = 1 })
		:Play()
	task.delay(0.5, function()
		wave:Destroy()
	end)

	local t0 = os.clock()
	local last = t0
	local parts, cfs = {}, {}
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local dt = math.min(now - last, 0.05)
		last = now
		local t = now - t0
		table.clear(parts)
		table.clear(cfs)
		for _, b in bits do
			if b.part.Parent then
				b.vel += Vector3.new(0, -workspace.Gravity * 0.5 * dt, 0)
				b.pos += b.vel * dt
				if b.pos.Y < groundY + 0.6 then -- bounce, losing energy
					b.pos = Vector3.new(b.pos.X, groundY + 0.6, b.pos.Z)
					b.vel = Vector3.new(b.vel.X * 0.6, math.abs(b.vel.Y) * 0.35, b.vel.Z * 0.6)
				end
				b.rot = CFrame.Angles(b.spin.X * dt, b.spin.Y * dt, b.spin.Z * dt) * b.rot
				table.insert(parts, b.part)
				table.insert(cfs, CFrame.new(b.pos) * b.rot)
				if not b.coin and t > 0.6 then
					b.part.LocalTransparencyModifier = math.clamp((t - 0.6) / 0.6, 0, 1)
				end
			end
		end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		if t > 1.25 then
			conn:Disconnect()
			for _, b in bits do
				b.part:Destroy()
			end
		end
	end)
	-- coins -> screen coins into the money pill
	task.delay(0.8, function()
		local points = {} -- (viewport points = this gui's pixels: it ignores the GUI inset)
		for _, b in bits do
			if b.coin and b.part.Parent then
				local sp, onScreen = camera:WorldToViewportPoint(b.pos)
				if onScreen then
					table.insert(points, Vector2.new(sp.X, sp.Y))
				end
				b.part:Destroy()
			end
		end
		DiveReward.showReward(coins, drop, points)
	end)
end

return LandingBurst
