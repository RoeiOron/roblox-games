--!strict
-- Races are for flying: walking players are sent back.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local FlightPath = require(ReplicatedStorage.Shared.logic.FlightPath)
local CaveShape = require(ReplicatedStorage.Shared.logic.CaveShape)
local DataService = require(script.Parent.Parent.data.DataService)
local LaunchService = require(script.Parent.Parent.launch.LaunchService)
local F = Config.Flight

local FlightState = require(script.Parent.FlightState)
local FlightHelpers = require(script.Parent.FlightHelpers)
local StartAndCheckpoints = require(script.Parent.StartAndCheckpoints)
local BottleHug = require(script.Parent.BottleHug)

local WalkingRule = {}

-- On-foot rule: walking down the launch lane or inside a race cave (without launching / flying) sends you back
local walkStrikes: { [Player]: number } = {}

local function insideRaceCave(position: Vector3): (string?, any?)
	for courseId, course in pairs(F.Courses) do
		if course.World and course.Cave and not course.NoWalkCheck then
			local path = FlightPath.For(course)
			local p = path:Local(position) -- (R, Y, D)
			if p.Z > 8 and p.Z < path.Length - 8 then
				local W, H = CaveShape.Size(course.Cave, p.Z)
				if math.abs(p.X) < W and math.abs(p.Y) < H then
					return courseId, course
				end
			end
		end
	end
	return nil, nil
end

function WalkingRule.checkWalkers()
	local zones = CollectionService:GetTagged(Config.Tags.Zone or "Zone")
	for _, player in ipairs(Players:GetPlayers()) do
		local character, humanoid, root = FlightHelpers.rootOf(player)
		local ok = character ~= nil and humanoid ~= nil and root ~= nil
		if
			ok
			and not FlightState.sessions[player]
			and FlightState.hubMode[player] == nil
			and LaunchService.GetState(player) == "idle"
			and DataService.Get(player)
		then
			local grounded = (humanoid :: Humanoid).FloorMaterial ~= Enum.Material.Air
			local position = (root :: BasePart).Position
			local where: string? = nil
			local worldId: string? = nil
			if grounded then
				for _, zone in ipairs(zones) do
					if zone:IsA("BasePart") then
						local p = zone.CFrame:PointToObjectSpace(position)
						local half = zone.Size / 2
						if math.abs(p.X) <= half.X and math.abs(p.Z) <= half.Z and p.Y > -2 and p.Y < 12 then
							where = "lane"
							break
						end
					end
				end
				if not where then
					local _, course = insideRaceCave(position)
					if course then
						where = "cave"
						worldId = course.World
					end
				end
			end
			if where then
				walkStrikes[player] = (walkStrikes[player] or 0) + 1
				if walkStrikes[player] >= 2 then
					walkStrikes[player] = nil
					if where == "cave" and worldId and F.Worlds[worldId] then
						BottleHug.placeAt(player, F.Worlds[worldId].Arrive)
						StartAndCheckpoints.send(player, { kind = "Arrive", world = worldId })
					else
						BottleHug.placeAt(player, F.HubReturn)
					end
					StartAndCheckpoints.send(player, { kind = "WalkBack" })
				end
			else
				walkStrikes[player] = nil
			end
		else
			walkStrikes[player] = nil
		end
	end
end

return WalkingRule
