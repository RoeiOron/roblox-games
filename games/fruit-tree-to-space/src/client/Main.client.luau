--!strict
-- The only client script.

-- Each file starts itself when it is loaded. task.spawn keeps one slow or broken file from stopping the rest.
local function start(module: ModuleScript)
	task.spawn(function()
		(require :: any)(module)
	end)
end

-- screen
start(script.Parent.movement.ClimbLoop)
start(script.Parent.menu.Menu)
start(script.Parent.pets.PetsAndEggs)
start(script.Parent.ui.SellBar)
start(script.Parent.ui.Hotbar)
start(script.Parent.ui.BuyInfo)
start(script.Parent.ui.Odds)
start(script.Parent.ui.Prompts)
start(script.Parent.ui.Announce)
start(script.Parent.ui.Altitude)
start(script.Parent.ui.Units)

-- shops
start(script.Parent.shop.GearShop)
start(script.Parent.shop.StyleShop)
start(script.Parent.shop.DecorShop)
start(script.Parent.shop.BasketStyles)
start(script.Parent.shop.Elevator)
start(script.Parent.shop.QuickSell)

-- rewards
start(script.Parent.rewards.Codes)
start(script.Parent.rewards.Quests)
start(script.Parent.rewards.Streak)
start(script.Parent.rewards.Gift)
start(script.Parent.rewards.Ads)
start(script.Parent.rewards.CoPlay)
start(script.Parent.rewards.ComeBack)

-- tutorial
start(script.Parent.tutorial.Guide)

-- moving around
start(script.Parent.movement.dive.Dive)
start(script.Parent.movement.SkySteps)
start(script.Parent.movement.GearTools)
start(script.Parent.movement.AutoFarm)

-- tree and pets
start(script.Parent.tree.Replant)
start(script.Parent.tree.PlotAccess)
start(script.Parent.pets.Helpers)

-- fights
start(script.Parent.ragdoll.Ragdoll)
start(script.Parent.weapons.Weapons)
start(script.Parent.weapons.toys.Toys)

-- events
start(script.Parent.events.Rush)
start(script.Parent.events.Christmas)

-- world effects
start(script.Parent.effects.Atmosphere)
start(script.Parent.effects.Sky)
start(script.Parent.effects.Scenery)
start(script.Parent.effects.Weather)
start(script.Parent.effects.Quake)
start(script.Parent.effects.TreeTops)
start(script.Parent.effects.EvolveReveal)
start(script.Parent.effects.BackBasket)
start(script.Parent.effects.Mystery)
start(script.Parent.effects.DummyTalk)
start(script.Parent.audio.Sounds)
