--!strict
-- The daily rewards window.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Formulas: any = require(ReplicatedStorage.Shared.logic.Formulas)
local Events: any = require(ReplicatedStorage.Shared.settings.features.Events)
local HudController = require(script.Parent.Parent.hud.HudController)
local PetUi = require(script.Parent.Parent.pets.PetUi)
local PopupController = require(script.Parent.Parent.ui.PopupController)
local ShopSkin = require(script.Parent.Parent.shop.ShopSkin)
local StateController = require(script.Parent.Parent.state.StateController)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local RewardsState = require(script.Parent.RewardsState)

local DailyRewards = {}

-- Daily
-- claimable, calendar day shown as "today" (claimable) or as the last claimed one (0 = none), streak in a row
local function dailyInfo(): (boolean, number, number)
	local day = tonumber(StateController.GetValue("dailyDay"))
	local daily = StateController.GetValue("daily")
	if not day or type(daily) ~= "table" then
		return false, 0, 0
	end
	local last = tonumber(daily.lastClaimDay) or 0
	local streak = tonumber(daily.streak) or 0
	local count = #Config.Daily
	if last >= day then
		return false, if streak > 0 then (streak - 1) % count + 1 else 0, streak
	end
	local continuing = last > 0 and last == day - 1
	local newStreak = if continuing then streak + 1 else 1
	return true, (newStreak - 1) % count + 1, if continuing then streak else 0
end

-- A Pet day shows its Fallback once the pet was given.
local function dayReward(index: number): any
	local reward = Config.Daily[index]
	local special = StateController.GetValue("specialPets")
	if
		reward.Kind == "Pet"
		and reward.Fallback
		and type(special) == "table"
		and (tonumber(special[reward.Pet]) or 0) > 0
	then
		return reward.Fallback
	end
	if reward.Kind == "Egg" and reward.Fallback then -- its event is off: the plain reward
		local egg = Formulas.GetEgg(reward.Egg)
		if not egg or (egg.Event and not Events.IsActive(egg.Event)) then
			return reward.Fallback
		end
	end
	return reward
end

function DailyRewards.refreshDaily()
	if not StateController.IsLoaded() then
		return
	end
	local claimable, target, streak = dailyInfo()
	RewardsState.streakLabel.Text = if streak > 0
		then UiKit.Fill(RewardsState.D.StreakLine, { streak = tostring(streak) })
		else ""

	local count = #RewardsState.dayCards
	for i, card in ipairs(RewardsState.dayCards) do
		local reward = dayReward(i)
		local icon, text = RewardsState.describe(reward, true, claimable and i == target)
		card.icon.Text = if Config.Daily[i].Kind == "Pet" and reward.Kind == "Pet" then RewardsState.D.PetIcon else icon
		card.sub.Text = text
		local done = if claimable then i < target else (target > 0 and i <= target)
		local isToday = claimable and i == target
		local tomorrow = (not claimable) and target > 0 and i == target % count + 1
		card.mark.Visible = done
		card.paint(if done then "done" elseif isToday then "today" else "later")
		card.kind(reward.Kind)
		local fade = if done then RewardsState.D.DoneTransparency else 0
		card.name.TextTransparency = fade
		card.icon.TextTransparency = fade
		card.sub.TextTransparency = fade
		RewardsState.setHighlight(card.stroke, if isToday or tomorrow then RewardsState.D.TodayStroke else nil)
	end

	if claimable then
		RewardsState.dailyLabel.Text = UiKit.Fill(RewardsState.D.Claim, { day = tostring(target) })
		UiKit.SetGradient(RewardsState.dailyButton, RewardsState.D.ClaimColors)
	else
		local nextAt = tonumber(StateController.GetValue("dailyNext")) or 0
		RewardsState.dailyLabel.Text =
			UiKit.Fill(RewardsState.D.Wait, { time = Format.Time(nextAt - RewardsState.serverNow()) })
		UiKit.SetGradient(RewardsState.dailyButton, RewardsState.D.WaitColors)
	end
	HudController.SetBadge("Daily", claimable)
end

local function onDailyClick()
	local now = os.clock()
	if now - RewardsState.dailyLastClick < RewardsState.D.ClickCooldown then
		return
	end
	RewardsState.dailyLastClick = now
	local claimable = dailyInfo()
	if claimable then
		RewardsState.remotes.ClaimDaily:FireServer()
		PetUi.PlaySound("Wins")
	else
		PopupController.Toast(Config.Toasts.DailyNotReady, "Error")
	end
end

function DailyRewards.buildDaily(root: Frame)
	local window = root:WaitForChild("Window_Daily") :: Frame
	local content = window:WaitForChild("Content") :: Frame
	local size = RewardsState.SKIN.DailyCard.Window
	window.Size = UDim2.fromOffset(size.Width, size.Height)
	local limit = window:FindFirstChildOfClass("UISizeConstraint")
	if limit then
		limit.MaxSize = Vector2.new(size.Width, size.Height)
	end
	PetUi.Label(
		content,
		RewardsState.D.Header,
		UDim2.new(0.62, 0, 0, RewardsState.D.HeaderHeight),
		nil,
		Enum.TextXAlignment.Left
	)
	RewardsState.streakLabel = PetUi.Label(
		content,
		"",
		UDim2.new(0.38, 0, 0, RewardsState.D.HeaderHeight),
		UDim2.fromScale(0.62, 0),
		Enum.TextXAlignment.Right
	)
	RewardsState.streakLabel.TextColor3 = RewardsState.D.TodayStroke

	-- days 1-6: three columns x two rows on the left; the last day is one tall card on the right
	local top = RewardsState.D.HeaderHeight + RewardsState.D.Gap
	local rest = -(top + RewardsState.D.Gap + RewardsState.D.ButtonHeight) -- height of the card area = content height + this
	local grid = Instance.new("Frame")
	grid.Name = "Days"
	grid.BackgroundTransparency = 1
	grid.Position = UDim2.fromOffset(0, top)
	grid.Size = UDim2.new(0.745, 0, 1, rest)
	local cells = Instance.new("UIGridLayout")
	cells.CellSize = UDim2.new(1 / 3, -RewardsState.D.Gap * 2 / 3 - 1, 0.5, -RewardsState.D.Gap / 2 - 1) -- 1 px spare, or rounding drops a column / row
	cells.CellPadding = UDim2.fromOffset(RewardsState.D.Gap, RewardsState.D.Gap)
	cells.SortOrder = Enum.SortOrder.LayoutOrder
	cells.FillDirectionMaxCells = 3
	cells.Parent = grid
	grid.Parent = content

	local count = #Config.Daily
	for i = 1, count do
		local big = i == count
		local card = ShopSkin.dayCard(
			if big then content else grid,
			RewardsState.SKIN,
			UiKit.Fill(RewardsState.D.DayName, { day = tostring(i) }),
			i,
			big
		)
		card.frame.Name = "Day" .. i
		if big then
			card.frame.Position = UDim2.new(0.745, RewardsState.D.Gap, 0, top)
			card.frame.Size = UDim2.new(0.255, -RewardsState.D.Gap, 1, rest)
		end
		table.insert(RewardsState.dayCards, {
			stroke = RewardsState.strokeOf(card.frame),
			name = card.name,
			icon = card.icon,
			sub = card.sub,
			mark = card.mark,
			paint = card.paint,
			kind = card.kind,
		})
	end

	RewardsState.dailyButton, RewardsState.dailyLabel = ShopSkin.bigButton(
		content,
		RewardsState.SKIN,
		"",
		RewardsState.D.WaitColors,
		UDim2.new(1, 0, 0, RewardsState.D.ButtonHeight),
		onDailyClick
	)
	RewardsState.dailyButton.AnchorPoint = Vector2.new(0, 1)
	RewardsState.dailyButton.Position = UDim2.fromScale(0, 1)
	RewardsState.setMaxText(RewardsState.dailyLabel, RewardsState.D.ButtonTextSize)
end

return DailyRewards
