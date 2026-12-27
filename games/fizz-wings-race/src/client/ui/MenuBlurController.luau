--!strict
-- While a FrameManager window is open the 3D world (not the HUD) is blurred by a BlurEffect in
-- Lighting; it fades in / out with the window. "Reduce effects" (Settings) blurs less.
-- Numbers: ShopUiConfig.Ui.MenuBlur = { Size, FadeSeconds }.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ShopUiConfig: any = require(ReplicatedStorage.Shared.settings.features.ShopUiConfig)
local FrameManager = require(script.Parent.FrameManager)
local SettingsController = require(script.Parent.SettingsController)

local MenuBlurController = { Priority = 110 }

local blur: BlurEffect? = nil
local tween: Tween? = nil

local function update()
	local effect = blur
	if not effect then
		return
	end
	local C = ShopUiConfig.Ui.MenuBlur
	local wanted = FrameManager.Current() ~= nil
	local size = if SettingsController.Get("lowFx") then C.Size * C.LowFxFactor else C.Size -- "Reduce effects" blurs less, never none
	if tween then
		tween:Cancel()
	end
	tween = TweenService:Create(
		effect,
		TweenInfo.new(C.FadeSeconds, Enum.EasingStyle.Quad),
		{ Size = if wanted then size else 0 }
	);
	(tween :: Tween):Play()
end

function MenuBlurController:Init() end

function MenuBlurController:Start()
	local effect = Instance.new("BlurEffect")
	effect.Name = "MenuBlur"
	effect.Size = 0
	effect.Parent = Lighting
	blur = effect
	-- Closed fires before the next Opened when one window replaces another: look at the state one frame later
	FrameManager.Opened:Connect(function()
		task.defer(update)
	end)
	FrameManager.Closed:Connect(function()
		task.defer(update)
	end)
end

return MenuBlurController
