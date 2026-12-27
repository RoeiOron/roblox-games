--!strict
-- What happens when suspicion rises, up to a raid.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings) :: any

local StationContext = require(script.Parent.StationContext)

local SuspicionEffects = {}

local suspicionTaught = false -- Dad explains the meter the first time it goes up in this server
function SuspicionEffects.onSuspicion(n: number)
	if not StationContext.state or StationContext.state.phase ~= "Day" then
		return
	end
	local zoneOf = function(v: number): number
		return math.floor(math.clamp(v / Config.SuspicionMax, 0, 0.999) * 3) -- 0 green-ish, 1 middle, 2 red
	end
	local before = zoneOf(StationContext.state:suspicion())
	local raided = StationContext.state:addSuspicion(n)
	local after = zoneOf(StationContext.state:suspicion())
	if n > 0 and not raided then
		if not suspicionTaught then
			suspicionTaught = true
			StationContext.notify(
				nil,
				'👽 Dad: "See that red eye, top right? That\'s how suspicious the humans are. Goo they see, photos they catch you taking, weird products... it all adds up. Fill it and agents come. Sales and time calm them down."',
				"info"
			)
		end
		if after > before and after == 1 then
			StationContext.notify(
				nil,
				"👁 The humans are getting suspicious. Scrub goo quickly and don't get caught snapping photos.",
				"warn"
			)
		elseif after > before and after == 2 then
			StationContext.notify(
				nil,
				string.format(
					"⚠ Suspicion is HIGH! If the eye fills up, agents raid: you lose %d%% of your %s and %s. Lie low and keep selling.",
					math.floor(Config.RaidApLoss * 100),
					Config.PointsName,
					Config.fmt(Config.RaidCashLoss)
				),
				"warn"
			)
		end
	end
	if raided then
		local apLost, cashLost = StationContext.state:raid()
		StationContext.notify(
			nil,
			string.format(
				"🕶 AGENTS RAIDED THE STATION! Lost %d %s and %s",
				apLost,
				Config.PointsName,
				Config.fmt(cashLost)
			),
			"raid"
		)
	end
end

return SuspicionEffects
