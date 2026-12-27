--!strict
-- ArrivalCam: camera work for the porta-potty landing (server: Arrival.server).
-- start  → scripted camera watching the landing spot from the side, looking up at the sky
-- impact → camera shake for everyone nearby
-- out    → hand the camera back, then show the mothership's welcome message (first time only)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Game" then
	return nil -- lobby server: this script only runs at the gas station
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Arrival") :: RemoteEvent

-- other client scripts (Welcome) listen for this
local done = Instance.new("BindableEvent")
done.Name = "ArrivalDone"
done.Parent = script

local shakeUntil, shakeStrength = 0, 0
local spot: Vector3? = nil
local outward = Vector3.new(1, 0, 0)

RunService:BindToRenderStep("ArrivalShake", Enum.RenderPriority.Camera.Value + 1, function()
	local now = os.clock()
	if now < shakeUntil then
		local k = (shakeUntil - now) / 0.7 * shakeStrength
		camera.CFrame = camera.CFrame
			* CFrame.new((math.random() - 0.5) * k, (math.random() - 0.5) * k, 0)
			* CFrame.Angles((math.random() - 0.5) * k * 0.03, 0, (math.random() - 0.5) * k * 0.03)
	end
end)

remote.OnClientEvent:Connect(function(msg: any)
	if type(msg) ~= "table" then
		return
	end
	if msg.stage == "start" then
		spot = msg.spot
		outward = msg.outward
		local s = spot :: Vector3
		local side = outward:Cross(Vector3.new(0, 1, 0))
		local eye = s + outward * 17 + side * 9 + Vector3.new(0, 4.5, 0)
		camera.CameraType = Enum.CameraType.Scriptable
		-- look up at the sky first, then follow the booth down
		camera.CFrame = CFrame.lookAt(eye, s + Vector3.new(0, 70, 0))
		local tw = TweenService:Create(
			camera,
			TweenInfo.new(0.9 + (msg.fall or 1.7) * 0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ CFrame = CFrame.lookAt(eye, s + Vector3.new(0, 4, 0)) }
		)
		tw:Play()
	elseif msg.stage == "impact" then
		local pos = msg.pos :: Vector3
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local dist = if camera.CameraType == Enum.CameraType.Scriptable
			then 0
			elseif root then (root.Position - pos).Magnitude
			else 999
		if dist < 90 then
			shakeStrength = math.clamp(1.6 - dist / 70, 0.3, 1.6)
			shakeUntil = os.clock() + 0.7
		end
	elseif msg.stage == "out" then
		task.wait(0.9)
		camera.CameraType = Enum.CameraType.Custom
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			camera.CameraSubject = hum
		end
		task.wait(0.4)
		done:Fire()
	end
end)

return nil
