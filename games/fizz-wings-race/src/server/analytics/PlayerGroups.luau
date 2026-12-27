--!strict
-- The groups we compare: rebirths, gear, and paying or not.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local A = require(ReplicatedStorage.Shared.settings.features.AnalyticsConfig)
local DataService = require(script.Parent.Parent.data.DataService)

local TelemetryState = require(script.Parent.TelemetryState)

local PlayerGroups = {}

-- Buckets and fields
local function bucket(list: { any }, value: number): string
	local name = list[1][2]
	for _, row in ipairs(list) do
		if value >= row[1] then
			name = row[2]
		end
	end
	return name
end

function PlayerGroups.RebirthBucket(rebirths: number?): string
	return bucket(A.Buckets.Rebirth, tonumber(rebirths) or 0)
end

function PlayerGroups.GearBucket(bottleIndex: number?): string
	return bucket(A.Buckets.Gear, tonumber(bottleIndex) or 1)
end

function PlayerGroups.BarBucket(fraction: number): string
	return bucket(A.Buckets.Bar, fraction)
end

function PlayerGroups.IsPayer(player: Player): boolean
	local a = TelemetryState.analyticsOf(player)
	return a ~= nil and a.payer == true
end

function PlayerGroups.MarkPayer(player: Player)
	if DataService.Get(player) and not PlayerGroups.IsPayer(player) then
		DataService.Update(player, function(p)
			p.analytics.payer = true
		end)
	end
end

function PlayerGroups.Fields(player: Player, cf03: string?, cf01: string?, cf02: string?): { [string]: string }
	local profile = DataService.Get(player)
	return {
		[TelemetryState.CF1] = cf01 or PlayerGroups.RebirthBucket(profile and profile.rebirths or 0),
		[TelemetryState.CF2] = cf02 or (if PlayerGroups.IsPayer(player) then "Payer" else "Free"),
		[TelemetryState.CF3] = cf03 or "None",
	}
end

function PlayerGroups.GearOf(player: Player): string
	local profile = DataService.Get(player)
	return PlayerGroups.GearBucket(profile and profile.equippedBottle or 1)
end

function PlayerGroups.SetLevel(player: Player, levelId: string?)
	TelemetryState.levelOf[player] = levelId
end

return PlayerGroups
