--!strict
-- Decides what a new player should do next.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local player = Players.LocalPlayer

-- Goal = f(data)
type Goal = { pos: Vector3, text: string }

local GuideState = require(script.Parent.GuideState)
local PlotFinder = require(script.Parent.PlotFinder)

local NextStep = {}

function NextStep.currentGoal(rootPos: Vector3): Goal?
	local index = GuideState.attr("PlotIndex")
	if not index then
		return nil
	end
	-- the tutorial bully (BullyService): knock him out first, then the tutorial goes on
	local dummies = workspace:FindFirstChild("RagdollDummies")
	for _, d in dummies and dummies:GetChildren() or {} do
		if
			d:GetAttribute("BossFor") == player.UserId
			and d:GetAttribute("BossMode") == "Tutorial"
			and not d:GetAttribute("KO")
		then
			local r = d:FindFirstChild("HumanoidRootPart")
			if r and r:IsA("BasePart") then
				return { pos = r.Position, text = "👊 Punch the Tree Thief!" }
			end
		end
	end
	-- an on-demand goal wins until it expires or you get there
	if GuideState.tempGoal then
		local flat = Vector3.new(GuideState.tempGoal.pos.X - rootPos.X, 0, GuideState.tempGoal.pos.Z - rootPos.Z)
		if os.clock() > GuideState.tempGoal.untilT or flat.Magnitude < 10 then
			GuideState.tempGoal = nil
		else
			return { pos = GuideState.tempGoal.pos, text = GuideState.tempGoal.text }
		end
	end
	local tier = GuideState.attr("TreeTier") or 0
	local center = PlotFinder.plotCenter(index)

	if tier < 1 then
		-- you start with your seed planted
		return { pos = center, text = "✨ Hold E to GROW your tree!" }
	end

	local count, cap = GuideState.attr("FruitCount") or 0, GuideState.attr("BagCapacity") or 3
	local plotModel = PlotFinder.myPlotModel()
	-- the yellow SELL pad in front of the stand (step on it = sold). Up on a floor: YOUR pad on
	-- that floor, next to your tree (tools/BuildFloorSellStalls)
	local function sellPadAt(): Vector3?
		if not (plotModel and plotModel:FindFirstChild("SellStand")) then
			return nil
		end
		local pad = plotModel:FindFirstChild("SellPad")
		local here = Config.FloorAtY(rootPos.Y)
		if here >= 2 then
			local world = workspace:FindFirstChild("World")
			local layers = world and world:FindFirstChild("Layers")
			local layer = layers and layers:FindFirstChild(Config.Layers[here].Name)
			local rings = layer and layer:FindFirstChild("Rings")
			local ring = rings and rings:FindFirstChild("Plot" .. index)
			pad = (ring and ring:FindFirstChild("SellPad")) or pad
		end
		return pad and pad:GetPivot().Position or plotModel.SellStand:GetPivot().Position
	end
	if count >= cap then
		local at = sellPadAt()
		if at then
			return { pos = at, text = "🧺 Basket full! Step on the yellow SELL pad" }
		end
	end
	-- the new tutorial order: grow the seed -> fill your first basket -> sell -> "sell fruits to grow your
	-- tree" until the first Grow -> climb lesson -> pets (last)
	if not GuideState.isSeen("FirstSell") then
		local fruit = PlotFinder.nearestFruit(rootPos)
		if fruit then
			return {
				pos = fruit,
				text = string.format("🍎 Pick up fruit (press E) · fill your basket %d/%d", count, cap),
			}
		end
	end
	if
		not GuideState.isSeen("Grow")
		and (GuideState.attr("TreeLevel") or 1) < Config.MaxLevel
		and (GuideState.attr("Coins") or 0) < Config.GrowCost(tier, GuideState.attr("TreeLevel") or 1)
	then -- (can pay: the Grow button pointer + spotlight do the talking)
		local fruit = PlotFinder.nearestFruit(rootPos)
		if fruit then
			return { pos = fruit, text = "🍎 Pick fruit + sell it to GROW your tree!" }
		end
	end
	-- AFTER THE FIRST SELL: point at fruit ON the tree, ~8x more per fruit. Ends the first time you pick a
	-- fruit while climbing (hint "TreeFruit", see the FruitCount watcher below) or at Apple Lv3.
	if
		not GuideState.isSeen("TreeFruit")
		and GuideState.isSeen("Grow")
		and tier == 1
		and (GuideState.attr("TreeLevel") or 1) < 3
	then
		local fruit = PlotFinder.nearestTreeFruit(rootPos)
		if fruit then
			return { pos = fruit, text = "🌳 Climb your tree! High fruit = up to 10x $" }
		end
	end
	local coins = GuideState.attr("Coins") or 0
	-- PETS, the LAST tutorial step: once the basics are done (first Grow + the climb lesson or Apple Lv3)
	-- and you can pay for an egg, point at your Egg stall. No pet tutorial inside; opening the stall ends
	-- it (PetsAndEggs).
	local level = GuideState.attr("TreeLevel") or 1
	if
		not GuideState.isSeen("FirstEgg")
		and (GuideState.attr("Helpers") or "") == ""
		and GuideState.isSeen("Grow")
		and (GuideState.isSeen("TreeFruit") or tier >= 2 or level >= 3)
		and GuideState.attr("EggsRestricted") == false
		and coins >= Config.EggPrice("SproutEgg", tier, level)
	then
		local eggStall = plotModel and plotModel:FindFirstChild("EggStall")
		if eggStall then
			return { pos = eggStall:GetPivot().Position, text = "🥚 Buy pets! They pick up fruit + make you money" }
		end
	end
	-- first time you can afford a bigger basket -> the Upgrade Gear stall
	local bagCost = Config.BagUpgradeCost(GuideState.attr("BagCapacity") or Config.Bag.StartCapacity)
	if not GuideState.isSeen("Bag") and bagCost and coins >= bagCost then
		local stall = plotModel and plotModel:FindFirstChild("BootsStall")
		if stall then
			return { pos = stall:GetPivot().Position, text = "🧺 Bigger basket! Upgrade Gear stall" }
		end
	end
	-- first time you can afford boots -> the Upgrade Gear stall on YOUR plot
	if
		not GuideState.isSeen("Gear")
		and (GuideState.attr("ClimbLevel") or 0) == 0
		and coins >= Config.Gear[1].Price
	then
		local stall = plotModel and plotModel:FindFirstChild("BootsStall")
		if stall then
			return { pos = stall:GetPivot().Position, text = "👟 New! Buy boots = climb faster" }
		end
	end
	-- first time you can afford a base style (styles unlock at Config.Unlocks.StylesDecor)
	if
		not GuideState.isSeen("Style")
		and tier >= Config.Unlocks.StylesDecor
		and plotModel
		and plotModel:FindFirstChild("StyleStall")
	then
		local cheapest
		for _, st in Config.BaseStyles do
			if not st.GamePassId and (st.Price or 0) > 0 then
				cheapest = cheapest and math.min(cheapest, st.Price) or st.Price
			end
		end
		if cheapest and coins >= cheapest and (GuideState.attr("OwnedStyles") or "") == "Meadow" then
			return { pos = plotModel.StyleStall:GetPivot().Position, text = "🎨 New! Change your base style" }
		end
	end
	-- on your first tree, nothing else to do, fruit in your basket and you can't pay the next Grow yet: go
	-- sell it. (Before: after the climb lesson a half-full basket left you with NO goal, and 54% of
	-- players quit between Lv2 and Lv3.) Not while you're climbing / picking: only when you're back down
	-- with nothing to do.
	if
		tier == 1
		and count > 0
		and GuideState.attr("ClimbingNow") ~= true
		and coins < Config.NextUpgradeCost(tier, level)
	then
		local at = sellPadAt()
		if at then
			return { pos = at, text = "💰 Sell your fruit to grow your tree!" }
		end
	end
	return nil
end

return NextStep
