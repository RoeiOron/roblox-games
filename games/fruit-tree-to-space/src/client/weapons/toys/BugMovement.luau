--!strict
-- Moves the bugs along their path on each client.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BugPath = require(ReplicatedStorage.SkyTree.Shared.logic.BugPath)
local camera = workspace.CurrentCamera

local BatSwing = require(script.Parent.BatSwing)

local BugMovement = {}

-- the bugs move (every client, from their path attributes)
local HIDE = CFrame.new(0, -800, 0)
RunService.RenderStepped:Connect(function()
	local f = BatSwing.bugsFolder
	if not f then
		return
	end
	local t = workspace:GetServerTimeNow()
	local camPos = camera.CFrame.Position
	for _, bug in f:GetChildren() do
		if bug:IsA("Model") then
			local cf, phase = BugPath.State(bug, t)
			if cf then
				if (cf.Position - camPos).Magnitude < 400 then
					bug:PivotTo(cf)
					-- the wings buzz while it flies, and fold while it crawls / eats
					local flying = phase == "Fly" or phase == "Leave"
					local sc = bug:GetScale()
					for _, w in bug:GetChildren() do
						local off = w:IsA("BasePart") and w:GetAttribute("Off")
						if typeof(off) == "CFrame" then
							local side = w:GetAttribute("Side") or 1
							local o = CFrame.new(off.Position * sc) * off.Rotation
							local flap = flying and CFrame.Angles(0, 0, side * (0.35 + math.sin(t * 45 + side) * 0.55))
								or CFrame.Angles(0, -side * 0.25, 0)
							local wp = w :: BasePart
							wp.CFrame = cf * o * flap
						end
					end
				end
			else
				bug:PivotTo(HIDE)
			end
		end
	end
end)

return BugMovement
