--!strict
-- The speed box: fly slower than your maximum if you want.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local StateController = require(script.Parent.Parent.state.StateController)
local UiKit = require(script.Parent.Parent.ui.UiKit)
local F = Config.Flight

local FlightState = require(script.Parent.FlightState)
type Flight = FlightState.Flight

local CustomSpeed = {}

-- Custom Speed
function CustomSpeed.currentWings(): any
	local data = StateController.GetValue("flight")
	local index = if type(data) == "table" then tonumber(data.wings) else nil
	return F.Wings[index or 1] or F.Wings[1]
end

-- MAX = the wings' MaxSpeed x Fizz pressure (Formulas.FlightMaxSpeed)
function CustomSpeed.flightMax(wings: any): number
	return Formulas.FlightMaxSpeed(
		wings.MaxSpeed,
		Formulas.NormFizz(
			tonumber(StateController.GetValue("fizz")) or 0,
			tonumber(StateController.GetValue("rebirths")) or 0
		)
	)
end

-- The cruise speed: Custom Speed % of MAX, never below a safe margin over StallSpeed
function CustomSpeed.speedCap(wings: any): number
	-- fuel-only progression: no Custom Speed, the cap is always MAX
	return math.max(CustomSpeed.flightMax(wings), wings.StallSpeed * FlightState.CS.StallMargin)
end

function CustomSpeed.refreshSpeedBox()
	local wings = if FlightState.flight then FlightState.flight.wings else CustomSpeed.currentWings()
	local maxSpeed = CustomSpeed.flightMax(wings)
	local max = math.floor(maxSpeed + 0.5) -- same rounding as the box, so 100% reads "Custom Speed 124 · MAX 124"
	if not FlightState.speedInput:IsFocused() then
		FlightState.speedInput.Text = tostring(math.max(1, math.floor(maxSpeed * FlightState.speedPct / 100 + 0.5)))
	end
	FlightState.speedMaxLabel.Text = UiKit.Fill(FlightState.CS.MaxLabel, { max = tostring(max) })
end

function CustomSpeed.setSpeedPct(pct: number)
	FlightState.speedPct = math.clamp(math.floor(pct + 0.5), FlightState.CS.MinPercent, 100)
	CustomSpeed.refreshSpeedBox()
	FlightState.speedSendToken += 1
	local token = FlightState.speedSendToken
	task.delay(FlightState.CS.SendDelay, function()
		if token == FlightState.speedSendToken then
			FlightState.remotes.SetFlightSpeed:FireServer(FlightState.speedPct)
		end
	end)
end

function CustomSpeed.refreshSpeedVisibility()
	local pad = tonumber(StateController.GetValue("launchPad")) or 0
	local state = StateController.GetValue("launchState")
	local onFlightPad = pad > 100 and (state == "pad" or state == "charging")
	FlightState.speedBox.Visible = FlightState.CS.Enabled ~= false
		and (onFlightPad or (FlightState.flight ~= nil and FlightState.flight.active))
	if FlightState.speedBox.Visible then
		CustomSpeed.refreshSpeedBox()
	end
end

return CustomSpeed
