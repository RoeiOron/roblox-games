--!strict
-- Where a thief lands.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local B = Config.Bully

local ThiefState = require(script.Parent.ThiefState)
type Trunk = { c: Vector3, r: number, base: number }
type Climb = { trunk: Trunk, a: number, y: number, R: number, bottom: number }
type Bully = ThiefState.Bully

local ThiefLook = require(script.Parent.ThiefLook)

local ThiefSpawn = {}

-- spawn: they drop from the sky and STOMP down where you can see them
local function groundAt(p: Vector3, skip: { Instance }): number?
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = skip
	local hit = workspace:Raycast(p + Vector3.new(0, 30, 0), Vector3.new(0, -120, 0), rp)
	return hit and hit.Position.Y or nil
end
function ThiefSpawn.spawnThief(target: Player, mode: string, land: Vector3, tier: number, plot: Model?): Bully?
	local char = target.Character
	local root = ThiefState.rootOf(char)
	if not (ThiefState.R and root and char) then
		return nil
	end
	local skip: { Instance } = { ThiefState.R.DummyFolder() :: any }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(skip, p.Character)
		end
	end
	local gy = groundAt(land, skip) or (root.Position.Y - 3)
	local from = Vector3.new(land.X, gy + ThiefState.DROP, land.Z)
	local look = Vector3.new(root.Position.X, from.Y, root.Position.Z)
	if (look - from).Magnitude < 0.5 then
		look = from + Vector3.new(0, 0, 1)
	end
	local scale = Config.BullyStat("Scale", tier)
	local hp = mode == "Tutorial" and B.TutorialHealth or math.floor(Config.BullyStat("Health", tier))
	local fruit = Config.Trees[tier] and Config.Trees[tier].Fruit or "Apple"
	local name = (ThiefState.FRUIT_ICON[fruit] or "😠")
		.. " "
		.. string.upper(fruit)
		.. (B.Christmas and " ELF 😈" or " THIEF")
	local m = ThiefState.R.SpawnExtra(CFrame.lookAt(from, look), scale, {
		Boss = true,
		MaxHealth = hp,
		Health = hp,
		BaseColor = B.Colors[tier] or B.Colors[1],
		BossFor = target.UserId,
		BossMode = mode,
		BossTier = tier,
		DummyName = name,
	})
	if not m then
		return nil
	end
	m.Name = "Thief"
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = B.WalkSpeed
	end
	local now = os.clock()
	local b: Bully = {
		model = m,
		target = target,
		plot = plot,
		mode = mode,
		tier = tier,
		scale = scale,
		t0 = now,
		life = mode == "Tutorial" and B.TutorialLife or (mode == "Raid" and B.RaidLife or B.TrollLife),
		state = "Drop",
		readyAt = now + 99,
		down = false,
		shoved = mode ~= "Tutorial",
		punches = 0,
		hits = 0,
		lastPunch = 0,
		lastSay = 0,
		lastTaunt = now,
		done = false,
		stolen = {},
		cap = math.floor(Config.BullyStat("Basket", tier)),
		poise = 0,
		poiseT = 0,
		groundY = gy,
		maxHp = hp,
		name = name,
	}
	ThiefState.bullies[m] = b
	ThiefLook.dress(b)
	return b
end

-- a spot in front of a player that they can see (nothing big in between)
function ThiefSpawn.frontSpot(root: BasePart, dist: number): Vector3
	local look = ThiefState.flat(root.CFrame.LookVector)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local skip: { Instance } = { ThiefState.R.DummyFolder() :: any }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(skip, p.Character)
		end
	end
	rp.FilterDescendantsInstances = skip
	local eye = root.Position + Vector3.new(0, 2, 0)
	for _, ang in { 0, 0.45, -0.45, 0.9, -0.9, 1.5, -1.5, 2.4, -2.4, math.pi } do
		local dir = CFrame.Angles(0, ang, 0):VectorToWorldSpace(look)
		local p = root.Position + dir * dist
		if not workspace:Raycast(eye, (p + Vector3.new(0, 2, 0)) - eye, rp) then
			return p
		end
	end
	return root.Position + look * dist
end

return ThiefSpawn
