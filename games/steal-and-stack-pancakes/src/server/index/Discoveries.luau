--!strict
-- The collection book: remembers every kind a player has held and pays for first discoveries.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local IndexSettings = require(Shared.settings.Index)
local IndexProgress = require(Shared.logic.IndexProgress)
local PancakeKinds = require(Shared.logic.PancakeKinds)

local Server = script.Parent.Parent
local PlayerData = require(Server.data.PlayerData)

local Remotes = ReplicatedStorage.Remotes
local Notify = Remotes.Notify :: RemoteEvent
local GetIndexRemote = Remotes.GetIndex :: RemoteFunction

local Discoveries = {}

local function pageName(kind: string): string
	local tierKey = IndexProgress.tierOf(kind)
	for _, t in ipairs(IndexSettings.Tiers) do
		if t.key == tierKey then
			return t.name
		end
	end
	return "Normal"
end

-- Returns the reward, or 0 if the player already had this kind.
function Discoveries.record(player: Player, kind: string): number
	local p = PlayerData.getProfile(player)
	if not p or p.Index[kind] then
		return 0
	end
	local slotsBefore = IndexProgress.bonusSlots(p.Index)
	p.Index[kind] = true
	local reward = IndexSettings.REWARD_PER_TIER * PancakeKinds.parse(kind)
	p.Coins += reward
	if IndexProgress.bonusSlots(p.Index) > slotsBefore then
		Notify:FireClient(
			player,
			("📖 %s index %d%% done: +1 plate slot for ever!"):format(
				pageName(kind),
				math.floor(IndexSettings.BONUS_AT * 100)
			),
			"event"
		)
	end
	return reward
end

function Discoveries.init()
	GetIndexRemote.OnServerInvoke = function(player: Player): { [string]: boolean }
		local profile = PlayerData.getProfile(player)
		return if profile then table.clone(profile.Index) else {}
	end
end

return Discoveries
