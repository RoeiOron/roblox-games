--!strict
-- Stealing has no button: walking onto a pancake on a rival's plate asks the server to start.
-- That works the same on every device.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local PlateSettings = require(Shared.settings.Plates)
local Characters = require(Shared.logic.Characters)

local Client = script.Parent.Parent
local PlayerStats = require(Client.ui.PlayerStats)
local PlateFinder = require(Client.world.PlateFinder)

local Remotes = ReplicatedStorage.Remotes
local GrabRemote = Remotes.Grab :: RemoteEvent

local StealTouch = {}

local player = Players.LocalPlayer

local CHECK_EVERY = 0.25
local RETRY_EVERY = 1.5

local function touchedSlot(root: BasePart): (BasePart?, number)
	local bestPlate: BasePart? = nil
	local bestSlot, bestDistance = 0, PlateSettings.STEAL_TOUCH_RANGE
	for _, plate in ipairs(PlateFinder.rivalsNear()) do
		local slots = plate:FindFirstChild("Slots")
		if not slots or PlateFinder.lockedUntil(plate) > os.time() then
			continue
		end
		for _, pedestal in ipairs(slots:GetChildren()) do
			if pedestal:IsA("BasePart") and pedestal:GetAttribute("Kind") then
				local offset = root.Position - pedestal.Position
				local distance = Vector3.new(offset.X, 0, offset.Z).Magnitude
				if distance < bestDistance and math.abs(offset.Y) < 8 then
					bestPlate, bestSlot, bestDistance = plate, pedestal:GetAttribute("Slot") :: number, distance
				end
			end
		end
	end
	return bestPlate, bestSlot
end

function StealTouch.init()
	local checkedAt, askedAt = 0, 0
	local askedPlate: BasePart?, askedSlot = nil, 0
	RunService.Heartbeat:Connect(function()
		local t = os.clock()
		if t - checkedAt < CHECK_EVERY then
			return
		end
		checkedAt = t
		local now = os.time()
		local root = Characters.root(player)
		if not root or PlayerStats.number("GrabbingUntil") > now or PlayerStats.number("StunnedUntil") > now then
			return
		end
		local plate, slot = touchedSlot(root)
		local isSame = plate == askedPlate and slot == askedSlot
		if plate and isSame and t - askedAt < RETRY_EVERY then
			return
		end
		askedPlate, askedSlot = plate, slot
		if plate then
			askedAt = t
			GrabRemote:FireServer(plate, slot)
		end
	end)
end

return StealTouch
