--!strict
-- Every message between server and client, created in one place.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Remotes (idempotent)
local folder = ReplicatedStorage:FindFirstChild("Remotes")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "Remotes"
	folder.Parent = ReplicatedStorage
end
local function remote(name: string): RemoteEvent
	local r = (folder :: Folder):FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = folder
	end
	return r :: RemoteEvent
end
local Remotes = {}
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
	Remotes[n] = remote(n)
end

return Remotes
