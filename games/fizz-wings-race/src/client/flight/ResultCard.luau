--!strict
-- The card after a flight and the platforms you land on.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local HudController = require(script.Parent.Parent.hud.HudController)
local PopupController = require(script.Parent.Parent.ui.PopupController)
local SoundController = require(script.Parent.Parent.audio.SoundController)
local StateController = require(script.Parent.Parent.state.StateController)
local Store = require(script.Parent.Parent.state.Store)
local UiKit = require(script.Parent.Parent.ui.UiKit)
local F = Config.Flight
local UI = F.Ui

local FlightState = require(script.Parent.FlightState)
type Flight = FlightState.Flight

local FlightHelpers = require(script.Parent.FlightHelpers)
local FlightHud = require(script.Parent.FlightHud)

local ResultCard: any = {}

-- Result card
function ResultCard.hideCard()
	FlightState.card.Visible = false
end

-- The 3x WINS button of the clear card: "3x WINS! +60 (trophy) R$84", or "3x WINS!" (grey) once it is bought
function ResultCard.refreshTriple()
	if not FlightState.cardTriple.Visible then
		return
	end
	if FlightState.tripleDoneLocal then
		FlightState.cardTripleCaption.Text = UI.TripleDone
		FlightHud.setCaptionPrice(FlightState.cardTripleCaption, nil)
		UiKit.SetGradient(FlightState.cardTriple, UI.TripleDoneColors)
	else
		FlightState.cardTripleCaption.Text =
			UiKit.Fill(UI.TripleButton, { extra = Format.Comma(FlightState.tripleExtra) })
		FlightHud.setCaptionPrice(
			FlightState.cardTripleCaption,
			(string.match(Store.PriceText(false, "WinsTriple"), "^R%$%s*(.+)$"))
		)
		UiKit.SetGradient(FlightState.cardTriple, UI.TripleColors)
	end
end

-- Fail card: which part of the gear to upgrade (the recommended bottle / wings of the level), or "try again"
local function failHint(f: Flight): string
	local recLevel, recWings = Formulas.RecommendedGear(f.course)
	local bottleOk, wingsOk = Formulas.GearMeets(f.course, f.fuelMax, f.wingIndex) -- by stats (event gear has mid-tier stats)
	local bottleLow, wingsLow = not bottleOk, not wingsOk
	local bottleName = UiKit.Fill(UI.FuelNeed, { level = tostring(recLevel) }) -- the fuel comes from the Fizz level
	local wingsName = (F.Wings[recWings] or {}).Name or "Better wings"
	if bottleLow and (f.fuel <= 0.05 or not wingsLow) then
		return UiKit.Fill(UI.HintFuel, { bottle = bottleName })
	elseif wingsLow then
		return UiKit.Fill(UI.HintWings, { wings = wingsName })
	end
	return UI.HintSkill
end

-- Finish platform (Config.Flight.FinishPlatform): the two platforms show this clear's real Wins (set locally: FREE = N, 3x = 3N),

ResultCard.pendingWinsFly = nil :: number? -- Wins of this clear that fly into the wallet when you are back in the hub

-- a big "+N" pops in the middle of the screen, then flies into the HUD Wins counter, which only then
-- shows the new Wins
function ResultCard.flyWinsToWallet(amount: number)
	local hud = FlightState.localPlayer:FindFirstChild("PlayerGui")
		and FlightState.localPlayer.PlayerGui:FindFirstChild("MainHUD")
	local root = hud and hud:FindFirstChild("Root")
	local target = root and root:FindFirstChild("WinsCount", true)
	if not (hud and hud:IsA("ScreenGui")) then
		HudController.ReleaseWins()
		return
	end
	local layer = Instance.new("Frame")
	layer.Name = "WinsFly"
	layer.BackgroundTransparency = 1
	layer.Size = UDim2.fromScale(1, 1)
	layer.ZIndex = 210
	layer.Parent = hud
	local size = layer.AbsoluteSize
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromOffset(size.X / 2, size.Y * 0.42)
	label.Size = UDim2.fromOffset(360, 90)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 214, 60)
	label.Text = UiKit.Fill(UI.WinsFly, { wins = Format.Number(amount) })
	label.ZIndex = 211
	label.Parent = layer
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 4
	stroke.Color = Color3.fromRGB(70, 40, 10)
	stroke.Parent = label
	local scale = Instance.new("UIScale")
	scale.Scale = 0.2
	scale.Parent = label
	SoundController.Play("Wins")
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1.15 })
		:Play()
	task.wait(0.9)
	local goal = Vector2.new(60, size.Y * 0.5)
	if target and target:IsA("GuiObject") and target.AbsoluteSize.X > 0 then
		goal = target.AbsolutePosition + target.AbsoluteSize / 2 - layer.AbsolutePosition
	end
	local fly = TweenService:Create(
		label,
		TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ Position = UDim2.fromOffset(goal.X, goal.Y) }
	)
	TweenService:Create(scale, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.3 })
		:Play()
	fly:Play()
	fly.Completed:Wait()
	layer:Destroy()
	HudController.ReleaseWins() -- the counter jumps to the new Wins as the icon lands
	SoundController.Play("Purchase")
	if target and target:IsA("GuiObject") then
		local pop = target:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
		pop.Parent = target
		pop.Scale = 1.35
		TweenService:Create(pop, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
			:Play()
	end
end

-- the pads' floating titles are off until this client crosses the finish (onPlatform), and off again
-- back in the hub
function ResultCard.padTitles(on: boolean, onlyLevel: string?)
	local courses = Workspace:FindFirstChild("FlightCourses")
	if not courses then
		return
	end
	for _, level in ipairs(courses:GetChildren()) do
		local deck = level:FindFirstChild("FinishPlatform")
		if deck and (onlyLevel == nil or level.Name == onlyLevel) then
			for _, d in ipairs(deck:GetDescendants()) do
				if d:IsA("BillboardGui") and d.Name == "Label" then
					d.Enabled = on
				end
			end
		end
	end
end

local function onPlatform(f: Flight, wins: number)
	ResultCard.padTitles(true, f.courseId)
	local FP = F.FinishPlatform
	local courses = Workspace:FindFirstChild("FlightCourses")
	local level = courses and courses:FindFirstChild(f.courseId)
	local deck = level and level:FindFirstChild("FinishPlatform")
	local function setWords(padName: string, text: string)
		local pad = deck and deck:FindFirstChild(padName)
		local top = pad and pad:FindFirstChild("Top")
		for _, guiName in ipairs({ "Words", "Label" }) do
			local gui = top and top:FindFirstChild(guiName)
			local title = gui and gui:FindFirstChild("Title")
			if title and title:IsA("TextLabel") then
				title.Text = text
			end
		end
	end
	if wins > 0 then
		-- the pads show the level's base Wins (no multipliers); your Wins multipliers are added when the Wins
		-- fly into your wallet back in the hub
		setWords("FreePad", UiKit.Fill(UI.PlatformFree, { wins = Format.Comma(wins) }))
		setWords(
			"TriplePad",
			UiKit.Fill(UI.PlatformTriple, { wins = Format.Comma(wins * Config.Products.WinsTriple.Times) })
		)
	end
	task.delay(1.6, function()
		if FlightState.flight == f then
			PopupController.Toast(UI.PlatformToast, "Good")
		end
	end)
	task.delay(FP.CardSeconds, function()
		if FlightState.flight == f and FlightState.card.Visible then
			ResultCard.hideCard()
		end
	end)
end

function ResultCard.showResult(payload: any)
	local f = FlightState.flight
	local kind = tostring(payload.result)
	FlightState.cardTitle.Text = UI.ResultTitles[kind] or kind
	FlightState.cardTitle.TextColor3 = if kind == "Finish"
		then Color3.fromRGB(255, 220, 70)
		else Color3.fromRGB(255, 255, 255)
	FlightState.cardLine.Text = UiKit.Fill(UI.ResultLine, {
		distance = tostring(payload.distance or 0),
		rings = tostring(payload.rings or 0),
		total = tostring(payload.total or 0),
		time = FlightHelpers.formatTime(tonumber(payload.time) or 0),
	})
	local m = payload.medals or {}
	FlightState.cardMedals.Text = UiKit.Fill(UI.MedalLine, {
		gold = FlightHelpers.formatTime(m.Gold or 0),
		silver = FlightHelpers.formatTime(m.Silver or 0),
		bronze = FlightHelpers.formatTime(m.Bronze or 0),
	})
	local tags = {}
	if payload.medal then
		table.insert(tags, UI.Medals[payload.medal])
	end
	if kind ~= "Finish" and kind ~= "Cancel" and f and f.course.World and payload.pct then
		-- how far you got + what to upgrade (the +1 loop: fail, farm, upgrade, come back)
		FlightState.cardMedals.Text =
			UiKit.Fill(UI.ReachedLine, { pct = tostring(payload.pct), best = tostring(payload.bestPct or payload.pct) })
		table.insert(
			tags,
			if kind == "FewRings"
				then UiKit.Fill(
					UI.FewRingsHint or "",
					{ need = tostring(Formulas.MinRings(f.course)), total = tostring(#f.course.Rings) }
				)
				elseif kind == "Missed" then UI.HintSkill
				else failHint(f)
		) -- "Missed": the gear was not the problem
	end
	if payload.newBest then
		table.insert(tags, UI.NewBest)
	end
	local wins = tonumber(payload.wins) or 0
	local fizz = tonumber(payload.fizz) or 0
	local rewards = {}
	if wins > 0 then
		table.insert(rewards, UiKit.Fill(UI.ResultWins, { wins = Format.Comma(wins) }))
	end
	if fizz > 0 then
		table.insert(rewards, UiKit.Fill(UI.ResultFizz, { fizz = Format.Comma(fizz) }))
	end
	-- the clear card is taller: medal tags, then the rewards line, then the 3x button; the other cards keep one tag line
	local isFinish = kind == "Finish"
	-- Hidden where the product has no Creator Hub id yet (Studio shows it).
	FlightState.retryAsked = false
	FlightState.retryToken += 1
	FlightState.retryPrice = nil
	local offer = tonumber(payload.retryPrice)
	if offer ~= nil and not isFinish and not payload.platform then
		local product = Config.Products["FlightRetry" .. tostring(offer)]
		if offer == 0 or (product and (product.Id > 0 or RunService:IsStudio())) then
			FlightState.retryPrice = offer
		end
	end
	FlightState.cardRetryPaid.Visible = FlightState.retryPrice ~= nil
	if FlightState.retryPrice ~= nil then
		FlightState.cardRetryPaidCaption.Text = if FlightState.retryPrice == 0
			then UI.RetryPaidFreeText
			else UI.RetryPaidText
		FlightHud.setCaptionPrice(
			FlightState.cardRetryPaidCaption,
			if FlightState.retryPrice == 0 then nil else tostring(FlightState.retryPrice)
		)
	end
	FlightState.card.Size = UDim2.fromOffset(
		UI.CardSize.X,
		if isFinish then UI.FinishCardHeight else UI.CardSize.Y + (if FlightState.retryPrice ~= nil then 64 else 0)
	)
	if not isFinish then
		table.move(rewards, 1, #rewards, #tags + 1, tags)
	end
	FlightState.cardTag.Text = table.concat(tags, "   ")
	FlightState.cardRewards.Text = if isFinish then table.concat(rewards, "   ") else ""
	FlightState.cardRewards.Visible = isFinish
	FlightState.tripleExtra = math.floor(wins * (Config.Products.WinsTriple.Times - 1))
	FlightState.tripleDoneLocal = false
	-- end gates: the 3x choice was the gate itself, so the card has no 3x button; the gold gate prompts the product
	FlightState.cardTriple.Visible = isFinish
		and wins > 0
		and payload.gate == nil
		and not payload.platform
		and StateController.GetValue("paidRandomRestricted") ~= true
	ResultCard.refreshTriple()
	if isFinish and payload.gate == "x3" and wins > 0 and StateController.GetValue("paidRandomRestricted") ~= true then
		Store.PromptProduct("WinsTriple")
	end
	FlightState.cardRetry.Visible = not isFinish
	FlightState.cardHub.Position = if isFinish then UDim2.new(0.5, -110, 1, -70) else UDim2.new(0.5, 10, 1, -70)
	FlightState.cardHub.Visible = not payload.platform -- on the finish platform you leave through a gate
	FlightState.card.Visible = true
	FlightState.cardScale.Scale = 0.7
	UiKit.Tween(FlightState.cardScale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	if kind == "Finish" then
		PopupController.Toast(
			if payload.gate or payload.platform
				then UiKit.Fill(UI.GateToast, { wins = Format.Comma(wins) })
				else UI.ResultTitles.Finish,
			"LevelUp"
		)
		SoundController.Play("Wins")
		-- a level clear rains Fizz emojis into the Fizz counter, a coin chime for every few that land (the
		-- pitch climbs, like Sonic's rings)
		PopupController.FizzBurst(30, function(index: number, total: number)
			if index % 3 == 1 or index == total then
				SoundController.Play("Ring", { pitch = 1 + 0.5 * index / total })
			end
		end)
	end
	if payload.platform and f then
		onPlatform(f, math.max(1, tonumber(payload.baseWins) or wins))
		if wins > 0 then
			ResultCard.pendingWinsFly = wins -- shown in the hub (flyWinsToWallet); the counter keeps the pre-flight Wins until then (held since "Start")
			HudController.HoldWins(UI.WinsFlyHoldMax) -- (keeps the held value; this only resets the failsafe timer)
		end
	end
	FlightState.boostButton.Visible = false
	FlightState.fuelBar.Visible = false
	FlightState.retryButton.Visible = kind ~= "Finish"
end

return ResultCard
