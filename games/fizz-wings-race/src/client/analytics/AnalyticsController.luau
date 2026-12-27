--!strict
-- Analytics, client side. Only what the server cannot see: the platform, windows opened, HUD offer
-- cards shown. Sends KEYS (never step numbers) through ReplicatedStorage.Remotes.AnalyticsReport; the
-- server checks every argument against the AnalyticsConfig whitelists and maps it to a funnel step.
-- Purchase prompts are reported by Store (PromptedPurchase).
--   AnalyticsController.Report(key, a1?, a2?)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local FrameManager = require(script.Parent.Parent.ui.FrameManager)
local Store: any = require(script.Parent.Parent.state.Store)

local AnalyticsController = { Priority = 95 }

local HUD_OFFERS = { "QuickBoost2xFizz", "PassAd2xWins", "AutoRebirth" } -- the always-visible right-column cards
local HUD_REPEAT_SECONDS = 600 -- the server counts a HUD card "Shown" once per 10 min anyway

function AnalyticsController.Report(key: string, a1: any?, a2: any?)
	Store.Report(key, a1, a2)
end

local function platform(): string
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
		return "Touch"
	elseif UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled then
		return "Gamepad"
	end
	return "Keyboard"
end

function AnalyticsController:Init() end

function AnalyticsController:Start()
	ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("AnalyticsReport", 30)
	AnalyticsController.Report("Platform", platform())
	FrameManager.Opened:Connect(function(name: string)
		if name == "Shop" then
			Store.SetEntry("HudShop")
			AnalyticsController.Report("ShopOpened", "HudShop")
		elseif name == "Settings" then
			AnalyticsController.Report("SettingsOpened")
		elseif name == "Rebirth" then
			AnalyticsController.Report("RebirthWindowOpened")
		elseif name == "Offline" then
			Store.SetEntry("OfflineClaim10x")
		end
	end)
	task.spawn(function()
		task.wait(8) -- after the HUD has been built
		while true do
			for _, offer in ipairs(HUD_OFFERS) do
				AnalyticsController.Report("OfferShown", offer)
				task.wait(1.5) -- stay under the report rate limit
			end
			task.wait(HUD_REPEAT_SECONDS)
		end
	end)
end

return AnalyticsController
