--!strict
-- Mode: one place, two jobs.
--   Public servers  -> "Lobby": customize your alien, find a crew, get sent to a shift.
--   Reserved servers (made by the lobby's teleport) -> "Game": the gas station. Nobody can
--   join a running shift, because only the lobby's teleport can reach a reserved server.
-- Studio: workspace attribute "StudioMode" = "Lobby" | "Game" (default "Game").
-- The server decides once and publishes it as ReplicatedStorage attribute "Mode"; clients wait for it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Mode = {}

function Mode.get(): string
	local m = ReplicatedStorage:GetAttribute("Mode")
	if type(m) == "string" then
		return m
	end
	if RunService:IsServer() then
		local decided: string
		if RunService:IsStudio() then
			local s = Workspace:GetAttribute("StudioMode")
			decided = if s == "Lobby" then "Lobby" else "Game"
		elseif game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0 then
			decided = "Game"
		else
			decided = "Lobby"
		end
		ReplicatedStorage:SetAttribute("Mode", decided)
		return decided
	end
	while type(ReplicatedStorage:GetAttribute("Mode")) ~= "string" do
		ReplicatedStorage:GetAttributeChangedSignal("Mode"):Wait()
	end
	return ReplicatedStorage:GetAttribute("Mode") :: string
end

function Mode.isGame(): boolean
	return Mode.get() == "Game"
end

function Mode.isLobby(): boolean
	return Mode.get() == "Lobby"
end

return Mode
