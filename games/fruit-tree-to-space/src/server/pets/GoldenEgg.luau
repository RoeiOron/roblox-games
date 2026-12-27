--!strict
-- Starts a Golden Egg.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local AnnounceService = require(script.Parent.Parent.social.AnnounceService)

local PetsState = require(script.Parent.PetsState)

local GoldenEgg = {}

-- GOLDEN EGG: out for Config.GoldenEgg.Duration real seconds in every stall (announced)
function GoldenEgg.StartGolden()
	local G = Config.GoldenEgg
	local untilT = math.floor(PetsState.now() + G.Duration)
	workspace:SetAttribute("GoldenEggUntil", untilT)
	AnnounceService.All(
		string.format(
			"✨ GOLDEN EGGS for %d:00! Every pet hatches GOLDEN (x2 power) at every Egg stall!",
			math.floor(G.Duration / 60)
		),
		G.Color
	)
	task.delay(G.Duration - 60, function()
		if workspace:GetAttribute("GoldenEggUntil") == untilT then
			AnnounceService.All("✨ Golden Egg: 1 minute left!", G.Color)
		end
	end)
	task.delay(G.Duration, function()
		if workspace:GetAttribute("GoldenEggUntil") == untilT then
			workspace:SetAttribute("GoldenEggUntil", 0)
		end
	end)
end

return GoldenEgg
