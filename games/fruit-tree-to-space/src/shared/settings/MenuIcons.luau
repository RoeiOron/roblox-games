--!strict
-- Pictures in the menu.

local MenuIcons = {}

-- Menu TILE pictures: the whole tile is one picture: LEGO-stud background, icon and the name in the
-- game font (FredokaOne). Until a picture has loaded (or if it never does, e.g. still in moderation)
-- the built-in tile (colour + studs + 3D icon) shows instead. IMAGE ids, not the Decal ids on Creator
-- Hub (decal 113485163240289 -> image 74771650816657).
-- Source files: the project's menu_tiles art (Gifts + Shop drawn by the team, Pets/Items/Menu to match).
MenuIcons.MenuIcons = {
	Gifts = "rbxassetid://74771650816657", -- decal 113485163240289
	-- v4: every word in the same Nunito ExtraBold, same size, white with the same dark ink outline
	-- (art/menutiles3.py). Shop keeps its cart, only its old painted word was replaced.
	Shop = "rbxassetid://86348362184906", -- decal 112143560724741
	Pets = "rbxassetid://75097248177513", -- decal 139298311610584
	Items = "rbxassetid://116896594521566", -- decal 92642303346951
	Menu = "rbxassetid://106682725149516", -- decal 76233166151514
	Settings = "rbxassetid://131819655598202", -- decal 96419927178389
}

return MenuIcons
