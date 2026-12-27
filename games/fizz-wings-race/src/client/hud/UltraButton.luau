--!strict
-- The limited offer button and its countdown.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Format = require(ReplicatedStorage.Shared.logic.Format)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local HudState = require(script.Parent.HudState)
local HudVisibility = require(script.Parent.HudVisibility)

local UltraButton = {}

-- Public small setters
function UltraButton.SetBadge(buttonName: string, on: boolean)
	local button = HudState.gridButtons[buttonName]
	local badge = button and button:FindFirstChild("Badge")
	if badge and badge:IsA("GuiObject") then
		badge.Visible = on
	end
end

function UltraButton.SetRankLine(text: string)
	HudState.labels.RankLine.Text = text
end

function UltraButton.refreshUltra()
	local endsAt = HudState.ultraEndsAt
	if true then -- no ULTRA PACK offer on the right side: it is sold in the shop only
		HudState.offerButton.Visible = false
		return
	end
	if endsAt == nil then
		HudState.offerButton.Visible = false
		return
	end
	local left = endsAt - os.clock()
	if left <= 0 then
		HudState.ultraEndsAt = nil
		HudState.offerButton.Visible = false
		return
	end
	HudState.offerButton.Visible = true
	HudState.offerTitle.Text = HudState.HUD.UltraTitle
	HudState.offerTimer.Text = UiKit.Fill(HudState.HUD.UltraTimer, { time = Format.Time(left) })
end

function UltraButton.SetUltraOffer(secondsLeft: number?)
	HudState.ultraEndsAt = if secondsLeft and secondsLeft > 0 then os.clock() + secondsLeft else nil
	UltraButton.refreshUltra()
	HudVisibility.recomputeClear()
end

return UltraButton
