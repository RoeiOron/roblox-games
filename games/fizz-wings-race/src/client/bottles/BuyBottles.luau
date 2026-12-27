--!strict
-- Equip and buy clicks.

local StateController = require(script.Parent.Parent.state.StateController)
local Store: any = require(script.Parent.Parent.state.Store)

local BottlesState = require(script.Parent.BottlesState)

local BuyBottles = {}

-- Clicks
local function cooledDown(): boolean
	local now = os.clock()
	if now - BottlesState.lastClick < BottlesState.B.ClickCooldown or not StateController.IsLoaded() then
		return false
	end
	BottlesState.lastClick = now
	return true
end

function BuyBottles.onEquip(tabKey: string, index: number)
	if not cooledDown() then
		return
	end
	if tabKey == BottlesState.TAB_WINGS then
		if BottlesState.ownsWing(index) and BottlesState.equippedWing() ~= index then
			BottlesState.remotes.EquipWings:FireServer(index)
		end
	elseif
		BottlesState.isBottleOwned(index) and (tonumber(StateController.GetValue("equippedBottle")) or 1) ~= index
	then
		BottlesState.remotes.EquipBottle:FireServer(index)
	end
end

function BuyBottles.onBuy(tabKey: string, index: number)
	if not cooledDown() then
		return
	end
	if tabKey == BottlesState.TAB_WINGS then
		if not BottlesState.ownsWing(index) then
			BottlesState.remotes.BuyWings:FireServer(index)
		end
	elseif not BottlesState.isBottleOwned(index) then
		BottlesState.remotes.BuyBottle:FireServer(index)
	end
end

function BuyBottles.onRobux(tabKey: string, index: number)
	if not cooledDown() then
		return
	end
	Store.PromptProduct((if tabKey == BottlesState.TAB_WINGS then "GearWings" else "GearBottle") .. index)
end

return BuyBottles
