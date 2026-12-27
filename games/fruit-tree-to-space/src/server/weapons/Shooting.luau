--!strict
-- Shots and explosions. The server decides what was hit.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local BugPath = require(ReplicatedStorage.SkyTree.Shared.logic.BugPath)
local RagdollService = require(script.Parent.Parent.ragdoll.RagdollService)
local BugService = require(script.Parent.Parent.bugs.BugService)

local WeaponState = require(script.Parent.WeaponState)

local Shooting = {}

-- hitting things
function Shooting.modelOf(inst: Instance): (Model?, Player?)
	local dummies = RagdollService.DummyFolder()
	local m = inst:FindFirstAncestorOfClass("Model")
	while m and m.Parent and m.Parent:IsA("Model") and m.Parent ~= dummies do
		if Players:GetPlayerFromCharacter(m) then
			break
		end
		m = m.Parent :: Model
	end
	if not m then
		return nil, nil
	end
	local p = Players:GetPlayerFromCharacter(m)
	if p or (dummies and m.Parent == dummies) then
		return m, p
	end
	return nil, nil
end

-- one target: a dummy or another player
function Shooting.hitModel(
	player: Player,
	model: Model,
	part: BasePart?,
	dir: Vector3,
	push: number,
	up: number,
	icon: string,
	dmg: number?
): boolean
	local victim = Players:GetPlayerFromCharacter(model)
	local p = part
	if not (p and p:IsDescendantOf(model)) or p.Name == "HumanoidRootPart" then
		p = (model:FindFirstChild("UpperTorso") or WeaponState.rootOf(model)) :: BasePart?
	end
	if not p then
		return false
	end
	dir = Vector3.new(dir.X, 0, dir.Z)
	dir = dir.Magnitude > 0.05 and dir.Unit or Vector3.xAxis
	if victim then
		return victim ~= player and RagdollService.PvPHit(player, victim, p, dir, push, up, icon)
	end
	return RagdollService.ToyHit(player, model, p, dir, push, up, dmg)
end

function Shooting.swatNear(player: Player, pos: Vector3, radius: number): number
	local n = 0
	local now = workspace:GetServerTimeNow()
	for _, bug in BugService.BugsOf(player) do
		local bp = BugPath.Position(bug, now)
		if bp and (bp - pos).Magnitude <= radius and BugService.Swat(player, bug, "Fruit") then
			n += 1
		end
	end
	return n
end

-- a cartoon BOOM: everything near flies away from it (no fire, no damage)
function Shooting.explode(player: Player, pos: Vector3, w, dmg: number?)
	WeaponState.fx:FireAllClients("Boom", pos, w.Blast)
	local R = w.Blast
	for _, d in RagdollService.Dummies() do
		local t = d.Parent and (d:FindFirstChild("UpperTorso") or WeaponState.rootOf(d)) :: BasePart?
		if t and (t.Position - pos).Magnitude <= R then
			local k = 1 - 0.5 * (t.Position - pos).Magnitude / R
			Shooting.hitModel(player, d, t, t.Position - pos, w.Push * k, w.Up * k, w.Icon, dmg and dmg * k)
		end
	end
	for _, other in Players:GetPlayers() do
		local r = other ~= player and WeaponState.rootOf(other.Character)
		if r and (r.Position - pos).Magnitude <= R then
			local k = 1 - 0.5 * (r.Position - pos).Magnitude / R
			Shooting.hitModel(player, other.Character :: Model, r, r.Position - pos, w.Push * k, w.Up * k, w.Icon)
		end
	end
	Shooting.swatNear(player, pos, R)
end

-- a shot flown by the server: straight (Gravity 0) or an arc that lands on the aim point
function Shooting.shoot(
	player: Player,
	key: string,
	from: Vector3,
	aim: Vector3,
	onHit: (Vector3, RaycastResult?, BasePart) -> ()
)
	local w = WeaponState.W[key]
	local d = aim - from
	if d.Magnitude < 1 then
		d = Vector3.new(0, 0, -10)
	end
	if d.Magnitude > w.Range then
		d = d.Unit * w.Range
	end
	local src = ServerStorage.RagdollWeapons:FindFirstChild(w.Shot or (key == "Slingshot" and "Pebble" or key))
	local mesh = src and (src:IsA("BasePart") and src or src:FindFirstChildWhichIsA("BasePart", true))
	local proj: BasePart
	if mesh then
		proj = mesh:Clone()
		for _, c in proj:GetChildren() do
			if not (c:IsA("SpecialMesh") or c:IsA("SurfaceAppearance")) then
				c:Destroy()
			end
		end
	else
		proj = Instance.new("Part")
		proj.Shape = Enum.PartType.Ball
		proj.Size = Vector3.new(0.6, 0.6, 0.6)
	end
	if key == "Slingshot" then
		proj.Size = proj.Size * 2.2 -- (the pebble model is tiny)
	end
	proj.Anchored = true
	proj.CanCollide = false
	proj.CanQuery = false
	proj.CanTouch = false
	proj.Parent = WeaponState.flying
	if key == "Rocket" then
		local a = Instance.new("Attachment")
		a.Parent = proj
		local pe = Instance.new("ParticleEmitter") -- a cartoon smoke trail
		pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
		pe.Rate = 60
		pe.Lifetime = NumberRange.new(0.4, 0.7)
		pe.Speed = NumberRange.new(1, 3)
		pe.Size = NumberSequence.new(0.8, 2.2)
		pe.Transparency = NumberSequence.new(0.2, 1)
		pe.Color = ColorSequence.new(Color3.fromRGB(240, 240, 240))
		pe.Parent = a
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { WeaponState.flying }
	if player.Character then
		table.insert(ignore, player.Character)
	end
	local bugs = workspace:FindFirstChild("SkyTreeBugs")
	if bugs then
		table.insert(ignore, bugs)
	end
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = false
	local g = w.Gravity or 0
	local vel
	if g > 0 then
		local tau = math.clamp(d.Magnitude / w.Speed, 0.1, 1.6)
		vel = d / tau + Vector3.new(0, 0.5 * g * tau, 0)
	else
		vel = d.Unit * w.Speed
	end
	local pos = from
	local born = os.clock()
	local life = w.Life or 2.5
	local conn
	local function done(at: Vector3, hit: RaycastResult?)
		if conn then
			conn:Disconnect()
			conn = nil
		end
		onHit(at, hit, proj)
	end
	conn = RunService.Heartbeat:Connect(function(dt)
		if not proj.Parent then
			if conn then
				conn:Disconnect()
			end
			return
		end
		local nextPos = pos + vel * dt
		vel += Vector3.new(0, -g * dt, 0)
		-- your bugs on the way
		if player.Parent then
			local now = workspace:GetServerTimeNow()
			for _, bug in BugService.BugsOf(player) do
				local bp = BugPath.Position(bug, now)
				if bp then
					local ab = nextPos - pos
					local k = ab:Dot(ab) > 1e-6 and math.clamp((bp - pos):Dot(ab) / ab:Dot(ab), 0, 1) or 0
					if (bp - (pos + ab * k)).Magnitude <= 4.5 then
						done(bp, nil)
						return
					end
				end
			end
		end
		local hit = workspace:Raycast(pos, nextPos - pos, params)
		if hit then
			done(hit.Position, hit)
			return
		end
		pos = nextPos
		local look = vel.Magnitude > 0.1 and vel.Unit or Vector3.zAxis
		proj.CFrame = CFrame.lookAt(pos, pos + look)
			* (key == "Bomb" and CFrame.Angles((os.clock() - born) * 9, 0, 0) or CFrame.new())
		if os.clock() - born > life then
			done(pos, nil)
		end
	end)
end

return Shooting
