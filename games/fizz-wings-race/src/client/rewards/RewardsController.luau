--!strict
-- Free gifts, daily rewards and offline earnings.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Format = require(ReplicatedStorage.Shared.logic.Format)
local FrameManager = require(script.Parent.Parent.ui.FrameManager)
local HudController = require(script.Parent.Parent.hud.HudController)
local StateController = require(script.Parent.Parent.state.StateController)
local Store = require(script.Parent.Parent.state.Store)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local RewardsState = require(script.Parent.RewardsState)
local Gifts = require(script.Parent.Gifts)
local DailyRewards = require(script.Parent.DailyRewards)
local OfflineEarnings = require(script.Parent.OfflineEarnings)

local RewardsController = { Priority = 63 }

local function refreshRank()
	local rank = StateController.GetValue("fizzRank")
	if type(rank) ~= "number" then
		return
	end
	HudController.SetRankLine(
		if rank > 0
			then UiKit.Fill(RewardsState.LB.RankLine, { rank = Format.Comma(rank) })
			else UiKit.Fill(RewardsState.LB.RankLineNone, { scan = tostring(RewardsState.LB.Scan) })
	)
end

-- Lifecycle
function RewardsController:Init()
	local folder = ReplicatedStorage:WaitForChild("Remotes")
	RewardsState.remotes.ClaimGift = folder:WaitForChild("ClaimGift") :: RemoteEvent
	RewardsState.remotes.ClaimDaily = folder:WaitForChild("ClaimDaily") :: RemoteEvent
end

function RewardsController:Start()
	local hud = RewardsState.localPlayer:WaitForChild("PlayerGui"):WaitForChild("MainHUD")
	local root = hud:WaitForChild("Root") :: Frame
	Gifts.buildGifts(root)
	DailyRewards.buildDaily(root)
	OfflineEarnings.buildOffline(root)
	OfflineEarnings.buildOfflineLine(root)
	for _, name in ipairs({ "Gifts", "Daily", "Offline" }) do
		FrameManager.SetPlaceholder(name, nil) -- the panels are filled now
	end

	FrameManager.Opened:Connect(function(name)
		if name == "Gifts" then
			Gifts.refreshGifts()
		elseif name == "Daily" then
			DailyRewards.refreshDaily()
		end
	end)

	Store.FetchPrices(OfflineEarnings.refreshOfferPrice) -- the real Robux price of CLAIM 10X once Roblox answers

	StateController.Changed:Connect(function(changed)
		if changed.giftsStart or changed.giftsClaimed then
			Gifts.refreshGifts()
		end
		if changed.daily or changed.dailyDay or changed.dailyNext or changed.specialPets then
			DailyRewards.refreshDaily()
		end
		if changed.offlineWelcome then
			OfflineEarnings.checkOffline()
		end
		if changed.fizzRank then
			refreshRank()
		end
	end)

	local function refreshAll()
		Gifts.refreshGifts()
		DailyRewards.refreshDaily()
		OfflineEarnings.refreshOfflineLine()
		refreshRank()
		OfflineEarnings.checkOffline()
	end
	if StateController.IsLoaded() then
		refreshAll()
	end
	StateController.Loaded:Connect(refreshAll)

	task.spawn(function()
		while true do
			task.wait(RewardsState.G.RefreshSeconds) -- countdowns, "!" badges (also while the panels are closed)
			refreshAll()
		end
	end)
end

return RewardsController
