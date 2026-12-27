--!strict
-- Finding hidden pumpkins, and rewards for rings and finished levels.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Events: any = require(ReplicatedStorage.Shared.settings.features.Events)
local DataService = require(script.Parent.Parent.data.DataService)
local TelemetryService = require(script.Parent.Parent.analytics.TelemetryService)

local EventState = require(script.Parent.EventState)
local Pumpkins = require(script.Parent.Pumpkins)

local PumpkinHunt = {}

-- Hunt (hidden pumpkins)
function PumpkinHunt.hunt(player: Player, id: any)
	if not EventState.active or type(id) ~= "string" then
		return
	end
	local spot = EventState.huntSpots[id]
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not spot or not (root and root:IsA("BasePart")) then
		return
	end
	local now = os.clock()
	if now - (EventState.lastHunt[player] or -math.huge) < 0.25 then
		return
	end
	EventState.lastHunt[player] = now
	local slack = 6 + root.AssemblyLinearVelocity.Magnitude * 0.35
	if (root.Position - spot).Magnitude > EventState.SRC.HuntRadius + slack then
		return
	end
	local today = Events.Day()
	local fresh, foundNow, eggDue = false, 0, false
	DataService.Update(player, function(p)
		local w = EventState.wallet(p)
		if w.found.day ~= today then
			w.found = { day = today, ids = {} }
		end
		if w.found.ids[id] then
			return
		end
		w.found.ids[id] = true
		fresh = true
		for _ in pairs(w.found.ids) do
			foundNow += 1
		end
		-- every hidden pumpkin of the day found = one free Haunted Egg hatch (once per day)
		if foundNow >= #EventState.H.Hunt and w.found.eggDay ~= today then
			w.found.eggDay = today
			eggDue = true
		end
		return "events"
	end)
	if not fresh then
		return
	end
	local paid = Pumpkins.Grant(player, EventState.SRC.Hunt, "Hunt")
	EventState.send(player, { kind = "Gain", amount = paid, source = "Hunt", id = id })
	EventState.notify(player, EventState.fill(EventState.UI.HuntGain, { n = tostring(paid) }), "Event")
	if foundNow >= #EventState.H.Hunt then
		EventState.notify(player, EventState.UI.HuntAll, "LevelUp")
	end
	if eggDue then
		local PetService = require(script.Parent.Parent.pets.PetService) -- lazy: PetService also reaches the event wallet
		TelemetryService.Milestone(player, "AllPumpkinsFound")
		local petId = PetService.GiveEggPet(player, EventState.SRC.HuntEgg or "HauntedEgg")
		if petId then
			EventState.notify(
				player,
				EventState.fill(EventState.UI.HuntEgg, { name = Config.Pets[petId].Name }),
				"LevelUp"
			)
		else
			EventState.notify(player, EventState.UI.HuntEggFull, "Error") -- inventory full: make room, then it is gone for today
		end
	end
end

-- Flight hooks: rings and level clears
function PumpkinHunt.onRing(player: Player, _courseId: string, index: number, course: any)
	if not EventState.active or not course.World or index % EventState.SRC.RingEvery ~= 0 then
		return
	end
	local paid = Pumpkins.Grant(player, EventState.SRC.RingPumpkins, "Ring")
	if paid > 0 then
		EventState.send(player, { kind = "Gain", amount = paid, source = "Ring" })
	end
end

function PumpkinHunt.onCleared(player: Player, courseId: string, medal: string?, _seconds: number, course: any)
	if not EventState.active or not course.World then
		return
	end
	local today = Events.Day()
	local first = false
	DataService.Update(player, function(p)
		local w = EventState.wallet(p)
		if w.cleared.day ~= today then
			w.cleared = { day = today, ids = {} }
		end
		if not w.cleared.ids[courseId] then
			w.cleared.ids[courseId] = true
			first = true
		end
		return "events"
	end)
	local base = EventState.SRC.Clear[medal or "None"] or EventState.SRC.Clear.None
	local paid = Pumpkins.Grant(player, base * (if first then EventState.SRC.FirstClearMult else 1), "Clear")
	if paid > 0 then
		EventState.send(player, { kind = "Gain", amount = paid, source = "Clear" })
		EventState.notify(
			player,
			EventState.fill(
				if first then EventState.UI.ClearGainFirst else EventState.UI.ClearGain,
				{ n = tostring(paid) }
			),
			"Event"
		)
	end
end

return PumpkinHunt
