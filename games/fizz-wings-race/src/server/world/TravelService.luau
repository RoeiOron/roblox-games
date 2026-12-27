--!strict
-- Teleport + worlds. Server decides everything.
--   Teleport remote  key = a Config.SpawnPoints key ("Spawn", "ShakeZone", "LaunchPads", "EggShop") or
--                    Config.Teleport.WorldKeyPrefix .. worldId ("World1", "World2"...)
--                    or "Pad<tier>"
--   Blocked while launchState is not "idle" (on a pad, charging, flying, landed, exploded). Nothing that LaunchService
--   owns is touched. Cooldown Config.TeleportCooldownSeconds after a successful teleport.
--   Worlds: from Config.Worlds only. Not Built -> COMING SOON toast; locked (worldUnlocked < id and Fizz < UnlockFizz)
--   -> toast with the requirement; otherwise the player lands on the world's SpawnName, worldUnlocked / currentWorld are
--   updated and saved. Plaza places set currentWorld = Config.Teleport.PlazaWorld.
--   Portal-tagged parts (attribute WorldId = target world) teleport on touch (per-player cooldown).
--   On join / respawn: an invalid currentWorld falls back to the plaza world; a player whose currentWorld is not the
--   plaza world is put back at that world's spawn.
--
-- API
--   TravelService.Teleport(player, key, fromPortal?) -> boolean
--   TravelService.ParseWorldKey(key) -> number?

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local DataService = require(script.Parent.Parent.data.DataService)
local TelemetryService = require(script.Parent.Parent.analytics.TelemetryService)
local MapService = require(script.Parent.MapService)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local StateService = require(script.Parent.Parent.data.StateService)
local Training = require(ReplicatedStorage.Shared.settings.features.TrainingConfig)
local TrainingService = require(script.Parent.Parent.shaking.TrainingService)

local T = Config.Teleport

local TravelService = { Priority = 15 }

local lastTeleport: { [Player]: number } = {}
local lastPortal: { [Player]: number } = {}
local moving: { [Player]: boolean } = {}
local playerConnections: { [Player]: { RBXScriptConnection } } = {}
local portalConnections: { [Instance]: RBXScriptConnection } = {}

local function fill(template: string, values: { [string]: string }): string
	return (string.gsub(template, "{(%w+)}", function(key)
		return values[key]
	end))
end

local function notify(player: Player, text: string, kind: string)
	RemoteService.Fire("Notify", player, text, kind)
end

local function liveCharacter(player: Player): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	if not character then
		return nil, nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not (root and root:IsA("BasePart")) then
		return nil, nil, nil
	end
	return character, humanoid, root
end

-- studs from the floor to the HumanoidRootPart centre when standing
local function rootOffset(humanoid: Humanoid, root: BasePart): number
	if humanoid.RigType == Enum.HumanoidRigType.R15 then
		return humanoid.HipHeight + root.Size.Y / 2
	end
	return root.Size.Y / 2 + 2
end

local function blockedText(player: Player): string?
	local state = StateService.GetSession(player, "launchState")
	if type(state) ~= "string" or state == "idle" then
		return nil
	end
	return if state == "pad" then Config.Toasts.TeleportBusyPad else Config.Toasts.TeleportBusyLaunch
end

local function parseWorld(key: string): number?
	local prefix = T.WorldKeyPrefix
	if string.sub(key, 1, #prefix) ~= prefix then
		return nil
	end
	local digits = string.sub(key, #prefix + 1)
	if #digits == 0 or #digits > 3 or not string.match(digits, "^%d+$") then
		return nil
	end
	return tonumber(digits)
end
TravelService.ParseWorldKey = parseWorld

-- "Pad3" -> 3 (a tier that exists in TrainingConfig), anything else -> nil
local function parsePad(key: string): number?
	local digits = string.match(key, "^Pad(%d)$")
	local tier = if digits then tonumber(digits) else nil
	if tier and Training.Tiers[tier] then
		return tier
	end
	return nil
end

-- the tile of a training pad in the live map (backups in ServerStorage keep the tag, so only parts inside workspace count)
local function padTile(tier: number): BasePart?
	for _, tile in ipairs(CollectionService:GetTagged(Training.Tag)) do
		if tile:IsA("BasePart") and tile:IsDescendantOf(workspace) and tile:GetAttribute("Tier") == tier then
			return tile
		end
	end
	return nil
end

local function moveTo(player: Player, part: BasePart): boolean
	local _, humanoid, root = liveCharacter(player)
	if not humanoid or not root then
		return false
	end
	local position =
		Vector3.new(part.Position.X, part.Position.Y + part.Size.Y / 2 + rootOffset(humanoid, root), part.Position.Z)
	if workspace.StreamingEnabled then
		pcall(function()
			player:RequestStreamAroundAsync(position, T.StreamTimeoutSeconds)
		end)
	end
	local character, _, liveRoot = liveCharacter(player)
	if not character or not liveRoot or blockedText(player) then
		return false -- died, left or stepped onto a pad while the map streamed in
	end
	liveRoot.AssemblyLinearVelocity = Vector3.zero
	liveRoot.AssemblyAngularVelocity = Vector3.zero
	character:PivotTo(CFrame.new(position) * part.CFrame.Rotation)
	return true
end

function TravelService.Teleport(player: Player, key: string, fromPortal: boolean?): boolean
	local profile = DataService.Get(player)
	if not profile or moving[player] then
		return false
	end
	local worldId = parseWorld(key)
	local padTier = if worldId then nil else parsePad(key)
	local placeName: any = nil
	if not worldId and not padTier then
		placeName = (Config.SpawnPoints :: any)[key]
		if type(placeName) ~= "string" then
			return false -- unknown key: ignored
		end
	end

	local blocked = blockedText(player)
	if blocked then
		if not fromPortal then
			notify(player, blocked, "Error")
		end
		return false
	end

	local spawnName: string
	local targetWorld: number
	local unlock = false
	if worldId then
		local world = Config.Worlds[worldId]
		if not world then
			return false
		end
		if not world.Built then
			notify(player, Config.Toasts.ComingSoon, "Default")
			return false
		end
		local unlocked = profile.worldUnlocked >= worldId
			or Formulas.CanUnlockWorld(worldId, profile.fizz, profile.rebirths)
		if not unlocked then
			notify(
				player,
				fill(Config.Toasts.WorldLocked, { fizz = Format.Number(world.UnlockFizz), name = world.Name }),
				"Error"
			)
			return false
		end
		spawnName, targetWorld, unlock = world.SpawnName, worldId, true
	elseif padTier then
		if not TrainingService.IsUnlocked(player, padTier) then
			notify(player, fill(Training.Ui.LockedToast, { mult = tostring(Training.Tiers[padTier].Mult) }), "Error")
			return false
		end
		spawnName, targetWorld = key, T.PlazaWorld -- spawnName is only a label here, the part is the pad tile below
	else
		spawnName, targetWorld = placeName :: string, T.PlazaWorld
	end

	if os.clock() - (lastTeleport[player] or -math.huge) < Config.TeleportCooldownSeconds then
		if not fromPortal then
			notify(player, Config.Toasts.TeleportCooldown, "Error")
		end
		return false
	end
	local part = if padTier then padTile(padTier) else MapService.GetSpawnPoint(spawnName)
	if not part then
		warn(`[TravelService] No SpawnPoint named "{spawnName}"`)
		notify(player, Config.Toasts.TeleportFailed, "Error")
		return false
	end

	moving[player] = true
	local moved = moveTo(player, part)
	moving[player] = nil
	if not moved then
		if not fromPortal then
			notify(player, Config.Toasts.TeleportFailed, "Error")
		end
		return false
	end
	lastTeleport[player] = os.clock()

	local saveNeeded = false
	DataService.Update(player, function(p)
		if unlock and p.worldUnlocked < targetWorld then
			p.worldUnlocked = targetWorld
			saveNeeded = true
		end
		if p.currentWorld ~= targetWorld then
			p.currentWorld = targetWorld
			saveNeeded = true
		end
	end)
	if saveNeeded then
		task.spawn(DataService.SaveNow, player)
	end
	return true
end

-- Portals
local function onPortalTouched(portal: BasePart, hit: BasePart)
	local character = hit:FindFirstAncestorOfClass("Model")
	local player = character and Players:GetPlayerFromCharacter(character)
	if not player or not DataService.Get(player) then
		return
	end
	local now = os.clock()
	if now - (lastPortal[player] or -math.huge) < T.PortalTouchCooldownSeconds then
		return
	end
	lastPortal[player] = now
	local worldId = portal:GetAttribute("WorldId")
	if type(worldId) ~= "number" then
		return
	end
	TravelService.Teleport(player, T.WorldKeyPrefix .. tostring(worldId), true)
end

local function watchPortal(instance: Instance)
	if not instance:IsA("BasePart") or portalConnections[instance] or not instance:IsDescendantOf(workspace) then
		return
	end
	portalConnections[instance] = instance.Touched:Connect(function(hit)
		onPortalTouched(instance, hit)
	end)
end

-- Join / respawn
local function sanitizeWorld(player: Player, profile: any)
	local world = Config.Worlds[profile.currentWorld]
	if not world or not world.Built or profile.currentWorld > profile.worldUnlocked then
		DataService.Update(player, function(p)
			p.currentWorld = T.PlazaWorld
		end)
	end
end

local function onCharacterAdded(player: Player, character: Model)
	local profile = DataService.WaitFor(player)
	if not profile or player.Character ~= character then
		return
	end
	sanitizeWorld(player, profile)
	local worldId = profile.currentWorld
	if worldId == T.PlazaWorld then
		return -- the normal spawn is in the plaza
	end
	local world = Config.Worlds[worldId]
	if not world or not world.Built then
		return
	end
	character:WaitForChild("HumanoidRootPart", T.CharacterWaitSeconds)
	local part = MapService.GetSpawnPoint(world.SpawnName)
	if part and player.Character == character then
		moveTo(player, part)
	end
end

local function addPlayer(player: Player)
	local connection = player.CharacterAdded:Connect(function(character)
		task.spawn(onCharacterAdded, player, character)
	end)
	playerConnections[player] = { connection }
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end
end

local function removePlayer(player: Player)
	for _, connection in ipairs(playerConnections[player] or {}) do
		connection:Disconnect()
	end
	playerConnections[player] = nil
	lastTeleport[player] = nil
	lastPortal[player] = nil
	moving[player] = nil
end

-- Lifecycle
function TravelService:Init() end

-- the blue pad at the back of every tier start platform (tag "HomePad"): step on it -> the lobby
-- spawn
local homeCooldown: { [Player]: number } = {}
local function onHomePad(hit: BasePart)
	local character = hit.Parent
	local player = character and Players:GetPlayerFromCharacter(character)
	if not player then
		return
	end
	local now = os.clock()
	if now - (homeCooldown[player] or -math.huge) < 2 then
		return
	end
	homeCooldown[player] = now
	local root = (character :: Model):FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") and not root.Anchored then
		(character :: Model):PivotTo(Config.Flight.Tunnels.LobbyArrive)
		root.AssemblyLinearVelocity = Vector3.zero
	end
end
local function watchHomePad(instance: Instance)
	if instance:IsA("BasePart") and instance:IsDescendantOf(workspace) then
		instance.Touched:Connect(onHomePad)
	end
end

function TravelService:Start()
	for _, pad in ipairs(CollectionService:GetTagged("HomePad")) do
		watchHomePad(pad)
	end
	CollectionService:GetInstanceAddedSignal("HomePad"):Connect(watchHomePad)
	Players.PlayerRemoving:Connect(function(player)
		homeCooldown[player] = nil
	end)
	for _, instance in ipairs(CollectionService:GetTagged(Config.Tags.Portal)) do
		watchPortal(instance)
	end
	CollectionService:GetInstanceAddedSignal(Config.Tags.Portal):Connect(watchPortal)
	CollectionService:GetInstanceRemovedSignal(Config.Tags.Portal):Connect(function(instance)
		local connection = portalConnections[instance]
		if connection then
			connection:Disconnect()
			portalConnections[instance] = nil
		end
	end)

	Players.PlayerAdded:Connect(addPlayer)
	for _, player in ipairs(Players:GetPlayers()) do
		addPlayer(player)
	end
	Players.PlayerRemoving:Connect(removePlayer)

	DataService.OnLoaded(sanitizeWorld)

	RemoteService.Connect("Teleport", function(player, key: any)
		if RemoteService.Is.String(key, 32) then
			TravelService.Teleport(player, key :: string, false)
			local dest = if Config.SpawnPoints[key] ~= nil then key :: string else "Other"
			TelemetryService.Count(player, "TeleportUsed", 1, TelemetryService.Fields(player, dest))
		end
	end)
end

return TravelService
