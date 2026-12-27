--!strict
-- The talk menu.

local BrainState = require(script.Parent.BrainState)
local Faces = require(script.Parent.Faces)
local NameTags = require(script.Parent.NameTags)
local Behaviours = require(script.Parent.Behaviours)

local Talk = {}

-- TALK (Stage 3): the "Talk to Dan" menu (client Weapons) sends (dummy, command)
local function follow(d: Model, p: Player, secs: number)
	local s = BrainState.st[d]
	local f = { p = p, untilT = os.clock() + secs }
	s.follow = f
	d:SetAttribute("BrainBusy", true)
	task.spawn(function()
		while s.follow == f and d.Parent and os.clock() < f.untilT and p.Parent do
			if BrainState.down(d) or s.fight then
				break
			end
			local pr = p.Character and BrainState.rootOf(p.Character)
			local dr = BrainState.rootOf(d)
			local hum = d:FindFirstChildOfClass("Humanoid")
			if not (pr and dr and hum) or (pr.Position - dr.Position).Magnitude > 120 then
				break
			end
			local flat = Vector3.new(pr.Position.X - dr.Position.X, 0, pr.Position.Z - dr.Position.Z)
			if flat.Magnitude > 5 then
				Behaviours.walkSpeed(d, 15)
				hum:MoveTo(pr.Position - flat.Unit * 4)
			else
				hum:MoveTo(dr.Position)
			end
			task.wait(0.35)
		end
		if s.follow == f then
			s.follow = nil
			if not s.fight then
				d:SetAttribute("BrainBusy", nil)
				Behaviours.walkSpeed(d)
			end
		end
	end)
end

local function stay(d: Model, secs: number)
	local s = BrainState.st[d]
	local hum = d:FindFirstChildOfClass("Humanoid")
	local dr = BrainState.rootOf(d)
	s.follow = nil
	if hum and dr then
		hum:MoveTo(dr.Position)
	end
	d:SetAttribute("BrainBusy", true)
	local stamp = os.clock()
	s.stayStamp = stamp
	task.delay(secs, function()
		if s.stayStamp == stamp and not s.fight and not s.follow then
			d:SetAttribute("BrainBusy", nil)
		end
	end)
end

Talk.lastTalk = {} -- [Player] = os.clock()
function Talk.Talk(player: Player, d: any, cmd: any)
	if typeof(d) ~= "Instance" or not BrainState.st[d] or typeof(cmd) ~= "string" then
		return
	end
	local s = BrainState.st[d]
	local pr = player.Character and BrainState.rootOf(player.Character)
	local dr = BrainState.rootOf(d)
	if
		not (pr and dr)
		or (pr.Position - dr.Position).Magnitude > 16
		or os.clock() - (Talk.lastTalk[player] or 0) < 0.6
	then
		return
	end
	Talk.lastTalk[player] = os.clock()
	if d:GetAttribute("Dead") then
		return
	end
	if d:GetAttribute("Ragdolled") then
		BrainState.say(d, "Can't talk... lying down... 😵", true)
		return
	end
	local tr = BrainState.trustOf(d, player)
	local angry = tr <= -2 or (s.lastHitBy == player and os.clock() - (s.lastHitAt or 0) < 15)
	local limb, hv = BrainState.R.Hurt(d)
	local function face(m: string, secs: number)
		NameTags.mood(d, m, secs)
	end
	if not s.fight then
		dr.CFrame = CFrame.lookAt(dr.Position, Vector3.new(pr.Position.X, dr.Position.Y, pr.Position.Z))
	end
	if cmd == "Hello" then
		BrainState.addTrust(d, player, 1)
		if angry then
			BrainState.say(d, "Oh, NOW you say hello? 😒", true)
		else
			BrainState.say(d, string.format("Hi %s! 👋", player.DisplayName), true)
			Behaviours.anim(d, "Wave")
			face("Happy", 2.5)
		end
	elseif cmd == "HowAreYou" then
		if limb and hv > 0.3 then
			BrainState.say(d, "My " .. (BrainState.LIMB_NAME[limb] or "body") .. " hurts... 🤕", true)
			face("Hurt", 2)
		else
			BrainState.say(d, BrainState.LINES.HowAreYou[s.kind] or "Good! 😊", true)
		end
	elseif cmd == "Name" then
		BrainState.say(d, "I'm " .. s.name .. "! " .. (BrainState.LINES.Intro[s.kind] or ""), true)
	elseif cmd == "WhatHappened" then
		if s.lastHitBy == player and os.clock() - (s.lastHitAt or 0) < 60 then
			BrainState.say(d, "YOU hit me, that's what happened! 😠", true)
			face("Angry", 2)
		elseif s.lastHitAt and os.clock() - s.lastHitAt < 60 then
			BrainState.say(d, "Someone knocked me around 😵", true)
		else
			BrainState.say(d, "Nothing! A quiet day 😊", true)
		end
	elseif cmd == "Compliment" then
		BrainState.addTrust(d, player, 2)
		BrainState.say(d, angry and "...Fine. Thanks. 😒" or "Aww, thank you! 😊", true)
		face("Happy", 2.5)
	elseif cmd == "Follow" then
		if angry then
			BrainState.say(d, "Why would I follow YOU? 😒", true)
		else
			BrainState.say(d, "Okay, lead the way! 🚶", true)
			follow(d, player, 40)
		end
	elseif cmd == "Stay" then
		BrainState.say(d, angry and "I wasn't going anywhere 😒" or "I'll wait right here 🧍", true)
		stay(d, 40)
	elseif cmd == "Sit" then
		local hum = d:FindFirstChildOfClass("Humanoid")
		if hum then
			stay(d, 10)
			hum.Sit = true
		end
		BrainState.say(d, "Ahh, a little break 😌", true)
	elseif cmd == "Dance" then
		if angry then
			BrainState.say(d, "Not in the mood 😒", true)
		else
			BrainState.say(d, "Woo! 💃", true)
			face("Happy", 4)
			stay(d, 4)
			task.spawn(function()
				for _ = 1, 2 do
					Behaviours.anim(d, "Cheer")
					task.wait(1.9)
				end
			end)
		end
	elseif cmd == "Help" then
		local hurtOne = nil
		for o in BrainState.st do
			if o.Parent and o:GetAttribute("Ragdolled") then
				hurtOne = o
				break
			end
		end
		if s.kind ~= "Medic" then
			BrainState.say(d, "I'm not a doctor! Ask a 🩺 Medic", true)
		elseif not hurtOne then
			BrainState.say(d, "Nobody is hurt right now 😊", true)
		else
			BrainState.say(d, "On my way! 🩺", true)
			Behaviours.sendMedic(hurtOne)
		end
	end
end

-- BullyService draws its boss with the same cartoon face
Talk.MakeFace = Faces.makeFace
Talk.DrawFace = Faces.drawFace

return Talk
