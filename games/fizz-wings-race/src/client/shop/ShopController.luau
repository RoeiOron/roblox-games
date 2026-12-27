--!strict
-- The shop window.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")
local FrameManager = require(script.Parent.Parent.ui.FrameManager)
local HudController = require(script.Parent.Parent.hud.HudController)
local PetUi = require(script.Parent.Parent.pets.PetUi)
local StateController = require(script.Parent.Parent.state.StateController)
local ShopSkin = require(script.Parent.ShopSkin)
local Store = require(script.Parent.Parent.state.Store)

local ShopState = require(script.Parent.ShopState)
local ShopRows = require(script.Parent.ShopRows)
local ShopCards = require(script.Parent.ShopCards)
local PriceLabels = require(script.Parent.PriceLabels)

local ShopController = { Priority = 62 }

-- ULTRA PACK, VIP tag, sounds
local function syncUltra()
	local left = ShopState.ultraLeft()
	HudController.SetUltraOffer(if left > 0 then left else nil)
end

local function setupVipTag()
	if TextChatService.ChatVersion ~= Enum.ChatVersion.TextChatService then
		return
	end
	TextChatService.OnIncomingMessage = function(message: TextChatMessage)
		local properties = Instance.new("TextChatMessageProperties")
		local source = message.TextSource
		local player = source and Players:GetPlayerByUserId(source.UserId)
		if player and player:GetAttribute(ShopState.M.VipAttribute) == true then
			properties.PrefixText = string.format(
				'<font color="%s">%s</font> %s',
				ShopState.M.VipTagColor,
				ShopState.M.VipTag,
				message.PrefixText
			)
		end
		return properties
	end
end

local function setupSounds()
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, _, purchased)
		if player == ShopState.localPlayer and purchased then
			PetUi.PlaySound("Purchase")
		end
	end)
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, _, purchased)
		if userId == ShopState.localPlayer.UserId and purchased then
			PetUi.PlaySound("Purchase")
		end
	end)
end

-- Lifecycle
function ShopController:Init() end

function ShopController:Start()
	local hud = ShopState.localPlayer:WaitForChild("PlayerGui"):WaitForChild("MainHUD")
	local root = hud:WaitForChild("Root") :: Frame
	local built, err = pcall(ShopCards.buildSkinned, root)
	if not built then
		-- never leave the shop empty: drop the half-built list and use the old tab list
		warn("[ShopController] shop skin failed, using the plain tab list: " .. tostring(err))
		local window = root:FindFirstChild("Window_Shop")
		local content = window and window:FindFirstChild("Content")
		local broken = content and content:FindFirstChild("ShopList")
		if broken then
			broken:Destroy()
		end
		table.clear(ShopState.allRows)
		ShopRows.build(root)
		ShopRows.selectTab(ShopState.current)
	end
	if built then
		local rightColumn = root:FindFirstChild("Right")
		local quick = rightColumn and rightColumn:FindFirstChild("QuickBoost")
		local quickStroke = quick and quick:FindFirstChildOfClass("UIStroke")
		if quickStroke then
			ShopSkin.rainbowBorder(quickStroke, ShopState.UI)
		end
	end
	FrameManager.SetPlaceholder("Shop", nil) -- the panel is filled now
	ShopRows.refresh()

	FrameManager.Opened:Connect(function(name)
		if name == "Shop" then
			ShopSkin.setActive(true) -- rainbow card animates only while the shop is open
			ShopRows.refresh()
			Store.FetchPrices(ShopRows.scheduleRefresh)
		end
	end)
	FrameManager.Closed:Connect(function(name)
		if name == "Shop" then
			ShopSkin.setActive(false)
		end
	end)
	StateController.Changed:Connect(function(changed)
		if changed.ultraOfferEnds then
			syncUltra()
		end
		if changed.passes then
			PriceLabels.refreshDisplays()
		end
		if FrameManager.IsOpen("Shop") then
			ShopRows.scheduleRefresh()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(ShopState.S.RefreshSeconds)
			if FrameManager.IsOpen("Shop") then
				ShopRows.refresh() -- boost and offer timers
			end
		end
	end)

	PriceLabels.watchDisplays()
	setupVipTag()
	setupSounds()
	if StateController.IsLoaded() then
		syncUltra()
	end
end

return ShopController
