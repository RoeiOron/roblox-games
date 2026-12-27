--!strict
-- What the backpack window shows now, and what the player owns.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local StateController = require(script.Parent.Parent.state.StateController)
local ShopUiConfig: any = require(ReplicatedStorage.Shared.settings.features.ShopUiConfig)

export type Row = {
	index: number,
	stroke: UIStroke,
	frame: Frame,
	equip: GuiButton,
	equipLabel: TextLabel,
	priceBox: Frame,
	price: GuiButton,
	priceLabel: TextLabel,
	robux: GuiButton?,
}
type Tab = { button: GuiButton, list: GuiObject, rows: { Row } }

local BottlesState: any = {}

BottlesState.B = Config.Hud.Bottles
BottlesState.STYLE = Config.UiStyle
BottlesState.SKIN = ShopUiConfig.Ui
BottlesState.LOOK = BottlesState.SKIN.GearRows
BottlesState.WINGS = Config.Flight.Wings
BottlesState.FizzPads = require(ReplicatedStorage.Shared.settings.features.FizzPadsConfig)
BottlesState.PadFormulas = require(ReplicatedStorage.Shared.logic.Formulas)
BottlesState.TAB_BOTTLES = "Bottles"
BottlesState.TAB_WINGS = "Wings"
BottlesState.TAB_PETS = "Pets"
BottlesState.TABS = {
	{ Key = BottlesState.TAB_BOTTLES, Text = "🥤 BOTTLES" },
	{ Key = BottlesState.TAB_WINGS, Text = "🦅 WINGS" },
	{ Key = BottlesState.TAB_PETS, Text = "🐾 PETS" },
}

BottlesState.localPlayer = Players.LocalPlayer
BottlesState.remotes = {} :: { [string]: RemoteEvent }

BottlesState.tabs = {} :: { [string]: Tab }
BottlesState.currentTab = BottlesState.TAB_BOTTLES

BottlesState.normalStroke = BottlesState.STYLE.StrokeColor
BottlesState.lastClick = -math.huge
BottlesState.tabListeners = {} :: { [string]: { (boolean) -> () } }

-- State helpers
function BottlesState.isBottleOwned(index: number): boolean
	local bottles = StateController.GetValue("bottles")
	return type(bottles) == "table" and bottles[index] == true
end

local function flightField(): any
	local flight = StateController.GetValue("flight")
	return if type(flight) == "table" then flight else {}
end

function BottlesState.equippedWing(): number
	return tonumber(flightField().wings) or 1
end

function BottlesState.ownsWing(index: number): boolean
	if index == 1 or index == BottlesState.equippedWing() then
		return true
	end
	local owned = flightField().wingsOwned
	return type(owned) == "table" and owned[tostring(index)] == true
end

function BottlesState.trimNumber(n: number): string -- 4.5 -> "4.5", 6 -> "6"
	return (string.gsub(string.format("%.1f", n), "%.0$", ""))
end

function BottlesState.notifyTab(key: string, on: boolean)
	for _, callback in ipairs(BottlesState.tabListeners[key] or {}) do
		callback(on)
	end
end

return BottlesState
