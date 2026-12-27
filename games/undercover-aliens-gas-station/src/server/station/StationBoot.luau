--!strict
-- Loads the owner's station and starts every system on it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Shared.settings) :: any
local StationState = require(script.Parent.StationState)
local DataService = require(script.Parent.Parent.data.StationData)
local Util = require(script.Parent.Parent.util.Util)
local Store = require(script.Parent.Parent.store.Store)
local Register = require(script.Parent.Parent.register.Register)
local Customers = require(script.Parent.Parent.customers.Customers)
local Fuel = require(script.Parent.Parent.fuel.Fuel)
local Alien = require(script.Parent.Parent.alien.GooAndRecycler)
local Mess = require(script.Parent.Parent.cleaning.Mess)
local Objectives = require(script.Parent.Parent.tutorial.Objectives)
local Photo = require(script.Parent.Parent.alien.Photos)
local Taser = require(script.Parent.Parent.gadgets.Taser)
local HiredCashier = require(script.Parent.Parent.register.HiredCashier)
local Tutorial = require(script.Parent.Parent.tutorial.Tutorial)
local CrewProgress = require(script.Parent.Parent.crew.CrewProgress)
local Boosts = require(script.Parent.Parent.shop.Boosts)
local Vacuum = require(script.Parent.Parent.cleaning.Vacuum)
local Funnel = require(script.Parent.Parent.analytics.Funnel)
local Ship = require(script.Parent.Parent.story.ShipRepair)
local Inspector = require(script.Parent.Parent.story.Inspector) -- story chapter 2
local Prankster = require(script.Parent.Parent.story.Prankster) -- the snack thief chase
local Missions = require(script.Parent.Parent.story.Missions) -- story chapter 3, Operation Earth spy missions
local Lab = require(script.Parent.Parent.story.LabRaid) -- the chapter's finale: the lab raid across the road
local okLoud, Loudspeaker = pcall(function()
	return require(script.Parent.Parent.gadgets.Loudspeaker)
end)

local StationContext = require(script.Parent.StationContext)
local Saving = require(script.Parent.Saving)
local SuspicionEffects = require(script.Parent.SuspicionEffects)
local DayCycle = require(script.Parent.DayCycle)

local StationBoot: any = {}

-- Boot

StationBoot.quickMatch = false -- set from the host's teleport data (mode = "quick": the lobby bus of strangers)

-- Entry check: a day-1 station that hasn't placed the guided order yet must be able to afford it. (The
-- funnel showed 42% of new players quitting at the first order, and one player told us they had no
-- money.) If the owner arrives with less cash than that order costs and nothing on the way, top the
-- cash up to the starting cash. the order now comes after the first customers, with the store open and
-- the shelf pre-stocked: the check is "the guided order is still ahead" instead of "night, empty
-- shelves".
local function ensureStartCash(plr: Player)
	if not StationContext.state or StationContext.state.day ~= 1 then
		return
	end
	local k = Objectives.currentKey()
	if not k or Objectives.indexOf(k) > Objectives.indexOf("order") then
		return
	end
	local cost = 0
	for _, it in Config.TutorialOrder do
		local kind, id = (it.key :: string):match("^(%a+):(.+)$")
		if kind == "Box" and Config.Products[id] then
			cost += Config.Products[id].boxCost * it.qty
		elseif kind == "Can" and Config.FuelInfo[id] then
			cost += Config.FuelInfo[id].canCost * it.qty
		end
	end
	if StationContext.state.cash >= cost or #Store.pendingItems() > 0 then
		return
	end
	local before = StationContext.state.cash
	StationContext.state.cash = math.max(StationContext.state.cash, Config.StartCash)
	StationContext.state.dirty = true
	Funnel.event(plr, "StartCashTopUp", math.floor(before / 100))
	print("[StartCash] topped up", before, "->", StationContext.state.cash)
end

function StationBoot.boot(plr: Player)
	StationContext.booted = true
	StationContext.owner = plr
	local td = plr:GetJoinData().TeleportData
	StationBoot.quickMatch = type(td) == "table" and td.mode == "quick"
	StationContext.ownerId = plr.UserId
	local saved, ok = DataService.load(plr.UserId)
	if ok and not plr.Parent then
		-- the owner left while their station was loading: nobody will save it, so let the lock go
		task.spawn(DataService.release, plr.UserId)
		ok = false
	end
	StationContext.ownerLoadedOk = ok
	StationContext.state = StationState.new(Config, saved)

	Store.init(Config, StationContext.state, StationContext.notify)
	Store.restore(StationContext.state.pending) -- crates bought last time that never made it onto a shelf
	StationContext.state.pending = {}
	-- the lobby's daily gift wheel: a prize waiting for this owner is paid into the station now (once)
	pcall(function()
		if not (StationContext.ownerLoadedOk or not DataService.isAvailable() or RunService:IsStudio()) then
			return
		end
		local Daily = require(script.Parent.Parent.rewards.DailyGift)
		local got = Daily.consumePending(plr.UserId)
		if got then
			local parts = {}
			if got.cash and got.cash > 0 then
				StationContext.state.cash += got.cash
				table.insert(parts, Config.fmt(got.cash))
			end
			if got.ap and got.ap > 0 then
				StationContext.state.ap += got.ap
				table.insert(parts, got.ap .. " " .. Config.PointsName)
			end
			StationContext.state.dirty = true
			StationContext.notify(
				plr,
				"🎁 Daily gift from the lobby wheel: +" .. table.concat(parts, " and +") .. "!",
				"ok"
			)
		end
	end)
	Register.init(Config, StationContext.state, StationContext.notify, SuspicionEffects.onSuspicion, Customers.served)
	Customers.init(Config, StationContext.state, StationContext.notify, {
		toiletUsed = Alien.toiletUsed,
		served = Alien.customerServed,
	})
	Fuel.init(Config, StationContext.state, StationContext.notify, SuspicionEffects.onSuspicion)
	Alien.init(Config, StationContext.state, StationContext.notify, SuspicionEffects.onSuspicion, Customers.viewers)
	Photo.init(Config, StationContext.state, StationContext.notify, SuspicionEffects.onSuspicion, Customers.viewers)
	Taser.init(Config, StationContext.state, StationContext.notify, SuspicionEffects.onSuspicion)
	if okLoud then
		local okInit, errInit =
			pcall(Loudspeaker.init, Config, StationContext.state, StationContext.notify, SuspicionEffects.onSuspicion)
		if not okInit then
			warn("[Loudspeaker] init failed:", errInit)
		end
	end
	HiredCashier.init(Config, StationContext.state, StationContext.notify, Register)
	Vacuum.init(Config, StationContext.notify, Mess, Alien)
	Boosts.init(Config, StationContext.state, StationContext.notify, function()
		Saving.save()
	end)
	Mess.init(Config, StationContext.state, StationContext.notify, Alien.hasMop, Alien.trashFull)
	Funnel.setOwner(plr)
	Objectives.setOnDone(Funnel.questDone)
	Objectives.setHinter(function(text: string)
		StationContext.notify(nil, text, "info")
	end)
	Objectives.init(Config, StationContext.state, function()
		StationContext.pushNow = true
	end)
	Objectives.setGooSpawner(Alien.ensureGoo) -- the goo quest always has a puddle to scrub
	Tutorial.init(Config, StationContext.state, StationContext.notify, {
		Objectives = Objectives,
		Customers = Customers,
		Fuel = Fuel,
		Mess = Mess,
		Alien = Alien,
		Register = Register,
		doorSign = function()
			return StationContext.doorSign()
		end,
		-- the stuck watchdog: what's left to finish a quest step with, and its analytics
		Store = Store,
		vacuumPieces = function(): number
			return Vacuum.heldTotal()
		end,
		topUpCash = function()
			if StationContext.owner then
				ensureStartCash(StationContext.owner :: Player)
			end
		end,
		onAutoSkip = function(key: string)
			Funnel.event(StationContext.owner, "QuestAutoSkip", Objectives.indexOf(key))
		end,
		-- after the tutorial the guide arrow points the way during the lab raid
		extraGuide = function(plr: Player): (Vector3?, string?)
			return Lab.guideFor(plr)
		end,
	})
	-- after the quest chain is loaded: a new station's shelf starts stocked, and the guided order stays
	-- affordable
	local okPre, errPre = pcall(Tutorial.prestock)
	if not okPre then
		warn("[Tutorial] prestock failed:", errPre)
	end
	pcall(ensureStartCash, plr)
	Ship.init(Config, StationContext.state, StationContext.notify, Objectives, function()
		StationContext.pushNow = true
	end)
	Prankster.init(Config, StationContext.state, StationContext.notify, {
		Store = Store,
		CrewProgress = CrewProgress,
		owner = function()
			return StationContext.owner
		end,
	})
	Inspector.init(Config, StationContext.state, StationContext.notify, {
		Alien = Alien,
		Mess = Mess,
		owner = function()
			return StationContext.owner
		end,
	})
	-- story chapter 3: Operation Earth spy missions (the daily goals from day 2)
	local okM, errM = pcall(function()
		Missions.init(Config, StationContext.state, StationContext.notify, {
			Objectives = Objectives,
			onSuspicion = SuspicionEffects.onSuspicion,
			funnel = function(name: string, v: number?)
				Funnel.event(StationContext.owner, name, v)
			end,
			onStage1 = function()
				StationContext.notify(
					nil,
					'👽 Dad: "Command is IMPRESSED! Your intel says the humans have a SECRET LAB right across the road. INVASION STAGE 1: once the store is closed, sneak in and steal their 3 TOP SECRET files!"',
					"info"
				)
				Objectives.newDay() -- the raid row appears
			end,
			labFiles = function(): number
				return Lab.filesTaken()
			end,
			onRaidDone = function()
				StationContext.state.cash += Config.LabRaidCash
				StationContext.state:addAp(Config.LabRaidAp)
				StationContext.state.dirty = true
				StationContext.notify(
					nil,
					string.format(
						"🏆 INVASION STAGE 1 COMPLETE! +%s +%d %s",
						Config.fmt(Config.LabRaidCash),
						Config.LabRaidAp,
						Config.PointsName
					),
					"ok"
				)
				task.delay(3, function()
					StationContext.notify(
						nil,
						"👽 Dad: \"Let me read these files... 'PROJECT GAS STATION: the cashier is NOT human'. They KNOW, kiddo. And this one... they're building something to fight back. I'm calling the fleet. Get ready for STAGE 2!\"",
						"info"
					)
				end)
				Lab.finish()
				task.defer(Objectives.newDay)
				task.spawn(Saving.save)
			end,
		})
		Objectives.setMissions(Missions)
		Lab.init(Config, StationContext.state, StationContext.notify, {
			Objectives = Objectives,
			funnel = function(name: string, v: number?)
				Funnel.event(StationContext.owner, name, v)
			end,
		})
	end)
	if not okM then
		warn("[Missions] init failed:", errM)
	end
	local sign = StationContext.doorSign()
	if sign then
		local p = Util.prompt(sign, "Open store", "Door sign", 0.4)
		p.Triggered:Connect(function(who)
			if
				not StationContext.limitedDay(who)
				and StationContext.state
				and StationContext.state.phase == "Night"
			then
				DayCycle.startDay()
			end
		end)
	end
	DayCycle.setActive(false)

	-- alien computer
	local comp = (workspace:WaitForChild("Station") :: any).Rooms.AlienComputer
	Util.prompt(comp, "Use Alien Screen", "Computer", 0).Triggered:Connect(function(p)
		StationContext.ComputerRemote:FireClient(p, { open = true })
	end)

	-- money this owner banked while helping other crews goes into their own station's cash
	CrewProgress.setOwner(plr.UserId, function(who: Player, cents: number): boolean
		if
			not StationContext.state
			or who.UserId ~= StationContext.ownerId
			or not (StationContext.ownerLoadedOk or not DataService.isAvailable())
		then
			return false
		end
		StationContext.state.cash += cents
		StationContext.state.dirty = true
		StationContext.notify(
			nil,
			string.format(
				"💼 +%s that %s earned helping other crews — paid into this station!",
				Config.fmt(cents),
				who.DisplayName
			),
			"info"
		)
		task.spawn(Saving.save)
		return true
	end)

	if not ok and DataService.isAvailable() then
		StationContext.notify(nil, "Saving is unavailable right now — progress this session won't be kept.", "warn")
	end
	StationContext.notify(nil, plr.DisplayName .. "'s station. Flip the sign on the front door to OPEN.", "info")
end

return StationBoot
