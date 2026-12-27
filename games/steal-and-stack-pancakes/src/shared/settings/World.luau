--!strict
-- The map: textures, sky and where things stand.

local WorldSettings = {}

WorldSettings.STUD_TEXTURE = 106460459891172 -- see-through brick studs, so the colour underneath shows
WorldSettings.STUD_TILE = 12 -- studs per texture tile
WorldSettings.SKYBOX = {
	ft = 81264710219027,
	bk = 126765340005965,
	lf = 139212319365093,
	rt = 132796509520743,
	up = 88638916715639,
	dn = 133881863579249,
}

WorldSettings.GROUND_RADIUS = 215

-- Where each griddle stands, in stage order. The last three are far out, so nobody can jump between platforms.
WorldSettings.GRIDDLE_CENTERS = {
	Vector3.new(0, 0, 66), -- Plain
	Vector3.new(-70, 0, 0), -- Butter
	Vector3.new(70, 0, 0), -- Syrup
	Vector3.new(0, 0, -72), -- Honey
	Vector3.new(118, 0, -118), -- Cloud
	Vector3.new(-118, 0, 118), -- Choco
	Vector3.new(-118, 0, -118), -- Galaxy
}

-- Players' plates, on a ring around the map
WorldSettings.PLATE_COUNT = 8
WorldSettings.PLATE_RING_RADIUS = 160

return WorldSettings
