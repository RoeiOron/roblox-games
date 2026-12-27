--!strict
-- What the event shows now: pumpkins, what you own and what you found today.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Events: any = require(ReplicatedStorage.Shared.settings.features.Events)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local SettingsController = require(script.Parent.Parent.ui.SettingsController)
local StateController = require(script.Parent.Parent.state.StateController)
local UiKit = require(script.Parent.Parent.ui.UiKit)
local ShopUiConfig: any = require(ReplicatedStorage.Shared.settings.features.ShopUiConfig)

type Row = { item: any, button: GuiButton, label: TextLabel, stroke: UIStroke }

local EventState: any = {}

EventState.NAME = "Halloween"
EventState.H = Events.Halloween
EventState.UI = EventState.H.Ui
EventState.B = Config.Hud.Bottles
EventState.STYLE = Config.UiStyle
EventState.ORANGE = EventState.H.Colors.Orange
EventState.PURPLE = EventState.H.Colors.Purple
EventState.SKIN = ShopUiConfig.Ui
EventState.GEAR = EventState.SKIN.GearRows -- tile / info look shared with the Gear rows
EventState.ROWS = EventState.SKIN.EventRows -- palettes, 3D icon per item kind and the LIMITED tag (Shared.ShopUiConfig)

EventState.localPlayer = Players.LocalPlayer
EventState.remotes = {} :: { [string]: RemoteEvent }

EventState.active = false
EventState.counter = nil :: TextLabel?
EventState.eventButton = nil :: GuiButton?
EventState.eventLabel = nil :: TextLabel?
EventState.windowFrame = nil :: Frame?
EventState.header = nil :: TextLabel?
EventState.tabs = {} :: { [string]: { button: GuiButton, list: ScrollingFrame } }
EventState.currentTab = "Shop"
EventState.shopRows = {} :: { Row }
EventState.huntLines = {} :: { [string]: TextLabel }
EventState.huntTotal = nil :: TextLabel?
EventState.lastClick = -math.huge
EventState.laughSound = nil :: Sound? -- the ring laugh playing now
EventState.countersBase = {} :: { [Instance]: UDim2 }

-- State helpers
local function wallet(): any
	local events = StateController.GetValue("events")
	local w = type(events) == "table" and events[EventState.H.Key]
	return if type(w) == "table" then w else {}
end

function EventState.pumpkins(): number
	return Events.Balance(StateController.GetValue("events"), EventState.NAME)
end

local function cosmetics(): any
	local c = StateController.GetValue("cosmetics")
	return if type(c) == "table" then c else {}
end

function EventState.ownsCosmetics(): boolean
	local owned = cosmetics().owned
	return type(owned) == "table" and next(owned) ~= nil
end

function EventState.owns(item: any): boolean
	if item.Kind == "Bundle" then -- the Mega Pack counts as owned once every item in it is
		for _, id in ipairs(item.Includes or {}) do
			for _, other in ipairs(EventState.H.Shop) do
				if other.Id == id and not EventState.owns(other) then
					return false
				end
			end
		end
		return true
	end
	if item.Kind == "Trail" or item.Kind == "Hat" then
		local owned = cosmetics().owned
		return type(owned) == "table" and owned[item.Id] == true
	elseif item.Kind == "Bottle" then
		local bottles = StateController.GetValue("bottles")
		return type(bottles) == "table" and bottles[item.Index] == true
	elseif item.Kind == "Wings" then
		local flight = StateController.GetValue("flight")
		local owned = type(flight) == "table" and flight.wingsOwned
		return type(owned) == "table" and owned[tostring(item.Index)] == true
	end
	return false
end

function EventState.equipped(item: any): boolean
	if item.Kind == "Trail" then
		return cosmetics().trail == item.Id
	elseif item.Kind == "Hat" then
		return cosmetics().hat == item.Id
	elseif item.Kind == "Bottle" then
		return tonumber(StateController.GetValue("equippedBottle")) == item.Index
	elseif item.Kind == "Wings" then
		local flight = StateController.GetValue("flight")
		return type(flight) == "table" and tonumber(flight.wings) == item.Index
	end
	return false
end

function EventState.foundToday(): { [string]: boolean }
	local found = wallet().found
	if type(found) == "table" and found.day == Events.Day() and type(found.ids) == "table" then
		return found.ids
	end
	return {}
end

function EventState.lowFx(): boolean
	return SettingsController.Get("lowFx") or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
end

-- HUD: counter + button
function EventState.refreshHud()
	local show = EventState.active
	if EventState.counter then
		EventState.counter.Visible = show
		EventState.counter.Text = UiKit.Fill(EventState.UI.Counter, { n = Format.Comma(EventState.pumpkins()) })
		-- the Left block grows by one counter row while it is shown (Counters list + Left frame)
		for inst, base in pairs(EventState.countersBase) do
			local gui = inst :: GuiObject
			gui.Size = if show then base + UDim2.fromOffset(0, EventState.counter.Size.Y.Offset + 2) else base
		end
	end
	if EventState.eventButton then
		EventState.eventButton.Visible = EventState.active or EventState.ownsCosmetics()
	end
	if EventState.eventLabel then
		EventState.eventLabel.Text = if EventState.active
			then EventState.UI.Button .. "\n" .. UiKit.Fill(
				EventState.UI.ButtonTimer,
				{ time = Events.FormatLeft(Events.SecondsLeft(EventState.NAME)) }
			)
			else EventState.UI.Button
	end
end

function EventState.popGain(amount: number)
	if not EventState.counter or amount <= 0 then
		return
	end
	local pop = EventState.counter:Clone()
	pop.Name = "Pop"
	pop.Text = UiKit.Fill(EventState.UI.Gain, { n = tostring(amount) })
	pop.TextColor3 = EventState.ORANGE
	pop.Size = UDim2.new(0, 120, 0, EventState.counter.Size.Y.Offset)
	pop.Position = UDim2.new(0, EventState.counter.AbsoluteSize.X * 0.55, 0, 0)
	pop.AnchorPoint = Vector2.zero
	pop.Parent = EventState.counter
	UiKit.Tween(pop, 0.9, { Position = pop.Position - UDim2.fromOffset(0, 26), TextTransparency = 1 })
	task.delay(1, function()
		pop:Destroy()
	end)
	local scale = EventState.counter:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Parent = EventState.counter
	scale.Scale = 1.25
	UiKit.Tween(scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
end

return EventState
