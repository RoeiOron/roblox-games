--!strict
-- Whether golden eggs are on sale now.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)

local PetCards = require(script.Parent.PetCards)
local PetWindow = require(script.Parent.PetWindow)

local GoldenEggEvent = {}

-- GOLDEN EGG EVENT: on while Workspace GoldenEggUntil (server time) is in the future
function GoldenEggEvent.goldenLeft(): number
	return (workspace:GetAttribute("GoldenEggUntil") or 0) - workspace:GetServerTimeNow()
end
function GoldenEggEvent.goldenBoughtNow(): number
	local untilT, n = string.match(PetCards.attr("GoldenBought") or "", "^(%d+):(%d+)$")
	if untilT and tonumber(untilT) == math.floor(workspace:GetAttribute("GoldenEggUntil") or 0) then
		return tonumber(n) or 0
	end
	return 0
end
-- the egg the egg page really shows + sells (its golden version in gold mode)
function GoldenEggEvent.shownEgg(): string?
	if not Config.Eggs[PetWindow.selected] then
		return nil
	end
	if
		PetWindow.goldMode
		and (Config.EggShop.AnyStall and PetWindow.stallFloor ~= nil or PetWindow.viewFloor == PetWindow.stallFloor)
		and GoldenEggEvent.goldenLeft() > 0
	then
		return "Gold_" .. PetWindow.selected
	end
	return PetWindow.selected
end

return GoldenEggEvent
