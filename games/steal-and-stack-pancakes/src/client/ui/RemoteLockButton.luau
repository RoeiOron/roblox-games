--!strict
-- The lock button for owners of the Remote Lock pass. L does the same on a keyboard.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local PlateSettings = require(Shared.settings.Plates)
local Characters = require(Shared.logic.Characters)

local Client = script.Parent.Parent
local PlayerStats = require(Client.ui.PlayerStats)
local Screen = require(Client.ui.Screen)
local Theme = require(Client.ui.Theme)
local Widgets = require(Client.ui.Widgets)
local PlateFinder = require(Client.world.PlateFinder)

local Remotes = ReplicatedStorage.Remotes
local LockRemote = Remotes.Lock :: RemoteEvent

local RemoteLockButton = {}

local LOCKED = Color3.fromRGB(70, 180, 90)
local TOO_FAR = Color3.fromRGB(150, 150, 140)

local function lockColor(): Color3
	if PlayerStats.number("PlateLockedUntil") > os.time() then
		return LOCKED
	end
	local root = Characters.root(Players.LocalPlayer)
	local plate = PlateFinder.mine()
	local isNear = root and plate and (plate.Position - root.Position).Magnitude <= PlateSettings.REMOTE_LOCK_RANGE
	return if isNear then Theme.BUTTER else TOO_FAR
end

local function requestLock()
	LockRemote:FireServer()
end

function RemoteLockButton.init()
	local b = Widgets.button(
		Screen.gui,
		"RemoteLockButton",
		"🔒",
		UDim2.fromOffset(58, 58),
		UDim2.fromOffset(320, 218),
		Theme.BUTTER,
		Color3.new(1, 1, 1)
	)
	b.TextSize = 30
	Widgets.stroke(b, Theme.BORDER, 3)
	b.MouseButton1Click:Connect(requestLock)
	PlayerStats.watch({ "Pass_AutoLock" }, function()
		b.Visible = PlayerStats.ownsPass("AutoLock")
	end)
	task.spawn(function()
		while true do
			if b.Visible then
				b.BackgroundColor3 = lockColor()
			end
			task.wait(0.5)
		end
	end)
	ContextActionService:BindAction("LockKey", function(_name, state)
		if state == Enum.UserInputState.Begin then
			requestLock()
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.L)
end

return RemoteLockButton
