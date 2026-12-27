--!strict
-- The hatch on screen: the egg opens, then the pets are shown one by one.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local HudController = require(script.Parent.Parent.hud.HudController)
local PetUi = require(script.Parent.PetUi)
local SettingsController = require(script.Parent.Parent.ui.SettingsController)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local HatchState = require(script.Parent.HatchState)
local HatchPanel = require(script.Parent.HatchPanel)

local HatchReveal = {}

-- Reveal
local function sparks(x: number, y: number, count: number, factor: number)
	for _ = 1, count do
		local size = (
			HatchState.H.SparkSize.Min + math.random() * (HatchState.H.SparkSize.Max - HatchState.H.SparkSize.Min)
		) * factor
		local dot = Instance.new("Frame")
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Size = UDim2.fromOffset(size, size)
		dot.Position = UDim2.new(0.5, x, 0.5, y)
		dot.BackgroundColor3 = HatchState.H.SparkColors[math.random(1, #HatchState.H.SparkColors)]
		dot.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = dot
		dot.Parent = HatchState.stage
		local angle = math.random() * math.pi * 2
		local travel = (
			HatchState.H.SparkTravel.Min
			+ math.random() * (HatchState.H.SparkTravel.Max - HatchState.H.SparkTravel.Min)
		) * factor
		local seconds = HatchState.H.SparkSeconds * (0.7 + math.random() * 0.6)
		UiKit.Tween(dot, seconds, {
			Position = UDim2.new(0.5, x + math.cos(angle) * travel, 0.5, y + math.sin(angle) * travel),
			BackgroundTransparency = 1,
		}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		task.delay(seconds + 0.1, function()
			dot:Destroy()
		end)
	end
end

local function makeCard(petId: string, size: Vector2, x: number): (Frame, UIScale)
	local pet = Config.Pets[petId]
	local color = PetUi.RarityColor(petId)

	local card = Instance.new("Frame")
	card.Name = "Reveal_" .. petId
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.new(0.5, x, 0.5, 0)
	card.Size = UDim2.fromOffset(size.X, size.Y)
	card.BackgroundColor3 = HatchState.H.CardColor
	card.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, HatchState.STYLE.CornerRadius * 1.5)
	corner.Parent = card
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = 5
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = card
	local scale = Instance.new("UIScale")
	scale.Scale = 0
	scale.Parent = card

	local viewportBox = Instance.new("Frame")
	viewportBox.BackgroundTransparency = 1
	viewportBox.Position = UDim2.fromScale(0.05, 0.04)
	viewportBox.Size = UDim2.fromScale(0.9, 0.56)
	viewportBox.Parent = card
	local viewport = PetUi.Viewport(viewportBox, petId)
	if not viewport then
		local fallback = PetUi.Label(viewportBox, "🐾", UDim2.fromScale(1, 1))
		fallback.TextColor3 = color
	end

	local name = PetUi.Label(card, pet.Name, UDim2.fromScale(0.92, 0.14), UDim2.fromScale(0.04, 0.62))
	name.TextColor3 = color
	local bonus = PetUi.Label(
		card,
		UiKit.Fill(HatchState.H.BonusFormat, { bonus = Format.Times(1 + pet.Bonus) }),
		UDim2.fromScale(0.92, 0.13),
		UDim2.fromScale(0.04, 0.77)
	)
	bonus.TextColor3 = HatchState.H.BonusColor
	local rarityLabel =
		PetUi.Label(card, string.upper(pet.Rarity), UDim2.fromScale(0.6, 0.09), UDim2.fromScale(0.2, 0.9))
	rarityLabel.TextColor3 = color
	card.Parent = HatchState.stage
	return card, scale
end

-- One result: eggs shake, pop, cards fly in, wait for a tap.
local function reveal(eggId: string, results: { any })
	local count = math.clamp(#results, 1, 3)
	local factor = math.max(HudController.ScaleFor(HatchState.overlayGui.AbsoluteSize), HatchState.H.MinFactor)
	local lowFx = SettingsController.Get("lowFx")
	local cardSize: Vector2 = (if count > 1 then HatchState.H.TripleCardSize else HatchState.H.CardSize) * factor
	local eggHeight = (if count > 1 then HatchState.H.TripleEggHeight else HatchState.H.EggHeight) * factor
	local slotWidth = cardSize.X + HatchState.H.EggGap * factor

	HatchState.stage:ClearAllChildren()
	HatchState.hint.Visible = false
	HatchState.overlay.Visible = true
	HatchState.overlay.BackgroundTransparency = 1
	UiKit.Tween(HatchState.overlay, HatchState.H.FadeSeconds, { BackgroundTransparency = HatchState.H.DimTransparency })

	local xs: { number } = {}
	local eggs: { { frame: Frame, scale: UIScale } } = {}
	for i = 1, count do
		local x = (i - (count + 1) / 2) * slotWidth
		xs[i] = x
		local egg = HatchPanel.makeEgg(HatchState.stage, eggId, eggHeight)
		egg.Position = UDim2.new(0.5, x, 0.5, 0)
		local scale = Instance.new("UIScale")
		scale.Parent = egg
		table.insert(eggs, { frame = egg, scale = scale })
	end

	-- shake 3 times
	task.wait(HatchState.H.FadeSeconds)
	for shake = 1, HatchState.H.EggShakes do
		for _, direction in ipairs({ 1, -1 }) do
			for _, egg in ipairs(eggs) do
				UiKit.Tween(egg.frame, HatchState.H.ShakeSeconds, { Rotation = HatchState.H.ShakeAngle * direction })
				UiKit.Tween(egg.scale, HatchState.H.ShakeSeconds, { Scale = 1 + HatchState.H.ShakeGrow * shake })
			end
			task.wait(HatchState.H.ShakeSeconds)
		end
	end

	-- pop
	PetUi.PlaySound("Hatch")
	local burst = if lowFx
		then math.max(3, math.floor(HatchState.H.SparkCount * Config.LaunchFx.LowFxFactor))
		else HatchState.H.SparkCount
	for i, egg in ipairs(eggs) do
		UiKit.Tween(egg.frame, HatchState.H.PopSeconds, { Rotation = 0, BackgroundTransparency = 1 })
		UiKit.Tween(egg.scale, HatchState.H.PopSeconds, { Scale = 1.5 })
		for _, child in ipairs(egg.frame:GetChildren()) do
			if child:IsA("Frame") then
				UiKit.Tween(child, HatchState.H.PopSeconds, { BackgroundTransparency = 1 })
			elseif child:IsA("UIStroke") then
				UiKit.Tween(child, HatchState.H.PopSeconds, { Transparency = 1 })
			end
		end
		sparks(xs[i], 0, burst, factor)
	end
	task.wait(HatchState.H.PopSeconds)
	for _, egg in ipairs(eggs) do
		egg.frame:Destroy()
	end

	-- cards
	local cards: { UIScale } = {}
	for i = 1, count do
		local petId = results[i].id
		local _, scale = makeCard(petId, cardSize, xs[i])
		table.insert(cards, scale)
		UiKit.Tween(scale, HatchState.H.CardPopSeconds, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		local rarity = Config.Rarities[Config.Pets[petId].Rarity]
		if not lowFx and rarity.Order >= HatchState.H.LegendaryOrder then
			sparks(xs[i], 0, HatchState.H.SparkCount * 2, factor * 1.4)
		end
		if i < count then
			task.wait(HatchState.H.CardStagger)
		end
	end
	task.wait(HatchState.H.CardPopSeconds)

	-- wait for a tap
	local dismissed = false
	local connection = HatchState.catcher.Activated:Connect(function()
		dismissed = true
	end)
	HatchState.hint.Text = HatchState.H.TapHint
	HatchState.hint.Visible = true
	local started = os.clock()
	while not dismissed and os.clock() - started < HatchState.H.AutoCloseSeconds do
		task.wait(0.05)
	end
	connection:Disconnect()

	HatchState.hint.Visible = false
	for _, scale in ipairs(cards) do
		UiKit.Tween(scale, HatchState.H.FadeSeconds, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	end
	UiKit.Tween(HatchState.overlay, HatchState.H.FadeSeconds, { BackgroundTransparency = 1 })
	task.wait(HatchState.H.FadeSeconds)
	HatchState.stage:ClearAllChildren()
	HatchState.overlay.Visible = false
end

local function drain()
	HatchState.animating = true
	while #HatchState.queue > 0 do
		local item = table.remove(HatchState.queue, 1) :: { eggId: string, results: { any } }
		local ok, err = pcall(reveal, item.eggId, item.results)
		if not ok then
			warn(`[HatchController] reveal failed: {err}`)
			HatchState.stage:ClearAllChildren()
			HatchState.overlay.Visible = false
		end
	end
	HatchState.animating = false
	HatchState.busy = false
	HatchPanel.refreshPanel()
end

function HatchReveal.onResult(eggId: any, results: any)
	if type(eggId) ~= "string" or type(results) ~= "table" then
		return
	end
	local valid: { any } = {}
	for _, entry in ipairs(results) do
		if type(entry) == "table" and type(entry.id) == "string" and Config.Pets[entry.id] then
			table.insert(valid, entry)
		end
	end
	if #valid == 0 then
		return
	end
	HatchState.waitToken += 1 -- the answer arrived: the timeout must not free the buttons mid-animation
	table.insert(HatchState.queue, { eggId = eggId, results = valid })
	if not HatchState.animating then
		task.spawn(drain)
	end
end

function HatchReveal.buildOverlay()
	HatchState.overlayGui = Instance.new("ScreenGui")
	HatchState.overlayGui.Name = "HatchUI"
	HatchState.overlayGui.ResetOnSpawn = false
	HatchState.overlayGui.IgnoreGuiInset = true
	HatchState.overlayGui.DisplayOrder = HatchState.H.OverlayDisplayOrder
	HatchState.overlayGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	HatchState.overlay = Instance.new("Frame")
	HatchState.overlay.Name = "Overlay"
	HatchState.overlay.Size = UDim2.fromScale(1, 1)
	HatchState.overlay.BackgroundColor3 = Color3.new(0, 0, 0)
	HatchState.overlay.BackgroundTransparency = 1
	HatchState.overlay.BorderSizePixel = 0
	HatchState.overlay.Visible = false
	HatchState.overlay.Parent = HatchState.overlayGui

	-- full-screen button: sinks every click (no accidental shaking) and dismisses the cards
	HatchState.catcher = Instance.new("TextButton")
	HatchState.catcher.Name = "Catcher"
	HatchState.catcher.Size = UDim2.fromScale(1, 1)
	HatchState.catcher.BackgroundTransparency = 1
	HatchState.catcher.Text = ""
	HatchState.catcher.AutoButtonColor = false
	HatchState.catcher.Parent = HatchState.overlay

	HatchState.stage = Instance.new("Frame")
	HatchState.stage.Name = "Stage"
	HatchState.stage.Size = UDim2.fromScale(1, 1)
	HatchState.stage.BackgroundTransparency = 1
	HatchState.stage.Active = false
	HatchState.stage.Parent = HatchState.overlay

	HatchState.hint =
		PetUi.Label(HatchState.overlay, HatchState.H.TapHint, UDim2.new(0, 260, 0, 34), UDim2.new(0.5, -130, 1, -80))
	HatchState.hint.Visible = false

	HatchState.overlayGui.Parent = HatchState.localPlayer:WaitForChild("PlayerGui")
end

return HatchReveal
