--!strict
-- The level bar pops and a rising sound plays when you level up.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local HudState = require(script.Parent.HudState)

local LevelUpEffect = {}

-- LEVEL UP: the bar swells and shrinks back + a rising ding (Config.HUD.LevelUpFx)
function LevelUpEffect.levelUpFx()
	local fx = HudState.HUD.LevelUpFx
	local bar = HudState.levelBarFrame
	if bar then
		local scale = bar:FindFirstChild("PopScale") :: UIScale?
		if not scale then
			scale = Instance.new("UIScale")
			scale.Name = "PopScale"
			scale.Parent = bar
		end
		local s = scale :: UIScale
		s.Scale = 1
		local up =
			UiKit.Tween(s, fx.PopSeconds, { Scale = fx.PopScale }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		up.Completed:Once(function()
			local dip = UiKit.Tween(
				s,
				fx.DipSeconds,
				{ Scale = fx.DipScale },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.InOut
			)
			dip.Completed:Once(function()
				UiKit.Tween(s, fx.SettleSeconds, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			end)
		end)
	end
	local soundId = Config.Sounds.LevelUp
	if soundId ~= 0 then
		local SoundService = game:GetService("SoundService")
		for i, pitch in ipairs(fx.Pitches) do
			task.delay((i - 1) * fx.PitchGap, function()
				local sound = Instance.new("Sound")
				sound.SoundId = soundId
				sound.PlaybackSpeed = pitch
				sound.Volume = fx.Volume
				sound.Parent = SoundService
				sound:Play()
				game:GetService("Debris"):AddItem(sound, 2)
			end)
		end
	end
end

return LevelUpEffect
