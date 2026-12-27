--!strict
-- What a thief does each moment: walk, climb, pick, run or punch.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local FruitService = require(script.Parent.Parent.fruit.FruitService)
local B = Config.Bully

local ThiefState = require(script.Parent.ThiefState)
type Trunk = { c: Vector3, r: number, base: number }
type Climb = { trunk: Trunk, a: number, y: number, R: number, bottom: number }
type Bully = ThiefState.Bully

local ThiefLook = require(script.Parent.ThiefLook)
local ThiefClimbing = require(script.Parent.ThiefClimbing)
local ThiefEnd = require(script.Parent.ThiefEnd)

local ThiefBehaviour = {}

-- what they do (every TICK)
-- punch whoever is close (climbers too: they fall off)
local function tryPunch(b: Bully, now: number)
	local mr = ThiefState.rootOf(b.model)
	if not mr or now - b.lastPunch < B.PunchEvery or (b.mode == "Tutorial" and not b.shoved) then
		return
	end
	local best, bd = nil, 7
	for _, p in Players:GetPlayers() do
		local r = ThiefState.rootOf(p.Character)
		local hum = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if r and hum and hum.Health > 0 and not p.Character:GetAttribute("Ragdolled") then
			local d = (r.Position - mr.Position).Magnitude
			if d < bd and math.abs(r.Position.Y - mr.Position.Y) < 4 + 2 * b.scale then
				best, bd = p, d
			end
		end
	end
	if not best then
		return
	end
	if b.mode ~= "Troll" and b.mode ~= "Tutorial" and best ~= b.target and math.random() < 0.5 then
		return -- (raids: mostly the owner)
	end
	b.lastPunch = now
	b.punches += 1
	local strong = b.punches % 2 == 0
	if ThiefState.R.DummyPunch(b.model, best, strong) and strong and math.random() < 0.5 then
		task.delay(1, function()
			if not b.done then
				ThiefState.say(
					b,
					ThiefState.pick(b.mode == "Troll" and ThiefState.L("TrollTaunt") or ThiefState.L("Taunt"))
				)
			end
		end)
	end
end

function ThiefBehaviour.fruitsOn(plot: Model): { BasePart }
	local list = {}
	local f = plot:FindFirstChild("TreeFruit")
	for _, fruit in f and f:GetChildren() or {} do
		if fruit:IsA("BasePart") and fruit:FindFirstChild("PickupPrompt") and not fruit:GetAttribute("ThiefTarget") then
			table.insert(list, fruit)
		end
	end
	return list
end
local function nextFruit(b: Bully, plot: Model, trunk: Trunk): BasePart?
	local mr = ThiefState.rootOf(b.model)
	if not mr then
		return nil
	end
	local myA = b.climb and b.climb.a or math.atan2(mr.Position.Z - trunk.c.Z, mr.Position.X - trunk.c.X)
	local myY = mr.Position.Y
	local best, bs = nil, math.huge
	for _, fruit in ThiefBehaviour.fruitsOn(plot) do
		local a = fruit:GetAttribute("Angle") or math.atan2(fruit.Position.Z - trunk.c.Z, fruit.Position.X - trunk.c.X)
		local da = math.abs(((a - myA + math.pi) % (math.pi * 2)) - math.pi)
		local s = math.abs(fruit.Position.Y - myY) + da * trunk.r * 1.5
		if s < bs then
			best, bs = fruit, s
		end
	end
	return best
end

-- the trunk a player is climbing (or standing high on), if any
local function trunkUnder(player: Player): Trunk?
	local r = ThiefState.rootOf(player.Character)
	local plots = workspace:FindFirstChild("SkyTreePlots")
	if not (r and plots) then
		return nil
	end
	for _, plot in plots:GetChildren() do
		local t = ThiefState.trunkOf(plot)
		if t and ThiefState.flat(r.Position - t.c).Magnitude < t.r + 8 then
			return t
		end
	end
	return nil
end

local function walkToTrunk(b: Bully, trunk: Trunk, now: number): boolean
	local m = b.model
	local hum = m:FindFirstChildOfClass("Humanoid")
	local mr = ThiefState.rootOf(m)
	if not (hum and mr) then
		return false
	end
	local f = ThiefState.flat(mr.Position - trunk.c)
	local want = trunk.r + 1.3 * b.scale
	if f.Magnitude <= want + 2 then
		b.walkSince = nil
		ThiefClimbing.startClimb(b, trunk)
		return true
	end
	b.walkSince = b.walkSince or now
	if now - b.walkSince > 7 then -- (stuck on something: climb from here anyway)
		b.walkSince = nil
		ThiefClimbing.startClimb(b, trunk)
		return true
	end
	hum:MoveTo(Vector3.new(trunk.c.X, mr.Position.Y, trunk.c.Z) + f.Unit * want)
	return false
end

local function runAway(b: Bully, now: number)
	local m = b.model
	local hum = m:FindFirstChildOfClass("Humanoid")
	local mr = ThiefState.rootOf(m)
	b.state = "Run"
	b.runUntil = now + 5
	local trunk = ThiefState.trunkOf(b.plot)
	if hum and mr then
		local out = trunk and ThiefState.flat(mr.Position - trunk.c) or ThiefState.flat(mr.CFrame.LookVector)
		out = out.Magnitude > 0.1 and out.Unit or Vector3.new(1, 0, 0)
		hum.WalkSpeed = B.WalkSpeed * 1.4
		hum:MoveTo(mr.Position + out * 80)
	end
end

local function trollStep(b: Bully, now: number, dt: number)
	local hum = b.model:FindFirstChildOfClass("Humanoid")
	local mr = ThiefState.rootOf(b.model)
	local tr = ThiefState.rootOf(b.target.Character)
	if not (hum and mr and tr) then
		return
	end
	local high = tr.Position.Y - b.groundY > 9
	local trunk = high and trunkUnder(b.target) or nil
	if trunk then
		if not b.climb then
			walkToTrunk(b, trunk, now)
		else
			local A = math.atan2(tr.Position.Z - trunk.c.Z, tr.Position.X - trunk.c.X)
			ThiefClimbing.climbToward(b, A, tr.Position.Y - 1, dt)
		end
		return
	end
	if b.climb then
		if ThiefClimbing.climbToward(b, b.climb.a, b.climb.bottom, dt) then
			ThiefClimbing.stopClimb(b)
		end
		return
	end
	if ThiefState.flat(tr.Position - mr.Position).Magnitude > 4.5 then
		hum:MoveTo(tr.Position)
	else
		hum:MoveTo(mr.Position)
	end
end

function ThiefBehaviour.step(b: Bully, now: number, dt: number)
	local m = b.model
	local r0 = ThiefState.rootOf(m)
	-- gone (or flung off the map): tidy up so the next raid can come
	if not m.Parent or not r0 or r0.Position.Y < b.groundY - 80 then
		ThiefEnd.finish(b, "Leave")
		return
	end
	if b.done then
		return
	end
	if not b.target.Parent then
		ThiefEnd.finish(b, "Leave")
		return
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	local mr = ThiefState.rootOf(m)
	if not (hum and mr) then
		return
	end
	-- the stomp landing
	if b.state == "Drop" then
		if now - b.t0 > 0.35 and (hum.FloorMaterial ~= Enum.Material.Air or now - b.t0 > 3) then
			b.state = "Act"
			b.groundY = mr.Position.Y
			if ThiefState.fx then
				ThiefState.fx:FireAllClients(
					"Stomp",
					mr.Position - Vector3.new(0, hum.HipHeight + mr.Size.Y / 2, 0),
					4 + 2 * b.scale
				)
			end
			ThiefState.say(
				b,
				ThiefState.pick(
					b.mode == "Tutorial" and ThiefState.L("Intro")
						or (b.mode == "Raid" and ThiefState.L("Raid") or ThiefState.L("Troll"))
				),
				true
			)
			b.readyAt = now + (b.mode == "Tutorial" and 1.8 or 0.8)
		end
		return
	end
	if b.down or ThiefState.R.Ragdolled(m) or m:GetAttribute("GettingUp") or now < b.readyAt then
		return
	end
	-- out of time
	if now - b.t0 > b.life and b.state == "Act" then
		if b.mode == "Troll" or #b.stolen == 0 then
			ThiefEnd.finish(b, "Leave")
			return
		end
		b.state = "Escape"
		ThiefState.say(b, ThiefState.pick(ThiefState.L("Escape")), true)
	end
	tryPunch(b, now)
	if b.mode == "Troll" then
		trollStep(b, now, dt)
		return
	end
	-- the tutorial one shoves you over first (your first ragdoll)
	if b.mode == "Tutorial" and not b.shoved then
		local tr = ThiefState.rootOf(b.target.Character)
		if tr then
			local d = ThiefState.flat(tr.Position - mr.Position).Magnitude
			if d > 5 then
				hum:MoveTo(tr.Position)
			else
				hum:MoveTo(mr.Position)
				if ThiefState.R.DummyPunch(m, b.target, true) then
					b.shoved = true
					b.lastPunch = now
					ThiefState.say(b, ThiefState.pick(ThiefState.L("Shove")), true)
					local who = b.target
					task.delay(2.2, function()
						if not b.done then
							ThiefState.tell(who, "👊 He's stealing your fruit! Punch him until he's K.O.!")
						end
					end)
				end
			end
		end
		return
	end
	if b.state == "Run" then
		if now > (b.runUntil or 0) then
			ThiefEnd.finish(b, "Escape")
		end
		return
	end
	if b.state == "Escape" then
		ThiefClimbing.releaseFruit(b)
		if b.climb then
			if ThiefClimbing.climbToward(b, b.climb.a, b.climb.bottom, dt) then
				ThiefClimbing.stopClimb(b)
				runAway(b, now)
			end
		else
			runAway(b, now)
		end
		return
	end
	-- stealing
	local trunk = ThiefState.trunkOf(b.plot)
	if not trunk or not b.plot then
		ThiefEnd.finish(b, "Leave")
		return
	end
	if b.pickUntil then
		if now >= b.pickUntil then
			local fruit = b.fruit
			ThiefClimbing.releaseFruit(b)
			local info = fruit and fruit.Parent and FruitService.Steal(fruit)
			if info then
				table.insert(b.stolen, info)
				ThiefLook.updateTag(b)
				if ThiefState.fx then
					ThiefState.fx:FireAllClients("Poof", mr.Position + Vector3.new(0, 2 * b.scale, 0), true)
				end
				if math.random() < 0.6 then
					ThiefState.say(b, ThiefState.pick(ThiefState.L("Steal")))
				end
			end
			if #b.stolen >= b.cap then
				b.state = "Escape"
				ThiefState.say(b, ThiefState.pick(ThiefState.L("Escape")), true)
			end
		end
		return
	end
	if not (b.fruit and b.fruit.Parent and b.fruit:FindFirstChild("PickupPrompt")) then
		ThiefClimbing.releaseFruit(b)
		b.fruit = nextFruit(b, b.plot, trunk)
		if b.fruit then
			b.fruit:SetAttribute("ThiefTarget", true)
		end
	end
	if not b.fruit then
		if #b.stolen > 0 then
			b.state = "Escape"
			ThiefState.say(b, ThiefState.pick(ThiefState.L("Escape")), true)
		elseif now - b.lastTaunt > 7 then
			b.lastTaunt = now
			ThiefState.say(b, ThiefState.pick(ThiefState.L("Taunt")))
		end
		return
	end
	if not b.climb then
		walkToTrunk(b, trunk, now)
		return
	end
	local A = b.fruit:GetAttribute("Angle")
		or math.atan2(b.fruit.Position.Z - trunk.c.Z, b.fruit.Position.X - trunk.c.X)
	if ThiefClimbing.climbToward(b, A, b.fruit.Position.Y - 1.2 * b.scale, dt) then
		b.pickUntil = now + B.PickTime
	end
end

return ThiefBehaviour
