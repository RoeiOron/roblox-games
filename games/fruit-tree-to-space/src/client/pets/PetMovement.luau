--!strict
-- Moves one pet: walking, climbing or flying.

type Pet = { [string]: any }
type Group = { sig: string, pets: { Pet }, mode: string, plot: Model? }

local PetWorld = require(script.Parent.PetWorld)
local PetJobs = require(script.Parent.PetJobs)

local PetMovement = {}

-- Movement
local function steer(pet: Pet, target: Vector3, maxSpeed: number, dt: number, flatOnly: boolean): number
	local delta = target - pet.pos
	if flatOnly then
		delta = PetWorld.flat(delta)
	end
	local dist = delta.Magnitude
	local desired = dist > 0.05 and delta.Unit * math.min(maxSpeed, dist * 3) or Vector3.zero
	pet.vel = pet.vel:Lerp(desired, 1 - math.exp(-7 * dt))
	if flatOnly then
		pet.vel = PetWorld.flat(pet.vel)
	end
	pet.pos += pet.vel * dt
	return dist
end

function PetMovement.updatePet(
	pet: Pet,
	owner: Player,
	g: Group,
	oroot: BasePart?,
	index: number,
	count: number,
	dt: number,
	t: number
)
	local flyer = pet.move == "Fly"
	local maxSpeed = PetWorld.SPEED[pet.move] or 14
	local plot = g.plot
	local c, trunkR = Vector3.zero, 10
	if plot then
		c, trunkR = PetJobs.treeInfo(plot)
	end

	-- 1) where to go
	local wp
	if g.mode == "follow" and oroot then
		local look = PetWorld.flat(oroot.CFrame.LookVector)
		look = look.Magnitude > 0.01 and look.Unit or Vector3.new(0, 0, -1)
		local right = look:Cross(Vector3.yAxis)
		local a = (index - (count + 1) / 2) * 0.6
		local d = 6.5
		local slot = oroot.Position - look * (math.cos(a) * d) + right * (math.sin(a) * d)
		local away = (PetWorld.flat(pet.pos) - PetWorld.flat(slot)).Magnitude + math.abs(pet.pos.Y - slot.Y) * 0.25
		if away > PetWorld.TELEPORT_DIST then
			pet.pos = slot
			pet.vel = Vector3.zero
			pet.groundY = nil
		end
		maxSpeed *= math.clamp(away / 8, 1, 3) -- catch up when left behind
		wp = { pos = slot, mode = flyer and "air" or "ground", follow = true }
	elseif g.mode == "work" and plot then
		PetJobs.stepJob(pet, owner, plot, index, dt)
		wp = pet.path[1]
	end

	-- 2) ground height under the helper (throttled)
	if t > pet.nextRay or not pet.groundY then
		pet.nextRay = t + 0.25 + PetWorld.rng:NextNumber() * 0.1
		pet.groundY =
			PetWorld.groundAt(pet.onTrunk and Vector3.new(pet.pos.X, pet.groundY or pet.pos.Y, pet.pos.Z) or pet.pos)
	end
	local floorY = pet.groundY + (flyer and PetWorld.FLY_HOVER or 0)

	-- 3) move
	if wp and wp.mode == "trunk" then
		local dir = Vector3.new(math.cos(wp.angle), 0, math.sin(wp.angle))
		pet.onTrunk = true
		pet.trunkAngle = wp.angle
		-- the trunk gets thinner higher up: find its real surface now and then
		if t > pet.nextTrunkRay and plot and plot:FindFirstChild("Tree") then
			pet.nextTrunkRay = t + 0.2
			PetWorld.trunkParams.FilterDescendantsInstances = { plot.Tree }
			local from = c + dir * (trunkR + 10) + Vector3.new(0, pet.pos.Y, 0)
			local hit = workspace:Raycast(from, -dir * (trunkR + 10), PetWorld.trunkParams)
			pet.trunkR = hit and (PetWorld.flat(hit.Position) - c).Magnitude or trunkR
		end
		local surf = c + dir * ((pet.trunkR or trunkR) + 1.1)
		local k = 1 - math.exp(-10 * dt)
		local dy = math.clamp(wp.pos.Y - pet.pos.Y, -PetWorld.CLIMB_SPEED * dt, PetWorld.CLIMB_SPEED * dt)
		pet.pos =
			Vector3.new(pet.pos.X + (surf.X - pet.pos.X) * k, pet.pos.Y + dy, pet.pos.Z + (surf.Z - pet.pos.Z) * k)
		pet.vel = Vector3.new(0, dy / math.max(dt, 1e-3), 0)
		if math.abs(wp.pos.Y - pet.pos.Y) < 0.3 then
			table.remove(pet.path, 1)
		end
	elseif wp then
		if wp.mode == "ground" then
			if pet.onTrunk then
				pet.onTrunk = false
			end
			local dist = steer(pet, wp.pos, maxSpeed, dt, true)
			local ty = floorY
			pet.pos = Vector3.new(pet.pos.X, pet.pos.Y + (ty - pet.pos.Y) * (1 - math.exp(-12 * dt)), pet.pos.Z)
			if not wp.follow and dist < 0.8 then
				table.remove(pet.path, 1)
			end
		else -- air
			local target = wp.pos
			if wp.follow then
				target = Vector3.new(wp.pos.X, math.max(pet.groundY + PetWorld.FOLLOW_FLY, wp.pos.Y), wp.pos.Z)
			end
			local dist = steer(pet, target, maxSpeed, dt, false)
			if not wp.follow and dist < 0.8 then
				table.remove(pet.path, 1)
			end
		end
	else
		-- nothing to do: settle on the floor (or keep hovering)
		pet.vel = pet.vel:Lerp(Vector3.zero, 1 - math.exp(-6 * dt))
		pet.pos += PetWorld.flat(pet.vel) * dt
		if not pet.onTrunk then
			pet.pos = Vector3.new(pet.pos.X, pet.pos.Y + (floorY - pet.pos.Y) * (1 - math.exp(-8 * dt)), pet.pos.Z)
		end
	end
	-- never walk through the trunk: slide around it
	if plot and not pet.onTrunk and not flyer then
		local off = PetWorld.flat(pet.pos) - c
		local minR = trunkR + 2
		if off.Magnitude < minR and off.Magnitude > 0.01 then
			local p = c + off.Unit * minR
			pet.pos = Vector3.new(p.X, pet.pos.Y, p.Z)
		end
	end

	-- 4) facing
	local hv = PetWorld.flat(pet.vel)
	local speed = hv.Magnitude
	local targetYaw = pet.yaw
	if pet.onTrunk then
		targetYaw = PetWorld.yawFrom(c - PetWorld.flat(pet.pos))
	elseif speed > 0.8 then
		targetYaw = PetWorld.yawFrom(hv)
	elseif g.mode == "follow" and oroot and (PetWorld.flat(oroot.Position - pet.pos)).Magnitude > 1 then
		targetYaw = PetWorld.yawFrom(oroot.Position - pet.pos)
	elseif pet.faceTarget and PetWorld.flat(pet.faceTarget - pet.pos).Magnitude > 0.5 then
		targetYaw = PetWorld.yawFrom(pet.faceTarget - pet.pos)
	end
	local dyaw = PetWorld.wrap(targetYaw - pet.yaw)
	local step = dyaw * (1 - math.exp(-9 * dt))
	pet.yaw += step
	pet.turnRate += (step / math.max(dt, 1e-3) - pet.turnRate) * (1 - math.exp(-6 * dt))

	-- 5) gait: bob / tilt / wing flap
	local sn = math.clamp(speed / (PetWorld.SPEED[pet.move] or 14), 0, 1)
	local bob, pitch, roll, flap = 0, 0, 0, 0
	if flyer then
		bob = math.sin(t * 2.6 + pet.seed) * 0.35
		pitch = -0.3 * sn
		roll = math.clamp(-pet.turnRate * 0.12, -0.5, 0.5)
		flap = math.sin(t * (11 + 7 * sn) + pet.seed) * 0.7
	elseif pet.onTrunk then
		local vy = math.abs(pet.vel.Y)
		pet.phase += dt * (2 + vy * 0.9)
		roll = math.sin(pet.phase) * 0.15 * math.min(1, vy / 3)
		pitch = 0.12
	elseif pet.move == "Hop" then
		local u = (pet.phase % math.pi) / math.pi
		if sn > 0.08 or u > 0.05 then
			pet.phase += dt * 9
		end
		u = (pet.phase % math.pi) / math.pi
		local hopH = 0.7 + 0.9 * sn
		bob = 4 * u * (1 - u) * hopH * ((sn > 0.08 or u > 0.05) and 1 or 0)
		pitch = (0.5 - u) * 0.5 * math.min(1, sn * 4)
	elseif pet.move == "Glide" then
		roll = math.sin(t * 3 + pet.seed) * 0.04
		pitch = math.sin(t * 2.5 + pet.seed) * 0.03
		bob = math.sin(t * 2 + pet.seed) * 0.03
	else -- Walk / Climb on the ground
		pet.phase += dt * (3 + 10 * sn)
		bob = math.abs(math.sin(pet.phase)) * 0.32 * sn + math.sin(t * 2 + pet.seed) * 0.04
		roll = math.sin(pet.phase) * 0.13 * sn
		pitch = -0.08 * sn
	end
	if pet.task == "pick" then -- nibble
		pitch += math.sin(t * 14) * 0.12
	end
	if pet.happy > 0 then -- happy hop after dropping a fruit
		pet.happy = math.max(0, pet.happy - dt * 2.2)
		local u = 1 - pet.happy
		bob += 4 * u * (1 - u) * 1.4
	end

	return CFrame.new(pet.pos + Vector3.new(0, bob, 0)) * CFrame.Angles(0, pet.yaw, 0) * CFrame.Angles(pitch, 0, roll),
		flap
end

return PetMovement
