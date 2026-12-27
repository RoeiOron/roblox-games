--!strict
--[[
	BadgeAwardService — Roblox badges for tree milestones (Config.Badges).

	Checked when you join and every time your TreeTier / Replants change. You get every badge whose
	Tier you've reached (a Replant means you reached them all). Each badge is asked for once per
	session: UserHasBadgeAsync first (no double award), then AwardBadge. Roblox calls can fail or
	be slow, so everything is pcall'd in its own thread and a failed award is retried next time.
	(In Studio play tests Roblox usually refuses to award: that's only a warning.)
]]

local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)

local BadgeAwardService = {}

local asked: { [Player]: { [number]: boolean } } = {}
local warned = false

local function check(player: Player)
	local done = asked[player]
	if not done or not player.Parent then
		return
	end
	local tier = DataService.Get(player, "TreeTier") or 0
	local reached = (DataService.Get(player, "Replants") or 0) > 0 and Config.MaxTier or tier
	for _, b in Config.Badges do
		if b.Id and b.Id ~= 0 and reached >= b.Tier and not done[b.Id] then
			done[b.Id] = true
			task.spawn(function()
				local okHas, has = pcall(BadgeService.UserHasBadgeAsync, BadgeService, player.UserId, b.Id)
				if okHas and has then
					return
				end
				local ok, err = pcall(BadgeService.AwardBadge, BadgeService, player.UserId, b.Id)
				if not ok then
					done[b.Id] = nil -- try again at the next change
					if not warned then
						warned = true
						warn("[Badges] could not award", b.Key, "-", err)
					end
				end
			end)
		end
	end
end

function BadgeAwardService.OnPlayerAdded(player: Player)
	asked[player] = {}
	check(player)
	for _, attr in { "TreeTier", "Replants" } do
		player:GetAttributeChangedSignal(attr):Connect(function()
			check(player)
		end)
	end
end

function BadgeAwardService.Start()
	Players.PlayerRemoving:Connect(function(p)
		asked[p] = nil
	end)
end

return BadgeAwardService
