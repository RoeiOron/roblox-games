--!strict
-- Draws every player's equipped pets on this client only.
--   Source: player Attribute "EquippedPets" = "FizzyCat,LimeFox" (set by PetService). Models: ReplicatedStorage.PetModels.<id>
--   Pets follow behind their owner in a small arc (exponential lerp + bob), face the owner's direction, max Config.PetRender.MaxPerPlayer.
--   Other players' pets are hidden by the "Hide other players' pets" setting and removed from the world beyond CullDistance.
--   Pets are cleaned up when the player leaves; on respawn they snap to the new character.
--   Hidden while their owner's wings are open (FlightWings.Spread: course flights, hub glides).
--   Pets never enter the racing tiers: hidden while their owner is in a tier hub or one of its levels /
--   races
--   (Config.Lighting.Areas.Worlds, by X range, the same areas AreaLookController uses). They snap back next to the owner on the way out.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config: any = require(ReplicatedStorage.Shared.settings)
local SettingsController = require(script.Parent.Parent.ui.SettingsController)

local PetController = { Priority = 55 }

local R = Config.PetRender
local localPlayer = Players.LocalPlayer

type Pet = { id: string, model: Model, pos: Vector3, yaw: number, phase: number, base: number }
type Owner = {
	player: Player,
	pets: { Pet },
	culled: boolean,
	shown: boolean,
	snap: boolean,
	yaw: number,
	connections: { RBXScriptConnection },
}

local owners: { [Player]: Owner } = {}
local folder: Folder
local lastCull = -math.huge

-- Models
local function makePet(id: string, index: number): Pet?
	local models = ReplicatedStorage:FindFirstChild("PetModels")
	local template = models and models:FindFirstChild(id)
	if not (template and template:IsA("Model")) then
		return nil
	end
	local model = template:Clone()
	model.Name = id
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = true
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
		end
	end
	-- distance from the model's pivot up to... the bottom of the model, so pets stand on the ground
	local pivot = model:GetPivot()
	local boxCFrame, boxSize = model:GetBoundingBox()
	local base = boxSize.Y / 2 - pivot:ToObjectSpace(boxCFrame).Position.Y
	return { id = id, model = model, pos = Vector3.zero, yaw = 0, phase = index * 1.7, base = base }
end

local function setShown(owner: Owner, on: boolean)
	owner.shown = on
	for _, pet in ipairs(owner.pets) do
		pet.model.Parent = if on then folder else nil
	end
end

local function clear(owner: Owner)
	for _, pet in ipairs(owner.pets) do
		pet.model:Destroy()
	end
	table.clear(owner.pets)
	owner.shown = false
end

local function rebuild(owner: Owner)
	clear(owner)
	local text = owner.player:GetAttribute("EquippedPets")
	if type(text) ~= "string" then
		return
	end
	for id in string.gmatch(text, "[^,]+") do
		if #owner.pets >= R.MaxPerPlayer then
			break
		end
		local pet = makePet(id, #owner.pets + 1)
		if pet then
			table.insert(owner.pets, pet)
		end
	end
	owner.snap = true
end

-- Per-frame follow
local function lerpAngle(from: number, to: number, alpha: number): number
	local delta = (to - from + math.pi) % (2 * math.pi) - math.pi
	return from + delta * alpha
end

-- Root part and the distance from its centre down to the feet.
local function characterOf(player: Player): (BasePart?, number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (character and root and root:IsA("BasePart")) then
		return nil, 3
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	return root, if humanoid then humanoid.HipHeight + root.Size.Y / 2 else 3
end

-- the tier hubs and their levels / races (Config.Lighting.Areas.Worlds: X range, same as AreaLookController.areaAt)
local function inRacingTier(p: Vector3): boolean
	local areas: any = Config.Lighting and Config.Lighting.Areas
	if not (areas and areas.Worlds) then
		return false
	end
	for _, w in pairs(areas.Worlds) do
		if p.X >= w.MinX and p.X <= w.MaxX and p.Y > (w.MinY or -1e9) then
			return true
		end
	end
	return false
end

local function wanted(owner: Owner): boolean
	if owner.player ~= localPlayer and SettingsController.Get("hidePets") then
		return false
	end
	-- wings open (course flight / hub glide): the pets wait and snap back after (in tunnels they blocked the camera)
	local character = owner.player.Character
	local ownerRoot = character and character:FindFirstChild("HumanoidRootPart")
	if ownerRoot and ownerRoot:IsA("BasePart") and inRacingTier(ownerRoot.Position) then
		return false
	end
	local wings = character and character:FindFirstChild("FlightWings")
	if wings and wings:GetAttribute("Spread") == true then
		return false
	end
	-- any flight / boost / glide (the humanoid is platform-standing)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.PlatformStand then
		return false
	end
	return not owner.culled
end

local function step(owner: Owner, dt: number, now: number)
	local count = #owner.pets
	if count == 0 then
		return
	end
	local root, drop = characterOf(owner.player)
	local visible = root ~= nil and wanted(owner)
	if visible ~= owner.shown then
		setShown(owner, visible)
	end
	if not visible or not root then
		owner.snap = true
		return
	end

	local look = root.CFrame.LookVector
	if look.X * look.X + look.Z * look.Z > 0.05 then -- flying head first points up: keep the last heading
		owner.yaw = math.atan2(-look.X, -look.Z)
	end
	local base = Vector3.new(root.Position.X, root.Position.Y - drop, root.Position.Z)
	local rotation = CFrame.Angles(0, owner.yaw, 0)
	local follow = 1 - math.exp(-R.FollowRate * dt)
	local turn = 1 - math.exp(-R.TurnRate * dt)
	local middle = (count + 1) / 2
	for index, pet in ipairs(owner.pets) do
		local away = index - middle
		local target = base
			+ rotation:VectorToWorldSpace(Vector3.new(away * R.Side, 0, R.Back + math.abs(away) * R.ArcBack))
		if owner.snap or (pet.pos - target).Magnitude > R.SnapDistance then
			pet.pos = target
			pet.yaw = owner.yaw
		else
			pet.pos = pet.pos:Lerp(target, follow)
			pet.yaw = lerpAngle(pet.yaw, owner.yaw, turn)
		end
		local bob = math.sin(now * R.BobSpeed + pet.phase) * R.BobHeight
		pet.model:PivotTo(
			CFrame.new(pet.pos + Vector3.new(0, pet.base + R.Hover + bob, 0)) * CFrame.Angles(0, pet.yaw, 0)
		)
	end
	owner.snap = false
end

-- Other players' pets are drawn only within CullDistance, and at most Config.Perf.MaxPetModelsDrawn pet models are in the
-- world at once (your own first, then the closest owners)
local function updateCulling()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local budget: number = Config.Perf.MaxPetModelsDrawn
	local candidates: { { owner: Owner, distance: number } } = {}
	for _, owner in pairs(owners) do
		if owner.player == localPlayer then
			owner.culled = false
			budget -= #owner.pets
		else
			local root = characterOf(owner.player)
			local distance = if root then (root.Position - camera.CFrame.Position).Magnitude else math.huge
			owner.culled = true
			if distance <= R.CullDistance then
				table.insert(candidates, { owner = owner, distance = distance })
			end
		end
	end
	table.sort(candidates, function(a, b)
		return a.distance < b.distance
	end)
	for _, candidate in ipairs(candidates) do
		local count = #candidate.owner.pets
		if count <= budget then
			candidate.owner.culled = false
			budget -= count
		end
	end
end

-- Players
local function track(player: Player)
	if owners[player] then
		return
	end
	local owner: Owner = {
		player = player,
		pets = {},
		culled = false,
		shown = false,
		snap = true,
		yaw = 0,
		connections = {},
	}
	owners[player] = owner
	table.insert(
		owner.connections,
		player:GetAttributeChangedSignal("EquippedPets"):Connect(function()
			rebuild(owner)
		end)
	)
	table.insert(
		owner.connections,
		player.CharacterAdded:Connect(function()
			owner.snap = true
		end)
	)
	rebuild(owner)
end

local function untrack(player: Player)
	local owner = owners[player]
	if not owner then
		return
	end
	owners[player] = nil
	for _, connection in ipairs(owner.connections) do
		connection:Disconnect()
	end
	clear(owner)
end

function PetController:Init() end

function PetController:Start()
	folder = Instance.new("Folder")
	folder.Name = R.FolderName
	folder.Parent = workspace

	Players.PlayerAdded:Connect(track)
	Players.PlayerRemoving:Connect(untrack)
	for _, player in ipairs(Players:GetPlayers()) do
		track(player)
	end

	RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		if now - lastCull >= R.CullCheckSeconds then
			lastCull = now
			updateCulling()
		end
		for _, owner in pairs(owners) do
			step(owner, dt, now)
		end
	end)
end

return PetController
