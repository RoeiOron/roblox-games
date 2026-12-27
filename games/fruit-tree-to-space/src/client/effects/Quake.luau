--!strict
--[[
	Quake — the EARTHQUAKE look. The server (FruitService.Quake) sets the Workspace
	attribute QuakeAt (server time); we shake the camera for Config.Earthquake.ShakeSeconds
	(Humanoid.CameraOffset, strong at first then fading). The fruit falling is server-side.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local player = Players.LocalPlayer
local Q = Config.Earthquake

local shaking = false
local function shake()
	if shaking then
		return
	end
	shaking = true
	local t0 = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local k = 1 - (os.clock() - t0) / Q.ShakeSeconds
		if k <= 0 then
			conn:Disconnect()
			if hum then
				hum.CameraOffset = Vector3.zero
			end
			shaking = false
			return
		end
		if hum then
			local a = 0.9 * k
			hum.CameraOffset =
				Vector3.new((math.random() - 0.5) * a, (math.random() - 0.5) * a, (math.random() - 0.5) * a)
		end
	end)
end

workspace:GetAttributeChangedSignal("QuakeAt"):Connect(function()
	local at = workspace:GetAttribute("QuakeAt") or 0
	if workspace:GetServerTimeNow() - at < 3 then
		shake()
	end
end)

return nil
