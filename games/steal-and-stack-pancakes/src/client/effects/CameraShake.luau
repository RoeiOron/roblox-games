--!strict
-- Shakes the camera for a moment, for hits and burns.

local RunService = game:GetService("RunService")

local CameraShake = {}

local endsAt, strength = 0, 0

function CameraShake.shake(amount: number, seconds: number)
	strength = amount
	endsAt = os.clock() + seconds
end

function CameraShake.init()
	RunService.RenderStepped:Connect(function()
		local left = endsAt - os.clock()
		if left > 0 then
			local k = strength * (left / 0.4) -- fades out
			local camera = workspace.CurrentCamera
			camera.CFrame *= CFrame.new((math.random() - 0.5) * k, (math.random() - 0.5) * k, 0)
		end
	end)
end

return CameraShake
