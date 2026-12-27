--!strict
-- First-time milestones, counters and Robux purchases.

local AnalyticsService = game:GetService("AnalyticsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local A = require(ReplicatedStorage.Shared.settings.features.AnalyticsConfig)
local DataService = require(script.Parent.Parent.data.DataService)

local TelemetryState = require(script.Parent.TelemetryState)
local PlayerGroups = require(script.Parent.PlayerGroups)

local Milestones = {}

-- Milestones and counters
function Milestones.Milestone(player: Player, name: string)
	local a = TelemetryState.analyticsOf(player)
	if not TelemetryState.MILESTONES[name] or not a or a.milestones[name] then
		return
	end
	DataService.Update(player, function(p)
		p.analytics.milestones[name] = true
	end)
	local fields = PlayerGroups.Fields(player)
	TelemetryState.call("LogCustomEvent", `Milestone {name} {TelemetryState.describe(fields)}`, function()
		AnalyticsService:LogCustomEvent(player, "Milestone_" .. name, 1, fields)
	end)
end

function Milestones.HasMilestone(player: Player, name: string): boolean
	local a = TelemetryState.analyticsOf(player)
	return a ~= nil and a.milestones[name] == true
end

function Milestones.Count(player: Player, name: string, value: number?, fields: { [string]: string }?)
	if not A.Counters.Unthrottled[name] then
		local now = os.clock()
		local at = TelemetryState.counterAt[player]
		if not at then
			at = {}
			TelemetryState.counterAt[player] = at
		end
		if now - (at[name] or -math.huge) < A.Counters.ThrottleSeconds then
			return
		end
		at[name] = now
	end
	local f = fields or PlayerGroups.Fields(player)
	local v = value or 1
	TelemetryState.call("LogCustomEvent", `Count {name} {v} {TelemetryState.describe(f)}`, function()
		AnalyticsService:LogCustomEvent(player, name, v, f)
	end)
end

-- every real Robux grant (never Studio / admin test receipts)
function Milestones.RobuxPurchase(player: Player, sku: string, price: number, entry: string?)
	PlayerGroups.MarkPayer(player)
	Milestones.Milestone(player, "FirstRobuxPurchase")
	local profile = DataService.Get(player)
	local fields = {
		[TelemetryState.CF1] = sku,
		[TelemetryState.CF2] = entry or "Unknown",
		[TelemetryState.CF3] = PlayerGroups.RebirthBucket(profile and profile.rebirths or 0),
	}
	TelemetryState.call(
		"LogCustomEvent",
		`Count {A.Economy.RobuxEvent} {price} {TelemetryState.describe(fields)}`,
		function()
			AnalyticsService:LogCustomEvent(player, A.Economy.RobuxEvent, price, fields)
		end
	)
end

return Milestones
