--!strict
-- Runs one gas station: loads its parts, then keeps time, suspicion and saving going.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Game" then
	return nil -- the station does not exist in lobby servers
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Config = require(ReplicatedStorage.Shared.settings) :: any
local Register = require(script.Parent.Parent.register.Register)
local Customers = require(script.Parent.Parent.customers.Customers)
local Fuel = require(script.Parent.Parent.fuel.Fuel)
local Alien = require(script.Parent.Parent.alien.GooAndRecycler)
local Mess = require(script.Parent.Parent.cleaning.Mess)
local Objectives = require(script.Parent.Parent.tutorial.Objectives)
local Photo = require(script.Parent.Parent.alien.Photos)
local Tutorial = require(script.Parent.Parent.tutorial.Tutorial)
local Inspector = require(script.Parent.Parent.story.Inspector) -- story chapter 2
local Prankster = require(script.Parent.Parent.story.Prankster) -- the snack thief chase
local Missions = require(script.Parent.Parent.story.Missions) -- story chapter 3, Operation Earth spy missions
local Lab = require(script.Parent.Parent.story.LabRaid) -- the chapter's finale: the lab raid across the road

local StationContext = require(script.Parent.StationContext)
local Saving = require(script.Parent.Saving)
require(script.Parent.SuspicionEffects)
local DayCycle = require(script.Parent.DayCycle)
require(script.Parent.StationBoot)
require(script.Parent.StationPlayers)
require(script.Parent.StationRequests)
require(script.Parent.Parent.dev.DevPanel)
require(script.Parent.Parent.dev.StudioCommands)

-- Main loop

local saveAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if not StationContext.state then
		return
	end
	if StationContext.state.phase == "Day" then
		-- each system ticks on its own: an error in one never freezes the day clock, the HUD or saving
		for _, sys in { Customers, Fuel, Alien, Mess, Register, Inspector, Prankster, Missions } :: { any } do
			local ok, err = pcall(sys.tick, dt)
			if not ok then
				warn("[GameService] tick error:", err)
			end
		end
		-- the sun moves across the day
		local frac = 1 - math.clamp((StationContext.state.phaseEndsAt - StationContext.now()) / Config.DayLength, 0, 1)
		Lighting.ClockTime = Config.OpenHour + 1.5 + frac * (Config.CloseHour - Config.OpenHour)
		if StationContext.now() >= StationContext.state.phaseEndsAt then
			DayCycle.endDay()
		end
	end

	local tutOk, tutErr = pcall(Tutorial.tick, dt, DayCycle.endDay)
	if not tutOk then
		warn("[GameService] tutorial tick error:", tutErr)
	end
	-- the lab raid runs while the store is CLOSED, so it ticks outside the day loop
	local labOk, labErr = pcall(Lab.tick, dt)
	if not labOk then
		warn("[GameService] lab tick error:", labErr)
	end

	StationContext.pushAcc += dt
	if StationContext.pushAcc >= 0.4 or StationContext.pushNow then
		StationContext.pushAcc = 0
		StationContext.pushNow = false
		local snap = StationContext.state:snapshot()
		snap.counts = Alien.counts()
		snap.counts.litter, snap.counts.dirt = Mess.counts()
		snap.counts.queue = Customers.queueLength()
		snap.counts.cars = Fuel.waitingCars()
		snap.saving = StationContext.ownerLoadedOk and not StationContext.ownerGone
		local votes = 0
		local voters = {}
		if os.clock() <= StationContext.endVoteUntil then
			for p in StationContext.endVotes do
				if p.Parent then
					votes += 1
					table.insert(voters, p.UserId)
				end
			end
		end
		snap.endVote = { count = votes, need = math.floor(#Players:GetPlayers() / 2) + 1, voters = voters }
		snap.owner = if StationContext.owner then StationContext.owner.DisplayName else nil
		snap.objective = Objectives.snapshot()
		snap.photo = Photo.snapshot()
		StationContext.StateRemote:FireAllClients(snap)
	end

	saveAcc += dt
	if saveAcc >= Config.AutosaveInterval then
		saveAcc = 0
		-- every autosave also refreshes the station lock, so save even when nothing changed
		if StationContext.owner then
			task.spawn(Saving.save)
		end
	end
end)

return nil
