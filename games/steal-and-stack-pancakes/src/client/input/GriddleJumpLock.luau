--!strict
-- No jumping on a griddle, or players could hop around and never heat up.
-- The server enforces this too, but only a few times a second; this closes the gap in between.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Characters = require(Shared.logic.Characters)

local GriddleJumpLock = {}

local player = Players.LocalPlayer

local function overGriddle(root: BasePart): boolean
	local zones = workspace:FindFirstChild("Zones")
	if not zones then
		return false
	end
	for _, zone in ipairs(zones:GetChildren()) do
		local cx, cz, top, r =
			zone:GetAttribute("CenterX"),
			zone:GetAttribute("CenterZ"),
			zone:GetAttribute("SpawnY"),
			zone:GetAttribute("Radius")
		if type(cx) == "number" and type(cz) == "number" and type(top) == "number" and type(r) == "number" then
			local dx, dz = root.Position.X - cx, root.Position.Z - cz
			if dx * dx + dz * dz <= (r + 1) * (r + 1) and math.abs(root.Position.Y - 3 - top) < 5 then
				return true
			end
		end
	end
	return false
end

function GriddleJumpLock.init()
	local wasBlocked = false
	RunService.Heartbeat:Connect(function()
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = Characters.root(player)
		if not humanoid or not root then
			return
		end
		local isBlocked = overGriddle(root)
		if isBlocked ~= wasBlocked then
			wasBlocked = isBlocked
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, not isBlocked)
		end
		if isBlocked then
			humanoid.Jump = false
		end
	end)
end

return GriddleJumpLock
