--!strict
-- The last saved profile the server sent.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)

local MyProfile: any = {}

MyProfile.profile = {
	Level = 1,
	Wins = 0,
	Coins = 0,
	Gems = 0,
	Tokens = 0,
	Char = "",
	Heroes = {},
	ColorChosen = true,
	FreePackAt = 0,
	Upgrades = {},
	Shape = "Circle",
	Trail = "Dots",
	Color = "Blue",
	Owned = {},
}

function MyProfile.colorById(id: string?): Color3
	for _, c in Config.Colors do
		if c.id == id then
			return c.c
		end
	end
	return Config.Colors[1].c
end

return MyProfile
