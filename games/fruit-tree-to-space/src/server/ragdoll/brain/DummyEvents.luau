--!strict
-- How a dummy reacts to being hit, falling and getting up.

local BrainState = require(script.Parent.BrainState)
local Faces = require(script.Parent.Faces)
local NameTags = require(script.Parent.NameTags)
local Behaviours = require(script.Parent.Behaviours)

local DummyEvents = {}

-- events from RagdollService
local spawnCount = 0
function DummyEvents.onSpawn(d: Model, i: number?)
	spawnCount += 1
	local idx = i or spawnCount
	-- a fresh shuffle of names each reset, so the same names come back in a new mix
	local name = BrainState.NAMES[((idx - 1 + (BrainState.nameShift or 0)) % #BrainState.NAMES) + 1]
	local kind = BrainState.KINDS[((idx - 1) % #BrainState.KINDS) + 1]
	BrainState.st[d] = { name = name, kind = kind, lastSay = 0 }
	d:SetAttribute("DummyName", name)
	d:SetAttribute("Personality", kind)
	-- friends: 1+2, 3+4, ...
	local list = BrainState.R.Dummies()
	if idx % 2 == 0 and list[idx - 1] and BrainState.st[list[idx - 1]] then
		BrainState.st[d].friend = list[idx - 1]
		BrainState.st[list[idx - 1]].friend = d
	end
	NameTags.makeTag(d)
	Faces.makeFace(d)
	Faces.drawFace(d, "Neutral")
end

function DummyEvents.onHit(d: Model, player: Player?, info: any)
	local s = BrainState.st[d]
	if not (s and player) or d:GetAttribute("Dead") then
		return
	end
	info = info or {}
	local pr = player.Character and BrainState.rootOf(player.Character)
	BrainState.addTrust(d, player, -2)
	s.lastHitBy, s.lastHitAt = player, os.clock()
	s.follow = nil
	if not info.down then
		NameTags.mood(d, "Hurt", 1.4)
	end
	if not info.down and not info.strong then
		-- where it hurts, or its personality
		if math.random() < 0.5 and info.limb and BrainState.LINES.Hit[info.limb] then
			BrainState.say(d, BrainState.pick(BrainState.LINES.Hit[info.limb]))
		else
			BrainState.say(d, BrainState.pick(BrainState.LINES[s.kind] or BrainState.LINES.Hit.Torso))
		end
		if s.kind == "Fighter" then
			Behaviours.startFight(d, player)
		elseif s.kind == "Coward" and pr then
			Behaviours.flee(d, pr.Position)
		end
	end
	-- its friend steps in
	local f = s.friend
	local fs = f and BrainState.st[f]
	local fr = f and BrainState.rootOf(f)
	local dr = BrainState.rootOf(d)
	if
		f
		and fs
		and fr
		and dr
		and f.Parent
		and not BrainState.down(f)
		and (fr.Position - dr.Position).Magnitude < 40
	then
		task.delay(0.5, function()
			BrainState.say(f, string.format(BrainState.pick(BrainState.LINES.Friend), s.name))
			if fs.kind == "Fighter" then
				Behaviours.startFight(f, player)
			elseif fs.kind == "Coward" and pr then
				Behaviours.flee(f, pr.Position)
			end
		end)
	end
end

function DummyEvents.onDown(d: Model)
	local s = BrainState.st[d]
	if not s then
		return
	end
	s.fight = nil
	s.healedBy = nil
	d:SetAttribute("BrainBusy", nil)
	Behaviours.walkSpeed(d)
	task.delay(0.4, function()
		if d:GetAttribute("Ragdolled") and not s.heldBy and not d:GetAttribute("Dead") then
			BrainState.say(d, BrainState.pick(BrainState.LINES.Down))
		end
	end)
	-- jokers laugh
	for _, o in Behaviours.others(d, 40) do
		if BrainState.st[o].kind == "Joker" and not BrainState.down(o) and math.random() < 0.7 then
			task.delay(0.6 + math.random() * 0.5, function()
				BrainState.say(o, BrainState.pick(BrainState.LINES.Laugh))
				NameTags.mood(o, "Happy", 2.5)
				Behaviours.anim(o, "Cheer")
			end)
			break
		end
	end
	Behaviours.sendMedic(d)
end

function DummyEvents.onUp(d: Model)
	local s = BrainState.st[d]
	if not s then
		return
	end
	if s.healedBy then
		s.healedBy = nil
		BrainState.say(d, BrainState.pick(BrainState.LINES.Thanks), true)
		NameTags.mood(d, "Happy", 2.5)
	elseif math.random() < 0.6 then
		BrainState.say(d, BrainState.pick(BrainState.LINES.Up))
	end
	-- a wrecked leg: it crawls away for a while before it can stand
	local legs = math.max(BrainState.R.HurtOf(d, "LLeg"), BrainState.R.HurtOf(d, "RLeg"))
	if legs >= 0.85 then
		s.crawlUntil = os.clock() + 7
		d:SetAttribute("Gait", "Crawl")
		Behaviours.walkSpeed(d)
		local hum = d:FindFirstChildOfClass("Humanoid")
		local dr = BrainState.rootOf(d)
		if hum and dr then
			hum:MoveTo(dr.Position + dr.CFrame.LookVector * 8)
		end
		BrainState.say(d, "My leg... I can't walk! 😭", true)
	end
end

return DummyEvents
