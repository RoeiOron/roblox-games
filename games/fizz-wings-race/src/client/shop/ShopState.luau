--!strict
-- What the shop window shows right now, and what the player owns.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local StateController = require(script.Parent.Parent.state.StateController)
local ShopUiConfig: any = require(ReplicatedStorage.Shared.settings.features.ShopUiConfig)

export type Row = {
	key: string,
	isPass: boolean,
	frame: Frame,
	sub: TextLabel?,
	button: GuiButton,
	label: TextLabel,
	skinned: boolean, -- built by ShopSkin (new colours); false = old tab row
	compact: boolean, -- boost / pack card: one short line
	fixedSub: string?, -- bundle rows with a fixed line
}
type Tab = { key: string, button: GuiButton, list: ScrollingFrame, rows: { Row } }
type Display = { key: string, label: TextLabel?, original: string, last: number }

local ShopState: any = {}

ShopState.S = Config.Shop
ShopState.UI = ShopUiConfig.Ui
ShopState.UI_TEXT = ShopUiConfig.Text
ShopState.M = Config.Monetization
ShopState.TAGS = Config.Tags
ShopState.localPlayer = Players.LocalPlayer

ShopState.tabs = {} :: { Tab }
ShopState.allRows = {} :: { Row }
ShopState.current = ShopState.S.Tabs[1].Key
ShopState.displays = {} :: { [BasePart]: Display }
ShopState.refreshQueued = false

-- Helpers
function ShopState.ultraLeft(): number
	local ends = tonumber(StateController.GetValue("ultraOfferEnds")) or 0
	return math.max(0, ends - workspace:GetServerTimeNow())
end

function ShopState.serverBoostLeft(): number
	local ends = tonumber(StateController.GetValue("serverBoostEnds")) or 0
	return math.max(0, ends - workspace:GetServerTimeNow())
end

-- Training pads are owned through profile.trainUnlocked["T<tier>"] (replicated state key `trainUnlocked`, TrainingService).
function ShopState.padOwned(tier: number): boolean
	local map = StateController.GetValue("trainUnlocked")
	return type(map) == "table" and map["T" .. tostring(tier)] == true
end

function ShopState.setMaxText(label: TextLabel, size: number)
	local limit = label:FindFirstChildOfClass("UITextSizeConstraint") or Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = size
	limit.Parent = label
end

return ShopState
