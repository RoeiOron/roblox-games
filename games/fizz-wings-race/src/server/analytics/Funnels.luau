--!strict
-- First-time steps, and funnels such as opening the shop.

local AnalyticsService = game:GetService("AnalyticsService")
local HttpService = game:GetService("HttpService")
local DataService = require(script.Parent.Parent.data.DataService)

local TelemetryState = require(script.Parent.TelemetryState)
local PlayerGroups = require(script.Parent.PlayerGroups)

local Funnels = {}

-- Onboarding
function Funnels.Onboarding(player: Player, key: string)
	local index = TelemetryState.ONBOARD_INDEX[key]
	local a = TelemetryState.analyticsOf(player)
	if not index or not a or a.onboarding[key] then
		return
	end
	DataService.Update(player, function(p)
		p.analytics.onboarding[key] = true
	end)
	local fields = PlayerGroups.Fields(player, "Platform-" .. (TelemetryState.platform[player] or "Unknown"))
	TelemetryState.call(
		"LogOnboardingFunnelStepEvent",
		`Onboarding {index} {key} {TelemetryState.describe(fields)}`,
		function()
			AnalyticsService:LogOnboardingFunnelStepEvent(player, index, key, fields)
		end
	)
end

-- Recurring funnels
function Funnels.FunnelStart(player: Player, funnel: string, sessionId: string?, fields: { [string]: string }?): string
	local open = TelemetryState.sessions[player]
	if not open then
		open = {}
		TelemetryState.sessions[player] = open
	end
	local existing = open[funnel]
	if sessionId and existing and existing.id == sessionId then
		if fields then
			existing.fields = fields
		end
		return sessionId -- the same deterministic session (e.g. this rebirth cycle) is already open
	end
	local id = sessionId or HttpService:GenerateGUID(false)
	open[funnel] = { id = id, last = 0, fields = fields }
	return id
end

function Funnels.FunnelSession(player: Player, funnel: string): string?
	local open = TelemetryState.sessions[player]
	local s = open and open[funnel]
	return if s then s.id else nil
end

function Funnels.FunnelLast(player: Player, funnel: string): number
	local open = TelemetryState.sessions[player]
	local s = open and open[funnel]
	return if s then s.last else 0
end

function Funnels.FunnelClose(player: Player, funnel: string)
	local open = TelemetryState.sessions[player]
	if open then
		open[funnel] = nil
	end
end

function Funnels.FunnelStep(player: Player, funnel: string, key: string, fields: { [string]: string }?)
	local index = TelemetryState.STEP_INDEX[funnel] and TelemetryState.STEP_INDEX[funnel][key]
	local open = TelemetryState.sessions[player]
	local s = open and open[funnel]
	if not index or not s or index <= s.last then
		return -- unknown step, no open session, or not later than the last step of this session (each step once)
	end
	s.last = index
	local f = fields or s.fields or PlayerGroups.Fields(player)
	local id = s.id
	TelemetryState.call(
		"LogFunnelStepEvent",
		`{funnel} {index} {key} [{string.sub(id, 1, 12)}] {TelemetryState.describe(f)}`,
		function()
			AnalyticsService:LogFunnelStepEvent(player, funnel, id, index, key, f)
		end
	)
end

return Funnels
