--!strict
-- Profile pictures and how each one is unlocked.

local Squad = require(script.Parent.Squad)

local ProfilePictures = {}

-- Profile pictures: generals (yours once you own the general), achievements, animals (shop).
-- Art: 2 atlases of 4x4 cells (256 px, circles pre-cut). "" = your Roblox avatar head.
ProfilePictures.Pics = {
	atlas = { "rbxassetid://122937018728415", "rbxassetid://100091282021854" }, -- decals 134689650680642 / 99144429084979
	cells = {
		boom = { 1, 0, 0 },
		zippy = { 1, 256, 0 },
		mama = { 1, 512, 0 },
		gear = { 1, 768, 0 },
		frost = { 1, 0, 256 },
		hex = { 1, 256, 256 },
		rex = { 1, 512, 256 },
		nova = { 1, 768, 256 },
		potato = { 1, 0, 512 },
		cyclops = { 1, 256, 512 },
		trio = { 1, 512, 512 },
		egg = { 1, 768, 512 },
		pickle = { 1, 0, 768 },
		moon = { 1, 256, 768 },
		muncher = { 1, 512, 768 },
		ant = { 1, 768, 768 },
		sock = { 2, 0, 0 },
		cactus = { 2, 256, 0 },
		cherries = { 2, 512, 0 },
		slime = { 2, 768, 0 },
		capy = { 2, 0, 256 },
		sloth = { 2, 256, 256 },
		penguin = { 2, 512, 256 },
		redpanda = { 2, 768, 256 },
		frog = { 2, 0, 512 },
		owl = { 2, 256, 512 },
		raccoon = { 2, 512, 512 },
		shark = { 2, 768, 512 },
		hamster = { 2, 0, 768 },
		flamingo = { 2, 256, 768 },
		dragon = { 2, 512, 768 },
		cosmic = { 2, 768, 768 },
	},
	General = {
		{ id = "boom", hero = "Boom" },
		{ id = "zippy", hero = "Zippy" },
		{ id = "mama", hero = "Mama" },
		{ id = "gear", hero = "Gear" },
		{ id = "frost", hero = "Frost" },
		{ id = "hex", hero = "Hex" },
		{ id = "rex", hero = "Rex" },
		{ id = "nova", hero = "Nova" },
	},
	Ach = {
		{ id = "potato", name = "SPUD RECRUIT", how = "Win your first battle", stat = "Wins", need = 1 },
		{ id = "cyclops", name = "BLINKY", how = "Win 10 Free For All", stat = "FfaWins", need = 10 },
		{ id = "trio", name = "GUMDROP GANG", how = "Win 10 Teams battles", stat = "TeamWins", need = 10 },
		{ id = "egg", name = "SIR EGGBERT", how = "Reach level 10", stat = "Level", need = 10 },
		{ id = "pickle", name = "PICKLE KNIGHT", how = "Reach level 25", stat = "Level", need = 25 },
		{ id = "moon", name = "MOON BARON", how = "Reach level 50", stat = "Level", need = 50 },
		{ id = "muncher", name = "MAP MUNCHER", how = "Capture 500 states", stat = "Captures", need = 500 },
		{ id = "ant", name = "GENERAL ANT", how = "Send 10,000 troops", stat = "Sent", need = 10000 },
		{ id = "sock", name = "ZAP SOCK", how = "Win a battle in under 60 seconds" },
		{ id = "cactus", name = "PRICKLES", how = "Win after losing 3 times in a row" },
		{ id = "cherries", name = "CHERRY TWINS", how = "Invite a friend who joins" },
		{ id = "slime", name = "RAINBOW GOO", how = "Own every unit", allUnits = true },
	},
	-- plain colours (free): your Roblox avatar head on a flat colour
	Plain = {
		{ id = "c_red", name = "RED", c = Color3.fromRGB(232, 69, 60) },
		{ id = "c_orange", name = "ORANGE", c = Color3.fromRGB(255, 154, 31) },
		{ id = "c_yellow", name = "YELLOW", c = Color3.fromRGB(255, 210, 63) },
		{ id = "c_green", name = "GREEN", c = Color3.fromRGB(78, 196, 66) },
		{ id = "c_blue", name = "BLUE", c = Color3.fromRGB(58, 163, 224) },
		{ id = "c_purple", name = "PURPLE", c = Color3.fromRGB(122, 92, 255) },
		{ id = "c_pink", name = "PINK", c = Color3.fromRGB(255, 122, 168) },
		{ id = "c_black", name = "BLACK", c = Color3.fromRGB(45, 50, 65) },
	},
	Animals = {
		{ id = "capy", name = "CHILL CAPYBARA", gems = 150 },
		{ id = "sloth", name = "COOL SLOTH", gems = 150 },
		{ id = "penguin", name = "ADMIRAL WADDLE", gems = 200 },
		{ id = "redpanda", name = "RED PANDA", gems = 200 },
		{ id = "frog", name = "FROG WIZARD", gems = 250 },
		{ id = "owl", name = "PROFESSOR HOOT", gems = 250 },
		{ id = "raccoon", name = "BANDIT RACCOON", gems = 300 },
		{ id = "shark", name = "SERGEANT CHOMP", gems = 300 },
		{ id = "hamster", name = "ASTRO HAMSTER", gems = 400 },
		{ id = "flamingo", name = "FANCY FLAMINGO", gems = 400 },
		{ id = "dragon", name = "GOLDEN DRAGON", robux = 99, product = 3718596281 },
		{ id = "cosmic", name = "COSMIC CAT", robux = 99, product = 3718596282 },
	},
}
-- a pic's entry and kind ("General" | "Ach" | "Animal"); generals get their name from Config.Characters
function ProfilePictures.PicInfo(id: string?): (any, string?)
	if not id or id == "" then
		return nil, nil
	end
	for _, g in ProfilePictures.Pics.General do
		if g.id == id then
			local c = Squad.Character(g.hero)
			return {
				id = id,
				hero = g.hero,
				name = if c then c.name else g.hero,
				rarity = if c then c.rarity else "Rare",
			},
				"General"
		end
	end
	for _, a in ProfilePictures.Pics.Ach do
		if a.id == id then
			return a, "Ach"
		end
	end
	for _, a in ProfilePictures.Pics.Animals do
		if a.id == id then
			return a, "Animal"
		end
	end
	for _, a in ProfilePictures.Pics.Plain do
		if a.id == id then
			return a, "Plain"
		end
	end
	return nil, nil
end
-- stat achievements are checked from the profile; flag ones (sock, cactus, cherries) are set by the server
function ProfilePictures.AchDone(prof: any, a: any): boolean
	if a.stat then
		return ((prof :: any)[a.stat] or 0) >= a.need
	end
	if a.allUnits then
		for _, u in Squad.Units do
			if not (prof.Heroes or {})[u.id] then
				return false
			end
		end
		return true
	end
	return false
end
function ProfilePictures.PicOwned(prof: any, id: string?): boolean
	if not id or id == "" then
		return true
	end
	local info, kind = ProfilePictures.PicInfo(id)
	if kind == "General" then
		return (prof.Heroes or {})[info.hero] ~= nil
	end
	if kind == "Ach" then
		return (prof.Achs or {})[id] == true
	end
	if kind == "Animal" then
		return (prof.Pics or {})[id] == true
	end
	if kind == "Plain" then
		return true
	end
	return false
end

return ProfilePictures
