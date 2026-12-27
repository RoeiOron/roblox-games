--!strict
--[[
	small world animations, client only.

	• Waterfall streaks (parts tagged "WaterStreak", built by tools/BuildScenery):
	  each slides down its fall and wraps back to the top. Attributes: Top, Bottom (Y of the
	  streak centre) and Speed (studs/s).
	Why on the client: moving parts on the server would send every move to every player.
	Here it costs nothing on the network, and we skip it when the falls are far away.
]]

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local camera = workspace.CurrentCamera
local FAR = 450 -- don't animate what you can barely see

local streaks: { [BasePart]: { top: number, bottom: number, speed: number } } = {}

local function add(p: Instance)
	if p:IsA("BasePart") then
		streaks[p] = {
			top = p:GetAttribute("Top") or p.Position.Y,
			bottom = p:GetAttribute("Bottom") or p.Position.Y - 10,
			speed = p:GetAttribute("Speed") or 20,
		}
	end
end
for _, p in CollectionService:GetTagged("WaterStreak") do
	add(p)
end
CollectionService:GetInstanceAddedSignal("WaterStreak"):Connect(add) -- streaming can add them later
CollectionService:GetInstanceRemovedSignal("WaterStreak"):Connect(function(p)
	streaks[p] = nil
end)

RunService.RenderStepped:Connect(function(dt)
	local camPos = camera.CFrame.Position
	for p, s in streaks do
		local pos = p.Position
		if (pos - camPos).Magnitude < FAR then
			local y = pos.Y - s.speed * dt
			if y < s.bottom then
				y = s.top -- wrap to the top of the fall
			end
			p.CFrame = CFrame.new(pos.X, y, pos.Z)
		end
	end
end)

return nil
