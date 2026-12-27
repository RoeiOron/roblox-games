--!strict
-- Studio only: jump to a later day or upgrade while testing.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Config = require(ReplicatedStorage.Shared.settings) :: any
local StationState = require(script.Parent.Parent.station.StationState)
local Carry = require(script.Parent.Parent.crew.Carry)
local Store = require(script.Parent.Parent.store.Store)
local Fuel = require(script.Parent.Parent.fuel.Fuel)
local Mess = require(script.Parent.Parent.cleaning.Mess)
local Objectives = require(script.Parent.Parent.tutorial.Objectives)
local Photo = require(script.Parent.Parent.alien.Photos)
local Inspector = require(script.Parent.Parent.story.Inspector) -- story chapter 2
local Prankster = require(script.Parent.Parent.story.Prankster) -- the snack thief chase

local StationContext = require(script.Parent.Parent.station.StationContext)
local DayCycle = require(script.Parent.Parent.station.DayCycle)

local StudioCommands = {}

-- Studio-only test hook (never in live servers): ServerStorage.DevCmd:Invoke("cash", 50000),
-- ("ap", 2000), ("buy", "Decor"), ("day"), ("stock"), ("cfg", { key, value }), ("hold", "EmptyBox") or ("mess") (the
-- overnight garbage) so playtests can reach later upgrades quickly. The upgrade-combination test also uses
-- ("setUps", { Shelf = 2, ... }), ("stockAll") and ("check") (snapshot + save/load round trip); ("photo") sets
-- today's photo tasks to the first customer's traits and returns them
if RunService:IsStudio() then
	local dev = Instance.new("BindableFunction")
	dev.Name = "DevCmd"
	dev.OnInvoke = function(cmd: string, arg: any): string
		if not StationContext.state then
			return "no station yet"
		end
		if cmd == "cash" and type(arg) == "number" then
			StationContext.state.cash += math.floor(arg)
		elseif cmd == "ap" and type(arg) == "number" then
			StationContext.state.ap += math.floor(arg)
		elseif cmd == "buy" and type(arg) == "string" then
			local ok, why = StationContext.state:buy(arg)
			Store.refreshAll()
			Fuel.refreshScreens()
			return tostring(ok) .. " " .. tostring(why)
		elseif cmd == "stage1" then
			-- Operation Earth test: full Intel, Invasion Stage 1 unlocked (the lab raid opens while the store is closed)
			StationContext.state.intel = Config.IntelGoal
			StationContext.state.stage1 = 1
			StationContext.state.labTaken = {}
			Objectives.newDay()
			return "stage1 on"
		elseif cmd == "day" then
			DayCycle.startDay()
			return "day " .. tostring(StationContext.state.day)
		elseif cmd == "stock" then
			-- fill the open dry shelves with Cereal / Black Tea
			for k, _ in StationContext.state.shelves do
				if StationContext.state:slotOpen(k) and StationContext.state:slotShelf(k) <= 4 then
					StationContext.state:stock(k, if k % 2 == 1 then "Cereal" else "BlackTea", 99)
				end
			end
			Store.refreshAll()
		elseif
			cmd == "cfg"
			and type(arg) == "table"
			and type(arg[1]) == "string"
			and type(Config[arg[1]]) == type(arg[2])
		then
			-- tweak one plain Config number for this playtest, e.g. ("cfg", { "CustomerPatience", 600 })
			Config[arg[1]] = arg[2]
		elseif cmd == "setUps" and type(arg) == "table" then
			-- replace every upgrade level (free ones stay owned), empty shelves that are closed now, then redraw
			-- the world like after a purchase
			for id, def in Config.Upgrades do
				local v = tonumber(arg[id]) or 0
				StationContext.state.upgrades[id] = if def.free
					then #def.costs
					else math.clamp(math.floor(v), 0, #def.costs)
			end
			for k, slot in StationContext.state.shelves do
				if not StationContext.state:slotOpen(k) then
					slot.product, slot.units = nil, 0
				end
			end
			Store.refreshAll()
			Fuel.refreshScreens()
			StationContext.pushNow = true
		elseif cmd == "stockAll" then
			-- fill every open shelf with a random unlocked product that belongs there (fridge or dry)
			for i, slot in StationContext.state.shelves do
				if StationContext.state:slotOpen(i) then
					local options = {}
					for id, p in Config.Products do
						if
							StationContext.state:productUnlocked(id)
							and p.fridge == (StationContext.state:slotShelf(i) == 5)
						then
							table.insert(options, id)
						end
					end
					if #options > 0 then
						slot.product, slot.units = nil, 0
						StationContext.state:stock(i, options[math.random(#options)], 99)
					end
				end
			end
			Store.refreshAll()
		elseif cmd == "check" then
			-- the snapshot the clients get, and a DataStore-style JSON save/load round trip that keeps everything
			local snap = StationContext.state:snapshot()
			local copy =
				StationState.new(Config, HttpService:JSONDecode(HttpService:JSONEncode(StationContext.state:toSaved())))
			for id in Config.Upgrades do
				if copy:level(id) ~= StationContext.state:level(id) then
					return string.format("ROUNDTRIP %s %d -> %d", id, StationContext.state:level(id), copy:level(id))
				end
			end
			local open = 0
			for i, slot in StationContext.state.shelves do
				if copy.shelves[i].product ~= slot.product or copy.shelves[i].units ~= slot.units then
					return "ROUNDTRIP shelf " .. i
				end
				if StationContext.state:slotOpen(i) then
					open += 1
				end
			end
			if copy.cash ~= StationContext.state.cash or copy.ap ~= StationContext.state.ap then
				return "ROUNDTRIP money"
			end
			return string.format(
				"ok base=%d sus=%d pumps=%d shelves=%d cereal=%d spawn=%.2f goo=%d fuel=%.1f",
				math.floor(snap.suspicionBase),
				math.floor(snap.suspicion),
				StationContext.state:pumpCount(),
				open,
				StationContext.state:priceOf("Cereal"),
				StationContext.state:spawnInterval(Config.CustomerInterval),
				math.floor(StationContext.state:gooDistance()),
				StationContext.state:fuelRate()
			)
		elseif cmd == "photo" then
			local live = workspace.Station:FindFirstChild("LiveCustomers")
			local m = live and live:FindFirstChildWhichIsA("Model")
			if not m then
				return "no customer"
			end
			Photo.debugFrom(m)
			local s = {}
			for _, t in Photo.snapshot().tasks do
				table.insert(s, t.text)
			end
			return m:GetFullName() .. ": " .. table.concat(s, ", ")
		elseif cmd == "mess" then
			Mess.overnight()
		elseif cmd == "inspect" then
			Inspector.debugVisit() -- the chapter-2 inspection, right now (store must be open)
		elseif cmd == "thief" then
			Prankster.debugRun() -- the snack thief, right now (store must be open, shelves stocked)
		elseif cmd == "hold" and (arg == "EmptyBox" or arg == "Trash" or arg == "Can" or arg == "Box") then
			-- put something in the first player's hands (dumpster / recycler / pour / shelf tests)
			local plr = Players:GetPlayers()[1]
			if plr then
				Carry.set(
					plr,
					if arg == "Can"
						then { kind = "Can", fuel = "87" }
						elseif arg == "Box" then { kind = "Box", product = "Cereal", units = 6 }
						else { kind = arg }
				)
			end
		elseif cmd == "deliver" then
			Store.deliver(Config.CarePackage)
		elseif cmd == "drain" then
			-- empty every pump tank (jerry-can pour tests)
			for _, t in StationContext.state.tanks do
				for ft in t do
					t[ft] = 0
				end
			end
			Fuel.refreshScreens()
		end
		StationContext.state.dirty = true
		return "ok"
	end
	dev.Parent = game:GetService("ServerStorage")
end

return StudioCommands
