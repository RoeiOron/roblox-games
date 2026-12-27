--!strict
-- Builds the weapon booth.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local RagdollService = require(script.Parent.Parent.ragdoll.RagdollService)

local WeaponState = require(script.Parent.WeaponState)

local WeaponBooth = {}

-- the booth (a stall on the World Tree plaza)
local lastReset: number? = nil
function WeaponBooth.buildBooth(deg: number, index: number)
	local wt = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("WorldTree")
	local c = wt and wt:GetAttribute("Center")
	local center = typeof(c) == "Vector3" and Vector3.new(c.X, 0, c.Z) or Vector3.zero
	local angle = math.rad(deg)
	local at = center + Vector3.new(math.cos(angle), 0, math.sin(angle)) * (Config.Weapons.BoothRadius or 64)
	local hit = workspace:Raycast(at + Vector3.new(0, 80, 0), Vector3.new(0, -200, 0))
	local y = hit and hit.Position.Y or 0.5
	local base = CFrame.lookAt(Vector3.new(at.X, y, at.Z), Vector3.new(center.X, y, center.Z))
	local booth = Instance.new("Model")
	booth.Name = index == 1 and "WeaponsBooth" or ("WeaponsBooth" .. index)
	local function part(name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = base * cf
		p.Color = color
		p.Material = mat or Enum.Material.SmoothPlastic
		p.Anchored = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = booth
		return p
	end
	local wood = Color3.fromRGB(150, 95, 55)
	local counter = part("Counter", Vector3.new(16, 3.2, 3), CFrame.new(0, 1.6, 0), wood, Enum.Material.Wood)
	part("Top", Vector3.new(16.6, 0.4, 3.6), CFrame.new(0, 3.4, 0), Color3.fromRGB(110, 70, 40), Enum.Material.Wood)
	for _, x in { -7.8, 7.8 } do
		part("Post", Vector3.new(0.6, 9, 0.6), CFrame.new(x, 4.5, 1.2), wood, Enum.Material.Wood)
	end
	-- a striped roof
	for i = 0, 7 do
		part(
			"Roof",
			Vector3.new(2.2, 0.3, 5),
			CFrame.new(-7.7 + i * 2.2, 9.1, 0.4) * CFrame.Angles(math.rad(-12), 0, 0),
			i % 2 == 0 and Color3.fromRGB(230, 60, 60) or Color3.fromRGB(250, 245, 235)
		)
	end
	local sign =
		part("Sign", Vector3.new(9, 2.2, 0.3), CFrame.new(0, 7.2, -0.3), Color3.fromRGB(40, 30, 25), Enum.Material.Wood)
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.LightInfluence = 0
	sg.Parent = sign
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.FontFace = Config.FONT
	l.TextScaled = true
	l.TextColor3 = Color3.fromRGB(255, 220, 80)
	l.Text = "🗡️ WEAPONS"
	l.Parent = sg
	local s = Instance.new("UIStroke")
	s.Thickness = 3
	s.Parent = l
	-- the weapons on show (the real models, on the counter)
	local src = ServerStorage:FindFirstChild("RagdollWeapons")
	for i, k in WeaponState.W.Order do
		local w = WeaponState.W[k]
		local m = src and src:FindFirstChild(w.Model or k)
		local mesh = m and (m:IsA("BasePart") and m or m:FindFirstChildWhichIsA("BasePart", true))
		if mesh then
			local c2 = mesh:Clone()
			for _, x in c2:GetChildren() do
				if not (x:IsA("SpecialMesh") or x:IsA("SurfaceAppearance")) then
					x:Destroy()
				end
			end
			c2.Anchored = true
			c2.CanCollide = false
			c2.CFrame = base
				* CFrame.new(-6.5 + (i - 1) * 2.6, 3.6 + c2.Size.Y / 2, 0)
				* CFrame.Angles(0, math.rad(25), 0)
			c2.Parent = booth
		end
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "OpenWeapons"
	prompt.ActionText = "Weapons"
	prompt.ObjectText = "🗡️ Booth"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.Parent = counter
	-- reset the dummies (the only way chopped / dead ones come back, besides the timer)
	local post = booth:FindFirstChild("Post") :: BasePart?
	local reset = Instance.new("ProximityPrompt")
	reset.Name = "ResetDummies"
	reset.ActionText = "Reset dummies"
	reset.ObjectText = "🔄"
	reset.HoldDuration = 0.6
	reset.MaxActivationDistance = 12
	reset.RequiresLineOfSight = false
	reset.KeyboardKeyCode = Enum.KeyCode.Q
	reset.UIOffset = Vector2.new(0, -60)
	reset.Parent = post or counter
	reset.Triggered:Connect(function(who)
		local now = os.clock()
		if now - (lastReset or -1e9) < (Config.Weapons.ResetCooldown or 20) then
			return
		end
		lastReset = now
		if RagdollService.ResetDummies then
			RagdollService.ResetDummies()
			WeaponState.fx:FireAllClients("Reset", who.DisplayName)
		end
	end)
	booth.Parent = workspace
	return booth
end

return WeaponBooth
