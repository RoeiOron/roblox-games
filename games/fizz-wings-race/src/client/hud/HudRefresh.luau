--!strict
-- Writes the current numbers on the screen. Wins can wait until a launch has finished paying.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local PopupController = require(script.Parent.Parent.ui.PopupController)
local StateController = require(script.Parent.Parent.state.StateController)
local Store = require(script.Parent.Parent.state.Store)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local HudState = require(script.Parent.HudState)
local LevelUpEffect = require(script.Parent.LevelUpEffect)
local HudVisibility = require(script.Parent.HudVisibility)
local UltraButton = require(script.Parent.UltraButton)
local NextGoal = require(script.Parent.NextGoal)

local HudRefresh = {}

local fullToastFor: number? = nil
local function setBarFull(full: boolean, ready: boolean, rebirths: number, needLevel: number)
	local key = rebirths * 2 + (if ready then 1 else 0)
	if full and fullToastFor ~= key and StateController.IsLoaded() then
		fullToastFor = key
		if ready then
			PopupController.Toast(Config.Toasts.BarFull, "Good")
		else
			PopupController.Toast(
				UiKit.Fill(Config.Toasts.BarFullNeedsLevel, { level = tostring(needLevel) }),
				"Default"
			)
		end
	end
	local wiggle = full and ready
	if wiggle == NextGoal.pulsing then
		return
	end
	NextGoal.pulsing = wiggle
	local button = HudState.gridButtons.Rebirth
	if not wiggle or not button then
		return
	end
	local P = HudState.HUD.RebirthPulse
	task.spawn(function()
		while NextGoal.pulsing do
			UiKit.Tween(button, P.Seconds, { Rotation = P.Degrees })
			task.wait(P.Seconds)
			UiKit.Tween(button, P.Seconds, { Rotation = -P.Degrees })
			task.wait(P.Seconds)
			UiKit.Tween(button, P.Seconds, { Rotation = 0 })
			task.wait(P.Seconds + P.Pause)
		end
		button.Rotation = 0
	end)
end

function HudRefresh.refresh()
	local state = StateController.Get()
	local ctx = HudState.buildContext()
	local fizz = tonumber(state.fizz) or 0
	local wins = tonumber(state.wins) or 0
	local level = ctx.level
	local rebirths = ctx.rebirths

	-- bottom bar
	local cap = Formulas.FizzCap(rebirths)
	local barFull = fizz >= cap
	local needLevel = Formulas.RebirthLevel(rebirths)
	local ready = Formulas.CanRebirth(fizz, rebirths, level)
	HudState.labels.FizzLabel.Text = if barFull then HudState.HUD.FizzFullFormat else Format.Number(fizz) .. " Fizz"
	HudState.labels.PowerLabel.Text =
		UiKit.Fill(HudState.HUD.PowerFormat, { power = Format.Mult(Formulas.RebirthPower(rebirths)) }) -- from rebirths
	HudState.labels.MultLabel.Text =
		UiKit.Fill(HudState.HUD.MultFormat, { mult = Format.Mult(Formulas.Multiplier(ctx)) })
	local need = Formulas.XpToNext(level)
	local xp = tonumber(state.xp) or 0
	HudState.labels.LevelText.Text = UiKit.Fill(HudState.HUD.LevelFormat, { level = tostring(level) })
	-- the level bar IS the Fizz bar: big real numbers ("28M / 4.18B"), 100 levels, back to 0 after a rebirth
	local _, lo, hi = Formulas.LevelBounds(fizz, rebirths)
	local span = hi - lo
	HudState.labels.XpText.Text = if span > 0 and level < Formulas.LevelCount(rebirths)
		then Format.Number(math.max(0, fizz - lo)) .. " / " .. Format.Number(span)
		else HudState.HUD.FizzFullFormat -- max level: "MAX! REBIRTH"
	local fraction = if span > 0 then math.clamp((fizz - lo) / span, 0, 1) else 1
	if HudState.lastLevel and level > HudState.lastLevel then
		LevelUpEffect.levelUpFx()
	end
	HudState.lastLevel = level
	UiKit.Tween(
		HudState.levelFill,
		HudState.HUD.BarTweenSeconds,
		{
			Size = UDim2.new(
				fraction,
				HudState.levelFillBase.X.Offset,
				HudState.levelFillBase.Y.Scale,
				HudState.levelFillBase.Y.Offset
			),
		}
	)
	for _, pack in ipairs(HudState.PACKS) do
		local product = Config.Products[pack.product]
		local amountLabel = HudState.packAmounts[pack.button]
		amountLabel.Text = if barFull
			then HudState.HUD.PackFull -- a pack would add nothing: say why instead of looking dead
			else UiKit.Fill(
				HudState.HUD.PackFormat,
				{ amount = Format.Number(Formulas.FizzPackAmount(ctx, product.CapFraction or 1, product.LevelShare)) }
			) -- real Fizz numbers that grow with each rebirth
		amountLabel.TextTransparency = if barFull then HudState.HUD.PackFullTextTransparency else 0
		HudState.packButtons[pack.button].BackgroundTransparency = if barFull
			then HudState.HUD.PackFullTransparency
			else 0
		HudState.packPrices[pack.button].Text = Store.PriceText(false, pack.product)
	end

	-- counters
	HudState.winsShown = HudState.winsHold or wins
	HudState.labels.WinsCount.Text = UiKit.Fill(HudState.HUD.WinsFormat, { wins = Format.Number(HudState.winsShown) })
	HudState.labels.RebirthCount.Text = UiKit.Fill(HudState.HUD.RebirthsFormat, { rebirths = Format.Number(rebirths) })
	for _, line in ipairs(HudState.HUD.BoostLines) do
		local label = HudState.boostLabels[line.Key]
		local left = Store.BoostLeft(line.Key)
		label.Visible = left > 0
		if left > 0 then
			label.Text = UiKit.Fill(line.Text, { time = Format.Time(left) })
		end
	end
	HudState.rebirthPct.Text = Format.Percent(Formulas.RebirthProgress(fizz, rebirths))
	UltraButton.SetBadge("Rebirth", ready)
	setBarFull(barFull, ready, rebirths, needLevel)
	NextGoal.refreshNextGoal(fizz)

	-- right column
	local on = state.autoShake == true
	HudState.autoLabel.Text = if on then HudState.HUD.AutoOn else HudState.HUD.AutoOff
	UiKit.SetGradient(HudState.autoButton, if on then HudState.HUD.AutoOnColors else HudState.HUD.AutoOffColors)
	local autoRebirthOn = state.autoRebirth == true
	HudState.autoRebirthLabel.Text = if autoRebirthOn then HudState.HUD.AutoRebirthOn else HudState.HUD.AutoRebirthOff
	UiKit.SetGradient(
		HudState.autoRebirthButton,
		if autoRebirthOn then HudState.HUD.AutoOnColors else HudState.HUD.AutoOffColors
	)
	HudState.quickBoost.Visible = true -- the R$3 card doubles your current Fizz (a product, can be bought again)
	HudState.passAd.Visible = not Formulas.HasPass(ctx.passes, "TwoXWins")
	UltraButton.refreshUltra()

	HudVisibility.recomputeClear() -- the right column may have grown or shrunk
end

function HudRefresh.scheduleRefresh()
	if HudState.refreshQueued then
		return
	end
	HudState.refreshQueued = true
	task.defer(function()
		HudState.refreshQueued = false
		HudRefresh.refresh()
	end)
end

function HudRefresh.HoldWins(maxSeconds: number)
	HudState.winsHold = HudState.winsHold or HudState.winsShown
	HudState.holdToken += 1
	local token = HudState.holdToken
	task.delay(maxSeconds, function()
		if HudState.holdToken == token then
			HudRefresh.ReleaseWins()
		end
	end)
end

function HudRefresh.ReleaseWins()
	if HudState.winsHold == nil then
		return
	end
	HudState.winsHold = nil
	HudState.holdToken += 1 -- cancels the pending failsafe
	HudRefresh.refresh()
end

return HudRefresh
