--!strict
-- The result after landing, with confetti.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local HudController = require(script.Parent.Parent.hud.HudController)
local SettingsController = require(script.Parent.Parent.ui.SettingsController)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local LaunchView = require(script.Parent.LaunchView)

local ResultPopup = {}

-- Result popup (BigCard) and confetti
function ResultPopup.hidePopup()
	LaunchView.popupToken += 1
	LaunchView.card.Visible = false
	LaunchView.againButton.Visible = false
end

local function confetti()
	if #LaunchView.confettiPool == 0 then
		for _ = 1, LaunchView.FX.ConfettiCount do
			local piece = Instance.new("Frame")
			piece.BorderSizePixel = 0
			piece.Size = LaunchView.UI.ConfettiSize
			piece.AnchorPoint = Vector2.new(0.5, 0.5)
			piece.Visible = false
			piece.Parent = LaunchView.confettiLayer
			table.insert(LaunchView.confettiPool, piece)
		end
	end
	local count = #LaunchView.confettiPool
	if SettingsController.Get("lowFx") then
		count = math.max(1, math.floor(count * LaunchView.FX.LowFxFactor))
	end
	for i = 1, count do
		local piece = LaunchView.confettiPool[i]
		local x = math.random()
		piece.BackgroundColor3 = LaunchView.FX.ConfettiColors[math.random(1, #LaunchView.FX.ConfettiColors)]
		piece.Position = UDim2.fromScale(x, -0.05)
		piece.Rotation = math.random(0, 360)
		piece.Visible = true
		local seconds = LaunchView.FX.ConfettiSeconds * (1 + (math.random() * 2 - 1) * LaunchView.FX.ConfettiTimeJitter)
		local drift = (math.random() * 2 - 1) * LaunchView.FX.ConfettiDrift
		local tween = TweenService:Create(
			piece,
			TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = UDim2.fromScale(x + drift, 1.05), Rotation = piece.Rotation + math.random(180, 720) }
		)
		tween.Completed:Once(function()
			piece.Visible = false
		end)
		tween:Play()
	end
end

function ResultPopup.showResult(result: any)
	if type(result) ~= "table" then
		return
	end
	HudController.ReleaseWins() -- the new Wins appear together with the popup
	if LaunchView.counterConnection then
		LaunchView.counterConnection:Disconnect()
		LaunchView.counterConnection = nil
	end
	LaunchView.counter.Visible = false

	local tags: { string } = {}
	local colors = LaunchView.UI.TagColors
	if result.kind == "Explode" then
		table.insert(tags, `<font color="{LaunchView.hex(colors.Explode)}">{Config.Toasts.Explode}</font>`)
		LaunchView.cardTitle.Text = string.format(LaunchView.UI.ExplodeLine, Format.Number(result.wins or 0))
	else
		LaunchView.cardTitle.Text = string.format(
			LaunchView.UI.ResultLine,
			result.zone or 1,
			Format.Meters(result.meters or 0),
			Format.Number(result.wins or 0)
		)
		if result.secret then
			table.insert(tags, `<font color="{LaunchView.hex(colors.Secret)}">{Config.Toasts.Secret}</font>`)
		end
		if result.newBest then
			table.insert(tags, `<font color="{LaunchView.hex(colors.NewBest)}">{Config.Toasts.NewBest}</font>`)
		end
	end
	LaunchView.cardTags.Text = table.concat(tags, LaunchView.UI.TagSeparator)
	LaunchView.cardTags.Visible = #tags > 0
	if #tags > 0 then
		LaunchView.cardTitle.AnchorPoint, LaunchView.cardTitle.Position, LaunchView.cardTitle.Size =
			LaunchView.titleHome.anchor, LaunchView.titleHome.position, LaunchView.titleHome.size
	else
		LaunchView.cardTitle.AnchorPoint = Vector2.new(0, 0.5)
		LaunchView.cardTitle.Position =
			UDim2.new(LaunchView.titleHome.position.X.Scale, LaunchView.titleHome.position.X.Offset, 0.5, 0)
		LaunchView.cardTitle.Size = LaunchView.titleHome.size
	end
	LaunchView.againButton.Visible = result.kind ~= "Explode" -- after an explode you are still on the pad

	LaunchView.popupToken += 1
	local token = LaunchView.popupToken
	LaunchView.cardScale.Scale = LaunchView.UI.PopFromScale
	LaunchView.card.Visible = true
	UiKit.Tween(
		LaunchView.cardScale,
		LaunchView.UI.PopSeconds,
		{ Scale = 1 },
		Enum.EasingStyle.Back,
		Enum.EasingDirection.Out
	)
	task.delay(LaunchView.L.ReturnDelaySeconds + LaunchView.UI.PopSeconds, function()
		if LaunchView.popupToken == token and result.kind == "Explode" then
			ResultPopup.hidePopup()
		end
	end)

	if result.newBest then
		confetti()
	end
	if (result.wins or 0) > 0 then
		LaunchView.playSound("Wins")
	end
end

return ResultPopup
