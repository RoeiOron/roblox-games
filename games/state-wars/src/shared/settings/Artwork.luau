--!strict
-- Where each picture sits in the image sheets.

local Artwork = {}

-- Art: 3 atlases of 256px cells (4x4 per 1024 image) + decals for the bullet shapes.
-- Units and bases have 3 cells: picture (details), mask (white, tinted with the player's colour), silhouette.
Artwork.Art = {
	gen = "rbxassetid://96961590279689",
	unit = "rbxassetid://125161194796357",
	base = "rbxassetid://87841972945681", -- Uploaded (decals 123439089613680 / 109373417329794 / 90922033242623)
	shots = {
		drop = "rbxassetid://115423468569218",
		hexa = "rbxassetid://74800488831829",
		rock = "rbxassetid://105760552503645",
		ghost = "rbxassetid://140734919857798",
	},
	cells = {}, -- [key] = { atlas, x, y }
}
do
	local function put(atlas: string, keys: { string })
		for i, k in keys do
			Artwork.Art.cells[k] = { atlas, ((i - 1) % 4) * 256, ((i - 1) // 4) * 256 }
		end
	end
	put(
		"gen",
		{
			"Boom",
			"Zippy",
			"Mama",
			"Gear",
			"Frost",
			"Hex",
			"Rex",
			"Nova",
			"Boom_sil",
			"Zippy_sil",
			"Mama_sil",
			"Gear_sil",
			"Frost_sil",
			"Hex_sil",
			"Rex_sil",
			"Nova_sil",
		}
	)
	put(
		"unit",
		{
			"Rookie",
			"Rookie_mask",
			"Rookie_sil",
			"Dasher",
			"Dasher_mask",
			"Dasher_sil",
			"Bumble",
			"Bumble_mask",
			"Bumble_sil",
			"Rock",
			"Rock_mask",
			"Rock_sil",
			"Ghost",
			"Ghost_mask",
			"Ghost_sil",
			"card",
		}
	)
	put(
		"base",
		{
			"Outpost",
			"Outpost_mask",
			"Outpost_sil",
			"Bunker",
			"Bunker_mask",
			"Bunker_sil",
			"Watch",
			"Watch_mask",
			"Watch_sil",
			"Citadel",
			"Citadel_mask",
			"Citadel_sil",
			"coin",
			"gem",
			"token",
		}
	)
end

return Artwork
