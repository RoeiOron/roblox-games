--!strict
-- "Conquer the World" campaign: each level is a small chunk of a continent.
-- Every level is built for an upright phone (50x72-stud frame), 5-8 states, tiny states merged, giants
-- cut into made-up provinces, wide/crowded regions split into two levels (26 -> 32 per lap). Map
-- geometry is generated offline and written into ReplicatedStorage.Maps by
-- tools/MapImport. codes = the Natural Earth features a chunk covers (the menu overview
-- colours them by chunk); states = playable regions.
local Campaign = {}

Campaign.Areas = {
	{ id = "USA", name = "United States" },
	{ id = "CAN", name = "Canada" },
	{ id = "LATAM", name = "Latin America" },
	{ id = "EUR", name = "Europe" },
	{ id = "AFR", name = "Africa" },
	{ id = "ASIA", name = "Asia" },
	{ id = "OCE", name = "Oceania" },
}

Campaign.Chunks = {
	{
		id = "us_west",
		area = "USA",
		name = "West Coast",
		src = "a1",
		states = 7,
		codes = { "US-WA", "US-OR", "US-CA", "US-NV", "US-ID", "US-UT", "US-AZ" },
	},
	{
		id = "us_mountain",
		area = "USA",
		name = "Great Plains",
		src = "a1",
		states = 8,
		codes = { "US-MT", "US-WY", "US-CO", "US-NM", "US-ND", "US-SD", "US-NE", "US-KS" },
	},
	{
		id = "us_south",
		area = "USA",
		name = "South Central",
		src = "a1",
		states = 8,
		codes = { "US-OK", "US-TX", "US-MN", "US-IA", "US-MO", "US-AR", "US-LA" },
	},
	{
		id = "us_lakes",
		area = "USA",
		name = "Great Lakes",
		src = "a1",
		states = 7,
		codes = { "US-WI", "US-MI", "US-IL", "US-IN", "US-OH", "US-KY", "US-TN" },
	},
	{
		id = "us_southeast",
		area = "USA",
		name = "South East",
		src = "a1",
		states = 7,
		codes = { "US-MS", "US-AL", "US-GA", "US-FL", "US-SC", "US-NC", "US-VA", "US-WV" },
	},
	{
		id = "us_northeast",
		area = "USA",
		name = "New England",
		src = "a1",
		states = 6,
		codes = { "US-PA", "US-NY", "US-MD", "US-DE", "US-NJ", "US-VT", "US-NH", "US-ME", "US-MA", "US-CT", "US-RI" },
	},
	{ id = "mexico", area = "LATAM", name = "Mexico", src = "a0", states = 5, codes = { "MEX" } },
	{
		id = "central_am",
		area = "LATAM",
		name = "Central America",
		src = "a0",
		states = 5,
		codes = { "GTM", "BLZ", "SLV", "HND", "NIC", "CRI", "PAN", "CUB", "HTI", "DOM" },
	},
	{
		id = "sa_north",
		area = "LATAM",
		name = "Andes",
		src = "a0",
		states = 5,
		codes = { "COL", "VEN", "GUY", "SUR", "ECU", "PER" },
	},
	{
		id = "sa_south",
		area = "LATAM",
		name = "South America",
		src = "a0",
		states = 7,
		codes = { "BRA", "URY", "BOL", "PRY", "ARG", "CHL" },
	},
	{
		id = "sahara_w",
		area = "AFR",
		name = "West Sahara",
		src = "a0",
		states = 5,
		codes = { "MAR", "SAH", "MRT", "MLI", "DZA", "TUN" },
	},
	{
		id = "sahara_e",
		area = "AFR",
		name = "East Sahara",
		src = "a0",
		states = 5,
		codes = { "LBY", "EGY", "NER", "TCD", "SDN" },
	},
	{
		id = "af_west",
		area = "AFR",
		name = "West Coast",
		src = "a0",
		states = 5,
		codes = { "SEN", "GMB", "GIN", "GNB", "LBR", "SLE", "CIV", "BFA" },
	},
	{
		id = "af_guinea",
		area = "AFR",
		name = "Gulf of Guinea",
		src = "a0",
		states = 5,
		codes = { "GHA", "TGO", "BEN", "NGA" },
	},
	{
		id = "af_central",
		area = "AFR",
		name = "Congo Basin",
		src = "a0",
		states = 6,
		codes = { "CMR", "CAF", "GAB", "GNQ", "COG", "COD" },
	},
	{
		id = "af_horn",
		area = "AFR",
		name = "Horn of Africa",
		src = "a0",
		states = 5,
		codes = { "SDS", "ETH", "ERI", "DJI", "SOM", "SOL" },
	},
	{
		id = "af_east",
		area = "AFR",
		name = "East Africa",
		src = "a0",
		states = 6,
		codes = { "KEN", "UGA", "RWA", "BDI", "TZA", "ZMB", "MOZ", "MWI", "AGO" },
	},
	{
		id = "af_south",
		area = "AFR",
		name = "Southern Africa",
		src = "a0",
		states = 6,
		codes = { "ZWE", "BWA", "NAM", "ZAF", "LSO", "SWZ", "MDG" },
	},
	{
		id = "eu_west",
		area = "EUR",
		name = "Western Europe",
		src = "a0",
		states = 7,
		codes = { "PRT", "ESP", "FRA", "CHE", "BEL", "NLD", "LUX", "GBR", "IRL" },
	},
	{
		id = "eu_central",
		area = "EUR",
		name = "Central Europe",
		src = "a0",
		states = 6,
		codes = { "DEU", "DNK", "POL", "CZE", "SVK", "AUT", "SVN", "HUN", "HRV", "ITA" },
	},
	{
		id = "eu_north",
		area = "EUR",
		name = "Scandinavia",
		src = "a0",
		states = 6,
		codes = { "NOR", "SWE", "FIN", "EST", "LVA", "LTU", "BLR" },
	},
	{
		id = "eu_east",
		area = "EUR",
		name = "Balkans",
		src = "a0",
		states = 6,
		codes = { "UKR", "ROU", "MDA", "BGR", "SRB", "KOS", "BIH", "MNE", "GRC", "ALB", "MKD" },
	},
	{
		id = "me",
		area = "ASIA",
		name = "Middle East",
		src = "a0",
		states = 8,
		codes = {
			"TUR",
			"SYR",
			"LBN",
			"ISR",
			"PSX",
			"JOR",
			"IRQ",
			"KWT",
			"SAU",
			"QAT",
			"BHR",
			"YEM",
			"OMN",
			"ARE",
			"IRN",
		},
	},
	{
		id = "central_asia",
		area = "ASIA",
		name = "Central Asia",
		src = "a0",
		states = 6,
		codes = { "KAZ", "KGZ", "UZB", "TKM", "TJK", "AFG", "PAK" },
	},
	{
		id = "south_asia",
		area = "ASIA",
		name = "South Asia",
		src = "a0",
		states = 6,
		codes = { "IND", "NPL", "BTN", "MMR", "BGD", "LKA" },
	},
	{ id = "east_asia", area = "ASIA", name = "East Asia", src = "a0", states = 5, codes = { "CHN", "MNG" } },
	{ id = "japan", area = "ASIA", name = "Japan & Korea", src = "a0", states = 5, codes = { "PRK", "KOR", "JPN" } },
	{
		id = "se_asia",
		area = "ASIA",
		name = "South East Asia",
		src = "a0",
		states = 5,
		codes = { "THA", "LAO", "KHM", "VNM", "MYS", "SGP" },
	},
	{
		id = "islands",
		area = "ASIA",
		name = "Spice Islands",
		src = "a0",
		states = 5,
		codes = { "IDN", "MYS", "BRN", "PHL" },
	},
	{
		id = "oceania",
		area = "OCE",
		name = "Australia",
		src = "a1",
		states = 7,
		codes = { "AU-WA", "AU-NT", "AU-SA", "AU-QLD", "AU-NSW", "AU-ACT", "AU-VIC", "AU-TAS" },
	},
	{
		id = "can_west",
		area = "CAN",
		name = "Western Canada",
		src = "a1",
		states = 6,
		codes = { "CA-BC", "CA-AB", "CA-SK", "CA-MB", "CA-YT", "CA-NT" },
	},
	{
		id = "can_east",
		area = "CAN",
		name = "Eastern Canada",
		src = "a1",
		states = 6,
		codes = { "CA-ON", "CA-QC", "CA-NB", "CA-PE", "CA-NS", "CA-NL" },
	},
}

-- Play order (world tour: USA -> Latin America -> Africa -> Europe -> Asia -> Australia -> Canada)
Campaign.Route = {
	"us_west",
	"us_mountain",
	"us_south",
	"us_lakes",
	"us_southeast",
	"us_northeast",
	"mexico",
	"central_am",
	"sa_north",
	"sa_south",
	"sahara_w",
	"sahara_e",
	"af_west",
	"af_guinea",
	"af_central",
	"af_horn",
	"af_east",
	"af_south",
	"eu_west",
	"eu_central",
	"eu_north",
	"eu_east",
	"me",
	"central_asia",
	"south_asia",
	"east_asia",
	"japan",
	"se_asia",
	"islands",
	"oceania",
	"can_west",
	"can_east",
}
Campaign.RouteVersion = 2 -- saved in profiles (RouteVer); 1 = the 26-level lap before

-- The 26-level lap before the re-cut, and where each of its regions continues on the new route
-- (a split region continues at its first half).
local OLD_ROUTE = {
	"us_west",
	"us_mountain",
	"us_south",
	"us_lakes",
	"us_southeast",
	"us_northeast",
	"central_am",
	"sa_north",
	"sa_south",
	"af_north",
	"af_west",
	"af_central",
	"af_east",
	"af_south",
	"eu_west",
	"eu_central",
	"eu_north",
	"eu_east",
	"me",
	"central_asia",
	"south_asia",
	"east_asia",
	"se_asia",
	"oceania",
	"can_west",
	"can_east",
}
local OLD_TO_NEW = { central_am = "mexico", af_north = "sahara_w" }

local routePos: { [number]: number } = {}

function Campaign.chunkForLevel(level: number)
	local n = #Campaign.Route
	local id = Campaign.Route[((level - 1) % n) + 1]
	return Campaign.chunkById(id), (level - 1) // n + 1 -- chunk, world lap (difficulty tier)
end

-- an old (26-per-lap) level number -> the new level that plays the same region on the same lap
function Campaign.migrateLevel(old: number): number
	if old <= 1 then
		return 1
	end
	local n0 = #OLD_ROUTE
	local lap = (old - 1) // n0
	local id = OLD_ROUTE[((old - 1) % n0) + 1]
	id = OLD_TO_NEW[id] or id
	for pos, rid in Campaign.Route do
		if rid == id then
			return lap * #Campaign.Route + pos
		end
	end
	return old
end

-- the difficulty a level would have had on the 26-per-lap route (keeps each region exactly as hard as before):
-- the old level of the same region; the second half of a split region sits half a level later.
local NEW_FROM_OLD: { [string]: { string | number } } = { -- new id -> { old id, offset }
	mexico = { "central_am", 0 },
	central_am = { "central_am", 0.5 },
	sahara_w = { "af_north", 0 },
	sahara_e = { "af_north", 0.5 },
	af_guinea = { "af_west", 0.5 },
	af_horn = { "af_central", 0.5 },
	japan = { "east_asia", 0.5 },
	islands = { "se_asia", 0.5 },
}
function Campaign.effectiveLevel(level: number): number
	local n = #Campaign.Route
	local lap = (level - 1) // n
	local id = Campaign.Route[((level - 1) % n) + 1]
	local m = NEW_FROM_OLD[id]
	local oldId, off = (if m then m[1] else id) :: string, (if m then m[2] else 0) :: number
	for pos, rid in OLD_ROUTE do
		if rid == oldId then
			return lap * #OLD_ROUTE + pos + off
		end
	end
	return level
end

-- route position of a chunk index (as stored in map modules); used for "already conquered" checks
function Campaign.order(chunkIndex: number): number
	if not next(routePos) then
		for pos, id in Campaign.Route do
			for i, c in Campaign.Chunks do
				if c.id == id then
					routePos[i] = pos
				end
			end
		end
	end
	return routePos[chunkIndex] or 0
end

function Campaign.chunkById(id: string)
	for i, c in Campaign.Chunks do
		if c.id == id then
			return c, i
		end
	end
	return nil, nil
end

return Campaign
