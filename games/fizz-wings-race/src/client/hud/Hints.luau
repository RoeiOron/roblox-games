--!strict
-- The hints that take turns at the top.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local HudState = require(script.Parent.HudState)

local Hints = {}

-- Rotating hints
function Hints.startHints()
	local hints: { string } = Config.Hints
	if #hints == 0 then
		return
	end
	local stroke = HudState.hintLine:FindFirstChildOfClass("UIStroke")
	local index = 1
	HudState.hintLine.Text = hints[1]
	task.spawn(function()
		while true do
			task.wait(HudState.HUD.HintSeconds)
			index = index % #hints + 1
			UiKit.Tween(HudState.hintLine, HudState.HUD.HintFadeSeconds, { TextTransparency = 1 })
			if stroke then
				UiKit.Tween(stroke, HudState.HUD.HintFadeSeconds, { Transparency = 1 })
			end
			task.wait(HudState.HUD.HintFadeSeconds)
			HudState.hintLine.Text = hints[index]
			UiKit.Tween(HudState.hintLine, HudState.HUD.HintFadeSeconds, { TextTransparency = 0 })
			if stroke then
				UiKit.Tween(stroke, HudState.HUD.HintFadeSeconds, { Transparency = 0 })
			end
		end
	end)
end

return Hints
