--!strict
-- The only server entry point. The order matters: saves first, then the map, then what stands on it.

local Server = script.Parent
local Bots = require(Server.bots.Bots)
local Leaderboards = require(Server.data.Leaderboards)
local PlayerData = require(Server.data.PlayerData)
local PassiveIncome = require(Server.economy.PassiveIncome)
local Feedback = require(Server.feedback.Feedback)
local Gear = require(Server.gear.Gear)
local Discoveries = require(Server.index.Discoveries)
local CarriedStack = require(Server.pancakes.CarriedStack)
local Conveyor = require(Server.pancakes.Conveyor)
local Pancakes = require(Server.pancakes.Pancakes)
local Banking = require(Server.plates.Banking)
local PlateLocks = require(Server.plates.PlateLocks)
local Plates = require(Server.plates.Plates)
local Stealing = require(Server.plates.Stealing)
local Quests = require(Server.quests.Quests)
local ServerHop = require(Server.servers.ServerHop)
local Purchases = require(Server.shop.Purchases)
local Rebirth = require(Server.shop.Rebirth)
local Shop = require(Server.shop.Shop)
local HotGriddles = require(Server.world.HotGriddles)
local MapBuilder = require(Server.world.MapBuilder)
local WorldEvents = require(Server.world.WorldEvents)

PlayerData.init()
MapBuilder.build()

Quests.init()
CarriedStack.init()
Pancakes.init()

Plates.init()
Banking.init()
PlateLocks.init()
Stealing.init()

Conveyor.init()
HotGriddles.init()
PassiveIncome.init()
WorldEvents.init()

Discoveries.init()
Purchases.init()
Shop.init()
Rebirth.init()
Gear.init()

Leaderboards.init()
Bots.init()
Feedback.init()
ServerHop.init()
