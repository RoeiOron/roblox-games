--!strict
-- What the analytics files share: the session of each player and the safe way to send an event.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local A = require(ReplicatedStorage.Shared.settings.features.AnalyticsConfig)
local DataService = require(script.Parent.Parent.data.DataService)

export type Session = {
	id: string,
	last: number,
	fields: { [string]: string }?,
	offer: string?, -- Offer funnel: which offer this showing is
	egg: string?, -- Hatch funnel: the egg of this panel opening
	sku: string?, -- ShopPurchase: the prompted Sku
	uids: { [string]: boolean }?, -- Hatch: pets hatched in this session (Equipped step)
}
type Bucket = { amount: number, balance: number, fields: { [string]: string } }

local TelemetryState = {}

TelemetryState.IS_STUDIO = RunService:IsStudio()
TelemetryState.CF1 = Enum.AnalyticsCustomFieldKeys.CustomField01.Name
TelemetryState.CF2 = Enum.AnalyticsCustomFieldKeys.CustomField02.Name
TelemetryState.CF3 = Enum.AnalyticsCustomFieldKeys.CustomField03.Name

TelemetryState.ONBOARD_INDEX = {} :: { [string]: number }
for i, step in ipairs(A.Onboarding.Steps) do
	TelemetryState.ONBOARD_INDEX[step.Key] = i
end
TelemetryState.STEP_INDEX = {} :: { [string]: { [string]: number } }
for name, steps in pairs(A.Funnels) do
	local map = {}
	for i, key in ipairs(steps) do
		map[key] = i
	end
	TelemetryState.STEP_INDEX[name] = map
end
TelemetryState.MILESTONES = {} :: { [string]: boolean }
for _, name in ipairs(A.Milestones) do
	TelemetryState.MILESTONES[name] = true
end

TelemetryState.sessions = {} :: { [Player]: { [string]: Session } }
TelemetryState.platform = {} :: { [Player]: string }
TelemetryState.levelOf = {} :: { [Player]: string }
TelemetryState.counterAt = {} :: { [Player]: { [string]: number } }
TelemetryState.economy = {} :: { [Player]: { [string]: Bucket } }
TelemetryState.loadedAt = {} :: { [Player]: number }
TelemetryState.warned = {} :: { [string]: boolean }

-- Core wrapper
function TelemetryState.describe(fields: { [string]: string }?): string
	if not fields then
		return "{}"
	end
	local parts = {}
	for _, k in ipairs({ TelemetryState.CF1, TelemetryState.CF2, TelemetryState.CF3 }) do
		if fields[k] then
			table.insert(parts, fields[k])
		end
	end
	return "{" .. table.concat(parts, ",") .. "}"
end

function TelemetryState.call(label: string, line: string, fn: () -> ())
	if TelemetryState.IS_STUDIO then
		if A.Debug.Print then
			print("[Analytics] " .. line)
		end
		return -- AnalyticsService does nothing in Studio
	end
	local ok, err = pcall(fn)
	if not ok and not TelemetryState.warned[label] then
		TelemetryState.warned[label] = true -- one warning per kind of call, never a retry loop
		warn(`[TelemetryService] {label} failed: {err}`)
	end
end

function TelemetryState.analyticsOf(player: Player): any?
	local profile = DataService.Get(player)
	if not profile then
		return nil
	end
	local a = profile.analytics
	if type(a) ~= "table" then
		return nil
	end
	return a
end

return TelemetryState
