--!strict
-- Studio only: change the test profile from the command bar.

local Players = game:GetService("Players")
local DataService = require(script.Parent.PlayerData)

local Profiles = require(script.Parent.Profiles)

local DebugProfile = {}

-- Studio-only test hook: ServerStorage.DebugProfile:Fire({ Level = 5, Coins = 500, ... })
if game:GetService("RunService"):IsStudio() then
	local be = Instance.new("BindableEvent")
	be.Name = "DebugProfile"
	be.Parent = game:GetService("ServerStorage")
	be.Event:Connect(function(patch: any)
		for _, p in Players:GetPlayers() do
			local prof = DataService.get(p)
			if prof then
				for k, v in patch do
					(prof :: any)[k] = v
				end
				Profiles.push(p)
			end
		end
	end)
end

return DebugProfile
