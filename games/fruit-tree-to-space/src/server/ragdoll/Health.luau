--!strict
-- A dummy's health and where it hurts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local RC = Config.Ragdoll

local RagdollState = require(script.Parent.RagdollState)

local Health: any = {}

-- bruises: every hit on a dummy adds to that limb; it goes gray -> red -> purple, holds Bruise.Hold s,
-- then fades back. The "Hurt" fx tells the clients which limb to hold (Toys does the
-- hand-to-the-hurt-spot IK).
-- the dummy brain (DummyBrain) listens here: (kind, dummy, player?, info?)
-- kinds: Spawn, Hit, Down, Up, Grabbed, Released
function Health.emit(kind: string, dummy: Model, player: Player?, info: any?)
	-- the bully boss (BullyService) has its own brain
	local f = dummy:GetAttribute("Boss") and RagdollState.api.OnBoss or RagdollState.api.OnDummy
	if f then
		task.spawn(f, kind, dummy, player, info)
	end
end

-- dummy health
Health.HP = RC.Health
local hp = setmetatable({}, { __mode = "k" }) -- [dummy] = health left

function Health.damage(model: Model, amount: number?, player: Player?)
	if not (Health.HP and amount and model:GetAttribute("IsDummy")) or model:GetAttribute("Dead") then
		return
	end
	local v = (hp[model] or model:GetAttribute("MaxHealth") or Health.HP.Max) - amount
	hp[model] = v
	model:SetAttribute("Health", math.max(0, math.floor(v)))
	if v <= 0 then
		if model:GetAttribute("Boss") then
			-- the bully boss isn't killed: it's KO'd (BullyService flies it off + poofs it)
			if not model:GetAttribute("KO") then
				model:SetAttribute("KO", true)
				Health.emit("BossKO", model, player)
			end
			return
		end
		Health.die(model, player)
	end
end
Health.Damage = Health.damage

Health.BR = RC.Bruise
Health.LIMB = {
	Head = "Head",
	UpperTorso = "Torso",
	LowerTorso = "Torso",
	LeftUpperArm = "LArm",
	LeftLowerArm = "LArm",
	LeftHand = "LArm",
	RightUpperArm = "RArm",
	RightLowerArm = "RArm",
	RightHand = "RArm",
	LeftUpperLeg = "LLeg",
	LeftLowerLeg = "LLeg",
	LeftFoot = "LLeg",
	RightUpperLeg = "RLeg",
	RightLowerLeg = "RLeg",
	RightFoot = "RLeg",
}
Health.hurt = {} -- [dummy] = { [limb] = { v = 0..1, t = os.clock() of the last hit } }
local tinted = setmetatable({}, { __mode = "k" }) -- [part] = the value it was last painted at
function Health.hurtNow(h, now: number): number
	return math.max(0, h.v - math.max(0, now - h.t - Health.BR.Hold) / Health.BR.Fade)
end
function Health.bruise(model: Model, part: BasePart?, amount: number)
	local limb = part and Health.LIMB[part.Name]
	if not (Health.BR and limb and model:GetAttribute("IsDummy")) then
		return
	end
	local now = os.clock()
	local m = Health.hurt[model] or {}
	Health.hurt[model] = m
	local h = m[limb]
	m[limb] = { v = math.min(1, (h and Health.hurtNow(h, now) or 0) + amount), t = now }
end
-- the limb that hurts most right now (for the "hold it" after getting up)

function Health.Hurt(model: Model): (string?, number)
	local m = Health.hurt[model]
	local best, bestV = nil, 0
	local now = os.clock()
	for limb, h in m or {} do
		local v = Health.hurtNow(h, now)
		if v > bestV then
			best, bestV = limb, v
		end
	end
	return best, bestV
end
function Health.worstLimb(model: Model): string?
	local m = Health.hurt[model]
	local best, bestV = nil, 0.3
	local now = os.clock()
	for limb, h in m or {} do
		local v = Health.hurtNow(h, now)
		if v > bestV then
			best, bestV = limb, v
		end
	end
	return best
end
local function bruiseColor(v: number, base: Color3?): Color3
	if v <= 0.5 then
		return (base or RC.Dummies.Color):Lerp(Health.BR.Red, v / 0.5)
	end
	return Health.BR.Red:Lerp(Health.BR.Purple, (v - 0.5) / 0.5)
end
function Health.paintBruises()
	local now = os.clock()
	for model, m in Health.hurt do
		if not model.Parent then
			Health.hurt[model] = nil
			continue
		end
		local vals = {}
		for limb, h in m do
			vals[limb] = Health.hurtNow(h, now)
		end
		for _, part in model:GetChildren() do
			local limb = part:IsA("BasePart") and Health.LIMB[part.Name]
			local v = limb and vals[limb]
			if v then
				local q = math.floor(v * 20 + 0.5) / 20 -- 5% steps: no repaint every tick
				if tinted[part] ~= q then
					tinted[part] = q
					local bp = part :: BasePart
					local base = bp:GetAttribute("BaseColor") or model:GetAttribute("BaseColor")
					bp.Color = bruiseColor(q, typeof(base) == "Color3" and base or nil)
				end
			end
		end
		for limb, v in vals do
			if v <= 0 then
				m[limb] = nil
			end
		end
		if next(m) == nil then
			Health.hurt[model] = nil
		end
	end
end

return Health
