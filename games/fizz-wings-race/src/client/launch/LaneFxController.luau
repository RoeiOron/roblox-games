--!strict
-- Launch-lane props (Fuel1): breaks the Lego trees / houses / towers (tag Config.Tags.LaneProp, built by ServerStorage/Tools/LaneProps)
-- that a launch flies through. VISUAL ONLY: the flight is deterministic (LaunchService moves the anchored root along
-- Formulas.ParabolaPoint over `duration`), so every client can replay the same arc from the "Launch" LaunchFx message
-- (position = start, finish, duration), find the props the arc passes through and break them at the right moment:
--   * the prop's parts are hidden locally (LocalTransparencyModifier) and a handful of its bricks fly out (cloned, unanchored,
--     Debris lifetime); the prop grows back after Config.LaneProps.Break.RestoreSeconds
--   * phones / "Reduce effects" get fewer bricks; props farther than Break.FxDistance from the camera only vanish
-- Test hooks: LaneFxController.Simulate(start, finish, duration, mine?) -> hits scheduled; LaneFxController.Count() -> props known.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config: any = require(ReplicatedStorage.Shared.settings)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local SettingsController = require(script.Parent.Parent.ui.SettingsController)
local SoundController = require(script.Parent.Parent.audio.SoundController)

local LaneFxController = { Priority = 70 }

local BR = Config.LaneProps.Break
local FX = Config.LaunchFx
local TAG: string = Config.Tags.LaneProp
local localPlayer = Players.LocalPlayer

type Prop = {
	model: Model,
	parts: { BasePart },
	min: Vector3,
	max: Vector3,
	ready: boolean,
	brokenAt: number?,
	token: number,
}

type Hit = { t: number, prop: Prop, point: Vector3, velocity: Vector3 }

local props: { [Instance]: Prop } = {}
local debrisFolder: Folder? = nil
local alive = 0
local lastSound = 0

-- Props
-- world box of the whole prop (rotated parts: |R| x half size per axis); parts are listed once
local function measure(prop: Prop): boolean
	local parts: { BasePart } = {}
	local lo = Vector3.new(math.huge, math.huge, math.huge)
	local hi = Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, d in ipairs(prop.model:GetDescendants()) do
		if d:IsA("BasePart") then
			table.insert(parts, d)
			local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = d.CFrame:GetComponents()
			local h = d.Size / 2
			local ex = math.abs(r00) * h.X + math.abs(r01) * h.Y + math.abs(r02) * h.Z
			local ey = math.abs(r10) * h.X + math.abs(r11) * h.Y + math.abs(r12) * h.Z
			local ez = math.abs(r20) * h.X + math.abs(r21) * h.Y + math.abs(r22) * h.Z
			lo = Vector3.new(math.min(lo.X, x - ex), math.min(lo.Y, y - ey), math.min(lo.Z, z - ez))
			hi = Vector3.new(math.max(hi.X, x + ex), math.max(hi.Y, y + ey), math.max(hi.Z, z + ez))
		end
	end
	if #parts == 0 then
		return false
	end
	prop.parts, prop.min, prop.max, prop.ready = parts, lo, hi, true
	return true
end

local function register(inst: Instance)
	if inst:IsA("Model") and not props[inst] then
		props[inst] = {
			model = inst,
			parts = {},
			min = Vector3.zero,
			max = Vector3.zero,
			ready = false,
			brokenAt = nil,
			token = 0,
		}
	end
end

local function lowFx(): boolean
	return SettingsController.Get("lowFx") == true
		or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
end

local function debrisRoot(): Folder
	local existing = debrisFolder
	if existing and existing.Parent then
		return existing
	end
	local f = Instance.new("Folder")
	f.Name = "LaneDebris"
	f.Parent = Workspace
	debrisFolder = f
	return f
end

-- Breaking
-- Splits every part of the prop into a few cube-ish bricks (the budget is shared by volume) that fly away from the hit.
local function spawnBricks(prop: Prop, point: Vector3, velocity: Vector3, budget: number)
	local total = 0
	for _, p in ipairs(prop.parts) do
		total += p.Size.X * p.Size.Y * p.Size.Z
	end
	if total <= 0 then
		return
	end
	local out = debrisRoot()
	local made = 0
	for _, src in ipairs(prop.parts) do
		if alive + made >= BR.MaxAlive then
			break
		end
		local size = src.Size
		local volume = size.X * size.Y * size.Z
		local n = math.max(1, math.floor(budget * volume / total + 0.5))
		local edge = (volume / n) ^ (1 / 3)
		local gx = math.max(1, math.floor(size.X / edge + 0.5))
		local gy = math.max(1, math.floor(size.Y / edge + 0.5))
		local gz = math.max(1, math.floor(size.Z / edge + 0.5))
		local cell = Vector3.new(size.X / gx, size.Y / gy, size.Z / gz)
		for ix = 0, gx - 1 do
			for iy = 0, gy - 1 do
				for iz = 0, gz - 1 do
					if alive + made >= BR.MaxAlive then
						break
					end
					local local0 = Vector3.new(
						-size.X / 2 + cell.X * (ix + 0.5),
						-size.Y / 2 + cell.Y * (iy + 0.5),
						-size.Z / 2 + cell.Z * (iz + 0.5)
					)
					local piece = src:Clone()
					piece:ClearAllChildren()
					piece.Size = cell
					piece.CFrame = src.CFrame * CFrame.new(local0)
					piece.Anchored = false
					piece.CanCollide = true
					piece.CanQuery = false
					piece.CanTouch = false
					piece.CastShadow = false
					piece.LocalTransparencyModifier = 0
					local away = piece.Position - point
					away = if away.Magnitude > 1e-3 then away.Unit else Vector3.yAxis
					local speed = BR.Speed.Min + math.random() * (BR.Speed.Max - BR.Speed.Min)
					piece.AssemblyLinearVelocity = velocity * BR.Carry
						+ away * speed
						+ Vector3.new(0, speed * BR.Lift, 0)
					piece.AssemblyAngularVelocity = Vector3.new(
						math.random() - 0.5,
						math.random() - 0.5,
						math.random() - 0.5
					) * 14
					piece.Parent = out
					Debris:AddItem(piece, BR.Seconds)
					made += 1
				end
			end
		end
	end
	alive += made
	task.delay(BR.Seconds + 0.3, function()
		alive = math.max(0, alive - made)
	end)
end

local function smash(prop: Prop, point: Vector3, velocity: Vector3, mine: boolean)
	if prop.brokenAt or not prop.model.Parent then
		return
	end
	prop.brokenAt = os.clock()
	local camera = Workspace.CurrentCamera
	local distance = if camera then (camera.CFrame.Position - point).Magnitude else 0
	if distance <= BR.FxDistance then
		local budget: number = BR.Pieces
		if lowFx() then
			budget = math.max(6, math.floor(budget * FX.LowFxFactor))
		end
		spawnBricks(prop, point, velocity, budget)
		local now = os.clock()
		if (mine or distance < BR.FxDistance / 3) and now - lastSound >= BR.SoundCooldown then
			lastSound = now
			SoundController.Play(BR.Sound, { volume = BR.SoundVolume * (if mine then 1 else 0.6) })
		end
	end
	for _, p in ipairs(prop.parts) do
		p.LocalTransparencyModifier = 1
	end
	prop.token += 1
	local token = prop.token
	task.delay(BR.RestoreSeconds, function()
		if prop.token == token and prop.model.Parent then
			for _, p in ipairs(prop.parts) do
				p.LocalTransparencyModifier = 0
			end
			prop.brokenAt = nil
		end
	end)
end

-- Flights
-- Where does the arc start..finish pass through a prop's box (grown by Break.Margin)? The arc is
-- ParabolaPoint(start, finish, apex, alpha): x and z are linear in alpha, only y bends.
-- slab test on one axis: the alpha range where start + d*alpha stays inside [lo, hi] (nil = never)
local function slab(s: number, d: number, lo: number, hi: number): (number?, number?)
	if math.abs(d) < 1e-6 then
		if s >= lo and s <= hi then
			return 0, 1
		end
		return nil, nil
	end
	local a1, a2 = (lo - s) / d, (hi - s) / d
	if a1 > a2 then
		a1, a2 = a2, a1
	end
	return a1, a2
end

local function findHits(start: Vector3, finish: Vector3, duration: number): { Hit }
	local dx, dz = finish.X - start.X, finish.Z - start.Z -- the lane can run along any ground direction
	if math.abs(dx) + math.abs(dz) < 1e-3 then
		return {}
	end
	local horizontal = Vector3.new(dx, 0, dz).Magnitude
	local apex = Formulas.ApexHeight(horizontal)
	local m: number = BR.Margin
	local hits: { Hit } = {}
	for _, prop in pairs(props) do
		if prop.brokenAt == nil and (prop.ready or measure(prop)) then
			local x1, x2 = slab(start.X, dx, prop.min.X - m, prop.max.X + m)
			local z1, z2 = slab(start.Z, dz, prop.min.Z - m, prop.max.Z + m)
			if x1 and x2 and z1 and z2 then
				local a1, a2 = math.max(x1, z1, 0), math.min(x2, z2, 1)
				if a1 <= a2 then
					local steps = 12
					for i = 0, steps do
						local a = a1 + (a2 - a1) * i / steps
						local p = Formulas.ParabolaPoint(start, finish, apex, a)
						if
							p.X >= prop.min.X - m
							and p.X <= prop.max.X + m
							and p.Y >= prop.min.Y - m
							and p.Y <= prop.max.Y + m
						then
							local ahead = Formulas.ParabolaPoint(start, finish, apex, math.min(1, a + 0.02))
							table.insert(
								hits,
								{ t = a * duration, prop = prop, point = p, velocity = (ahead - p) / (0.02 * duration) }
							)
							break
						end
					end
				end
			end
		end
	end
	table.sort(hits, function(a: Hit, b: Hit)
		return a.t < b.t
	end)
	return hits
end

function LaneFxController.Simulate(start: Vector3, finish: Vector3, duration: number, mine: boolean?): number
	local hits = findHits(start, finish, duration)
	for _, hit in ipairs(hits) do
		task.delay(hit.t + BR.Delay, smash, hit.prop, hit.point, hit.velocity, mine == true)
	end
	return #hits
end

-- Test hook: what a flight WOULD hit (nothing is broken): { { t = seconds into the flight, kind = prop kind, point = Vector3 } }
function LaneFxController.Probe(
	start: Vector3,
	finish: Vector3,
	duration: number
): { { t: number, kind: string, point: Vector3 } }
	local out = {}
	for _, hit in ipairs(findHits(start, finish, duration)) do
		table.insert(out, { t = hit.t, kind = tostring(hit.prop.model:GetAttribute("Kind")), point = hit.point })
	end
	return out
end

function LaneFxController.Count(): number
	local n = 0
	for _ in pairs(props) do
		n += 1
	end
	return n
end

-- the lane flight can be steered left / right now, so the fixed arc no longer says what you fly
-- through. Every frame, each flyer's real position is tested against the props' boxes (+
-- Break.Margin): whatever you actually hit breaks, whatever you steer around stays.
type Flier = { player: Player, untilAt: number, last: Vector3? }
local fliers: { [number]: Flier } = {}

local function onFx(fx: any)
	if type(fx) ~= "table" or fx.kind ~= "Launch" then
		return
	end
	local duration = tonumber(fx.duration)
	if typeof(fx.position) ~= "Vector3" or typeof(fx.finish) ~= "Vector3" or not duration or duration <= 0 then
		return
	end
	local player = Players:GetPlayerByUserId(tonumber(fx.userId) or 0)
	if player then
		fliers[player.UserId] = { player = player, untilAt = os.clock() + duration + 0.5, last = nil }
	end
end

local function stepFliers(dt: number)
	local now = os.clock()
	local m: number = BR.Margin
	for id, f in pairs(fliers) do
		local character = f.player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if now > f.untilAt or not (root and root:IsA("BasePart")) then
			fliers[id] = nil
			continue
		end
		local p = root.Position
		local velocity = if f.last and dt > 0 then (p - f.last) / dt else Vector3.zero
		f.last = p
		for _, prop in pairs(props) do
			if prop.brokenAt == nil and (prop.ready or measure(prop)) then
				if
					p.X >= prop.min.X - m
					and p.X <= prop.max.X + m
					and p.Y >= prop.min.Y - m
					and p.Y <= prop.max.Y + m
					and p.Z >= prop.min.Z - m
					and p.Z <= prop.max.Z + m
				then
					smash(prop, p, velocity, f.player == localPlayer)
				end
			end
		end
	end
end

-- Lifecycle
function LaneFxController:Init()
	for _, inst in ipairs(CollectionService:GetTagged(TAG)) do
		register(inst)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(register)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(inst: Instance)
		props[inst] = nil
	end)
end

function LaneFxController:Start()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("LaunchFx") :: RemoteEvent
	remote.OnClientEvent:Connect(onFx)
	game:GetService("RunService").Heartbeat:Connect(stepFliers)
end

return LaneFxController
