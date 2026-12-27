--!strict
-- Builds the whole map when the server starts, from settings and simple parts.
-- Changing a stage or the size of a plate needs no work in Studio, and the place file stays small.

local Server = script.Parent.Parent
local ConveyorBuilder = require(Server.world.ConveyorBuilder)
local GriddleBuilder = require(Server.world.GriddleBuilder)
local GroundBuilder = require(Server.world.GroundBuilder)
local PlateBuilder = require(Server.world.PlateBuilder)
local Sky = require(Server.world.Sky)
local SpawnBuilder = require(Server.world.SpawnBuilder)
local StallBuilder = require(Server.world.StallBuilder)

local MapBuilder = {}

local function folder(name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = workspace
	return f
end

function MapBuilder.build()
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
	local map = folder("Map")
	GroundBuilder.build(map)
	SpawnBuilder.build(map)
	StallBuilder.build(map)
	ConveyorBuilder.build(map)
	GriddleBuilder.build(folder("Zones"))
	PlateBuilder.build(map, folder("Plates"))
	Sky.build()
end

return MapBuilder
