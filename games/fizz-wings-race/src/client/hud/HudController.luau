--!strict
-- The main screen. Other files use it to show a badge, hide a side or hold the Wins number.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local StateController = require(script.Parent.Parent.state.StateController)
local Store = require(script.Parent.Parent.state.Store)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local HudState = require(script.Parent.HudState)
local HudVisibility = require(script.Parent.HudVisibility)
local HudRefresh = require(script.Parent.HudRefresh)
local WorldBanner = require(script.Parent.WorldBanner)
local Hints = require(script.Parent.Hints)
local HudSetup = require(script.Parent.HudSetup)

local UltraButton = require(script.Parent.UltraButton)
require(script.Parent.LevelUpEffect)
require(script.Parent.NextGoal)

local HudController = { Priority = 30 }

-- Lifecycle
function HudController:Init()
	local folder = ReplicatedStorage:WaitForChild("Remotes")
	HudState.remotes.ToggleAuto = folder:WaitForChild("ToggleAuto") :: RemoteEvent
	HudState.remotes.Teleport = folder:WaitForChild("Teleport") :: RemoteEvent
	HudState.remotes.ToggleAutoRebirth = folder:WaitForChild("ToggleAutoRebirth") :: RemoteEvent
end

function HudController:Start()
	HudSetup.bindInstances()
	HudSetup.setStaticTexts()
	HudSetup.registerPanels()
	HudSetup.wireInput()
	Hints.startHints()

	HudState.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(HudVisibility.applyScale)
	HudVisibility.applyScale()

	-- real Roblox prices (when the IDs are set) replace the Config prices on the packs and 2X FIZZ
	Store.FetchPrices(function()
		if Config.Products.DoubleFizz and Config.Products.DoubleFizz.Price > 0 then
			HudState.quickPrice.Text =
				UiKit.Fill(HudState.HUD.QuickBoostPrice, { price = Store.PriceText(false, "DoubleFizz") })
		end
		HudRefresh.scheduleRefresh()
	end)

	StateController.Changed:Connect(function(changed, _, isSnapshot)
		HudRefresh.scheduleRefresh()
		if changed.currentWorld then
			WorldBanner.refreshBanner()
			local world = tonumber(StateController.GetValue("currentWorld"))
			if not isSnapshot and world ~= HudState.lastWorld then
				WorldBanner.showWorldCard()
			end
			HudState.lastWorld = world
		end
	end)
	local function onFirstLoad()
		WorldBanner.refreshBanner()
		HudState.lastWorld = tonumber(StateController.GetValue("currentWorld")) or 1
		WorldBanner.showWorldCard()
	end
	if StateController.IsLoaded() then
		onFirstLoad()
	else
		StateController.Loaded:Once(onFirstLoad)
	end
	HudRefresh.refresh()

	task.spawn(function()
		while true do
			task.wait(HudState.HUD.RefreshSeconds)
			HudRefresh.refresh() -- boost expiry, ULTRA PACK countdown
		end
	end)
end

HudController.Context = HudState.Context
HudController.ScaleFor = HudVisibility.ScaleFor
HudController.SetKeepClear = HudVisibility.SetKeepClear
HudController.SetClipMode = HudVisibility.SetClipMode
HudController.SetFlightLock = HudVisibility.SetFlightLock
HudController.SetBadge = UltraButton.SetBadge
HudController.SetRankLine = UltraButton.SetRankLine
HudController.SetUltraOffer = UltraButton.SetUltraOffer
HudController.HoldWins = HudRefresh.HoldWins
HudController.ReleaseWins = HudRefresh.ReleaseWins

return HudController
