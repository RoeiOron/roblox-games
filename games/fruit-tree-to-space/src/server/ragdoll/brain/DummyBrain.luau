--!strict
-- Gives the dummies a personality. Starts the other files in this folder.

local Players = game:GetService("Players")

local BrainState = require(script.Parent.BrainState)
local NameTags = require(script.Parent.NameTags)
local Behaviours = require(script.Parent.Behaviours)
local DummyEvents = require(script.Parent.DummyEvents)
local Talk = require(script.Parent.Talk)

require(script.Parent.Faces)

local Brain = {}

function Brain.OnDummy(kind: string, d: Model, player: Player?, info: any)
	if kind == "Chopped" then
		local s = BrainState.st[d]
		local limb = info and info.limb or ""
		if s and limb ~= "Head" and not d:GetAttribute("Dead") then
			local list = BrainState.LINES.Chopped
			BrainState.say(d, (limb == "LLeg" or limb == "RLeg") and list[3] or list[math.random(1, 2)], true)
			NameTags.mood(d, "Scared", 3)
			if limb == "LLeg" or limb == "RLeg" then
				task.delay(2.5, function()
					if d.Parent and not d:GetAttribute("Dead") then
						local both = d:GetAttribute("Chopped_LLeg") and d:GetAttribute("Chopped_RLeg")
						BrainState.say(
							d,
							BrainState.pick(both and BrainState.LINES.NoLegs or BrainState.LINES.NoLeg),
							true
						)
					end
				end)
			end
		end
		return
	elseif kind == "Dead" then
		-- the others see it: cowards run, fighters go for the killer, the rest are shocked
		local s = BrainState.st[d]
		if s then
			s.fight, s.follow, s.healedBy = nil, nil, nil
			d:SetAttribute("BrainBusy", nil)
		end
		local name = s and s.name or "him"
		local dr = BrainState.rootOf(d)
		local n = 0
		for _, o in Behaviours.others(d, 45) do
			local os2 = BrainState.st[o]
			if os2 and not BrainState.down(o) and n < 3 then
				n += 1
				local lines = BrainState.LINES.DeadReact[os2.kind] or BrainState.LINES.DeadReact.Pacifist
				local line = BrainState.pick(lines)
				task.delay(0.4 + n * 0.5, function()
					if o.Parent and not BrainState.down(o) then
						BrainState.say(o, line:find("%%s") and string.format(line, name) or line, true)
						if os2.kind == "Fighter" and player then
							Behaviours.startFight(o, player)
						elseif os2.kind == "Coward" and dr then
							Behaviours.flee(o, dr.Position)
						else
							NameTags.mood(o, "Scared", 3)
						end
					end
				end)
			end
		end
		return
	end
	if kind == "Spawn" then
		DummyEvents.onSpawn(d, info)
	elseif kind == "Hit" then
		DummyEvents.onHit(d, player, info)
	elseif kind == "Down" then
		DummyEvents.onDown(d)
	elseif kind == "Up" then
		DummyEvents.onUp(d)
	elseif kind == "Grabbed" then
		local s = BrainState.st[d]
		if s then
			s.heldBy = player
			s.fight = nil
		end
		BrainState.say(d, BrainState.pick(BrainState.LINES.Grabbed), true)
	elseif kind == "Released" then
		local s = BrainState.st[d]
		if s then
			s.heldBy = nil
		end
		if info and info.throw then
			BrainState.say(d, BrainState.pick(BrainState.LINES.Thrown), true)
		end
	end
end

function Brain.Start(ragdollService, remotes: Folder?)
	BrainState.R = ragdollService
	BrainState.R.OnDummy = Brain.OnDummy
	if remotes then
		local talk = Instance.new("RemoteEvent")
		talk.Name = "DummyTalk"
		talk.Parent = remotes
		talk.OnServerEvent:Connect(Talk.Talk)
	end
	-- (dummies that spawned before we listened)
	task.defer(function()
		for i, d in BrainState.R.Dummies() do
			if not BrainState.st[d] then
				DummyEvents.onSpawn(d, i)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		BrainState.greeted[p] = nil
		BrainState.lastGreet[p] = nil
		Talk.lastTalk[p] = nil
		for _, t in BrainState.trust do
			t[p] = nil
		end
	end)
	-- status tags, greetings, idle chatter, cleanup
	task.spawn(function()
		local nextIdle = os.clock() + 10
		while true do
			task.wait(0.5)
			for d in BrainState.st do
				if not d.Parent then
					BrainState.st[d] = nil
					BrainState.trust[d] = nil
				else
					NameTags.setStatus(d)
					Behaviours.bodyCheck(d)
				end
			end
			-- say hi when you walk up to one (once per dummy per 2 min, one greeting per 4 s)
			for _, p in Players:GetPlayers() do
				local pr = p.Character and BrainState.rootOf(p.Character)
				if pr and os.clock() - (BrainState.lastGreet[p] or 0) > 4 then
					local g = BrainState.greeted[p] or {}
					BrainState.greeted[p] = g
					for d, s in BrainState.st do
						local dr = BrainState.rootOf(d)
						if
							dr
							and not BrainState.down(d)
							and not s.fight
							and (dr.Position - pr.Position).Magnitude < 13
							and os.clock() - (g[d] or -1e9) > 120
						then
							g[d] = os.clock()
							BrainState.lastGreet[p] = os.clock()
							local line = BrainState.pick(BrainState.LINES.Greet)
							BrainState.say(d, line:find("%%s") and string.format(line, p.DisplayName) or line)
							-- it stops, turns to you and waves
							if not s.healing and not (s.fleeUntil and os.clock() < s.fleeUntil) then
								local hum = d:FindFirstChildOfClass("Humanoid")
								if hum then
									hum:MoveTo(dr.Position)
								end
								d:SetAttribute("NextMove", os.clock() + 3)
								dr.CFrame =
									CFrame.lookAt(dr.Position, Vector3.new(pr.Position.X, dr.Position.Y, pr.Position.Z))
								Behaviours.anim(d, "Wave")
								NameTags.mood(d, "Happy", 2.5)
							end
							break
						end
					end
				end
			end
			-- idle chatter near players
			if os.clock() >= nextIdle then
				nextIdle = os.clock() + 12 + math.random() * 10
				local pool = {}
				for d, s in BrainState.st do
					local dr = BrainState.rootOf(d)
					if dr and not BrainState.down(d) and not s.fight and os.clock() - (s.lastSay or 0) > 8 then
						for _, p in Players:GetPlayers() do
							local pr = p.Character and BrainState.rootOf(p.Character)
							if pr and (pr.Position - dr.Position).Magnitude < 45 then
								table.insert(pool, d)
								break
							end
						end
					end
				end
				if #pool > 0 then
					BrainState.say(pool[math.random(1, #pool)], BrainState.pick(BrainState.LINES.Idle))
				end
			end
		end
	end)
end

Brain.nameShift = BrainState.nameShift
Brain.Talk = Talk.Talk
Brain.MakeFace = Talk.MakeFace
Brain.DrawFace = Talk.DrawFace

return Brain
