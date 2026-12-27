--!strict
-- Runs a function for every player: the ones already here and everyone who joins later.
-- Without the first part, whoever joins while the server is still starting would be missed.

local Players = game:GetService("Players")

local PlayerJoin = {}

function PlayerJoin.onEach(callback: (Player) -> ())
	Players.PlayerAdded:Connect(callback)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(callback, player)
	end
end

return PlayerJoin
