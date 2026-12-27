--!strict
-- Draws every marching unit, each frame.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Shared.settings)

local Theme = require(script.Parent.Parent.ui.Theme)
local UI = require(script.Parent.Parent.ui.UI)
local BattleHud = require(script.Parent.BattleHud)
local BattleState = require(script.Parent.BattleState)
local Bases = require(script.Parent.Bases)

local MarchingTroops = {}

local function bez(q: any, t: number): (number, number)
	local u = 1 - t
	return u * u * q.sx + 2 * u * t * q.cx + t * t * q.tx, u * u * q.sz + 2 * u * t * q.cz + t * t * q.tz
end

local TRAILS = {
	Dots = { size = 0.95, mat = Enum.Material.SmoothPlastic },
	Big = { size = 1.2, mat = Enum.Material.SmoothPlastic },
	Neon = { size = 0.95, mat = Enum.Material.Neon },
}
RunService.RenderStepped:Connect(function(dt: number)
	if not BattleState.current then
		return
	end
	local Y = Config.MapY + 0.45
	local parts, cfs = {}, {}
	local used, usedS = 0, 0
	local clashGrid, now, HIT2 = {}, os.clock(), Config.UnitHitDist * Config.UnitHitDist
	local alpha = math.min(1, dt * 10)
	for id, q in BattleState.current.squads do
		local lay = q.lay
		if not lay then
			continue
		end
		local L = q.L
		local maxP = 1 + lay.lon[lay.order[lay.n]] / L + 0.05
		-- constant speed: advance at the squad's speed, then nudge gently toward the server-synced spot
		local v = q.speed / L
		q.p += v * dt
		if q.sp and not q.gone then
			local err = q.sp + v * (workspace:GetServerTimeNow() - q.st) - q.p
			if q.new or math.abs(err) * L > 8 then
				q.p += err
			else
				q.p += err * math.min(1, dt * 1.5)
			end
			q.new = nil
		end
		q.p = math.min(maxP, q.p)
		q.rp = q.p -- drawn exactly where it is predicted: units keep moving until they reach the base
		if q.gone then
			q.gone += dt
			if q.gone > 0.6 or q.rp >= maxP then
				BattleState.current.squads[id] = nil
				continue
			end
		end
		local info = BattleState.current.slots[q.slot] or {}
		local style = TRAILS[info.trail or "Dots"] or TRAILS.Dots
		local c = if q.speed == 0 then Color3.fromRGB(170, 220, 255) else Bases.baseColor(q.slot)
		local key = q.slot * 100
			+ (if q.speed == 0 then 50 else 0)
			+ (if info.trail == "Big" then 1 elseif info.trail == "Neon" then 2 else 0)
		-- every unit is its own dot, laid out exactly as the server simulates it (Config.UnitLayout):
		-- units fan out of the base, march in a chevron stream and squeeze into the target one by one
		local d = q.rp * L
		local kill = q.kill or ""
		if info.shotTex == nil then
			local ui = Config.Item(info.unit)
			info.shotTex = (ui and UI.Art.shot(ui.shot)) or false
		end
		local shotTex = info.shotTex
		-- predicted clashes: two touching enemy troops vanish at once instead of 0.1-0.3 s later when the server says so
		-- (the server stays in charge: a troop it did not kill shows up again after half a second)
		local team = info.team or q.slot
		local predict = false -- predicted clashes switched off
		local ghostPct = info.ghost or 0
		local lk = q.lk
		local order, lon, lat = lay.order, lay.lon, lay.lat
		for k = 1, lay.n do
			if used >= Bases.DOT_MAX then
				break
			end
			local u = order[k]
			local sAlong = d - lon[u]
			if sAlong <= 0 then
				break
			end -- still inside the base
			local hid = lk and lk[u]
			if hid and hid > 0 and now - hid >= 0.5 then
				lk[u] = -1
				hid = -1
			end -- not confirmed by the server: show it again
			if sAlong < L and not (kill ~= "" and Config.FlagAt(kill, u)) and not (hid and hid > 0) then
				local t = sAlong / L
				local hx, hz = bez(q, t)
				local nx, nz = bez(q, math.min(1, t + 0.01))
				local dx, dz = nx - hx, nz - hz
				local dl = math.max(math.sqrt(dx * dx + dz * dz), 1e-4)
				local off = lat[u] * Config.UnitSpread(sAlong, L)
				if predict and hid == nil and not (ghostPct > 0 and Config.IsGhost(id, u, ghostPct)) then
					local px, pz = hx - dz / dl * off, hz + dx / dl * off
					local gx, gz = math.floor(px / 2), math.floor(pz / 2)
					local hit = nil
					for ax = gx - 1, gx + 1 do
						for az = gz - 1, gz + 1 do
							local cell = clashGrid[ax * 65536 + az]
							if cell then
								for _, o in cell do
									if
										o[1] ~= team
										and not (o[2].lk and o[2].lk[o[3]])
										and (o[4] - px) ^ 2 + (o[5] - pz) ^ 2 <= HIT2
									then
										hit = o
										break
									end
								end
							end
							if hit then
								break
							end
						end
						if hit then
							break
						end
					end
					if hit then
						q.lk = q.lk or {}
						lk = q.lk
						lk[u] = now
						hit[2].lk = hit[2].lk or {}
						hit[2].lk[hit[3]] = now
						continue
					end
					local ck = gx * 65536 + gz
					local rec = { team, q, u, px, pz }
					if clashGrid[ck] then
						table.insert(clashGrid[ck], rec)
					else
						clashGrid[ck] = { rec }
					end
				end
				if shotTex and usedS < #BattleState.current.shapes then
					usedS += 1
					local sh = BattleState.current.shapes[usedS]
					if BattleState.current.shapeKey[usedS] ~= key then
						sh.decal.Texture = shotTex
						sh.decal.Color3 = c
						local sz = style.size * Theme.VIS * 1.35
						sh.part.Size = Vector3.new(sz, 0.05, sz)
						BattleState.current.shapeKey[usedS] = key
					end
					parts[#parts + 1] = sh.part
					-- the decal art points +X: turn it to face the way the troop flies
					cfs[#cfs + 1] = CFrame.new(hx - dz / dl * off, Y, hz + dx / dl * off)
						* CFrame.Angles(0, math.atan2(-dz, dx), 0)
				else
					used += 1
					local part = BattleState.current.dots[used]
					if BattleState.current.dotKey[used] ~= key then
						part.Color = c
						part.Material = style.mat
						part.Size = Vector3.new(0.06, style.size * Theme.VIS, style.size * Theme.VIS)
						BattleState.current.dotKey[used] = key
					end
					parts[#parts + 1] = part
					cfs[#cfs + 1] = CFrame.new(hx - dz / dl * off, Y, hz + dx / dl * off) * Bases.UP90
				end
			end
		end
	end
	for i = used + 1, (BattleState.current.lastUsed or 0) do
		parts[#parts + 1] = BattleState.current.dots[i]
		cfs[#cfs + 1] = Bases.HIDDEN
	end
	BattleState.current.lastUsed = used
	for i = usedS + 1, (BattleState.current.lastUsedS or 0) do
		parts[#parts + 1] = BattleState.current.shapes[i].part
		cfs[#cfs + 1] = Bases.HIDDEN
	end
	BattleState.current.lastUsedS = usedS
	for _, tr in BattleState.current.tracers do -- watchtower shots fade out
		if tr.t < 0.25 then
			tr.t += dt
			tr.part.Transparency = math.clamp(tr.t / 0.25, 0, 1)
		elseif tr.t < 99 then
			tr.t = 99
			parts[#parts + 1] = tr.part
			cfs[#cfs + 1] = Bases.HIDDEN
		end
	end

	-- drag lines + target highlight
	local aused = 0
	local targetCF = Bases.HIDDEN
	if BattleState.inputMode == "drag" and BattleState.moved and BattleState.pointerWorld then
		-- the arrow always follows the finger; it never snaps onto a base
		local to = Vector3.new(BattleState.pointerWorld.X, Config.MapY + 0.32, BattleState.pointerWorld.Z)
		if BattleState.hoverRegion and not BattleState.isSelected[BattleState.hoverRegion] then
			local hr = BattleState.current.regions[BattleState.hoverRegion]
			targetCF = CFrame.new(hr.x, Config.MapY + 0.16, hr.z) * Bases.UP90
			BattleState.current.target.Color = if hr.owner == BattleState.current.you
				then Bases.slotColor(BattleState.current.you)
				else Color3.fromRGB(240, 90, 80)
		end
		for _, id in BattleState.selected do
			local r = BattleState.current.regions[id]
			local from = Vector3.new(r.x, Config.MapY + 0.32, r.z)
			local len = (to - from).Magnitude
			if len > Bases.HEAD_LEN * Theme.VIS + 0.5 then
				aused += 1
				local dir = (to - from).Unit
				local tail = to - dir * Bases.HEAD_LEN * Theme.VIS
				local a = BattleState.current.arrows[aused]
				a.Size = Vector3.new(1.1 * Theme.VIS, 0.1, len - Bases.HEAD_LEN * Theme.VIS + 0.1)
				parts[#parts + 1] = a
				cfs[#cfs + 1] = CFrame.lookAt((from + tail) / 2, tail)
				local pivot = CFrame.lookAt(tail, to)
				for _, h in BattleState.current.heads[aused] do
					parts[#parts + 1] = h.part
					cfs[#cfs + 1] = pivot * h.off
				end
			end
		end
	end
	do -- light up the whole country being aimed at
		local want = if BattleState.inputMode == "drag"
				and BattleState.moved
				and BattleState.hoverRegion
				and not BattleState.isSelected[BattleState.hoverRegion]
			then BattleState.hoverRegion
			else nil
		if want ~= UI.hlId then
			local old = UI.hlId
			UI.hlId = want
			if old and BattleState.current.regions[old] then
				Bases.paintRegion(BattleState.current.regions[old])
			end
			if want then
				Bases.paintRegion(BattleState.current.regions[want])
			end
		end
	end
	for i = aused + 1, (BattleState.current.lastAUsed or 0) do
		parts[#parts + 1] = BattleState.current.arrows[i]
		cfs[#cfs + 1] = Bases.HIDDEN
		for _, h in BattleState.current.heads[i] do
			parts[#parts + 1] = h.part
			cfs[#cfs + 1] = Bases.HIDDEN
		end
	end
	BattleState.current.lastAUsed = aused
	parts[#parts + 1] = BattleState.current.target
	cfs[#cfs + 1] = targetCF

	for _, f in BattleState.current.floats do
		if f.t < 0.9 then
			f.t += dt
			f.bb.StudsOffset = Vector3.new(0, f.t * 3, 0)
			local tr = math.min(1, math.max(0, (f.t - 0.45) / 0.45))
			f.label.TextTransparency = tr
			if f.stroke then
				f.stroke.Transparency = tr
			end
			if f.t >= 0.9 then
				f.bb.Enabled = false -- fully gone; never leaves a frozen label behind
				parts[#parts + 1] = f.anchor
				cfs[#cfs + 1] = Bases.HIDDEN
			end
		end
	end

	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)

	-- base numbers tick 1 by 1 toward the real count
	BattleState.current.tickAcc = (BattleState.current.tickAcc or 0) + dt
	for _, reg in BattleState.current.regions do
		local shown = reg.shown
		if shown ~= nil and shown ~= reg.troops then
			local diff = reg.troops - shown
			local step = math.max(1, math.floor(math.abs(diff) * dt * 6))
			shown += if diff > 0 then math.min(step, diff) else -math.min(step, -diff)
			reg.shown = shown
			reg.label.Text = tostring(shown)
		end
	end

	local ready = BattleState.current.cd <= 0
	BattleHud.abilityShade.Visible = not ready
	BattleHud.abilityShade.BackgroundTransparency = 0.25
		+ 0.5 * (1 - math.clamp(BattleState.current.cd / BattleHud.abilityTotal, 0, 1))
	BattleHud.abilityCd.Text = if ready then "" else tostring(BattleState.current.cd)
	BattleHud.abilityFace.Visible = ready
end)

return MarchingTroops
