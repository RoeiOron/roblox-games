--!strict
-- The only server script. The same place runs the lobby and the station; every file checks which
-- one it is in.

-- Each file starts itself when it is loaded. task.spawn keeps one slow or broken file from stopping the rest.
local function start(module: ModuleScript)
	task.spawn(function()
		(require :: any)(module)
	end)
end

-- which map this server needs
start(script.Parent.station.MapForMode)

-- lobby
start(script.Parent.lobby.Matchmaker)
start(script.Parent.lobby.LobbyIntro)
start(script.Parent.lobby.DailyGiftChest)
start(script.Parent.lobby.LobbyExtras)
start(script.Parent.lobby.LobbySocial)
start(script.Parent.lobby.TopEarners)

-- station
start(script.Parent.station.Station)
start(script.Parent.story.Arrival)
start(script.Parent.store.Doors)
start(script.Parent.customers.ShopBell)

-- both
start(script.Parent.crew.AlienAvatar)
start(script.Parent.gadgets.FreezeRayStart)
start(script.Parent.feedback.Feedback)

-- Halloween
start(script.Parent.events.halloween.MaskShopStart)
start(script.Parent.events.halloween.CandyShop)
start(script.Parent.events.halloween.CarLEDs)
start(script.Parent.events.halloween.Cobwebs)
start(script.Parent.events.halloween.CreepyCeiling)
start(script.Parent.events.halloween.CustomerCostumes)
start(script.Parent.events.halloween.PumpkinPatch)
start(script.Parent.events.halloween.TrickOrTreat)
