--!strict
-- Pays a launch and saves the best distance.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local TelemetryService = require(script.Parent.Parent.analytics.TelemetryService)
local L = Config.Launch

local LaunchState = require(script.Parent.LaunchState)
type LaunchResult = LaunchState.LaunchResult

local Payout = {}

-- Payout (at release)
function Payout.payout(
	player: Player,
	kind: string,
	zone: number,
	meters: number,
	wins: number,
	secret: boolean
): LaunchResult
	local newBest, best, balance, firstLaunch = false, 0, 0, false
	DataService.Update(player, function(p)
		firstLaunch = p.launches == 0
		p.wins += wins
		p.totalWinsEarned += wins
		p.launches += 1
		if secret then
			p.secretLaunches += 1
		end
		if kind == "Land" and meters > p.bestDistance then
			p.bestDistance = meters
			newBest = true
		end
		best, balance = p.bestDistance, p.wins
	end)
	TelemetryService.Economy(player, "Source", "Wins", wins, balance, "Gameplay", "LaneLaunch", nil, true)
	TelemetryService.LogFunnel(player, "FirstLaunch")
	TelemetryService.LogCustom(player, if kind == "Explode" then "LaunchExplode" else "LaunchZone", zone)
	if secret then
		TelemetryService.LogCustom(player, "SecretLaunch", zone)
	end
	if kind == "Land" and zone >= L.FunnelZone then
		TelemetryService.LogFunnel(player, "Zone5")
	end
	if firstLaunch then
		TelemetryService.LogCustom(player, "FirstLaunchZone", zone)
	end
	return { kind = kind, zone = zone, meters = meters, wins = wins, secret = secret, newBest = newBest, best = best }
end

return Payout
