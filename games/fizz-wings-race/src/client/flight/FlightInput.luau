--!strict
-- Keyboard, mouse, touch and controller, turned into one steering value.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Config: any = require(ReplicatedStorage.Shared.settings)
local F = Config.Flight
local INPUT = F.Input

local FlightState = require(script.Parent.FlightState)
type Flight = FlightState.Flight

local FlightInput = {}

-- Input
function FlightInput.readInput(f: Flight): (number, number, boolean)
	local x, y = 0, 0
	-- keyboard (WASD / arrows), not while typing in a box
	if not UserInputService:GetFocusedTextBox() then
		local function down(a: Enum.KeyCode, b: Enum.KeyCode): number
			return if UserInputService:IsKeyDown(a) or UserInputService:IsKeyDown(b) then 1 else 0
		end
		x = down(Enum.KeyCode.D, Enum.KeyCode.Right) - down(Enum.KeyCode.A, Enum.KeyCode.Left)
		y = down(Enum.KeyCode.W, Enum.KeyCode.Up) - down(Enum.KeyCode.S, Enum.KeyCode.Down)
	end
	-- gamepad left stick
	if UserInputService.GamepadEnabled then
		local ok, states = pcall(function()
			return UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1)
		end)
		if ok then
			for _, state in ipairs(states) do
				if state.KeyCode == Enum.KeyCode.Thumbstick1 then
					local v = state.Position
					if v.Magnitude > 0.15 then
						x, y = v.X, v.Y
					end
				end
			end
		end
	end
	-- touch flight stick
	if FlightState.stickVector.Magnitude > 0.08 then
		x, y = FlightState.stickVector.X, FlightState.stickVector.Y
	end
	if math.abs(x) > 0.05 or math.abs(y) > 0.05 then
		FlightState.mouseActive = false
	elseif INPUT.MouseSteer and FlightState.mouseActive and UserInputService.MouseEnabled then
		local camera = Workspace.CurrentCamera
		local view = camera.ViewportSize
		local m = UserInputService:GetMouseLocation()
		local dx = (m.X - view.X / 2) / view.Y
		local dy = (m.Y - view.Y / 2) / view.Y
		local function shape(v: number): number
			local a = math.abs(v)
			if a < INPUT.MouseDeadZone then
				return 0
			end
			return math.sign(v)
				* math.clamp((a - INPUT.MouseDeadZone) / (INPUT.MouseFullAt - INPUT.MouseDeadZone), 0, 1)
		end
		x, y = shape(dx), -shape(dy)
	end
	if INPUT.InvertPitch then
		y = -y
	end
	local boost = FlightState.boostHeld or FlightState.touchBoost

	return math.clamp(x, -1, 1), math.clamp(y, -1, 1), boost
end

return FlightInput
