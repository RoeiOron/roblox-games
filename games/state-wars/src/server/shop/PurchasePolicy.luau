--!strict
-- Paid random items are not sold where Roblox restricts them.

local Players = game:GetService("Players")

local PurchasePolicy = {}

-- paid random items: where Roblox restricts them (PolicyService), gem packs and pack bundles are not sold.
-- The answer is stored as the player attribute NoPaidRandom (true when restricted or when Roblox can't answer).
do
	local PolicyService = game:GetService("PolicyService")
	local function checkPolicy(p: Player)
		local ok, info = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(p)
		end)
		p:SetAttribute("NoPaidRandom", not ok or (info :: any).ArePaidRandomItemsRestricted == true)
	end
	Players.PlayerAdded:Connect(checkPolicy)
	for _, p in Players:GetPlayers() do
		task.spawn(checkPolicy, p)
	end
end

return PurchasePolicy
