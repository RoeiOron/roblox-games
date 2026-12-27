--!strict
-- Pancakes knocked off a head: they fly out, land and can be picked up by anyone.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local PancakeSettings = require(Shared.settings.Pancakes)
local Characters = require(Shared.logic.Characters)
local PancakeKinds = require(Shared.logic.PancakeKinds)

local Server = script.Parent.Parent
local PlayerData = require(Server.data.PlayerData)
local CarriedStack = require(Server.pancakes.CarriedStack)
local Pickup = require(Server.pancakes.Pickup)

local LoosePancakes = {}

local FLIGHT_TIME = 1.2
local rng = Random.new()

local function groundBelow(position: Vector3): Vector3?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace:FindFirstChild("Map") or workspace, workspace.Zones }
	local hit = workspace:Raycast(position, Vector3.new(0, -120, 0), params)
	return if hit then hit.Position + Vector3.new(0, PancakeSettings.THICKNESS / 2 + 0.05, 0) else nil
end

local function settle(part: BasePart)
	local ground = groundBelow(part.Position + Vector3.new(0, 2, 0))
	if not ground then
		part:Destroy() -- fell off the world
		return
	end
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CFrame = CFrame.new(ground) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), math.rad(90))
	part:SetAttribute("Taken", false)
end

-- isCarry: it goes back to the carried items when picked up, not to the griddle stack.
-- owner can't pick it up again for `lockout` seconds.
function LoosePancakes.dropLoose(kind: string, position: Vector3, isCarry: boolean, owner: Player?, lockout: number?)
	local part = Pickup.create(kind, position)
	part.Anchored = false
	part.CanCollide = true
	part.CanQuery = true
	part:SetAttribute("Carry", isCarry)
	part:SetAttribute("Taken", true) -- can't be grabbed in the air
	if owner and lockout then
		part:SetAttribute("NoPickupBy", owner.UserId)
		part:SetAttribute("NoPickupUntil", os.clock() + lockout + FLIGHT_TIME)
	end
	part.Parent = workspace.Pancakes.Dropped
	local dir = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1))
	dir = if dir.Magnitude > 0.1 then dir.Unit else Vector3.xAxis
	part.AssemblyLinearVelocity = dir * rng:NextNumber(14, 26) + Vector3.new(0, rng:NextNumber(22, 34), 0)
	part.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-8, 8), rng:NextNumber(-8, 8), rng:NextNumber(-8, 8))
	task.delay(FLIGHT_TIME, function()
		if part.Parent then
			settle(part)
		end
	end)
end

-- Carried items fall before the stack, and a legendary before everything: it is the reason to chase someone.
local function takeTop(session: PlayerData.Session): (string?, boolean)
	for i = #session.Carry, 1, -1 do
		if PancakeKinds.isLegendary(session.Carry[i]) then
			return table.remove(session.Carry, i), true
		end
	end
	if #session.Carry > 0 then
		return table.remove(session.Carry), true
	end
	return table.remove(session.Stack), false
end

-- Drops up to `count` pancakes from a player's head. Returns how many fell.
function LoosePancakes.dropFromStack(player: Player, count: number, lockout: number): number
	local session = PlayerData.getSession(player)
	local root = Characters.root(player)
	if not session or not root then
		return 0
	end
	local dropped = 0
	while dropped < count do
		local kind, isCarry = takeTop(session)
		if not kind then
			break
		end
		LoosePancakes.dropLoose(kind, root.Position + Vector3.new(0, 3 + dropped * 0.4, 0), isCarry, player, lockout)
		dropped += 1
	end
	CarriedStack.refresh(player)
	return dropped
end

return LoosePancakes
