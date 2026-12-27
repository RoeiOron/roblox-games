--!strict
-- The ragdoll system as the rest of the game sees it. Checks every request from a player.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local RC = Config.Ragdoll
local A = RC.Anims

local RagdollState = require(script.Parent.RagdollState)
local Health = require(script.Parent.Health)
local PunchStats = require(script.Parent.PunchStats)
local BodyControl = require(script.Parent.BodyControl)
local FallAndGetUp = require(script.Parent.FallAndGetUp)
local Punching = require(script.Parent.Punching)
local Grabbing = require(script.Parent.Grabbing)
local FallPay = require(script.Parent.FallPay)
local Dummies = require(script.Parent.Dummies)
local PlayerHits = require(script.Parent.PlayerHits)

local Chopping = require(script.Parent.Chopping)

local RagdollService = {}

-- the loop: who gets up, height history, grabs that break
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
local function step()
	local now = os.clock()
	for model, st in RagdollState.active do
		local hum = model:FindFirstChildOfClass("Humanoid")
		local body = BodyControl.torsoOf(model)
		if not model.Parent or not hum or hum.Health <= 0 or not body then
			RagdollState.active[model] = nil
			continue
		end
		if st.grabbedBy then
			st.restAt = nil
			continue
		end
		local still = body.AssemblyLinearVelocity.Magnitude < 6
		if still then
			st.restAt = st.restAt or now
		else
			st.restAt = nil
		end
		local wait = model:GetAttribute("IsDummy") and RC.Dummies.DownSeconds or RC.Seconds
		if st.owner then
			groundParams.FilterDescendantsInstances = { model }
			local onGround = math.abs(body.AssemblyLinearVelocity.Y) < 30
				and workspace:Raycast(body.Position, Vector3.new(0, -4.5, 0), groundParams) ~= nil
			if onGround then
				st.groundAt = st.groundAt or now
			else
				st.groundAt = nil
			end
			if
				(st.groundAt and now - st.groundAt >= 0.7 and now - st.start >= (RC.PlayerDown or RC.Seconds))
				or now - st.start > RC.MaxSeconds
			then
				FallAndGetUp.getUp(model)
			end
		elseif (st.restAt and now - st.restAt >= wait) or now - st.start > RC.MaxSeconds then
			FallAndGetUp.getUp(model)
		end
	end
	for _, player in Players:GetPlayers() do
		local char = player.Character
		local body = char and BodyControl.torsoOf(char)
		if body then
			local hist = RagdollState.history[player] or {}
			RagdollState.history[player] = hist
			local last = hist[#hist]
			if not last or now - last[1] > 0.2 then
				table.insert(hist, { now, body.Position.Y })
				while #hist > 0 and now - hist[1][1] > 14 do
					table.remove(hist, 1)
				end
			end
		end
		local g = RagdollState.grabs[player]
		if g then
			local root = char and BodyControl.rootOf(char)
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if
				not root
				or not hum
				or hum.Health <= 0
				or not g.dummy.Parent
				or BodyControl.isRagdolled(char)
				or (root.Position - g.part.Position).Magnitude > RC.Hand.MaxDistance + 30
			then
				FallAndGetUp.releaseGrab(player, false)
			end
		end
	end
end

local function onRemote(player: Player, action: any, arg: any, arg2: any, arg3: any)
	if typeof(action) ~= "string" then
		return
	end
	if
		RC.Lite
		and action ~= "Punch"
		and action ~= "Grab"
		and action ~= "Drop"
		and action ~= "Bat"
		and action ~= "Slam"
		and action ~= "Swat"
		and not (RC.LiteSelf and (action == "Self" or action == "Landed"))
	then
		return -- punch test: no PvP toggle
	end
	local now = os.clock()
	local la = RagdollState.lastAct[player] or {}
	RagdollState.lastAct[player] = la
	if action == "Self" then
		if now - (la.Self or 0) < RC.SelfCooldown then
			return
		end
		la.Self = now
		local char = player.Character
		if not char then
			return
		end
		FallAndGetUp.releaseGrab(player, false)
		local push = Vector3.new(0, RC.SelfPush.Up, 0)
		if typeof(arg) == "Vector3" and arg.X == arg.X and arg.Y == arg.Y and arg.Z == arg.Z then
			push = arg.Magnitude > 80 and arg.Unit * 80 or arg
		end
		FallAndGetUp.Ragdoll(char, push)
	elseif action == "PvP" then
		if typeof(arg) ~= "boolean" or now - (la.PvP or 0) < 1 then
			return
		end
		la.PvP = now
		if not arg and now - (player:GetAttribute("PvPHitAt") or 0) < RC.PvPOffLockSeconds then
			BodyControl.say(player, "⚔️ You were just hit! Wait a few seconds before turning PvP off.")
			return
		end
		player:SetAttribute("PvP", arg)
		BodyControl.say(
			player,
			arg and "⚔️ PvP ON: other PvP players can knock you over (and you them)"
				or "🛡️ PvP OFF: nobody can hit you"
		)
	elseif action == "Landed" then
		if typeof(arg) ~= "number" or arg ~= arg or arg < RC.MinDrop or now - (la.Landed or 0) < 1 then
			return
		end
		la.Landed = now
		FallPay.landed(player, math.min(arg, 50000), arg2)
	elseif action == "Punch" then
		if now - (la.Punch or 0) < RC.Fist.Cooldown * 0.7 then
			return
		end
		la.Punch = now
		Punching.punchHit(player, arg, arg2)
	elseif action == "Grab" then
		if now - (la.Grab or 0) < 0.25 then
			return
		end
		la.Grab = now
		Grabbing.grab(player, arg, arg2, arg3)
	elseif action == "Drop" then
		FallAndGetUp.releaseGrab(player, arg == true)
	elseif action == "Slam" then
		-- the body I hold (or just let go of) crashed into something: my computer runs it, so it reports
		local IM = RC.Impact
		if
			not IM
			or typeof(arg) ~= "Instance"
			or not arg:IsA("Model")
			or arg.Parent ~= RagdollState.dummyFolder
			or now - (la.Slam or 0) < IM.Cooldown * 0.8
		then
			return
		end
		local g = RagdollState.grabs[player]
		local rel = RagdollState.lastRelease[arg]
		if not ((g and g.dummy == arg) or (rel and rel.player == player and now - rel.t < IM.Watch + 1)) then
			return
		end
		local part = typeof(arg2) == "string" and arg:FindFirstChild(arg2)
		local dv = typeof(arg3) == "number" and arg3 == arg3 and math.clamp(arg3, 0, 250) or 0
		if not (part and part:IsA("BasePart")) or dv < IM.MinDelta then
			return
		end
		la.Slam = now
		Grabbing.slam(player, arg, part, dv)
	elseif action == "Swat" then
		-- I swung the body I hold into another dummy: that one flies + gets hurt, mine too
		local IM = RC.Impact
		local g = RagdollState.grabs[player]
		if
			not (IM and g and g.dummy == arg)
			or typeof(arg2) ~= "Instance"
			or not arg2:IsA("Model")
			or arg2.Parent ~= RagdollState.dummyFolder
			or arg2 == arg
			or now - (la.Swat or 0) < 0.3
		then
			return
		end
		local ht, ot = BodyControl.torsoOf(arg), BodyControl.torsoOf(arg2)
		if not (ht and ot) or (ht.Position - ot.Position).Magnitude > IM.SwatRadius + 10 then
			return
		end
		la.Swat = now
		local vel = typeof(arg3) == "Vector3" and arg3 == arg3 and arg3 or (ot.Position - ht.Position)
		local dir = Vector3.new(vel.X, 0, vel.Z)
		dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 0, 1)
		RagdollService.ToyHit(player, arg2, ot, dir, IM.SwatPush, IM.SwatUp, IM.SwatDamage)
		Grabbing.slam(player, arg, ht, IM.MinDelta + 40)
	elseif action == "Bat" then
		-- the client saw its bat hit a dummy (only with the Bat in hand, close, rate-limited)
		local T = Config.Toys.Bat
		if now - (la.Bat or 0) < T.Cooldown * 0.7 then
			return
		end
		local char = player.Character
		local root = char and BodyControl.rootOf(char)
		if not (root and char:FindFirstChild("Bat")) or typeof(arg) ~= "Instance" or not arg:IsA("Model") then
			return
		end
		local victim = Players:GetPlayerFromCharacter(arg)
		if
			victim == player or not (arg.Parent == RagdollState.dummyFolder or (victim and RC.BatPvP and RC.BatPvP.On))
		then
			return
		end
		local part = typeof(arg2) == "string" and arg:FindFirstChild(arg2) or nil
		if not (part and part:IsA("BasePart")) or part.Name == "HumanoidRootPart" then
			part = BodyControl.torsoOf(arg)
		end
		if not part or (part.Position - root.Position).Magnitude > T.MaxDist then
			return
		end
		la.Bat = now
		local to = part.Position - root.Position
		local dir = Vector3.new(to.X, 0, to.Z)
		dir = dir.Magnitude > 0.1 and dir.Unit
			or Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
		if victim then
			PlayerHits.batPlayer(player, victim, arg, part, dir)
			return
		end
		RagdollService.ToyHit(player, arg, part, dir, T.Push, T.Up, Health.HP and Health.HP.Bat)
	end
end

-- / a big knock from the bat or a thrown fruit (ToyService checks thrown fruit itself): the dummy
-- flies, everyone sees a strong hit + dizzy stars
function RagdollService.ToyHit(
	player: Player,
	target: Model,
	part: BasePart,
	dir: Vector3,
	push: number,
	up: number,
	dmg: number?
): boolean
	if not (target and target.Parent == RagdollState.dummyFolder and part and part:IsDescendantOf(target)) then
		return false
	end
	if Health.HP then
		Health.damage(target, dmg or Health.HP.Toy, player)
	end
	local st = RagdollState.active[target]
	if st and st.grabbedBy then
		return false
	end
	RagdollState.stun[target] = nil
	local hitPos = part.Position - dir * 0.4
	if Health.BR then
		Health.bruise(target, part, Health.BR.Toy)
	end
	RagdollState.fxRemote:FireAllClients("Hit", hitPos, dir, player.UserId, true)
	RagdollState.fxRemote:FireAllClients("Dizzy", target)
	Health.emit("Hit", target, player, { part = part.Name, limb = Health.LIMB[part.Name], strong = true, toy = true })
	FallAndGetUp.Ragdoll(target, dir * push + Vector3.new(0, up, 0), part, hitPos)
	local s = PunchStats.statsOf(player)
	s.toyHits += 1
	if s.toyHits == 1 then
		PunchStats.logEvent(player, "PunchTest_FirstToyHit")
	end
	return true
end
function RagdollService.DummyFolder(): Folder?
	return RagdollState.dummyFolder
end
-- one more dummy that the 150 s reset leaves alone: at `cf`, `scale` x the size
function RagdollService.SpawnExtra(cf: CFrame, scale: number?, attrs: { [string]: any }?): Model?
	local d = Dummies.spawnDummy(1)
	if not d then
		return nil
	end
	for k, v in attrs or {} do
		d:SetAttribute(k, v)
	end
	if scale and scale ~= 1 then
		pcall(function()
			d:ScaleTo(scale)
		end)
	end
	d:PivotTo(cf)
	return d
end
RagdollService.Ragdolled = function(m: Model): boolean
	return BodyControl.isRagdolled(m)
end

-- dead: it goes limp (if it isn't already) and stays down, X eyes, until the dummies reset
function Health.die(model: Model, killer: Player?)
	if model:GetAttribute("Dead") or model.Parent ~= RagdollState.dummyFolder then
		return
	end
	model:SetAttribute("Dead", true)
	model:SetAttribute("Health", 0)
	FallAndGetUp.cancelGetUp(model)
	if not BodyControl.isRagdolled(model) then
		FallAndGetUp.Ragdoll(model, Vector3.new(0, 8, 0))
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = 0
	end
	if killer then
		local s = PunchStats.statsOf(killer)
		s.kills = (s.kills or 0) + 1
		if s.kills == 1 then
			PunchStats.logEvent(killer, "PunchTest_FirstKill")
		end
	end
	Health.emit("Dead", model, killer)
end
function RagdollService.Dummies(): { Model }
	return RagdollState.dummies
end
-- (DummyBrain) one limb's bruise right now (0..1)
function RagdollService.HurtOf(model: Model, limb: string): number
	local m = Health.hurt[model]
	local h = m and m[limb]
	return h and Health.hurtNow(h, os.clock()) or 0
end
-- (DummyBrain) play a dummy animation from Config.Ragdoll.Anims: its own From/To/Speed slice
function RagdollService.DummyAnim(model: Model, key: string): AnimationTrack?
	local a = A[key]
	if not a or BodyControl.isRagdolled(model) or model:GetAttribute("GettingUp") then
		return nil
	end
	return BodyControl.playSlice(model, key, a.From or 0, a.To or 2, a.Speed or 1, 0.3)
end

-- a dummy (Fighter) punches a player who hit it: a flinch, or (strong) a knockdown
local dummyNextSide = setmetatable({}, { __mode = "k" })
function RagdollService.DummyPunch(dummy: Model, victim: Player, strong: boolean): boolean
	local char = victim.Character
	local root = char and BodyControl.rootOf(char)
	local droot = BodyControl.rootOf(dummy)
	if
		not (root and droot)
		or BodyControl.isRagdolled(dummy)
		or dummy:GetAttribute("GettingUp")
		or BodyControl.isRagdolled(char)
	then
		return false
	end
	local to = root.Position - droot.Position
	local dir = Vector3.new(to.X, 0, to.Z)
	if dir.Magnitude > 7 then
		return false
	end
	dir = dir.Magnitude > 0.1 and dir.Unit or droot.CFrame.LookVector
	droot.CFrame = CFrame.lookAt(droot.Position, droot.Position + dir)
	local P = A.Punch
	local side = dummyNextSide[dummy] == "Right" and "Left" or "Right"
	dummyNextSide[dummy] = side
	local seg = P and P[side]
	if seg then
		BodyControl.playSlice(dummy, "Punch", seg[1], seg[2], P.Speed, 0.12)
	end
	task.delay(0.18, function()
		local r2 = char.Parent and BodyControl.rootOf(char)
		if not r2 or BodyControl.isRagdolled(dummy) or (r2.Position - droot.Position).Magnitude > 7 then
			return
		end
		local hitPos = r2.Position + Vector3.new(0, 1, 0) - dir * 0.6
		RagdollState.fxRemote:FireAllClients("Hit", hitPos, dir, 0, strong)
		if strong and os.clock() >= (PlayerHits.batSafe[victim] or 0) then
			PlayerHits.batSafe[victim] = os.clock() + (RC.BatPvP and RC.BatPvP.Safe or 6)
			FallAndGetUp.Ragdoll(char, dir * 35 + Vector3.new(0, 22, 0), BodyControl.torsoOf(char), hitPos)
		else
			Punching.flinch(char, dir)
		end
	end)
	return true
end

-- a small red tag over PvP-ON players' heads
local function updateTag(player: Player)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	if not head then
		return
	end
	local tag = head:FindFirstChild("PvPTag")
	if player:GetAttribute("PvP") == true then
		if not tag then
			local g = Instance.new("BillboardGui")
			g.Name = "PvPTag"
			g.Size = UDim2.fromOffset(78, 26)
			g.StudsOffset = Vector3.new(0, 3.1, 0)
			g.MaxDistance = 120
			g.LightInfluence = 0
			local t = Instance.new("TextLabel")
			t.BackgroundColor3 = Color3.fromRGB(225, 60, 60)
			t.Size = UDim2.fromScale(1, 1)
			t.FontFace = Config.FONT
			t.Text = "⚔️ PvP"
			t.TextScaled = true
			t.TextColor3 = Color3.new(1, 1, 1)
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0.5, 0)
			c.Parent = t
			local s = Instance.new("UIStroke")
			s.Thickness = 2
			s.Color = Color3.fromRGB(15, 15, 22)
			s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			s.Parent = t
			local p = Instance.new("UIPadding")
			p.PaddingTop = UDim.new(0, 3)
			p.PaddingBottom = UDim.new(0, 3)
			p.Parent = t
			t.Parent = g
			g.Parent = head
		end
	elseif tag then
		tag:Destroy()
	end
end

function RagdollService.Start(remotes: Folder)
	RagdollState.remote = Instance.new("RemoteEvent")
	RagdollState.remote.Name = "Ragdoll"
	RagdollState.remote.Parent = remotes
	RagdollState.fxRemote = Instance.new("RemoteEvent")
	RagdollState.fxRemote.Name = "RagdollFx"
	RagdollState.fxRemote.Parent = remotes
	RagdollState.notify = remotes:FindFirstChild("Notify") :: RemoteEvent?
	RagdollState.remote.OnServerEvent:Connect(onRemote)
	if Health.BR then
		task.spawn(function()
			while true do
				task.wait(0.2)
				Health.paintBruises()
			end
		end)
	end

	local wt = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("WorldTree")
	local c = wt and wt:GetAttribute("Center")
	if typeof(c) == "Vector3" then
		RagdollState.wtCenter = Vector3.new(c.X, 0, c.Z)
	elseif wt then
		local cf = wt:GetBoundingBox()
		RagdollState.wtCenter = Vector3.new(cf.X, 0, cf.Z)
	end
	RagdollState.dummyFolder = Instance.new("Folder")
	RagdollState.dummyFolder.Name = "RagdollDummies"
	RagdollState.dummyFolder.Parent = workspace
	local probe =
		workspace:Raycast(RagdollState.wtCenter + Vector3.new(RC.Dummies.RingMin + 6, 60, 0), Vector3.new(0, -120, 0))
	if probe then
		RagdollState.groundY = probe.Position.Y
	end

	local function onCharacter(player: Player, char: Model)
		RagdollState.history[player] = {}
		PunchStats.spawnedAt[player] = os.clock()
		FallAndGetUp.releaseGrab(player, false)
		RagdollState.active[char] = nil
		if RC.Lite then
			return -- punch test: players never go limp
		end
		task.defer(function()
			if char.Parent then
				BodyControl.Prepare(char)
				updateTag(player)
			end
		end)
	end
	local function onPlayer(player: Player)
		player:SetAttribute("PvP", false)
		player.CharacterAdded:Connect(function(char)
			onCharacter(player, char)
		end)
		if player.Character then
			onCharacter(player, player.Character)
		end
		player:GetAttributeChangedSignal("PvP"):Connect(function()
			updateTag(player)
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in Players:GetPlayers() do
		onPlayer(p)
	end
	Players.PlayerRemoving:Connect(function(player)
		FallAndGetUp.releaseGrab(player, false)
		RagdollState.lastAct[player] = nil
		RagdollState.history[player] = nil
		FallPay.lastFallPay[player] = nil
		FallPay.fallPaidOnce[player] = nil
		local s = PunchStats.stats[player]
		PunchStats.stats[player] = nil
		PunchStats.spawnedAt[player] = nil
		if s then
			if s.punches > 0 then
				PunchStats.logEvent(player, "PunchTest_Punches", s.punches)
			end
			if s.knocks > 0 then
				PunchStats.logEvent(player, "PunchTest_Knockdowns", s.knocks)
			end
			if s.near >= 1 then
				PunchStats.logEvent(player, "PunchTest_SecondsNear", math.floor(s.near))
			end
			if s.grabs > 0 then
				PunchStats.logEvent(player, "PunchTest_Grabs", s.grabs)
			end
			if s.toyHits > 0 then
				PunchStats.logEvent(player, "PunchTest_ToyHits", s.toyHits)
			end
			if (s.pvp or 0) > 0 then
				PunchStats.logEvent(player, "PvP_BatHits", s.pvp)
			end
		end
		PlayerHits.batSafe[player] = nil
		if false then
		end
	end)

	-- the Hand / Fists tools wait in ServerStorage.RagdollTools; only the full update hands them out
	if not RC.Lite then
		local kit = ServerStorage:FindFirstChild("RagdollTools")
		local pack = game:GetService("StarterPack")
		for _, t in kit and kit:GetChildren() or {} do
			if not pack:FindFirstChild(t.Name) then
				t:Clone().Parent = pack
			end
		end
	end

	RunService.Heartbeat:Connect(step)
	task.spawn(function()
		RagdollState.template = Dummies.buildTemplate()
		if RagdollState.template then
			RagdollState.template.Parent = ServerStorage
		end
		Dummies.resetDummies()
		local nextReset = os.clock() + RC.Dummies.ResetEvery
		while true do
			task.wait(0.5)
			Dummies.trackNear(0.5)
			if os.clock() >= nextReset then
				nextReset = os.clock() + RC.Dummies.ResetEvery
				Dummies.resetDummies()
			else
				Dummies.wander()
			end
		end
	end)
end

-- STUDIO TEST HOOKS (DevCmd "ragdoll"): ("me") knock yourself over, ("reset") reset the dummies,
-- ("dummy") knock dummy 1 over, ("land", studs) fake a landing of that height where you stand,
-- ("punch") punch dummy 1 as if your fist hit its chest
function RagdollService.Dev(player: Player, action: string?, n: number?)
	if action == "batme" then -- ("batme") as if another player batted you (the PvP path, solo)
		local char = player.Character
		local torso = char and BodyControl.torsoOf(char)
		if char and torso then
			PlayerHits.batSafe[player] = nil
			PlayerHits.batPlayer(player, player, char, torso, -torso.CFrame.LookVector)
		end
	elseif action == "reset" then
		Dummies.resetDummies()
	elseif action == "dummy" then
		if RagdollState.dummies[1] then
			FallAndGetUp.Ragdoll(
				RagdollState.dummies[1],
				Vector3.new(0, 30, 40),
				BodyControl.torsoOf(RagdollState.dummies[1])
			)
		end
	elseif action == "punch" then
		if RagdollState.dummies[1] then
			Punching.punchHit(player, RagdollState.dummies[1], "UpperTorso")
		end
	elseif action == "land" then
		local h = RagdollState.history[player]
		local char = player.Character
		local body = char and BodyControl.torsoOf(char)
		if h and body then
			table.insert(h, { os.clock(), body.Position.Y + (n or 200) })
			FallPay.landed(player, n or 200, nil, true)
		end
	elseif player.Character then
		FallAndGetUp.Ragdoll(player.Character, Vector3.new(0, 30, 0))
	end
end

RagdollState.api = RagdollService

RagdollService.Damage = Health.Damage
RagdollService.Hurt = Health.Hurt
RagdollService.Prepare = BodyControl.Prepare
RagdollService.IsRagdolled = BodyControl.IsRagdolled
RagdollService.Ragdoll = FallAndGetUp.Ragdoll
RagdollService.GetUp = FallAndGetUp.GetUp
RagdollService.ResetDummies = Dummies.ResetDummies
RagdollService.PvPHit = PlayerHits.PvPHit
RagdollService.LimbOf = Chopping.LimbOf
RagdollService.Chop = Chopping.Chop

return RagdollService
