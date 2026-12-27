--!strict
-- The only way other services report what players do. Starts and closes the session of each
-- player.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local A = require(ReplicatedStorage.Shared.settings.features.AnalyticsConfig)
local DataService = require(script.Parent.Parent.data.DataService)

local TelemetryState = require(script.Parent.TelemetryState)
local PlayerGroups = require(script.Parent.PlayerGroups)
local Funnels = require(script.Parent.Funnels)
local EconomyEvents = require(script.Parent.EconomyEvents)
local Retention = require(script.Parent.Retention)
local ShopEvents = require(script.Parent.ShopEvents)

local Progress = require(script.Parent.Progress)
local Milestones = require(script.Parent.Milestones)
local LevelEvents = require(script.Parent.LevelEvents)
local OldEvents = require(script.Parent.OldEvents)

local TelemetryService = { Priority = 10 }

-- Lifecycle
function TelemetryService:Init()
	local folder = ReplicatedStorage:WaitForChild("Remotes")
	local remote = folder:FindFirstChild("AnalyticsReport")
	if not (remote and remote:IsA("RemoteEvent")) then
		remote = Instance.new("RemoteEvent");
		(remote :: RemoteEvent).Name = "AnalyticsReport"
		(remote :: RemoteEvent).Parent = folder
	end
	ShopEvents.reportRemote = remote :: RemoteEvent
end

function TelemetryService:Start()
	ShopEvents.reportRemote.OnServerEvent:Connect(ShopEvents.onReport)
	DataService.OnLoaded(function(player, profile)
		if type(profile.analytics) ~= "table" then
			return
		end
		TelemetryState.loadedAt[player] = os.clock()
		-- a receipt that is not a test receipt = a Robux buyer from before analytics existed
		if not profile.analytics.payer then
			for _, id in ipairs(profile.receipts or {}) do
				if
					type(id) == "string"
					and string.sub(id, 1, #Config.Monetization.TestReceiptPrefix)
						~= Config.Monetization.TestReceiptPrefix
				then
					PlayerGroups.MarkPayer(player)
					break
				end
			end
		end
		task.spawn(
			function() -- Joined waits up to 6 s for the client's Platform report: step 1 is the one the dashboard filters on
				local deadline = os.clock() + 6
				while not TelemetryState.platform[player] and player.Parent == Players and os.clock() < deadline do
					task.wait(0.25)
				end
				if player.Parent == Players then
					Funnels.Onboarding(player, "Joined")
				end
			end
		)
		Funnels.FunnelStart(
			player,
			"DailyLoop",
			`{player.UserId}-{Retention.dayOf()}`,
			PlayerGroups.Fields(player, Retention.streakBucket(profile))
		)
		Funnels.FunnelStep(player, "DailyLoop", "Joined")
	end)
	DataService.Removing:Connect(function(player)
		EconomyEvents.flushEconomy(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		EconomyEvents.flushEconomy(player)
		TelemetryState.sessions[player] = nil
		TelemetryState.platform[player] = nil
		TelemetryState.levelOf[player] = nil
		TelemetryState.counterAt[player] = nil
		TelemetryState.economy[player] = nil
		TelemetryState.loadedAt[player] = nil
		ShopEvents.offerShownAt[player] = nil
		Retention.spawnAt[player] = nil
	end)
	game:BindToClose(function()
		for _, player in ipairs(Players:GetPlayers()) do
			EconomyEvents.flushEconomy(player)
		end
	end)
	task.spawn(function()
		local sinceFlush = 0
		while true do
			task.wait(A.Onboarding.CheckSeconds)
			sinceFlush += A.Onboarding.CheckSeconds
			for _, player in ipairs(Players:GetPlayers()) do
				local ok, err = pcall(Retention.tickPlayer, player)
				if not ok and not TelemetryState.warned.tick then
					TelemetryState.warned.tick = true
					warn(`[TelemetryService] tick failed: {err}`)
				end
			end
			if sinceFlush >= A.Economy.FlushSeconds then
				sinceFlush = 0
				for _, player in ipairs(Players:GetPlayers()) do
					EconomyEvents.flushEconomy(player)
				end
			end
		end
	end)
end

TelemetryService.RebirthBucket = PlayerGroups.RebirthBucket
TelemetryService.GearBucket = PlayerGroups.GearBucket
TelemetryService.BarBucket = PlayerGroups.BarBucket
TelemetryService.IsPayer = PlayerGroups.IsPayer
TelemetryService.MarkPayer = PlayerGroups.MarkPayer
TelemetryService.Fields = PlayerGroups.Fields
TelemetryService.GearOf = PlayerGroups.GearOf
TelemetryService.SetLevel = PlayerGroups.SetLevel
TelemetryService.Onboarding = Funnels.Onboarding
TelemetryService.FunnelStart = Funnels.FunnelStart
TelemetryService.FunnelSession = Funnels.FunnelSession
TelemetryService.FunnelLast = Funnels.FunnelLast
TelemetryService.FunnelClose = Funnels.FunnelClose
TelemetryService.FunnelStep = Funnels.FunnelStep
TelemetryService.ProgressStart = Progress.ProgressStart
TelemetryService.ProgressComplete = Progress.ProgressComplete
TelemetryService.ProgressFail = Progress.ProgressFail
TelemetryService.Economy = EconomyEvents.Economy
TelemetryService.Milestone = Milestones.Milestone
TelemetryService.HasMilestone = Milestones.HasMilestone
TelemetryService.Count = Milestones.Count
TelemetryService.RobuxPurchase = Milestones.RobuxPurchase
TelemetryService.LevelPad = LevelEvents.LevelPad
TelemetryService.LevelLaunched = LevelEvents.LevelLaunched
TelemetryService.LevelRing = LevelEvents.LevelRing
TelemetryService.LevelFinished = LevelEvents.LevelFinished
TelemetryService.LevelReward = LevelEvents.LevelReward
TelemetryService.LevelFailed = LevelEvents.LevelFailed
TelemetryService.Rebirthed = LevelEvents.Rebirthed
TelemetryService.LogFunnel = OldEvents.LogFunnel
TelemetryService.HasLogged = OldEvents.HasLogged
TelemetryService.LogEconomy = OldEvents.LogEconomy
TelemetryService.LogCustom = OldEvents.LogCustom
TelemetryService.ShopOpened = ShopEvents.ShopOpened
TelemetryService.Prompted = ShopEvents.Prompted
TelemetryService.Purchased = ShopEvents.Purchased
TelemetryService.OfferShown = ShopEvents.OfferShown
TelemetryService.OfferTapped = ShopEvents.OfferTapped
TelemetryService.HatchPanelOpened = ShopEvents.HatchPanelOpened
TelemetryService.HatchStep = ShopEvents.HatchStep
TelemetryService.PetEquipped = ShopEvents.PetEquipped

return TelemetryService
