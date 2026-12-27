--!strict
-- The messages this client sends and listens to.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local remoteFolder = ReplicatedStorage:WaitForChild("Remotes")

local Remotes: { [string]: RemoteEvent } = {}
for _, n in
	{
		"Play",
		"Leave",
		"Send",
		"Ability",
		"SetChar",
		"BuyUpgrade",
		"BuyCosmetic",
		"Offline",
		"MatchStart",
		"Snapshot",
		"MatchEnd",
		"QueueStatus",
		"Profile",
		"OpenPack",
		"UpgradeHero",
		"PackOpened",
		"Equip",
		"ShopBuy",
		"BuyOffer",
		"Granted",
		"SetPic",
		"BuyPic",
		"TeamInvite",
		"TeamReply",
		"TeamLeave",
		"Team",
		"TeamAsk",
		"Tut",
		"Daily",
		"Spin",
		"Where",
	}
do
	Remotes[n] = remoteFolder:WaitForChild(n) :: RemoteEvent
end

return Remotes
