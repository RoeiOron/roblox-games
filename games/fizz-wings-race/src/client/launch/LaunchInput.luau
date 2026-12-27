--!strict
-- Hold and release, by touch, mouse, keyboard or controller.

local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local SoundController = require(script.Parent.Parent.audio.SoundController)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local LaunchView = require(script.Parent.LaunchView)
local LaunchButton = require(script.Parent.LaunchButton)
local ResultPopup = require(script.Parent.ResultPopup)

local LaunchInput = {}

-- Input
local function press(input: InputObject?)
	if LaunchView.charging or LaunchView.launchState ~= "pad" then
		return
	end
	LaunchView.charging = true
	LaunchView.pressAt = os.clock()
	LaunchView.pressInput = input
	LaunchView.remotes.StartCharge:FireServer()
	UiKit.SetGradient(LaunchView.button, LaunchView.UI.ButtonHeldColors)
	LaunchView.chargeSound = SoundController.Play("ChargeLoop", { parent = LaunchView.gui, looped = true })
	if LaunchView.meterConnection then
		LaunchView.meterConnection:Disconnect()
	end
	LaunchView.meterConnection = RunService.RenderStepped:Connect(function()
		LaunchButton.setMeter(Formulas.ChargeFromHeld(os.clock() - LaunchView.pressAt)) -- the server auto-releases at the max
	end)
end

local function releaseInput()
	if not LaunchView.charging then
		return
	end
	LaunchView.charging = false
	LaunchView.pressInput = nil
	LaunchView.remotes.ReleaseCharge:FireServer(os.clock() - LaunchView.pressAt)
	LaunchButton.stopMeter()
end

function LaunchInput.cancelCharge()
	LaunchView.charging = false
	LaunchView.pressInput = nil
	LaunchButton.stopMeter()
end

local function sendLeave()
	if LaunchView.launchState == "pad" and not LaunchView.charging and not LaunchView.leaveSent then
		LaunchView.leaveSent = true
		LaunchView.remotes.LeavePad:FireServer()
	end
end

local function onAction(name: string, inputState: Enum.UserInputState, input: InputObject): Enum.ContextActionResult
	if name == LaunchView.ACTION then
		if inputState == Enum.UserInputState.Begin then
			press(input)
		elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
			releaseInput()
		end
	elseif name == LaunchView.LEAVE_ACTION and inputState == Enum.UserInputState.Begin then
		sendLeave()
	end
	return Enum.ContextActionResult.Sink -- ButtonA must not also jump (= leave the pad)
end

function LaunchInput.setBound(wanted: boolean)
	if wanted == LaunchView.bound then
		return
	end
	LaunchView.bound = wanted
	if wanted then
		ContextActionService:BindActionAtPriority(
			LaunchView.ACTION,
			onAction,
			false,
			Enum.ContextActionPriority.High.Value,
			table.unpack(Config.Launch.ChargeKeys or { Enum.KeyCode.E, Enum.KeyCode.ButtonA })
		)
		ContextActionService:BindActionAtPriority(
			LaunchView.LEAVE_ACTION,
			onAction,
			false,
			Enum.ContextActionPriority.High.Value,
			Enum.KeyCode.ButtonB
		)
	else
		ContextActionService:UnbindAction(LaunchView.ACTION)
		ContextActionService:UnbindAction(LaunchView.LEAVE_ACTION)
	end
end

function LaunchInput.bindInput()
	UiKit.Press(LaunchView.button, nil) -- hover / press scale only; charging is handled below
	LaunchView.button.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			press(input)
		end
	end)
	-- the finger may slide off the button before lifting: listen globally for the end of the same press
	UserInputService.InputEnded:Connect(function(input)
		if not LaunchView.charging or not LaunchView.pressInput then
			return
		end
		if
			input == LaunchView.pressInput
			or (
				input.UserInputType == Enum.UserInputType.MouseButton1
				and LaunchView.pressInput.UserInputType == Enum.UserInputType.MouseButton1
			)
		then
			releaseInput()
		end
	end)
	UserInputService.JumpRequest:Connect(sendLeave)
	UiKit.Press(LaunchView.againButton, function()
		ResultPopup.hidePopup()
		LaunchView.remotes.LaunchAgain:FireServer()
	end)
end

return LaunchInput
