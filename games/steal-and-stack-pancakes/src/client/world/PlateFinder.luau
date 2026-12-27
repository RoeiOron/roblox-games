--!strict
-- Finds plates around the local player: their own, and rivals close enough to rob.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local PlateSettings = require(Shared.settings.Plates)
local Characters = require(Shared.logic.Characters)

local PlateFinder = {}

local player = Players.LocalPlayer

local function allPlates(): { BasePart }
	local folder = workspace:FindFirstChild("Plates")
	return if folder then folder:GetChildren() :: any else {}
end

function PlateFinder.lockedUntil(plate: BasePart): number
	return tonumber(plate:GetAttribute("LockedUntil")) or 0
end

function PlateFinder.mine(): BasePart?
	for _, plate in ipairs(allPlates()) do
		if plate:GetAttribute("Owner") == player.UserId then
			return plate
		end
	end
	return nil
end

-- Other people's plates within reach.
function PlateFinder.rivalsNear(): { BasePart }
	local root = Characters.root(player)
	local near = {}
	if not root then
		return near
	end
	for _, plate in ipairs(allPlates()) do
		local owner = plate:GetAttribute("Owner") or 0
		if
			owner ~= 0
			and owner ~= player.UserId
			and (plate.Position - root.Position).Magnitude < PlateSettings.NEAR_RANGE
		then
			table.insert(near, plate)
		end
	end
	return near
end

local function ownerName(plate: BasePart): string?
	if plate:GetAttribute("Bot") then
		local sign = plate:FindFirstChild("Sign")
		local text = sign and sign:FindFirstChildOfClass("TextLabel")
		return if text then text.Text:match("^[^\n]+") else "bot"
	end
	local owner = Players:GetPlayerByUserId(plate:GetAttribute("Owner") :: number)
	return owner and owner.DisplayName
end

function PlateFinder.nearestRival(): (BasePart?, string?)
	local plate = PlateFinder.rivalsNear()[1]
	if not plate then
		return nil, nil
	end
	return plate, ownerName(plate)
end

return PlateFinder
