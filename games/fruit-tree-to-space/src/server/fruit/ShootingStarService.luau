--!strict
--[[
	ShootingStarService — SHOOTING STARS during a Meteor Shower (Config.ShootingStar).

	When WorldEventService starts the Meteors weather, every player with a plot gets
	Config.ShootingStar.PerPlayer stars at random moments of the shower. A star streaks down from
	the sky (with a trail), lands on OPEN GROUND of your plot (a raycast makes sure it never lands
	on a stall, a decoration or your tree) and glows there: a tall light pillar you can see from up
	the tree, sparkles and a countdown. Run to it and grab it (the prompt, or just touch it) before
	it fades: cash (x your next upgrade price) and sometimes a Mega drink. FREE (no odds involved).
	Only the plot's owner can grab it (checked here). A star whose owner left vanishes.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local PlotService = require(script.Parent.Parent.plots.PlotService)
local RewardUtil = require(script.Parent.Parent.rewards.RewardUtil)

local ShootingStarService = {}

local rng = Random.new()
local GOLD = Color3.fromRGB(255, 215, 80)
local folder: Folder? = nil

local function notify(player: Player, text: string)
	local remotes = ReplicatedStorage.SkyTree:FindFirstChild("Remotes")
	local r = remotes and remotes:FindFirstChild("Notify")
	if r and r:IsA("RemoteEvent") then
		r:FireClient(player, text)
	end
end

local function getFolder(): Folder
	if folder and folder.Parent then
		return folder
	end
	local f = Instance.new("Folder")
	f.Name = "ShootingStars"
	f.Parent = workspace
	folder = f
	return f
end

local function clock(s: number): string
	s = math.max(0, math.ceil(s))
	return string.format("%d:%02d", math.floor(s / 60), s % 60)
end

-- a free spot on the plot's ground (never on a stall, a decoration, the tree or a player)
local function landingSpot(plot: Model): Vector3?
	local S = Config.ShootingStar
	local center = PlotService.GetCenter(plot)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip: { Instance } = { getFolder() }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(skip, p.Character)
		end
	end
	params.FilterDescendantsInstances = skip
	for _ = 1, 20 do
		local a = rng:NextNumber() * math.pi * 2
		local r = rng:NextNumber(S.MinRadius, S.MaxRadius)
		local x, z = center.X + math.cos(a) * r, center.Z + math.sin(a) * r
		local hit = workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -460, 0), params)
		if hit and hit.Position.Y <= Config.PadTop + 2 and hit.Normal.Y > 0.9 then
			return hit.Position
		end
	end
	return nil
end

local function textLabel(parent: Instance, text: string, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.FontFace = Config.FONT
	l.TextScaled = true
	l.TextColor3 = color
	l.TextStrokeTransparency = 0
	l.Text = text
	l.Parent = parent
	return l
end

-- the glowing star: a neon core with a big facing the camera, sparkles, a trail for the
-- fall, a light pillar into the sky and a "Grab" prompt
local function makeStar(owner: Player): (BasePart, TextLabel, ProximityPrompt)
	local star = Instance.new("Part")
	star.Name = "ShootingStar"
	star.Shape = Enum.PartType.Ball
	star.Size = Vector3.new(2.4, 2.4, 2.4)
	star.Material = Enum.Material.Neon
	star.Color = GOLD
	star.Anchored = true
	star.CanCollide = false
	star.CastShadow = false
	star:SetAttribute("OwnerId", owner.UserId)

	local icon = Instance.new("BillboardGui")
	icon.Name = "Icon"
	icon.Size = UDim2.fromScale(7, 7) -- studs
	icon.LightInfluence = 0
	icon.MaxDistance = 600
	icon.Parent = star
	local ic = textLabel(icon, "⭐", Color3.new(1, 1, 1))
	ic.TextStrokeTransparency = 1

	local tag = Instance.new("BillboardGui")
	tag.Name = "Tag"
	tag.Size = UDim2.fromOffset(230, 64)
	tag.StudsOffset = Vector3.new(0, 5.5, 0)
	tag.MaxDistance = 260
	tag.LightInfluence = 0
	tag.Parent = star
	local label = textLabel(tag, "⭐ Shooting Star!", Color3.fromRGB(255, 240, 150))

	local light = Instance.new("PointLight")
	light.Color = GOLD
	light.Brightness = 3
	light.Range = 18
	light.Parent = star

	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Name = "Sparkles"
	sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparkles.Color = ColorSequence.new(GOLD, Color3.new(1, 1, 1))
	sparkles.LightEmission = 1
	sparkles.Rate = 18
	sparkles.Lifetime = NumberRange.new(0.8, 1.6)
	sparkles.Speed = NumberRange.new(2, 5)
	sparkles.SpreadAngle = Vector2.new(180, 180)
	sparkles.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 0) })
	sparkles.Parent = star

	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 1, 0)
	a0.Parent = star
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -1, 0)
	a1.Parent = star
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Color = ColorSequence.new(Color3.new(1, 1, 1), GOLD)
	trail.LightEmission = 1
	trail.FaceCamera = true
	trail.Lifetime = 0.6
	trail.Transparency = NumberSequence.new(0, 1)
	trail.Parent = star

	-- the light pillar (switched on once it has landed)
	local base = Instance.new("Attachment")
	base.Name = "PillarBase"
	base.Parent = star
	local top = Instance.new("Attachment")
	top.Name = "PillarTop"
	top.Position = Vector3.new(0, 160, 0)
	top.Parent = star
	local pillar = Instance.new("Beam")
	pillar.Name = "Pillar"
	pillar.Attachment0, pillar.Attachment1 = base, top
	pillar.Color = ColorSequence.new(GOLD)
	pillar.LightEmission = 1
	pillar.FaceCamera = true
	pillar.Width0, pillar.Width1 = 2.6, 1.2
	pillar.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
	pillar.Enabled = false
	pillar.Parent = star

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "StarPrompt"
	prompt.ActionText = "Grab"
	prompt.ObjectText = "⭐ Shooting Star"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Enabled = false
	prompt.Parent = star
	return star, label, prompt
end

-- drop ONE star on this player's plot (also the Studio dev command {"cmd":"stars"})
function ShootingStarService.Drop(owner: Player): boolean
	local S = Config.ShootingStar
	local plot = PlotService.GetPlot(owner)
	local spot = plot and landingSpot(plot)
	if not spot then
		return false
	end
	local star, label, prompt = makeStar(owner)
	local landed = CFrame.new(spot + Vector3.new(0, 2.2, 0))
	local side = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)).Unit * 90
	star.CFrame = CFrame.new(landed.Position + side + Vector3.new(0, 240, 0))
	star.Parent = getFolder()
	TweenService
		:Create(star, TweenInfo.new(S.FallTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = landed })
		:Play()
	notify(owner, "⭐ A shooting star fell on your plot! Grab it before it fades!")

	local taken = false
	local function grab(player: Player)
		if taken then
			return
		end
		if player ~= owner then
			notify(player, "⭐ That's " .. owner.DisplayName .. "'s star! Yours fall on your own plot.")
			return
		end
		taken = true
		local got = RewardUtil.Grant(player, S.Reward)
		if rng:NextNumber() < S.BonusChance then
			local bonus = RewardUtil.Grant(player, { Item = S.BonusItems[rng:NextInteger(1, #S.BonusItems)] })
			if bonus ~= "" then
				got = got .. ", " .. bonus
			end
		end
		notify(player, "⭐ Shooting Star! " .. got)
		-- a little burst, then gone
		prompt.Enabled = false
		local sp = star:FindFirstChild("Sparkles") :: ParticleEmitter?
		if sp then
			sp.Rate = 0
			sp.Speed = NumberRange.new(10, 22)
			sp:Emit(45)
		end
		star.Transparency = 1
		for _, d in star:GetDescendants() do
			if d:IsA("BillboardGui") or d:IsA("Beam") or d:IsA("PointLight") then
				d.Enabled = false
			end
		end
		task.delay(1.5, function()
			star:Destroy()
		end)
	end

	task.delay(S.FallTime, function()
		if not star.Parent or taken then
			return
		end
		-- landed: a puff of sparkles, the pillar switches on, it can be grabbed
		local sp = star:FindFirstChild("Sparkles") :: ParticleEmitter?
		if sp then
			sp:Emit(25)
		end
		local pillar = star:FindFirstChild("Pillar")
		if pillar and pillar:IsA("Beam") then
			pillar.Enabled = true
		end
		prompt.Enabled = true
		prompt.Triggered:Connect(grab)
		star.Touched:Connect(function(hit)
			local p = Players:GetPlayerFromCharacter(hit.Parent)
			if p == owner then
				grab(p)
			end
		end)
		local ends = os.clock() + S.Lifetime
		while star.Parent and not taken and os.clock() < ends and owner.Parent do
			label.Text = "⭐ Grab it! " .. clock(ends - os.clock())
			task.wait(1)
		end
		if star.Parent and not taken then -- faded away
			taken = true
			prompt.Enabled = false
			TweenService:Create(star, TweenInfo.new(1.2), { Transparency = 1, Size = Vector3.new(0.2, 0.2, 0.2) })
				:Play()
			task.delay(1.3, function()
				star:Destroy()
			end)
		end
	end)
	return true
end

-- the Meteor Shower started: PerPlayer stars on every plot, spread over the shower.
-- stillOn() = false once that shower is over (no more stars after it ends).
function ShootingStarService.Shower(duration: number, stillOn: () -> boolean)
	local S = Config.ShootingStar
	local slot = duration / S.PerPlayer
	for _, plot in PlotService.GetPlots() do
		local owner = PlotService.GetOwner(plot)
		if owner then
			for i = 1, S.PerPlayer do
				local t = (i - 1) * slot + rng:NextNumber(0.1, 0.75) * slot
				task.delay(t, function()
					if stillOn() and owner.Parent and PlotService.GetOwner(plot) == owner then
						ShootingStarService.Drop(owner)
					end
				end)
			end
		end
	end
end

return ShootingStarService
