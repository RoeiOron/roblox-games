--!strict
-- Launching from a pad: button, power, effects and result.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HudController = require(script.Parent.Parent.hud.HudController)
local StateController = require(script.Parent.Parent.state.StateController)

local LaunchView = require(script.Parent.LaunchView)
local LaunchButton = require(script.Parent.LaunchButton)
local ResultPopup = require(script.Parent.ResultPopup)
local LaunchEffects = require(script.Parent.LaunchEffects)
local LaunchInput = require(script.Parent.LaunchInput)

local LaunchController = { Priority = 60 }

-- Server state
local function onLaunchState(value: any)
	local state = if type(value) == "string" then value else "idle"
	LaunchView.launchState = state
	LaunchView.leaveSent = false
	if state ~= "pad" and state ~= "charging" then
		LaunchInput.cancelCharge() -- auto-released, exploded, reset, left the pad
	end
	if state == "idle" or state == "charging" then
		ResultPopup.hidePopup()
	end
	if state == "idle" then
		HudController.ReleaseWins() -- safety: never leave the Wins counter frozen
	end
	LaunchInput.setBound(state == "pad" or state == "charging")
	LaunchButton.refreshVisibility()
end

-- Lifecycle
function LaunchController:Init()
	local folder = ReplicatedStorage:WaitForChild("Remotes")
	for _, name in ipairs({ "StartCharge", "ReleaseCharge", "LaunchAgain", "LeavePad", "LaunchResult", "LaunchFx" }) do
		LaunchView.remotes[name] = folder:WaitForChild(name) :: RemoteEvent
	end
end

function LaunchController:Start()
	LaunchButton.bindInstances()
	LaunchInput.bindInput()
	LaunchButton.applyLayout()
	LaunchView.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(LaunchButton.applyLayout)
	ResultPopup.hidePopup()
	LaunchView.counter.Visible = false

	LaunchView.remotes.LaunchResult.OnClientEvent:Connect(ResultPopup.showResult)
	LaunchView.remotes.LaunchFx.OnClientEvent:Connect(LaunchEffects.onFx)
	StateController.Observe("launchState", onLaunchState)
	StateController.Observe("clipMode", function(value: any)
		HudController.SetClipMode(value == true)
	end)
	LaunchView.localPlayer.CharacterAdded:Connect(function()
		LaunchInput.cancelCharge()
		HudController.ReleaseWins()
		LaunchView.counter.Visible = false
		if LaunchView.counterConnection then
			LaunchView.counterConnection:Disconnect()
			LaunchView.counterConnection = nil
		end
	end)
	LaunchButton.refreshVisibility()
end

return LaunchController
