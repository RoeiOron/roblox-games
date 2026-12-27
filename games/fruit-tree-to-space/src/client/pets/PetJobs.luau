--!strict
-- What a pet does next: go to a fruit, carry it, deliver it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)

-- State
type Pet = { [string]: any }

local PetWorld = require(script.Parent.PetWorld)
local PetList = require(script.Parent.PetList)

local PetJobs = {}

-- Work-mode jobs: build a path (list of waypoints) for the next trip
--   waypoint.mode: "ground" (walk on the floor), "air" (fly), "trunk" (climb the trunk)
function PetJobs.treeInfo(plot: Model)
	local center = plot:GetAttribute("Center") or Vector3.zero
	return PetWorld.flat(center),
		plot:GetAttribute("TrunkRadius") or 10,
		plot:GetAttribute("TrunkBottomY") or Config.PadTop,
		plot:GetAttribute("TreeHeight") or 40
end

-- how far from the trunk's center line the tree's outside is, at this angle and height
-- (trees have branches / bumps: a flyer must hover OUTSIDE them, not inside)
local function outsideRadius(plot: Model, c: Vector3, dir: Vector3, y: number, fallback: number): number
	local tree = plot:FindFirstChild("Tree")
	if not tree then
		return fallback
	end
	PetWorld.trunkParams.FilterDescendantsInstances = { tree }
	local from = Vector3.new(c.X, y, c.Z) + dir * (fallback + 60)
	local hit = workspace:Raycast(from, -dir * (fallback + 60), PetWorld.trunkParams)
	return hit and (PetWorld.flat(hit.Position) - c).Magnitude or fallback
end

local function planSeek(pet: Pet, plot: Model)
	local c, trunkR, bottom, treeH = PetJobs.treeInfo(plot)
	local maxUp = math.min(treeH * (pet.h.Reach or 0) * 0.55, 110)
	local angle = PetWorld.rng:NextNumber(0, PetWorld.TAU)
	local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
	if pet.move == "Fly" and maxUp > 6 and PetWorld.rng:NextNumber() < 0.75 then
		local y = bottom + PetWorld.rng:NextNumber(6, maxUp)
		local r = math.max(outsideRadius(plot, c, dir, y, trunkR), trunkR) + PetWorld.rng:NextNumber(3, 5)
		local p = c + dir * r
		pet.path = { { pos = Vector3.new(p.X, y, p.Z), mode = "air" } }
	elseif pet.move == "Climb" and maxUp > 6 and PetWorld.rng:NextNumber() < 0.7 then
		local base = c + dir * (trunkR + 2.5)
		pet.path = {
			{ pos = Vector3.new(base.X, bottom, base.Z), mode = "ground" },
			{
				pos = Vector3.new(base.X, bottom + PetWorld.rng:NextNumber(5, maxUp), base.Z),
				mode = "trunk",
				angle = angle,
			},
		}
	else
		local p = c + dir * (trunkR + PetWorld.rng:NextNumber(3, 14))
		pet.path = { { pos = Vector3.new(p.X, bottom, p.Z), mode = "ground" } }
	end
	pet.task = "seek"
	pet.faceTarget = Vector3.new(c.X, bottom, c.Z) -- pick facing the tree
end

local function planDeliver(pet: Pet, plot: Model, index: number)
	local c, trunkR, bottom = PetJobs.treeInfo(plot)
	local crate = plot:FindFirstChild("HelperCrate")
	local drop = crate
			and (crate.Position + crate.CFrame.LookVector * 4.2 + crate.CFrame.RightVector * ((index % 3) - 1) * 2)
		or (c + Vector3.new(30, 0, 0))
	drop = Vector3.new(drop.X, bottom, drop.Z)
	local path = {}
	if pet.onTrunk then -- climb down first, then step away from the trunk
		local dir = Vector3.new(math.cos(pet.trunkAngle), 0, math.sin(pet.trunkAngle))
		local base = c + dir * (trunkR + 2.5)
		table.insert(path, { pos = Vector3.new(base.X, bottom, base.Z), mode = "trunk", angle = pet.trunkAngle })
		table.insert(path, { pos = Vector3.new(base.X + dir.X * 3, bottom, base.Z + dir.Z * 3), mode = "ground" })
	end
	if pet.move == "Fly" then
		table.insert(path, { pos = drop + Vector3.new(0, 5, 0), mode = "air" })
	end
	table.insert(path, { pos = drop, mode = "ground" })
	pet.path = path
	pet.task = "deliver"
	pet.faceTarget = crate and crate.Position or nil
end

function PetJobs.stepJob(pet: Pet, owner: Player, plot: Model, index: number, dt: number)
	if #pet.path > 0 then
		return
	end -- still travelling
	pet.timer -= dt
	if pet.task == "idle" then
		if pet.timer <= 0 then
			planSeek(pet, plot)
		end
	elseif pet.task == "seek" then -- arrived at the fruit
		pet.task = "pick"
		pet.timer = PetWorld.rng:NextNumber(0.7, 1.3)
	elseif pet.task == "pick" then
		if pet.timer <= 0 then
			PetList.setCarrying(pet, true, owner)
			planDeliver(pet, plot, index)
		end
	elseif pet.task == "deliver" then -- arrived at the crate
		pet.task = "drop"
		pet.timer = 0.45
	elseif pet.task == "drop" then
		if pet.timer <= 0 then
			PetList.setCarrying(pet, false)
			pet.happy = 1 -- happy hop
			pet.task = "idle"
			pet.timer = PetWorld.rng:NextNumber(0.3, 1.2)
		end
	end
end

return PetJobs
