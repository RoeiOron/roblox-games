--!strict
-- What a dummy does: fight, run away or help.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local RC = Config.Ragdoll

local BrainState = require(script.Parent.BrainState)

local Behaviours = {}

-- behaviours
function Behaviours.walkSpeed(d: Model, v: number?)
	local hum = d:FindFirstChildOfClass("Humanoid")
	if hum then
		local gait = d:GetAttribute("Gait")
		local k = gait == "Crawl" and 0.3 or gait == "Hop" and 0.5 or gait == "Limp" and 0.55 or 1 -- (a hurt leg slows everything)
		hum.WalkSpeed = (v or RC.Dummies.WalkSpeed) * k
	end
end

-- (Stage 4: damage by body part) a bruised leg limps, a wrecked one crawls after getting up, a
-- wrecked arm hangs (clients pull that hand down with IK, attribute "ArmHang" = "L" / "R" / "LR")
function Behaviours.bodyCheck(d: Model)
	local s = BrainState.st[d]
	if not s or BrainState.down(d) then
		return
	end
	local legs = math.max(BrainState.R.HurtOf(d, "LLeg"), BrainState.R.HurtOf(d, "RLeg"))
	local gone = (d:GetAttribute("Chopped_LLeg") and 1 or 0) + (d:GetAttribute("Chopped_RLeg") and 1 or 0)
	local gait = nil
	if gone >= 2 then
		gait = "Crawl" -- no legs: it can only crawl (until the reset)
	elseif gone == 1 then
		gait = "Hop" -- one leg: it hops
	elseif s.crawlUntil and os.clock() < s.crawlUntil then
		gait = "Crawl"
	elseif legs >= 0.5 then
		gait = "Limp"
	end
	if d:GetAttribute("Gait") ~= gait then
		d:SetAttribute("Gait", gait)
		if not (s.fight or (s.fleeUntil and os.clock() < s.fleeUntil) or s.healing) then
			Behaviours.walkSpeed(d)
		end
	end
	local arms = (BrainState.R.HurtOf(d, "LArm") >= 0.75 and "L" or "")
		.. (BrainState.R.HurtOf(d, "RArm") >= 0.75 and "R" or "")
	if (d:GetAttribute("ArmHang") or "") ~= arms then
		d:SetAttribute("ArmHang", arms ~= "" and arms or nil)
	end
end

function Behaviours.anim(d: Model, key: string)
	if BrainState.R.DummyAnim then
		BrainState.R.DummyAnim(d, key)
	end
end

-- chase the player who hit it and punch back (the 3rd punch knocks them over)
function Behaviours.startFight(d: Model, target: Player)
	local s = BrainState.st[d]
	if not s or s.fight or BrainState.down(d) then
		return
	end
	local fight = { target = target, untilT = os.clock() + 9, hits = 0, nextPunch = 0 }
	s.fight = fight
	d:SetAttribute("BrainBusy", true)
	Behaviours.walkSpeed(d, 13)
	BrainState.logEvent(target, "Dummy_FoughtBack")
	task.spawn(function()
		local won = false
		while s.fight == fight and d.Parent and os.clock() < fight.untilT do
			if BrainState.down(d) then
				break
			end
			local char = target.Character
			local tr = char and BrainState.rootOf(char)
			local dr = BrainState.rootOf(d)
			local hum = d:FindFirstChildOfClass("Humanoid")
			if not (tr and dr and hum) or target:GetAttribute("ClimbingNow") == true then
				break
			end
			local flat = Vector3.new(tr.Position.X - dr.Position.X, 0, tr.Position.Z - dr.Position.Z)
			if flat.Magnitude > 45 or math.abs(tr.Position.Y - dr.Position.Y) > 12 then
				break
			end
			if char:GetAttribute("Ragdolled") then
				won = fight.hits >= 3
				break
			end
			if flat.Magnitude <= 3.8 then
				hum:MoveTo(dr.Position)
				if os.clock() >= fight.nextPunch then
					fight.nextPunch = os.clock() + 0.9
					fight.hits += 1
					BrainState.R.DummyPunch(d, target, fight.hits >= 3)
				end
			else
				hum:MoveTo(tr.Position - flat.Unit * 2.5)
			end
			task.wait(0.2)
		end
		if s.fight == fight then
			s.fight = nil
			d:SetAttribute("BrainBusy", nil)
			Behaviours.walkSpeed(d)
			if d.Parent and not BrainState.down(d) then
				local hum = d:FindFirstChildOfClass("Humanoid")
				local dr = BrainState.rootOf(d)
				if hum and dr then
					hum:MoveTo(dr.Position)
				end
				BrainState.say(
					d,
					won and BrainState.pick(BrainState.LINES.Win) or BrainState.pick(BrainState.LINES.GiveUp),
					true
				)
			end
		end
	end)
end

-- run away from the attacker
function Behaviours.flee(d: Model, from: Vector3)
	local s = BrainState.st[d]
	local dr = BrainState.rootOf(d)
	local hum = d:FindFirstChildOfClass("Humanoid")
	if not (s and dr and hum) or BrainState.down(d) then
		return
	end
	local away = Vector3.new(dr.Position.X - from.X, 0, dr.Position.Z - from.Z)
	away = away.Magnitude > 0.1 and away.Unit or dr.CFrame.LookVector
	s.fleeUntil = os.clock() + 3.6
	d:SetAttribute("BrainBusy", true)
	Behaviours.anim(d, "Scared") -- covers its face, then runs
	hum:MoveTo(dr.Position)
	task.delay(0.6, function()
		if d.Parent and not BrainState.down(d) then
			Behaviours.walkSpeed(d, 19)
			hum:MoveTo(dr.Position + away * 30)
		end
	end)
	task.delay(3.6, function()
		if s.fleeUntil and os.clock() >= s.fleeUntil - 0.05 and not s.fight then
			d:SetAttribute("BrainBusy", nil)
			Behaviours.walkSpeed(d)
		end
	end)
end

-- the nearest free Medic walks to a downed dummy and helps it up early
function Behaviours.sendMedic(target: Model)
	local tr = BrainState.rootOf(target)
	if not tr then
		return
	end
	local best, bestD = nil, 75
	for d, s in BrainState.st do
		if
			d ~= target
			and d.Parent
			and s.kind == "Medic"
			and not s.fight
			and not s.healing
			and not BrainState.down(d)
		then
			local r = BrainState.rootOf(d)
			local dist = r and (r.Position - tr.Position).Magnitude or math.huge
			if dist < bestD then
				best, bestD = d, dist
			end
		end
	end
	if not best then
		return
	end
	local medic = best :: Model
	local ms = BrainState.st[medic]
	ms.healing = target
	medic:SetAttribute("BrainBusy", true)
	Behaviours.walkSpeed(medic, 14)
	task.spawn(function()
		task.wait(1.2)
		local t0 = os.clock()
		local arrived = false
		while
			os.clock() - t0 < 9
			and medic.Parent
			and target.Parent
			and target:GetAttribute("Ragdolled")
			and not target:GetAttribute("Dead")
			and not BrainState.down(medic)
		do
			local mr, tp =
				BrainState.rootOf(medic),
				(target:FindFirstChild("UpperTorso") or BrainState.rootOf(target)) :: BasePart?
			local hum = medic:FindFirstChildOfClass("Humanoid")
			if not (mr and tp and hum) then
				break
			end
			local flat = Vector3.new(tp.Position.X - mr.Position.X, 0, tp.Position.Z - mr.Position.Z)
			if flat.Magnitude <= 4.5 then
				hum:MoveTo(mr.Position)
				arrived = true
				break
			end
			hum:MoveTo(tp.Position - flat.Unit * 3)
			task.wait(0.25)
		end
		if arrived and target:GetAttribute("Ragdolled") then
			BrainState.say(
				medic,
				string.format(
					BrainState.pick(BrainState.LINES.Medicing),
					BrainState.st[target] and BrainState.st[target].name or "friend"
				),
				true
			)
			local mr, tp =
				BrainState.rootOf(medic),
				(target:FindFirstChild("UpperTorso") or BrainState.rootOf(target)) :: BasePart?
			if mr and tp then -- kneel and do CPR on it
				mr.CFrame = CFrame.lookAt(mr.Position, Vector3.new(tp.Position.X, mr.Position.Y, tp.Position.Z))
			end
			Behaviours.anim(medic, "CPR")
			task.wait(2.4)
			if target.Parent and target:GetAttribute("Ragdolled") then
				if BrainState.st[target] then
					BrainState.st[target].healedBy = medic
				end
				BrainState.R.GetUp(target)
			end
		end
		ms.healing = nil
		if not ms.fight then
			medic:SetAttribute("BrainBusy", nil)
			Behaviours.walkSpeed(medic)
		end
	end)
end

function Behaviours.others(d: Model, within: number): { Model }
	local list = {}
	local r = BrainState.rootOf(d)
	if not r then
		return list
	end
	for o in BrainState.st do
		local ro = o ~= d and o.Parent and BrainState.rootOf(o)
		if ro and (ro.Position - r.Position).Magnitude <= within then
			table.insert(list, o)
		end
	end
	return list
end

return Behaviours
