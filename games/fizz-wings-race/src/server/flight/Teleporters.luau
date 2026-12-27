--!strict
-- Portals to each level and what they need.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local PortalLayout = require(ReplicatedStorage.Shared.logic.PortalLayout)
local DataService = require(script.Parent.Parent.data.DataService)
local LaunchService = require(script.Parent.Parent.launch.LaunchService)
local F = Config.Flight

local FlightState = require(script.Parent.FlightState)
local FlightHelpers = require(script.Parent.FlightHelpers)
local StartAndCheckpoints = require(script.Parent.StartAndCheckpoints)
local BottleHug = require(script.Parent.BottleHug)
local FlightEnd = require(script.Parent.FlightEnd)

local Teleporters = {}

-- Teleporter + start
function Teleporters.SendToStart(player: Player, courseId: string): boolean
	local course = F.Courses[courseId]
	local character, humanoid, root = FlightHelpers.rootOf(player)
	if not course or not character or not humanoid or not root then
		return false
	end
	if LaunchService.GetState(player) ~= "idle" then
		return false
	end
	local portal = FlightEnd.portalOf(courseId)
	if portal then -- Portal Line: in front of the level's portal in the lobby
		BottleHug.placeAt(player, PortalLayout.ReturnCFrame(portal))
		return true
	end
	if course.World then -- world levels start from their platform in the world's cave
		BottleHug.placeAt(player, F.Worlds[course.World].Arrive)
		StartAndCheckpoints.send(player, { kind = "Arrive", world = course.World })
		return true
	elseif course.Path then -- old tunnel levels start from the lobby doors
		BottleHug.placeAt(player, F.Tunnels.LobbyArrive)
		return true
	end
	local st = course.Start
	local arrive = FlightHelpers.localCF(course, 0, st.Tower + 3, st.ArriveD)
	BottleHug.placeAt(player, arrive)
	return true
end

-- SOFT LAUNCH: a tier portal's trigger carries NeedRebirths (TierPortals); the server refuses a player with fewer rebirths (the red wall is only the client's view)
local function rebirthsOk(player: Player, trigger: Instance): boolean
	local need = trigger:GetAttribute("NeedRebirths")
	if type(need) ~= "number" or need <= 0 then
		return true
	end
	local profile = DataService.Get(player)
	return profile ~= nil and (tonumber((profile :: any).rebirths) or 0) >= need
end

function Teleporters.checkTeleporters()
	local now = os.clock()
	for _, trigger in ipairs(CollectionService:GetTagged(F.TeleportTag)) do
		if not trigger:IsA("BasePart") or not trigger:IsDescendantOf(workspace) then
			continue
		end
		local courseId = trigger:GetAttribute("FlightCourse")
		local goTo = trigger:GetAttribute("TeleportTo") -- "Lobby" (main lobby) | "Meadow" (Sky Meadow) | "Farm" (launch lane) | "Hub" (plaza) | a world id
		if type(courseId) ~= "string" and type(goTo) ~= "string" then
			continue
		end
		for _, player in ipairs(Players:GetPlayers()) do
			local _, _, root = FlightHelpers.rootOf(player)
			if root and (FlightState.teleportCooldown[player] or 0) <= now then
				local p = trigger.CFrame:PointToObjectSpace(root.Position)
				local half = trigger.Size / 2
				if math.abs(p.X) <= half.X and math.abs(p.Z) <= half.Z and math.abs(p.Y) <= half.Y + 2 then
					FlightState.teleportCooldown[player] = now + 2
					if
						DataService.Get(player)
						and LaunchService.GetState(player) == "idle"
						and rebirthsOk(player, trigger)
					then
						if goTo == "Lobby" and F.Tunnels then
							BottleHug.placeAt(player, F.Tunnels.LobbyArrive)
						elseif goTo == "Meadow" and F.Meadow then
							BottleHug.placeAt(player, F.Meadow.Arrive)
						elseif goTo == "Hub" then
							BottleHug.placeAt(player, F.HubReturn)
						elseif goTo == "Farm" and F.FarmArrive then
							BottleHug.placeAt(player, F.FarmArrive) -- the launch lane (the old plaza): shake, launch, eggs, bottles
						elseif F.Worlds and F.Worlds[goTo] then
							BottleHug.placeAt(player, F.Worlds[goTo].Arrive)
							StartAndCheckpoints.send(player, { kind = "Arrive", world = goTo })
						elseif type(courseId) == "string" then
							Teleporters.SendToStart(player, courseId)
						end
					end
				end
			end
		end
	end
end

return Teleporters
