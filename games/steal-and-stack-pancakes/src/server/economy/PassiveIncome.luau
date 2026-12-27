--!strict
-- Pays every player for their plate once a second, with a bonus for friends on the same server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EconomySettings = require(Shared.settings.Economy)

local Server = script.Parent.Parent
local PlayerData = require(Server.data.PlayerData)

local Remotes = ReplicatedStorage.Remotes
local Notify = Remotes.Notify :: RemoteEvent

local PassiveIncome = {}

local function countFriends(player: Player): number
	local friends = 0
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player then
			local ok, isFriend = pcall(function()
				return player:IsFriendsWith(other.UserId)
			end)
			if ok and isFriend then
				friends += 1
			end
		end
	end
	return friends
end

local function updateFriendBonuses()
	for _, player in ipairs(Players:GetPlayers()) do
		local session = PlayerData.getSession(player)
		if not session then
			continue
		end
		local friends = countFriends(player)
		local bonus = math.min(EconomySettings.FRIEND_BONUS_MAX, friends * EconomySettings.FRIEND_BONUS_PER)
		if bonus ~= session.FriendBonus then
			session.FriendBonus = bonus
			PlayerData.sync(player)
			if bonus > 0 then
				Notify:FireClient(
					player,
					("👥 %d friend%s here: +%d%% coins"):format(
						friends,
						if friends == 1 then "" else "s",
						math.floor(bonus * 100 + 0.5)
					),
					"good"
				)
			end
		end
	end
end

function PassiveIncome.init()
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in ipairs(Players:GetPlayers()) do
				local rate = PlayerData.incomeRate(player)
				if rate > 0 then
					PlayerData.addCoins(player, rate)
				end
			end
		end
	end)

	Players.PlayerAdded:Connect(function()
		task.wait(2)
		updateFriendBonuses()
	end)
	Players.PlayerRemoving:Connect(function()
		task.delay(1, updateFriendBonuses)
	end)
	task.delay(20, updateFriendBonuses) -- once more, after everyone's save is in
end

return PassiveIncome
