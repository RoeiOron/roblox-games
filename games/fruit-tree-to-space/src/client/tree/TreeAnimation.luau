--!strict
-- Growing and changing trees, for every player's plot.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local player = Players.LocalPlayer

local ClimbFlag = require(script.Parent.Parent.hud.ClimbFlag)
local TopBar = require(script.Parent.Parent.hud.TopBar)
local Messages = require(script.Parent.Parent.hud.Messages)
local GoalTracker = require(script.Parent.Parent.hud.GoalTracker)

local TreeAnimation = {}

-- GROWTH ANIMATIONS (runs for every plot, so you also see other players' trees grow)
local function burst(position: Vector3, color: Color3, amount: number, speed: number)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(1, 1, 1)
	p.Position = position
	p.Parent = workspace
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(color)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0) })
	e.Speed = NumberRange.new(speed * 0.5, speed)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Lifetime = NumberRange.new(0.8, 1.4)
	e.Acceleration = Vector3.new(0, -25, 0)
	e.Rate = 0
	e.Parent = p
	e:Emit(amount)
	task.delay(2, function()
		p:Destroy()
	end)
end

local function animateTree(tree: Model, plot: Model)
	-- The server built the FINAL tree. Here we make it look like it grows:
	--   * the Crown (top section) + TopStand + label start low and rise to their place,
	--   * trunk planks between the start line and the crown are cut every frame so the
	--     trunk "builds up" right under the rising crown (no overlapping copies),
	--   * branches and sky props pop in when the crown passes them.
	-- Grow  = crown starts at the OLD top (tree gets taller from the top)
	-- Evolve/Plant = crown starts at the ground (a whole new tree shoots up)
	local animType = tree:GetAttribute("AnimType")
	local built = tree:GetAttribute("BuiltAt") or 0
	if animType == "" or workspace:GetServerTimeNow() - built > 2 then
		return -- old tree (e.g. we just joined): no animation
	end
	local column = tree:FindFirstChild("Column")
	local bodyF = column and column:FindFirstChild("Body")
	local crownF = column and column:FindFirstChild("Crown")
	if not (bodyF and crownF) then
		return
	end

	local height = tree:GetAttribute("Height") or 0
	local bottomY = tree:GetAttribute("TrunkBottomY") or 0
	local fillTop = tree:GetAttribute("FillTopY") or bottomY
	local radius = tree:GetAttribute("TrunkRadius") or 8
	local isGrow = animType == "Grow"
	local isPlant = animType == "Plant"
	local rise = isGrow and (tree:GetAttribute("AnimDelta") or 0) or (fillTop - bottomY)
	if rise <= 0 then
		return
	end
	local fromY = fillTop - rise -- where the crown's bottom starts
	local duration = isGrow and 1.6 or (isPlant and 3.6 or 2.8)
	local style = isGrow and Enum.EasingStyle.Back or Enum.EasingStyle.Quint

	-- 1) parts that ride with the crown
	local movers, moverFinals = {}, {}
	for _, d in crownF:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(movers, d)
			table.insert(moverFinals, d.CFrame)
		end
	end
	for _, name in { "TopStand", "LabelAnchor" } do
		local p = tree:FindFirstChild(name)
		if p then
			table.insert(movers, p)
			table.insert(moverFinals, p.CFrame)
		end
	end

	-- 2) trunk planks above the start line: cut to the crown's height every frame
	local planks = {}
	local trunkF = bodyF:FindFirstChild("Trunk")
	if trunkF then
		for _, p in trunkF:GetChildren() do
			if p:IsA("BasePart") then
				local b, t = p.Position.Y - p.Size.Y / 2, p.Position.Y + p.Size.Y / 2
				if t > fromY + 0.05 then
					table.insert(planks, { part = p, cf = p.CFrame, size = p.Size, bottom = b, top = t })
				end
			end
		end
	end

	-- 3) things that pop in when the crown passes them (branches, sky props)
	local pops = {}
	local decorF = bodyF:FindFirstChild("Decor")
	if decorF then
		for _, d in decorF:GetDescendants() do
			if d:IsA("BasePart") and d.Position.Y > fromY then
				table.insert(pops, { part = d, y = d.Position.Y })
			end
		end
	end
	local sky = tree:FindFirstChild("Sky")
	if sky then
		for _, prop in sky:GetChildren() do
			local root = prop:FindFirstChild("Root")
			local base = root and root:GetAttribute("BaseCF")
			if base and base.Y > fromY then
				for _, d in prop:GetDescendants() do
					if d:IsA("BasePart") and d ~= root then
						table.insert(pops, { part = d, y = base.Y - 20 })
					end
				end
			end
		end
	end

	local center = plot:GetAttribute("Center")
	local mine = plot == GoalTracker.getPlot()

	-- my character rides up if I'm standing on / climbing near the top
	local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local carry = false
	if isGrow and myRoot then
		local flat = Vector3.new(myRoot.Position.X - center.X, 0, myRoot.Position.Z - center.Z)
		carry = flat.Magnitude < radius + 8 and myRoot.Position.Y > fromY - 2
	end

	-- effects at the start
	if isGrow then
		burst(Vector3.new(center.X, fromY + 10, center.Z), Color3.fromRGB(90, 200, 90), 45, 30)
		if mine then
			Messages.banner(
				"+" .. Config.FormatHeight(rise, TopBar.imperial()) .. "!",
				Color3.fromRGB(140, 255, 120),
				64
			)
		end
	else
		burst(Vector3.new(center.X, bottomY + 2, center.Z), Color3.fromRGB(120, 85, 50), isPlant and 140 or 90, 40)
		if mine then
			local def = Config.Trees[tree:GetAttribute("Tier")]
			if isPlant then
				Messages.banner("🌱 Your " .. def.Name .. " is growing! 🌱", Color3.fromRGB(150, 255, 120), 56)
			else
				Messages.banner("✨ NEW TREE: " .. def.Name .. "! ✨", Color3.fromRGB(255, 220, 90), 54)
			end
		end
	end

	-- a glowing sparkle "tip" that follows the crown while it rises
	local tip = Instance.new("Part")
	tip.Anchored = true
	tip.CanCollide = false
	tip.CanQuery = false
	tip.CanTouch = false
	tip.Transparency = 1
	tip.Size = Vector3.new(radius * 2, 1, radius * 2)
	tip.CFrame = CFrame.new(center.X, fromY, center.Z)
	tip.Parent = workspace
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkle.Color = ColorSequence.new(Color3.fromRGB(255, 255, 180), Color3.fromRGB(140, 255, 120))
	sparkle.Size = NumberSequence.new(isPlant and 2.2 or 1.4, 0)
	sparkle.Lifetime = NumberRange.new(0.6, 1.2)
	sparkle.Speed = NumberRange.new(6, 14)
	sparkle.SpreadAngle = Vector2.new(180, 180)
	sparkle.Rate = isPlant and 160 or 70
	sparkle.LightEmission = 1
	sparkle.Parent = tip
	local glow = Instance.new("PointLight")
	glow.Color = Color3.fromRGB(200, 255, 170)
	glow.Brightness = isPlant and 4 or 2
	glow.Range = 30
	glow.Parent = tip

	-- cinematic camera for the first planting: orbit + follow the crown up
	local camera = workspace.CurrentCamera
	local cinematic = isPlant and mine and camera ~= nil
	if cinematic then
		camera.CameraType = Enum.CameraType.Scriptable
	end

	local start = os.clock()
	local cfs = table.create(#movers)
	local lastOffset = -rise
	local conn
	conn = RunService.RenderStepped:Connect(function()
		if not tree.Parent then
			conn:Disconnect()
			tip:Destroy()
			if cinematic then
				camera.CameraType = Enum.CameraType.Custom
			end
			return
		end
		local t = math.clamp((os.clock() - start) / duration, 0, 1)
		local e = TweenService:GetValue(t, style, Enum.EasingDirection.Out)
		local offset = -rise * (1 - e)
		local crownNow = fillTop + offset

		-- crown, stand and label
		local shift = Vector3.new(0, offset, 0)
		for i, cf in moverFinals do
			cfs[i] = cf + shift
		end
		workspace:BulkMoveTo(movers, cfs, Enum.BulkMoveMode.FireCFrameChanged)

		-- trunk builds up under the crown
		for _, pk in planks do
			local p = pk.part
			local visTop = math.min(pk.top, crownNow)
			if visTop <= pk.bottom + 0.05 then
				p.LocalTransparencyModifier = 1
			else
				p.LocalTransparencyModifier = 0
				if visTop < pk.top - 0.01 then
					p.Size = Vector3.new(pk.size.X, visTop - pk.bottom, pk.size.Z)
					p.CFrame = pk.cf.Rotation + Vector3.new(pk.cf.X, (pk.bottom + visTop) / 2, pk.cf.Z)
				elseif p.Size ~= pk.size then
					p.Size = pk.size
					p.CFrame = pk.cf
				end
			end
		end
		for _, pp in pops do
			pp.part.LocalTransparencyModifier = crownNow >= pp.y and 0 or 1
		end

		tip.CFrame = CFrame.new(center.X, crownNow + 4, center.Z)

		-- carry me with the crown
		if carry and player.Character then
			player.Character:PivotTo(player.Character:GetPivot() + Vector3.new(0, offset - lastOffset, 0))
			if myRoot then
				myRoot.AssemblyLinearVelocity =
					Vector3.new(myRoot.AssemblyLinearVelocity.X, 0, myRoot.AssemblyLinearVelocity.Z)
			end
		end
		lastOffset = offset

		if cinematic then
			local ang = 0.6 + t * 2.2
			local dist = 70 + (crownNow - bottomY) * 0.45
			local camY = bottomY + 12 + (crownNow - bottomY) * 0.6
			local pos = Vector3.new(center.X + math.cos(ang) * dist, camY, center.Z + math.sin(ang) * dist)
			camera.CFrame = CFrame.lookAt(pos, Vector3.new(center.X, crownNow - 6, center.Z))
		elseif mine then
			-- small camera shake for the owner
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				local s = (1 - t) * 0.25
				hum.CameraOffset = t < 1 and Vector3.new(math.random() * s - s / 2, math.random() * s - s / 2, 0)
					or Vector3.zero
			end
		end

		if t >= 1 then
			conn:Disconnect()
			workspace:BulkMoveTo(movers, moverFinals, Enum.BulkMoveMode.FireCFrameChanged)
			for _, pk in planks do
				pk.part.Size = pk.size
				pk.part.CFrame = pk.cf
				pk.part.LocalTransparencyModifier = 0
			end
			for _, pp in pops do
				pp.part.LocalTransparencyModifier = 0
			end
			sparkle.Enabled = false
			glow.Enabled = false
			task.delay(1.5, function()
				tip:Destroy()
			end)
			burst(
				Vector3.new(center.X, bottomY + height, center.Z),
				Color3.fromRGB(90, 200, 90),
				isPlant and 90 or 50,
				30
			)
			-- GROWTH LAUNCH: rode the growth standing on top? You're thrown up and over into the tree's DIVE
			-- TUNNEL (right above it at the top of the arc) -> a dive all the way down (Dive). Climbers
			-- just keep climbing.
			if carry and not ClimbFlag.climbing and myRoot and myRoot.Parent then
				local axis = Config.DiveTunnelAxis(center, radius)
				local flat = Vector3.new(axis.X - myRoot.Position.X, 0, axis.Z - myRoot.Position.Z)
				local up = Config.Dive.LaunchUp
				local tApex = up / workspace.Gravity
				myRoot.AssemblyLinearVelocity = flat / tApex + Vector3.new(0, up, 0)
				-- (local only) Dive starts the dive in this plot's tunnel at the top of the arc
				player:SetAttribute("LaunchPlot", plot.Name)
				player:SetAttribute("LaunchedAt", os.clock())
				Messages.banner("🚀 LAUNCH!", Color3.fromRGB(120, 220, 255), 58)
			end
			if isPlant and mine then
				Messages.banner(
					"🌳 " .. Config.FormatHeight(height, TopBar.imperial()) .. " tall!",
					Color3.fromRGB(140, 255, 120),
					60
				)
			end
			if cinematic then
				task.delay(1.2, function()
					camera.CameraType = Enum.CameraType.Custom
				end)
			end
		end
	end)
end

-- EVOLVE, part 1: the server marks the old tree "Dissolve" and waits ~1.6 s before
-- building the new one. Meanwhile every piece of the old tree flies up and out,
-- spins and fades - the top goes first, like it bursts into bits in the air.
local function dissolveTree(tree: Model, plot: Model)
	local center = plot:GetAttribute("Center")
	if not center then
		return
	end
	local bottom = tree:GetAttribute("TrunkBottomY") or 0
	local height = math.max(tree:GetAttribute("Height") or 100, 1)
	local rng = Random.new()
	local parts, starts, vels, spins, delays = {}, {}, {}, {}, {}
	local fades = {}
	local column = tree:FindFirstChild("Column")
	for _, d in column and column:GetDescendants() or {} do
		if d:IsA("BasePart") then
			local i = #parts + 1
			parts[i] = d
			starts[i] = d.CFrame
			local out = Vector3.new(d.Position.X - center.X, 0, d.Position.Z - center.Z)
			out = out.Magnitude > 0.1 and out.Unit or Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)).Unit
			vels[i] = out * rng:NextNumber(12, 40)
				+ Vector3.new(rng:NextNumber(-10, 10), rng:NextNumber(30, 70), rng:NextNumber(-10, 10))
			spins[i] = Vector3.new(rng:NextNumber(-5, 5), rng:NextNumber(-5, 5), rng:NextNumber(-5, 5))
			local frac = math.clamp((d.Position.Y - bottom) / height, 0, 1)
			delays[i] = (1 - frac) * 0.45 + rng:NextNumber(0, 0.15) -- the top goes first
		end
	end
	-- sky props and the label just fade out (they are moved by other scripts)
	local sky = tree:FindFirstChild("Sky")
	for _, d in sky and sky:GetDescendants() or {} do
		if d:IsA("BasePart") then
			table.insert(fades, d)
		end
	end
	local anchor = tree:FindFirstChild("LabelAnchor")
	local label = anchor and anchor:FindFirstChildOfClass("BillboardGui")
	if label then
		label.Enabled = false
	end

	-- sparkle bursts along the trunk
	for k = 0, 4 do
		burst(Vector3.new(center.X, bottom + height * k / 4, center.Z), Color3.fromRGB(255, 240, 150), 40, 45)
	end
	if plot == GoalTracker.getPlot() then
		Messages.banner("✨ EVOLVING... ✨", Color3.fromRGB(255, 220, 90), 54)
	end

	local start = os.clock()
	local cfs = table.create(#parts)
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - start
		if not tree.Parent or t > 2 then
			conn:Disconnect()
			return
		end
		for i, p in parts do
			local lt = math.max(0, t - delays[i])
			local r = spins[i] * lt
			cfs[i] = (starts[i] + vels[i] * lt + Vector3.new(0, -10 * lt * lt, 0)) * CFrame.Angles(r.X, r.Y, r.Z)
			p.LocalTransparencyModifier = math.clamp(lt / 0.9, 0, 1)
		end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		local f = math.clamp(t / 0.8, 0, 1)
		for _, p in fades do
			p.LocalTransparencyModifier = f
		end
	end)
end

local function watchTree(tree: Instance, plot: Model)
	if not tree:IsA("Model") then
		return
	end
	tree:GetAttributeChangedSignal("Dissolve"):Connect(function()
		dissolveTree(tree, plot)
	end)
end

function TreeAnimation.watchPlotTrees(plot: Model)
	local folder = plot:WaitForChild("Tree")
	for _, tree in folder:GetChildren() do
		watchTree(tree, plot)
	end
	folder.ChildAdded:Connect(function(tree)
		if tree:IsA("Model") then
			watchTree(tree, plot)
			-- let the whole model arrive, then animate
			task.defer(animateTree, tree, plot)
		end
	end)
end

return TreeAnimation
