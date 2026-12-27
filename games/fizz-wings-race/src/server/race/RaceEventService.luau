--!strict
-- A big race for everyone every Config.RaceEvent.SlotSeconds (UTC clock, same on every server).
-- The server decides everything; clients read the ReplicatedStorage attributes and press JOIN.
--   RaceState   "Idle" | "Open" | "Countdown" | "Running" | "Results"
--   RaceNextAt  workspace:GetServerTimeNow() time of the next pop-up
--   RaceEndsAt  end of the current phase (JOIN window / countdown / race cap)
--   RaceMapName name of the current map
-- Everyone races the same course with the SAME gear and Fizz (player attributes RaceGear / RaceFizz, read by FlightService).
-- A race finish pays no level progress (FlightService.RaceFinished, not LevelCleared); Wins are paid here from Config.RaceEvent.Rewards.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config: any = require(ReplicatedStorage.Shared.settings)
local Formulas: any = require(ReplicatedStorage.Shared.logic.Formulas)
local RemoteService: any = require(script.Parent.Parent.net.RemoteService)
local DataService: any = require(script.Parent.Parent.data.DataService)
local BadgeService: any = require(script.Parent.Parent.rewards.BadgeService)
local FlightService: any = require(script.Parent.Parent.flight.FlightService)
local ShakeService: any = require(script.Parent.Parent.shaking.ShakeService)
local TelemetryService: any = require(script.Parent.Parent.analytics.TelemetryService)

local RaceEventService = { Priority = 90 }

local R: any = Config.RaceEvent

type Runner = { finishedAt: number?, place: number }

local joined: { [Player]: Runner } = {}
local state = "Idle"
local finishedCount = 0
local startedAt = 0
local raceSlot = 0 -- analytics: the RaceEvent funnel session = "<userId>-<slot start unix>"
local raceMap = "RACE1"

-- RaceEvent funnel: PopupShown (the race can only be joined with the popup's JOIN button) -> Joined -> Started -> Finished
-- -> WonWheel -> WheelClaimed (PrizeSpinService). [RebirthBucket x Gear x Map]
function RaceEventService.Step(player: Player, key: string, cf03: string?)
	local id = `{player.UserId}-{raceSlot}`
	if TelemetryService.FunnelSession(player, "RaceEvent") ~= id then
		TelemetryService.FunnelStart(
			player,
			"RaceEvent",
			id,
			TelemetryService.Fields(player, raceMap, nil, TelemetryService.GearOf(player))
		)
		TelemetryService.FunnelStep(player, "RaceEvent", "PopupShown")
	end
	TelemetryService.FunnelStep(
		player,
		"RaceEvent",
		key,
		if cf03 then TelemetryService.Fields(player, cf03, nil, TelemetryService.GearOf(player)) else nil
	)
end

local function setState(s: string, seconds: number?)
	state = s
	ReplicatedStorage:SetAttribute("RaceState", s)
	ReplicatedStorage:SetAttribute("RaceEndsAt", workspace:GetServerTimeNow() + (seconds or 0))
end

local function notify(player: Player, text: string, kind: string)
	RemoteService.Fire("Notify", player, text, kind)
end

local function fill(template: string, values: { [string]: string }): string
	return (string.gsub(template, "{(%w+)}", function(key)
		return values[key]
	end))
end

local function countJoined(): number
	local n = 0
	for _ in pairs(joined) do
		n += 1
	end
	return n
end

local function pay(player: Player, wins: number)
	local profile = DataService.Get(player)
	if not profile then
		return 0
	end
	local ok, mult = pcall(function()
		return Formulas.WinsMult(ShakeService.BuildContext(player, profile, false))
	end)
	local total = math.max(1, math.floor(wins * (if ok and type(mult) == "number" then mult else 1) + 0.5))
	local balance = 0
	DataService.Update(player, function(p: any)
		p.wins += total
		p.totalWinsEarned += total
		balance = p.wins
	end)
	TelemetryService.Economy(player, "Source", "Wins", total, balance, "Gameplay", "RaceReward", nil, true)
	return total
end

local function clearRacer(player: Player)
	player:SetAttribute("RaceGear", nil)
	player:SetAttribute("RaceFizz", nil)
end

-- everybody is stuck to the start pad until GO, then released together
local function hold(player: Player, on: boolean)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.Anchored = on
	end
end

local function runRace(map: any)
	local courseId: string = map.Id
	ReplicatedStorage:SetAttribute("RaceMapName", map.Name)
	-- 1) the pop-up
	raceSlot = math.floor(os.time() / R.SlotSeconds) * R.SlotSeconds
	raceMap = courseId
	setState("Open", R.JoinSeconds)
	for _, player in ipairs(Players:GetPlayers()) do
		RaceEventService.Step(player, "PopupShown")
	end
	task.wait(R.JoinSeconds)
	if countJoined() == 0 then
		setState("Idle")
		return
	end
	-- the JOIN timer runs out first; fewer than MinPlayers racers = no race, everybody who joined back to
	-- the spawn
	if countJoined() < (R.MinPlayers or 1) then
		for player in pairs(joined) do
			clearRacer(player)
			notify(player, fill(R.Ui.NotEnough, { need = tostring(R.MinPlayers) }), "Error")
			local character = player.Character
			if character then
				character:PivotTo(Config.Flight.Tunnels.LobbyArrive)
			end
		end
		table.clear(joined)
		setState("Idle")
		return
	end
	-- 2) countdown: same gear and Fizz for everyone, walk to the start
	setState("Countdown", R.CountdownSeconds)
	for player in pairs(joined) do
		player:SetAttribute("RaceGear", `{map.Gear.Bottle}/{map.Gear.Wings}`)
		player:SetAttribute("RaceFizz", R.FixedFizz)
		FlightService.SendToStart(player, courseId)
	end
	if R.HoldAtStart then
		task.wait(0.3) -- let the teleport settle, then freeze everybody on the pad
		for player in pairs(joined) do
			hold(player, true)
		end
		task.wait(math.max(0, R.CountdownSeconds - 0.3))
	else
		task.wait(R.CountdownSeconds)
	end
	-- 3) GO: everybody starts the course in the same instant
	finishedCount = 0
	startedAt = os.clock()
	setState("Running", R.MaxRaceSeconds)
	for player in pairs(joined) do
		hold(player, false)
		if not FlightService.BeginCourse(player, courseId, R.Charge) then
			clearRacer(player)
			joined[player] = nil
		else
			RaceEventService.Step(player, "Started")
		end
	end
	while os.clock() - startedAt < R.MaxRaceSeconds do
		task.wait(0.5)
		if R.EndOnFirstFinish and finishedCount >= 1 then
			break -- the first finisher ends the race for everybody
		end
		local pending = false
		for player, runner in pairs(joined) do
			if not runner.finishedAt and (os.clock() - startedAt < 4 or FlightService.IsFlying(player)) then
				pending = true
				break
			end
		end
		if not pending then
			break
		end
		if R.EndOnFirstFinish and finishedCount >= 1 then
			break
		end
	end
	-- 4) results
	setState("Results", R.ResultsSeconds)
	local winnerName = ""
	for player, runner in pairs(joined) do
		local wins = R.Rewards.Join
		if runner.finishedAt then
			wins += R.Rewards.Finish + (R.Rewards.Place[runner.place] or 0)
			if runner.place == 1 then
				winnerName = player.DisplayName
			end
		end
		local paid = if wins > 0 then pay(player, wins) else 0 -- races pay nothing (Rewards all 0); only the winner's wheel
		if not runner.finishedAt then -- no finish before the race closed
			TelemetryService.LevelFailed(player, courseId, map, "Timeout", true)
		end
		if runner.finishedAt then
			notify(player, fill(R.Ui.Place, { place = tostring(runner.place), wins = tostring(paid) }), "Good")
		else
			notify(player, fill(R.Ui.NoFinish, { wins = tostring(paid) }), "Good")
		end
	end
	if winnerName ~= "" then
		RemoteService.FireAll("Notify", fill(R.Ui.Results, { name = winnerName }), "LevelUp")
	end
	task.wait(R.ResultsSeconds)
	-- 5) everyone back to the lobby with their own gear
	for player, runner in pairs(joined) do
		clearRacer(player)
		if not runner.finishedAt then -- finishers are already at the spawn (FlightService returns them at the finish line)
			pcall(function()
				FlightService.CancelFlight(player)
			end)
			if player.Parent then
				task.defer(function()
					player:LoadCharacter()
				end)
			end
		end
	end
	table.clear(joined)
	setState("Idle")
end

function RaceEventService:Init() end

function RaceEventService:Start()
	if not R.Enabled then
		return
	end
	RemoteService.Connect("RaceJoin", function(player: Player)
		if state ~= "Open" or joined[player] then
			return
		end
		joined[player] = { finishedAt = nil, place = 0 }
		notify(player, R.Ui.Joined, "Good")
		RaceEventService.Step(player, "Joined")
		TelemetryService.Milestone(player, "FirstRaceEventJoined")
	end)
	FlightService.RaceFinished:Connect(function(player: Player, _courseId: string, _seconds: number)
		local runner = joined[player]
		if runner and state == "Running" and not runner.finishedAt then
			finishedCount += 1
			runner.finishedAt = os.clock() - startedAt
			runner.place = finishedCount
			notify(player, fill(R.Ui.Finished, { place = tostring(runner.place) }), "Good")
			RaceEventService.Step(player, "Finished")
			if runner.place == 1 then
				TelemetryService.Milestone(player, "FirstRaceWin")
				BadgeService.Award(player, "GrandPrixWin") -- Config.BadgeIds.GrandPrixWin
			end
			if runner.place == 1 then -- only the winner spins the prize wheel, once back at the spawn
				task.delay((R.FinishReturnSeconds or 0.8) + 1.5, function()
					if player.Parent then
						local ok, err = pcall(function()
							require(script.Parent.Parent.rewards.PrizeSpinService).Offer(player)
						end)
						if not ok then
							warn(`[RaceEventService] prize wheel failed: {err}`)
						end
					end
				end)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		joined[player] = nil
	end)
	task.spawn(function()
		while true do
			local now = os.time()
			local opensAt = (math.floor(now / R.SlotSeconds) + 1) * R.SlotSeconds
			ReplicatedStorage:SetAttribute("RaceNextAt", workspace:GetServerTimeNow() + (opensAt - os.time()))
			task.wait(math.max(0.2, opensAt - os.time()))
			local map = R.Maps[(math.floor(opensAt / R.SlotSeconds) % #R.Maps) + 1]
			local ok, err = pcall(runRace, map)
			if not ok then
				warn(`[RaceEventService] race failed: {err}`)
				for player in pairs(joined) do
					clearRacer(player)
				end
				table.clear(joined)
				setState("Idle")
			end
			task.wait(1)
		end
	end)
end

return RaceEventService
