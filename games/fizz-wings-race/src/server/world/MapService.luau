--!strict
-- Fix: run require(game.ServerStorage.Tools.MapBuilder).Build() in Edit mode and save.
--
-- API
--   MapService.GetSpawnPoint(name) -> BasePart?          name = value in Config.SpawnPoints
--   MapService.GetLaneStart(worldId) -> Vector3?         lane center at ground level, zones run along Config.Map.LaneDirection
--   MapService.GetLaunchPad(worldId, padIndex) -> BasePart?
--   MapService.IsHealthy() -> boolean

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.settings)

local TAGS = Config.Tags

local MapService = { Priority = 5 }

local healthy = true

local function inWorkspace(inst: Instance): boolean
	return inst:IsDescendantOf(workspace)
end

local function tagged(tagName: string): { Instance }
	local list = {}
	for _, inst in ipairs(CollectionService:GetTagged(tagName)) do
		if inWorkspace(inst) then
			table.insert(list, inst)
		end
	end
	return list
end

local function problem(text: string)
	healthy = false
	warn("[MapService] " .. text)
end

-- Checks the tag count and that every tagged instance has the attributes.
local function check(tagName: string, expected: number?, attributes: { string }?): { Instance }
	local list = tagged(tagName)
	if #list == 0 then
		problem(`No parts tagged "{tagName}"`)
		return list
	end
	if expected and #list ~= expected then
		problem(`Tag "{tagName}": expected {expected}, found {#list}`)
	end
	for _, inst in ipairs(list) do
		for _, attribute in ipairs(attributes or {}) do
			if inst:GetAttribute(attribute) == nil then
				problem(`{inst:GetFullName()} (tag "{tagName}") is missing attribute {attribute}`)
			end
		end
	end
	return list
end

-- Every value in `wanted` must appear as attribute `attribute` on one of `list`.
local function checkCoverage(tagName: string, list: { Instance }, attribute: string, wanted: { any })
	local present = {}
	for _, inst in ipairs(list) do
		local value = inst:GetAttribute(attribute)
		if value ~= nil then
			present[value] = true
		end
	end
	for _, value in ipairs(wanted) do
		if not present[value] then
			problem(`Tag "{tagName}": nothing has {attribute} = {value}`)
		end
	end
end

function MapService.Validate(): boolean
	healthy = true

	local builtWorlds = 0
	local zoneCount = 0
	local portalTargets = {}
	for worldId, world in pairs(Config.Worlds) do
		if world.Built then
			builtWorlds += 1
			zoneCount += #world.Zones
			if Config.Worlds[worldId + 1] then
				table.insert(portalTargets, worldId + 1)
			end
		end
	end

	local laneOff = Config.Map.LaneArchived == true -- the Launch Lane is archived: no pads, zones or LaunchPads spawn point
	if not laneOff then
		check(TAGS.LaunchPad, Config.Launch.PadCount * builtWorlds, { "PadIndex" })
	end
	-- event bottles / eggs (Event = "<name>") have no pad / no fixed stand: the event builds its own at runtime
	local padBottles = 0
	for _, bottle in ipairs(Config.Bottles) do
		if not bottle.Event then
			padBottles += 1
		end
	end

	local eggIds = {}
	for _, egg in ipairs(Config.Eggs) do
		if not egg.Event then
			table.insert(eggIds, egg.Id)
		end
	end
	checkCoverage(TAGS.EggStand, check(TAGS.EggStand, #eggIds, { "EggId" }), "EggId", eggIds)

	-- The Shake Zone (vending machine) is gone, no ShakeZone part expected any more
	if not laneOff then
		check(TAGS.Zone, zoneCount, { "ZoneIndex", "WorldId" })
	end
	if not Config.Flight.Lobby.Bridges then -- soft launch: the lane-end World-2 portal is gone (empty Map.Generated.Lane1.Portal2); the tier portals in the lobby replace it
		checkCoverage(TAGS.Portal, check(TAGS.Portal, #portalTargets, { "WorldId" }), "WorldId", portalTargets)
	end
	checkCoverage(
		TAGS.Leaderboard,
		check(TAGS.Leaderboard, #Config.Leaderboards.Order, { "BoardType" }),
		"BoardType",
		Config.Leaderboards.Order
	)
	-- The gray plaza (and its 5 fountain displays) is deleted, so no FountainDisplay parts are expected
	-- any more
	check(TAGS.TitanStatue, 1)

	local spawnNames = {}
	for key, name in pairs(Config.SpawnPoints) do
		if not (laneOff and key == "LaunchPads") then
			table.insert(spawnNames, name)
		end
	end
	checkCoverage(TAGS.SpawnPoint, check(TAGS.SpawnPoint, #spawnNames, { "Name" }), "Name", spawnNames)

	if healthy then
		print("[MapService] Map OK: every tag and attribute is in place")
	else
		warn("[MapService] Map has problems (see above). Run MapBuilder.Build() in Edit mode and save the place.")
	end
	return healthy
end

function MapService.IsHealthy(): boolean
	return healthy
end

function MapService.GetSpawnPoint(name: string): BasePart?
	for _, inst in ipairs(tagged(TAGS.SpawnPoint)) do
		if inst:GetAttribute("Name") == name and inst:IsA("BasePart") then
			return inst
		end
	end
	return nil
end

function MapService.GetLaneStart(worldId: number): Vector3?
	for _, inst in ipairs(tagged(TAGS.Zone)) do
		if inst:IsA("BasePart") and inst:GetAttribute("WorldId") == worldId and inst:GetAttribute("ZoneIndex") == 1 then
			-- zone 1's back edge, on top of the floor
			return inst.CFrame * Vector3.new(0, inst.Size.Y / 2, -inst.Size.Z / 2) -- local -Z = the lane's back (works for any lane direction)
		end
	end
	return nil
end

function MapService.GetLaunchPad(worldId: number, padIndex: number): BasePart?
	for _, inst in ipairs(tagged(TAGS.LaunchPad)) do
		if
			inst:IsA("BasePart")
			and inst:GetAttribute("PadIndex") == padIndex
			and (inst:GetAttribute("WorldId") or 1) == worldId
		then
			return inst
		end
	end
	return nil
end

function MapService:Init() end

function MapService:Start()
	MapService.Validate()
end

return MapService
