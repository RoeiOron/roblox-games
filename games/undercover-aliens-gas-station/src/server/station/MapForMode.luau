--!strict
-- MapForMode: keeps only the map this server needs. Lobby servers park the gas station in
-- ServerStorage (players never download it); game servers park the lobby.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Mode = require(ReplicatedStorage.Shared.logic.Mode)

local parked = ServerStorage:FindFirstChild("ParkedMap") or Instance.new("Folder")
parked.Name = "ParkedMap"
parked.Parent = ServerStorage

local remove = if Mode.isLobby() then { "Station" } else { "Lobby" }
for _, name in remove do
	local m = Workspace:FindFirstChild(name)
	if m then
		m.Parent = parked
	end
end

return nil
