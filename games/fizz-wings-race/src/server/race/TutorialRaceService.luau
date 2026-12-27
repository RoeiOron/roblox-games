--!strict
-- TUTORIAL RACE. A brand-new account (profile.tutorialDone == false), once its client says "ready"
-- (loading screen gone, TutorialController)
--   1. goes to the start of the race map (TourConfig.TutorialRace.Course, the race event's "Fizz Grand Prix") with the race gear,
--      frozen on the pad; player attribute TutorialPhase = "Countdown" (+ TutorialGoAt = server time of GO) -> the client counts 3-2-1
--   2. GO: the flight starts (FlightService.BeginCourse, race mode: no Wins, no level progress, a crash rewinds to the last checkpoint)
--   3. finish (or MaxSeconds) -> back on the lobby spawn, tutorialDone = true.
--   Before 1: the account is put on the race start as soon as its character exists (TutorialPhase = "Intro"); the client shows the
--   WASD card over the frozen start and then sends "ready".
-- API: TutorialRaceService.Ready(player)   (called by SettingsService for the remote TutorialDone("ready"))

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config: any = require(ReplicatedStorage.Shared.settings)
local Tour: any = require(ReplicatedStorage.Shared.settings.features.TourConfig)
local DataService = require(script.Parent.Parent.data.DataService)
local FlightService = require(script.Parent.Parent.flight.FlightService)

local TutorialRaceService = { Priority = 47 }

local running: { [Player]: boolean } = {}

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

local function hold(player: Player, on: boolean)
	local root = rootOf(player)
	if root then
		root.Anchored = on
	end
end

local function clear(player: Player)
	player:SetAttribute("RaceGear", nil)
	player:SetAttribute("RaceFizz", nil)
	hold(player, false)
end

-- a new account is put on the race start the moment its character exists (the loading screen covers
-- it) and held there; the client shows the WASD card, then "ready"
local function place(player: Player)
	local T = Tour.TutorialRace
	local R = Config.RaceEvent
	player:SetAttribute("RaceGear", T.Gear)
	player:SetAttribute("RaceFizz", R.FixedFizz)
	FlightService.SendToStart(player, T.Course)
	task.delay(0.2, function()
		if player:GetAttribute("TutorialPhase") == "Intro" then
			hold(player, true)
		end
	end)
	player:SetAttribute("TutorialPhase", "Intro")
end

local function run(player: Player)
	local T = Tour.TutorialRace
	local R = Config.RaceEvent
	if player:GetAttribute("TutorialPhase") ~= "Intro" then
		place(player)
		task.wait(0.3)
	end
	-- 1) frozen on the start, 3-2-1
	hold(player, true)
	player:SetAttribute("TutorialGoAt", workspace:GetServerTimeNow() + R.CountdownSeconds)
	player:SetAttribute("TutorialPhase", "Countdown")
	task.wait(R.CountdownSeconds)
	if not player.Parent then
		return
	end
	-- 2) GO
	hold(player, false)
	player:SetAttribute("TutorialPhase", "Racing")
	if FlightService.BeginCourse(player, T.Course, R.Charge) then
		local started = os.clock()
		local grounded = 0
		while player.Parent and os.clock() - started < T.MaxSeconds do
			task.wait(0.25)
			if FlightService.IsFlying(player) then
				grounded = 0
			else
				grounded += 0.25
				if grounded >= 1 and os.clock() - started > 3 then
					break -- finished (the race finish sends the player to the lobby by itself)
				end
			end
		end
		if FlightService.IsFlying(player) then
			FlightService.CancelFlight(player)
		end
	end
	if not player.Parent then
		return
	end
	clear(player)
	task.wait(T.ReturnDelay)
	-- 3) the lobby spawn and done
	local now = player.Character
	if now then
		now:PivotTo(Config.Flight.Tunnels.LobbyArrive)
	end
	local root = rootOf(player)
	if root then
		root.AssemblyLinearVelocity = Vector3.zero
	end
	player:SetAttribute("TutorialPhase", nil)
	player:SetAttribute("TutorialGoAt", nil)
	DataService.Update(player, function(p)
		if p.tutorialDone == true then
			return
		end
		p.tutorialDone = true
		return "tutorialDone"
	end)
end

function TutorialRaceService.Ready(player: Player)
	if running[player] then
		return
	end
	local profile = DataService.Get(player)
	if not profile or profile.tutorialDone == true then
		return
	end
	running[player] = true
	task.spawn(function()
		local ok, err = pcall(run, player)
		running[player] = nil
		if not ok then
			warn(`[TutorialRaceService] {player.Name}: {err}`)
			clear(player)
			player:SetAttribute("TutorialPhase", nil)
			local character = player.Character
			if character then
				character:PivotTo(Config.Flight.Tunnels.LobbyArrive) -- never leave a new player stuck
			end
		end
	end)
end

function TutorialRaceService:Init() end

function TutorialRaceService:Start()
	Players.PlayerRemoving:Connect(function(player)
		running[player] = nil
	end)
	-- a new account goes straight to the race start (first character and any respawn before the race begins)
	DataService.OnLoaded(function(player: Player, profile: any)
		if profile.tutorialDone == true then
			return
		end
		local function onCharacter(character: Model)
			if DataService.Get(player) and DataService.Get(player).tutorialDone ~= true and not running[player] then
				character:WaitForChild("HumanoidRootPart", 10)
				task.wait()
				place(player)
			end
		end
		if player.Character then
			task.spawn(onCharacter, player.Character)
		end
		player.CharacterAdded:Connect(onCharacter)
	end)
	-- /tutorial (admin) or /reset puts the flag back to false: straight to the race start again
	DataService.Changed:Connect(function(player: Player, changed: any, profile: any)
		if changed.tutorialDone and profile.tutorialDone ~= true and not running[player] and player.Character then
			task.defer(place, player)
		end
	end)
end

return TutorialRaceService
