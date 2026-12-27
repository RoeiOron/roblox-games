--!strict
-- The banner and card when you reach a new world.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local StateController = require(script.Parent.Parent.state.StateController)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local HudState = require(script.Parent.HudState)
local HudVisibility = require(script.Parent.HudVisibility)

local WorldBanner = {}

-- World banner and card
local function worldOf(state: { [string]: any }): any
	return Formulas.GetWorld(tonumber(state.currentWorld) or 1)
end

function WorldBanner.showWorldCard()
	local state = StateController.Get()
	local world = worldOf(state)
	local best = tonumber(state.bestDistance) or 0
	HudState.cardBig.Text = UiKit.Fill(HudState.HUD.WorldCardBig, { id = tostring(world.Id) })
	HudState.cardSub.Text = string.upper(world.Name)
	HudState.cardRec.Text = if best > 0
		then UiKit.Fill(HudState.HUD.WorldCardRec, { best = Format.Meters(best) })
		else ""

	HudState.cardToken += 1
	local token = HudState.cardToken
	local hidden = UDim2.new(
		HudState.cardRest.X.Scale,
		HudState.cardRest.X.Offset,
		HudState.HUD.WorldCardHiddenY,
		HudState.cardRest.Y.Offset
	)
	HudState.card.Position = hidden
	HudState.cardActive = true
	HudVisibility.applyVisibility()
	UiKit.Tween(
		HudState.card,
		HudState.HUD.WorldCardSlideSeconds,
		{ Position = HudState.cardRest },
		Enum.EasingStyle.Back,
		Enum.EasingDirection.Out
	)
	task.delay(HudState.HUD.WorldCardSeconds, function()
		if HudState.cardToken ~= token then
			return
		end
		local tween = UiKit.Tween(
			HudState.card,
			HudState.HUD.WorldCardSlideSeconds,
			{ Position = hidden },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		tween.Completed:Once(function()
			if HudState.cardToken == token then
				HudState.cardActive = false
				HudVisibility.applyVisibility()
			end
		end)
	end)
end

function WorldBanner.refreshBanner()
	local world = worldOf(StateController.Get())
	HudState.banner.Text = UiKit.Fill(HudState.HUD.Banner, { id = tostring(world.Id), name = string.upper(world.Name) })
	HudState.bannerOn = true
	HudVisibility.applyVisibility()
end

return WorldBanner
