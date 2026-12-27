--!strict
-- Slots are close together, so without this the sell buttons of several pancakes would show at once.
-- Only the slot you are standing on keeps its buttons.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Characters = require(Shared.logic.Characters)

local Client = script.Parent.Parent
local PlateFinder = require(Client.world.PlateFinder)

local SellPrompts = {}

local STAND_RANGE = 3.6

local function closestSlot(slots: Instance, root: BasePart): Instance?
	local best, bestDistance = nil, STAND_RANGE
	for _, pedestal in ipairs(slots:GetChildren()) do
		if pedestal:IsA("BasePart") and pedestal:FindFirstChild("SellOne") then
			local offset = pedestal.Position - root.Position
			local distance = Vector2.new(offset.X, offset.Z).Magnitude
			if distance < bestDistance then
				best, bestDistance = pedestal, distance
			end
		end
	end
	return best
end

function SellPrompts.init()
	task.spawn(function()
		while true do
			task.wait(0.1)
			local root = Characters.root(Players.LocalPlayer)
			local plate = PlateFinder.mine()
			local slots = plate and plate:FindFirstChild("Slots")
			if not root or not slots then
				continue
			end
			local standingOn = closestSlot(slots, root)
			for _, pedestal in ipairs(slots:GetChildren()) do
				for _, child in ipairs(pedestal:GetChildren()) do
					if child:IsA("ProximityPrompt") then
						child.Enabled = pedestal == standingOn
					end
				end
			end
		end
	end)
end

return SellPrompts
