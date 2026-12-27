--!strict
-- The boost one player buys for the whole server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Format = require(ReplicatedStorage.Shared.logic.Format)
local StateService = require(script.Parent.Parent.data.StateService)

local ShopState = require(script.Parent.ShopState)

local ServerBoost = {}

-- SERVER BOOST: 2x Fizz for every player on this server (ShakeService.BuildContext / HudController read it)
function ServerBoost.ServerBoostActive(): boolean
	return ShopState.serverBoostEnds > os.time()
end

-- Starts or extends the boost, replicates the end time as session `serverBoostEnds` and tells everyone who bought it.
function ServerBoost.StartServerBoost(buyer: Player?, seconds: number)
	local now = os.time()
	ShopState.serverBoostEnds = math.max(now, ShopState.serverBoostEnds) + seconds
	for _, other in ipairs(Players:GetPlayers()) do
		StateService.SetSession(other, "serverBoostEnds", ShopState.serverBoostEnds)
		ShopState.notify(
			other,
			ShopState.fill(
				ShopState.T.ServerBoostGranted,
				{
					name = if buyer then buyer.DisplayName else "Someone",
					time = Format.Time(ShopState.serverBoostEnds - now),
				}
			),
			"Good"
		)
	end
end

return ServerBoost
