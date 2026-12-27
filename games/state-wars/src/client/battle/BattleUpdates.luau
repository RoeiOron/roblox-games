--!strict
-- Applies what the server says happened: counts, captures, ability effects.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Shared.settings)

local Remotes = require(script.Parent.Parent.Remotes)
local Theme = require(script.Parent.Parent.ui.Theme)
local UI = require(script.Parent.Parent.ui.UI)
local BattleHud = require(script.Parent.BattleHud)
local BattleState = require(script.Parent.BattleState)
local Bases = require(script.Parent.Bases)
local BattleView = require(script.Parent.BattleView)

local BattleUpdates = {}

-- juice
local POP = TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, true)
local function pop(reg: any, big: boolean)
	local s = reg.bbSize
	local k = if big then 1.8 else 1.35
	reg.bb.Size = s
	TweenService:Create(reg.bb, POP, { Size = UDim2.new(s.X.Scale * k, 0, s.Y.Scale * k, 0) }):Play()
end

local function applySnapshot(snap: any)
	if not BattleState.current then
		return
	end
	local counts = {}
	for i, reg in BattleState.current.regions do
		local owner = snap.o[i]
		local troops = snap.n[i]
		local cap = snap.c[i]
		local bucket = if cap > 0
			then math.clamp(math.floor(troops / cap * Bases.BUCKETS + 0.5), 0, Bases.BUCKETS)
			else Bases.BUCKETS
		if owner ~= reg.owner or bucket ~= reg.bucket then
			local ownerChanged = owner ~= reg.owner
			reg.owner = owner
			reg.bucket = bucket
			if ownerChanged then
				local was = reg.prevOwner
				reg.prevOwner = owner
				Bases.setBaseShape(reg)
				if was ~= nil and owner > 0 then
					if owner == BattleState.current.you then -- your capture: level-up ding, pitch climbs for quick combos
						local now = os.clock()
						UI.combo = if now - (UI.comboAt or 0) < 3 then math.min((UI.combo or 0) + 1, 6) else 0
						UI.comboAt = now
						UI.sfx("capture", 1 + 0.08 * UI.combo)
					elseif was == BattleState.current.you then -- one of YOUR bases was taken
						UI.sfx("captured")
					end
				end
			end
			Bases.paintRegion(reg)
			if ownerChanged and BattleState.isSelected[i] and owner ~= BattleState.current.you then
				BattleState.isSelected[i] = nil
				local k = table.find(BattleState.selected, i)
				if k then
					table.remove(BattleState.selected, k)
				end
				reg.ring.Transparency = 1
			end
		end
		if troops ~= reg.troops then
			reg.troops = troops -- the label counts toward this one unit at a time (render loop)
			if reg.shown == nil then
				reg.shown = troops
				reg.label.Text = tostring(troops)
			end
		end
		counts[owner] = (counts[owner] or 0) + 1
	end
	do -- meter: hard colour stops in the order you / others / grey
		local list = {}
		for s, seg in BattleState.current.segs do
			local f = (counts[s] or 0) / #BattleState.current.regions
			if f > 0 then
				list[#list + 1] = { o = seg.LayoutOrder, c = seg.BackgroundColor3, f = f }
			end
		end
		table.sort(list, function(a, b)
			return a.o < b.o
		end)
		local kp, x = {}, 0
		for i, e in list do
			local x2 = if i == #list then 1 else math.min(1, x + e.f)
			kp[#kp + 1] = ColorSequenceKeypoint.new(x, e.c)
			kp[#kp + 1] = ColorSequenceKeypoint.new(math.max(x, x2 - 0.0005), e.c)
			x = x2
		end
		if #kp >= 2 then
			kp[1] = ColorSequenceKeypoint.new(0, kp[1].Value)
			kp[#kp] = ColorSequenceKeypoint.new(1, kp[#kp].Value);
			(BattleHud.bar:FindFirstChild("Fill") :: UIGradient).Color = ColorSequence.new(kp)
		end
	end
	local h = snap.h
	for k = 1, #h, 2 do
		local reg = BattleState.current.regions[h[k]]
		local v = h[k + 1]
		if reg then
			pop(reg, v == 0) -- big pop on capture, small pop otherwise; no floating +/- numbers
		end
	end
	for _, s in snap.ab or {} do
		UI.castFx(s)
	end
	local w = snap.w or {}
	for k = 1, #w, 3 do -- watchtower cannon shots
		local reg = BattleState.current.regions[w[k]]
		if reg then
			local tr = BattleState.current.tracers[BattleState.current.tracerNext]
			BattleState.current.tracerNext = BattleState.current.tracerNext % #BattleState.current.tracers + 1
			local a, b =
				Vector3.new(reg.x, Config.MapY + 0.5, reg.z), Vector3.new(w[k + 1], Config.MapY + 0.5, w[k + 2])
			tr.part.Size = Vector3.new(0.18 * Theme.VIS, 0.05, math.max((b - a).Magnitude, 0.1))
			tr.part.CFrame = CFrame.lookAt((a + b) / 2, b)
			tr.part.Transparency = 0
			tr.t = 0
		end
	end
	local seen = {}
	local s = snap.s
	for k = 1, #s, 12 do
		local id = s[k]
		seen[id] = true
		local q = BattleState.current.squads[id]
		local prog = s[k + 9]
		if not q then
			q = { rp = prog, p = prog, new = true }
			BattleState.current.squads[id] = q
		end
		q.gone = nil
		q.slot = s[k + 1]
		q.n = s[k + 2]
		q.sx = s[k + 3]
		q.sz = s[k + 4]
		q.cx = s[k + 5]
		q.cz = s[k + 6]
		q.tx = s[k + 7]
		q.tz = s[k + 8]
		q.speed = s[k + 10]
		q.L = math.max(s[k + 11], 0.1)
		-- keep the local prediction: catch up if it fell behind, ease off (never stop) if it ran ahead
		-- server-clock sync: the server's position now = reported progress + time since the snapshot was taken
		q.sp = prog
		q.st = snap.ts or workspace:GetServerTimeNow()
		local uk = snap.uk and snap.uk[(k - 1) // 12 + 1]
		if uk then
			if q.n0 ~= uk[1] then
				q.n0 = uk[1]
				q.lay = Config.UnitLayout(uk[1])
			end
			q.kill = uk[2]
		end
	end
	for id, q in BattleState.current.squads do
		-- a squad that finished by marching into its target keeps drawing its last units for a moment
		if not seen[id] and q.gone == nil then
			local lay = q.lay
			local tail = if lay then q.p * q.L - lay.lon[lay.order[lay.n]] else -math.huge
			if tail > q.L - 4 then
				q.gone = 0
			else
				BattleState.current.squads[id] = nil
			end
		end
	end
	BattleState.current.cd = snap.cd[BattleState.current.you] or 0
	if snap.t and snap.t >= 0 then
		UI.lvlCol = UI.lvlCol or BattleHud.levelLbl.TextColor3
		BattleHud.levelLbl.Text = (
			if snap.sd then "SUDDEN DEATH" elseif BattleState.current.mode == "FFA" then "FREE FOR ALL" else "TEAMS 3v3"
		) .. string.format("  %d:%02d", snap.t // 60, snap.t % 60)
		BattleHud.levelLbl.TextColor3 = if snap.sd then Color3.fromRGB(232, 69, 69) else UI.lvlCol
	elseif UI.lvlCol then
		BattleHud.levelLbl.TextColor3 = UI.lvlCol
	end
end

Remotes.MatchStart.OnClientEvent:Connect(BattleView.buildMatch)
Remotes.Snapshot.OnClientEvent:Connect(applySnapshot)

return BattleUpdates
