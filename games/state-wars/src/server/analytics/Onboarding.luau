--!strict
-- First-session funnel: each step is logged once and only forward.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AnalyticsService = game:GetService("AnalyticsService")
local Config = require(ReplicatedStorage.Shared.settings)

local Onboarding = {}

-- onboarding funnel (Config.Tutorial.Steps): each step logged once per session, only moving forward
local funnelAt: { [Player]: number } = {}
function Onboarding.step(p: Player, step: number)
	if step <= (funnelAt[p] or 0) then
		return
	end
	funnelAt[p] = step
	local ok, e = pcall(function()
		AnalyticsService:LogOnboardingFunnelStepEvent(p, step, Config.Tutorial.Steps[step])
	end)
	if not ok then
		warn("[Funnel]", e)
	end
end
Players.PlayerRemoving:Connect(function(p: Player)
	funnelAt[p] = nil
end)

return Onboarding
