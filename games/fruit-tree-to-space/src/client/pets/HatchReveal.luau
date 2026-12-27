--!strict
-- Plays the hatching, for one egg or many.

local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local hatchRemote = remotes:WaitForChild("Hatch")
local camera = workspace.CurrentCamera

local PetCards = require(script.Parent.PetCards)
local PetPictures = require(script.Parent.PetPictures)
local PetWindow = require(script.Parent.PetWindow)
local PetWindowOpening = require(script.Parent.PetWindowOpening)
local HatchStage = require(script.Parent.HatchStage)

local HatchReveal = {}

local function setEggModel(eggKey: string)
	if HatchStage.eggModel then
		HatchStage.eggModel:Destroy()
		HatchStage.eggModel = nil
	end
	local def = Config.Eggs[eggKey]
	-- a Golden Egg uses its normal egg's model, painted gold
	local src = HatchStage.eggModels
		and (
			HatchStage.eggModels:FindFirstChild(eggKey) or (def.Base and HatchStage.eggModels:FindFirstChild(def.Base))
		)
	HatchStage.fallbackEgg.Visible = src == nil
	if not src then
		HatchStage.fallbackEgg.BackgroundColor3 = def.Color
		return
	end
	local m = src:Clone()
	if def.Golden then
		PetCards.goldify(m)
	end
	m:PivotTo(CFrame.Angles(0, math.rad(-20), 0)) -- a 3/4 view shows the egg's pattern best
	m.Parent = HatchStage.eggVF
	HatchStage.eggModel = m
	HatchStage.fitCamera(HatchStage.eggCam, m, HatchStage.EGG_ASPECT, 1.1)
end

-- shell bits flying out when the egg pops
local function burstShell(color: Color3)
	for i = 1, 14 do
		local p = Instance.new("Frame")
		p.AnchorPoint = Vector2.new(0.5, 0.5)
		p.Position = UDim2.fromScale(0.5, 0.45)
		local s = math.random(12, 26) / 300
		p.Size = UDim2.fromScale(s, s * 0.8)
		p.BackgroundColor3 = (i % 3 == 0) and Color3.new(1, 1, 1) or color
		p.Rotation = math.random(0, 360)
		p.ZIndex = 5
		p.Parent = HatchStage.stage
		PetCards.corner(p, 6)
		local st = PetCards.stroke(p, PetCards.INK, 2)
		local ang = (i / 14) * math.pi * 2 + math.random() * 0.4
		local dist = 0.26 + math.random() * 0.16
		local info = TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(p, info, {
			Position = UDim2.fromScale(0.5 + math.cos(ang) * dist, 0.45 + math.sin(ang) * dist + 0.1),
			Rotation = p.Rotation + math.random(-220, 220),
			BackgroundTransparency = 1,
		}):Play()
		TweenService:Create(st, info, { Transparency = 1 }):Play()
		task.delay(0.8, function()
			p:Destroy()
		end)
	end
end

-- the egg show: drop in, 3 wobble rounds (faster + stronger, a new crack each time), POP
local function eggShow(eggKey: string, count: number)
	local egg = Config.Eggs[eggKey]
	HatchStage.rays.Visible = false
	HatchStage.petHolder:ClearAllChildren()
	HatchStage.resultName.Text, HatchStage.resultRarity.Text = "", ""
	HatchStage.tapText.Text = count > 1 and string.format("Hatching %d × %s...", count, egg.Name) or ""
	setEggModel(eggKey)
	for _, g in HatchStage.crackGroups do
		g.Visible = false
	end
	HatchStage.eggVF.Rotation, HatchStage.cracks.Rotation = 0, 0
	HatchStage.crackScale.Scale = math.max(0.1, HatchStage.stage.AbsoluteSize.Y * 0.56 / 360)
	HatchStage.eggVF.Visible, HatchStage.eggShadow.Visible = true, true
	HatchStage.countLabel.Text = count > 1 and ("x" .. count) or ""
	HatchStage.eggVF.Size = UDim2.fromScale(0.12, 0.14)
	TweenService:Create(
		HatchStage.eggVF,
		TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Size = HatchStage.EGG_SIZE }
	):Play()
	task.wait(0.55)
	for round = 1, 3 do
		local amp = 6 + round * 6
		local dt = math.max(0.06, 0.16 - round * 0.03)
		for i = 1, 3 + round do
			local a = (i % 2 == 0) and amp or -amp
			TweenService:Create(HatchStage.eggVF, TweenInfo.new(dt, Enum.EasingStyle.Sine), { Rotation = a }):Play()
			TweenService:Create(HatchStage.cracks, TweenInfo.new(dt, Enum.EasingStyle.Sine), { Rotation = a }):Play()
			task.wait(dt)
		end
		TweenService:Create(HatchStage.eggVF, TweenInfo.new(0.08), { Rotation = 0 }):Play()
		TweenService:Create(HatchStage.cracks, TweenInfo.new(0.08), { Rotation = 0 }):Play()
		HatchStage.crackGroups[round].Visible = true
		-- a little squash "bump" when it cracks
		HatchStage.eggVF.Size = UDim2.fromScale(0.5, 0.52)
		TweenService:Create(
			HatchStage.eggVF,
			TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Size = HatchStage.EGG_SIZE }
		):Play()
		task.wait(round < 3 and 0.4 or 0.3)
	end
	HatchStage.flash.BackgroundTransparency = 0
	TweenService:Create(HatchStage.flash, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
	HatchStage.eggVF.Visible, HatchStage.eggShadow.Visible = false, false
	for _, g in HatchStage.crackGroups do
		g.Visible = false
	end
	HatchStage.countLabel.Text = ""
	burstShell(egg.Color)
	task.wait(0.15)
end

local raysSpin: RBXScriptConnection? = nil
local function stopRays()
	if raysSpin then
		raysSpin:Disconnect()
		raysSpin = nil
	end
	HatchStage.rays.Visible = false
end

local function confettiFor(rarity: string)
	local order = Config.Rarities[rarity].Order
	if order >= Config.Rarities.Rare.Order then
		local confetti = ClientEvents.find("Confetti")
		if confetti then
			confetti:Fire(rarity == "Secret" and 160 or (order >= 4 and 90 or 40))
		end
	end
end

-- a ROBUX PET you just bought: no egg, just a flash, then the same big reveal
local function robuxShow()
	HatchStage.rays.Visible = false
	HatchStage.petHolder:ClearAllChildren()
	HatchStage.resultName.Text, HatchStage.resultRarity.Text, HatchStage.tapText.Text = "", "", ""
	for _, g in HatchStage.crackGroups do
		g.Visible = false
	end
	HatchStage.eggVF.Visible, HatchStage.eggShadow.Visible = false, false
	HatchStage.countLabel.Text = ""
	HatchStage.flash.BackgroundTransparency = 0
	TweenService:Create(HatchStage.flash, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
	task.wait(0.15)
end

-- ONE egg: the helper appears in full 3D with rays in its rarity color
local function playOne(eggKey: string, helperKey: string)
	local h = Config.Helpers[helperKey]
	if eggKey == "Robux" then
		robuxShow()
	else
		eggShow(eggKey, 1)
	end
	local rc = Config.Rarities[h.Rarity].Color
	local secret = h.Rarity == "Secret"
	for i, b in HatchStage.beams do
		-- SECRET: every beam a different rainbow color; GOLDEN: gold + rarity color beams
		b.BackgroundColor3 = secret and Color3.fromHSV((i - 1) / #HatchStage.beams, 0.75, 1)
			or (h.Golden and (i % 2 == 0 and Config.GoldenPet.Color or rc))
			or rc
	end
	HatchStage.glow.BackgroundColor3 = h.Golden and Config.GoldenPet.Color or rc
	HatchStage.rays.Visible = true
	local spin = 0
	raysSpin = RunService.RenderStepped:Connect(function(dt)
		spin += dt * 25
		for i, b in HatchStage.beams do
			b.Rotation = i * 15 + spin
		end
	end)
	local vf = PetPictures.petViewport(HatchStage.petHolder, helperKey, UDim2.fromScale(1, 1), UDim2.new(), 1.3)
	vf.Size = UDim2.fromScale(0.3, 0.3)
	vf.Position = UDim2.fromScale(0.35, 0.35)
	TweenService:Create(
		vf,
		TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Size = UDim2.fromScale(1, 1), Position = UDim2.new() }
	):Play()
	HatchStage.resultName.Text = (h.Golden and "✨ " or "") .. (secret and "🌈 SECRET! " or "") .. h.Name .. "!"
	HatchStage.resultRarity.Text = string.format(
		"%s%s  ·  💰 x%s  ·  Max Lv %d",
		h.Golden and "GOLDEN " or "",
		h.Rarity:upper(),
		PetWindow.powerText(Config.HelperPower(helperKey, 1)),
		Config.HelperMaxLevel(helperKey)
	)
	HatchStage.resultRarity.TextColor3 = rc
	HatchStage.tapText.Text = ""
	confettiFor(h.Golden and "Secret" or h.Rarity)
	task.wait(HatchStage.HR.MinShowSeconds)
	HatchStage.tapText.Text = "Tap to continue"
	HatchStage.waitClose(HatchStage.HR.AutoCloseSeconds)
	stopRays()
	HatchStage.petHolder:ClearAllChildren()
	HatchStage.resultName.Text, HatchStage.resultRarity.Text, HatchStage.tapText.Text = "", "", ""
end

-- MANY eggs: the egg show once, then the summary screen (stays until you press Awesome!)
local function playMany(eggKey: string, list: { string }, newKinds: { [number]: string })
	local egg = Config.Eggs[eggKey]
	eggShow(eggKey, #list)
	HatchStage.tapText.Text = ""
	local counts, kinds = {}, {}
	for _, hk in list do
		if not counts[hk] then
			table.insert(kinds, hk)
		end
		counts[hk] = (counts[hk] or 0) + 1
	end
	local isNew = {}
	for _, hk in newKinds do
		isNew[hk] = true
	end
	table.sort(kinds, function(a, b) -- rarest first, then the most copies
		local ra, rb = Config.Rarities[Config.Helpers[a].Rarity].Order, Config.Rarities[Config.Helpers[b].Rarity].Order
		if ra ~= rb then
			return ra > rb
		end
		return counts[a] > counts[b]
	end)
	for _, c in HatchStage.sumGrid:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local nNew = 0
	for i, hk in kinds do
		if isNew[hk] then
			nNew += 1
		end
		HatchStage.summaryCard(hk, counts[hk], isNew[hk] == true, i)
	end
	HatchStage.sumTitle.Text = string.format("%s %d × %s", egg.Icon, #list, egg.Name)
	HatchStage.sumSub.Text = string.format(
		"You got %d helper%s · %d kind%s%s",
		#list,
		#list == 1 and "" or "s",
		#kinds,
		#kinds == 1 and "" or "s",
		nNew > 0 and string.format(" · %d NEW!", nNew) or ""
	)
	local vs = camera.ViewportSize
	local fit = math.clamp(
		math.min(
			(vs.X - 20) / HatchStage.SUM_W,
			(vs.Y - game:GetService("GuiService"):GetGuiInset().Y - 24) / HatchStage.SUM_H
		),
		0.4,
		1
	)
	HatchStage.sumScale.Scale = fit * 0.6
	HatchStage.summary.Visible = true
	TweenService
		:Create(
			HatchStage.sumScale,
			TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = fit }
		)
		:Play()
	confettiFor(Config.Helpers[kinds[1]].Rarity)
	HatchStage.okText.Text = "..."
	HatchStage.okBtn.BackgroundColor3 = PetCards.rgb(85, 85, 100)
	task.wait(HatchStage.HR.SummaryMinSeconds)
	HatchStage.okText.Text = "Awesome!"
	HatchStage.okBtn.BackgroundColor3 = PetCards.rgb(70, 215, 60)
	HatchStage.waitClose(nil)
	HatchStage.summary.Visible = false
	for _, c in HatchStage.sumGrid:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

local queue: { any } = {}
local running = false
local function runQueue()
	if running then
		return
	end
	running = true
	local reopen = PetWindow.gui.Enabled -- bring the egg window back afterwards (to hatch again)
	PetWindow.gui.Enabled = false
	HatchStage.reveal.Enabled = true
	HatchStage.lockInput(true)
	task.wait() -- let the stage get its size first
	while #queue > 0 do
		local job = table.remove(queue, 1)
		local ok, err = pcall(function()
			if job.many then
				playMany(job.egg, job.list, job.new)
			else
				playOne(job.egg, job.hk)
			end
		end)
		if not ok then
			warn("[Hatch] reveal failed:", err)
		end
	end
	HatchStage.lockInput(false)
	stopRays()
	HatchStage.reveal.Enabled = false
	running = false
	if reopen and PetWindowOpening.openStall and PetWindowOpening.openStall.Parent then
		PetWindow.gui.Enabled = true
		PetWindow.selectTab(PetWindow.selected)
	end
end
hatchRemote.OnClientEvent:Connect(function(eggKey: string, a: any, b: any)
	if not Config.Eggs[eggKey] and eggKey ~= "Robux" then
		return
	end -- ("Robux" = a Robux pet you bought: no egg)
	if typeof(a) == "table" then
		local list = {}
		for _, k in a do
			if typeof(k) == "string" and Config.Helpers[k] then
				table.insert(list, k)
			end
		end
		if #list == 0 then
			return
		end
		local new = {}
		if typeof(b) == "table" then
			for _, k in b do
				if typeof(k) == "string" and Config.Helpers[k] then
					table.insert(new, k)
				end
			end
		end
		table.insert(queue, { many = true, egg = eggKey, list = list, new = new })
	elseif typeof(a) == "string" and Config.Helpers[a] then
		table.insert(queue, { egg = eggKey, hk = a })
	else
		return
	end
	task.spawn(runQueue)
end)

return HatchReveal
