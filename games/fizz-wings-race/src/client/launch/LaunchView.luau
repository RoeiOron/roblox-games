--!strict
-- What the launch files share: the screen parts, the state and small helpers.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local SoundController = require(script.Parent.Parent.audio.SoundController)

local LaunchView: any = {}

LaunchView.L = Config.Launch
LaunchView.UI = Config.LaunchUi
LaunchView.FX = Config.LaunchFx
LaunchView.LAND = Config.LandingFx
LaunchView.HUD = Config.Hud
LaunchView.ACTION = "FizzLaunchCharge"
LaunchView.LEAVE_ACTION = "FizzLaunchLeave"
LaunchView.KEEP_CLEAR = "Launch"

LaunchView.localPlayer = Players.LocalPlayer
LaunchView.remotes = {} :: { [string]: RemoteEvent }

-- ui

LaunchView.confettiPool = {} :: { Frame }
LaunchView.titleHome = { anchor = Vector2.zero, position = UDim2.new(), size = UDim2.new() }

-- state
LaunchView.launchState = "idle"
LaunchView.charging = false
LaunchView.pressAt = 0
LaunchView.pressInput = nil :: InputObject?
LaunchView.meterConnection = nil :: RBXScriptConnection?
LaunchView.counterConnection = nil :: RBXScriptConnection?
LaunchView.shakeConnection = nil :: RBXScriptConnection?
LaunchView.popupToken = 0
LaunchView.leaveSent = false
LaunchView.bound = false
LaunchView.chargeSound = nil :: Sound?

-- Helpers
function LaunchView.need(parent: Instance, name: string): Instance
	local found = parent:WaitForChild(name, 10)
	if not found then
		error(`[LaunchController] {parent:GetFullName()} has no child "{name}"`)
	end
	return found
end

-- Sounds: SoundController (SFX group, SFX setting, volumes)
function LaunchView.soundId(name: string): string?
	return SoundController.SoundId(name)
end

function LaunchView.playSound(name: string, parent: Instance?): Sound?
	return SoundController.Play(name, { parent = parent })
end

-- "Reduce effects": the server-made launch trail of a player gets a shorter life on this client
function LaunchView.thinTrail(userId: any)
	local player = if type(userId) == "number" then Players:GetPlayerByUserId(userId) else nil
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local trail = root and root:WaitForChild("LaunchTrail", 2)
	if trail and trail:IsA("Trail") then
		trail.Lifetime = math.max(0.1, trail.Lifetime * LaunchView.FX.LowFxFactor)
	end
end

function LaunchView.hex(color: Color3): string
	return "#" .. color:ToHex()
end

function LaunchView.humanoid(): Humanoid?
	local character = LaunchView.localPlayer.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

return LaunchView
