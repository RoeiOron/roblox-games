--!strict
-- The flight on the player's side, as the rest of the game sees it.

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Config: any = require(ReplicatedStorage.Shared.settings)
local HudController = require(script.Parent.Parent.hud.HudController)
local StateController = require(script.Parent.Parent.state.StateController)
local Store = require(script.Parent.Parent.state.Store)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local FlightState = require(script.Parent.FlightState)
local FlightHud = require(script.Parent.FlightHud)
local CustomSpeed = require(script.Parent.CustomSpeed)
local WingAnimation = require(script.Parent.WingAnimation)
local FlightLoop = require(script.Parent.FlightLoop)
local ResultCard = require(script.Parent.ResultCard)
local FlightSession = require(script.Parent.FlightSession)

require(script.Parent.FlightHelpers)
require(script.Parent.WindEffects)
require(script.Parent.Breakables)
require(script.Parent.Ghost)
require(script.Parent.CharacterControl)
require(script.Parent.FlightInput)
require(script.Parent.FlightPhysics)

local FlightController = { Priority = 61 }

-- Lifecycle
function FlightController:Init()
	local folder = ReplicatedStorage:WaitForChild("Remotes")
	for _, name in ipairs({ "FlightEvent", "FlightState", "StartCharge", "ReleaseCharge", "SetFlightSpeed" }) do
		FlightState.remotes[name] = folder:WaitForChild(name) :: RemoteEvent
	end
end

function FlightController:Start()
	FlightHud.buildUi()
	FlightHud.showFlightUi(false)
	ResultCard.padTitles(false)
	RunService.RenderStepped:Connect(WingAnimation.animateWings) -- everyone's wings: Folded <-> Spread
	-- touch flight stick
	local function stickUpdate(input: InputObject)
		local center = FlightState.stickBase.AbsolutePosition + FlightState.stickBase.AbsoluteSize / 2
		local radius = FlightState.stickBase.AbsoluteSize.X / 2
		local d = Vector2.new(input.Position.X, input.Position.Y) - center
		if d.Magnitude > radius then
			d = d.Unit * radius
		end
		FlightState.stickVector = Vector2.new(d.X / radius, -d.Y / radius) -- screen up = nose up
		FlightState.stickKnob.Position =
			UDim2.new(0.5, d.X / FlightState.factor.Scale, 0.5, d.Y / FlightState.factor.Scale)
	end
	UserInputService.TouchStarted:Connect(function(input)
		if not FlightState.stickBase.Visible or FlightState.stickTouch then
			return
		end
		local p, s = FlightState.stickBase.AbsolutePosition, FlightState.stickBase.AbsoluteSize
		if
			input.Position.X >= p.X
			and input.Position.X <= p.X + s.X
			and input.Position.Y >= p.Y
			and input.Position.Y <= p.Y + s.Y
		then
			FlightState.stickTouch = input
			stickUpdate(input)
		end
	end)
	UserInputService.TouchMoved:Connect(function(input)
		if input == FlightState.stickTouch then
			stickUpdate(input)
		end
	end)
	UserInputService.TouchEnded:Connect(function(input)
		if input == FlightState.stickTouch then
			FlightState.stickTouch = nil
			FlightState.stickVector = Vector2.zero
			FlightState.stickKnob.Position = UDim2.fromScale(0.5, 0.5)
		end
	end)
	-- BOOST button (hold), retry buttons, result card buttons
	FlightState.boostButton.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			FlightState.touchBoost = true
		end
	end)
	FlightState.boostButton.InputEnded:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			FlightState.touchBoost = false
		end
	end)
	UiKit.Press(FlightState.boostButton, nil)
	UiKit.Press(FlightState.retryButton, FlightSession.requestRestart)
	UiKit.Press(FlightState.cardRetry, FlightSession.requestRestart)
	UiKit.Press(FlightState.cardRetryPaid, FlightSession.onPaidRetry)
	MarketplaceService.PromptProductPurchaseFinished:Connect(
		function(userId: number, productId: number, isPurchased: boolean)
			local price = FlightState.retryPrice
			if
				not (FlightState.retryAsked and price and price > 0 and userId == FlightState.localPlayer.UserId)
				or isPurchased
			then
				return
			end
			local product = Config.Products["FlightRetry" .. tostring(price)]
			if product and product.Id == productId then -- closed without buying: the flight may go home, the button works again
				FlightState.retryAsked = false
				FlightLoop.report("RetryCancel")
			end
		end
	)
	UiKit.Press(FlightState.cardTriple, function()
		if not FlightState.tripleDoneLocal then
			Store.PromptProduct("WinsTriple")
		end
	end)
	UiKit.Press(FlightState.cardHub, function()
		local f = FlightState.flight
		if f then
			FlightState.remotes.FlightEvent:FireServer(f.id, "Quit")
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseMovement
			and FlightState.flight
			and FlightState.flight.active
		then
			FlightState.mouseActive = true
		end
	end)
	FlightState.remotes.FlightState.OnClientEvent:Connect(FlightSession.onState)
	-- Custom Speed box
	UiKit.Press(FlightState.speedMinus, function()
		CustomSpeed.setSpeedPct(FlightState.speedPct - FlightState.CS.StepPercent)
	end)
	UiKit.Press(FlightState.speedPlus, function()
		CustomSpeed.setSpeedPct(FlightState.speedPct + FlightState.CS.StepPercent)
	end)
	FlightState.speedInput.FocusLost:Connect(function()
		local n = tonumber(FlightState.speedInput.Text)
		local wings = if FlightState.flight then FlightState.flight.wings else CustomSpeed.currentWings()
		if n then
			CustomSpeed.setSpeedPct(n / CustomSpeed.flightMax(wings) * 100) -- typed speed is a share of MAX (wings x Fizz pressure), as shown
		else
			CustomSpeed.refreshSpeedBox()
		end
	end)
	StateController.Observe("flight", function(data: any)
		if type(data) == "table" and tonumber(data.speedPct) and FlightState.speedSendToken == 0 then
			FlightState.speedPct = math.clamp(tonumber(data.speedPct) :: number, FlightState.CS.MinPercent, 100)
		end
		CustomSpeed.refreshSpeedBox()
	end)
	StateController.Observe("tripleDone", function(done: any)
		-- the server granted the 3x Wins for this clear: the button turns into "3x WINS!" (a stale value never shows: only a change while the card is open counts)
		if
			done == true
			and FlightState.card.Visible
			and FlightState.cardTriple.Visible
			and not FlightState.tripleDoneLocal
		then
			FlightState.tripleDoneLocal = true
			ResultCard.refreshTriple()
		end
	end)
	-- watchdog: the server says there is no flight session and none is running here -> the flight UI is off and the side HUD is free
	StateController.Observe("flightSession", function(id: any)
		if (tonumber(id) or 0) == 0 and FlightState.flight == nil then
			FlightHud.showFlightUi(false)
			HudController.SetFlightLock(false)
		end
	end)
	StateController.Observe("launchState", function()
		CustomSpeed.refreshSpeedVisibility()
	end)
	StateController.Observe("launchPad", function()
		CustomSpeed.refreshSpeedVisibility()
	end)
	FlightState.localPlayer.CharacterAdded:Connect(function()
		if FlightState.flight then
			FlightSession.cleanup()
		end
		FlightState.exhaust = nil
	end)
end

return FlightController
