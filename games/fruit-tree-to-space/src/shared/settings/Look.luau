--!strict
-- The font, and how the sky changes with height.

local Look = {}

-- THE GAME FONT: every text in the game uses it (menus, HUD, signs, prompts) so all the
-- writing looks the same. Nunito ExtraBold = the lettering on the menu tile art.
Look.FONT = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.ExtraBold)

-- THE SKY CHANGES WITH HEIGHT (Atmosphere, client). Earth = the place's own Lighting.
-- Between SkyFrom..SkyAt (studs) it blends into SKY, between SpaceFrom..SpaceAt into SPACE.
-- Only the values listed here change; everything else stays as on Earth.
Look.SkyLook = {
	SkyFrom = 450,
	SkyAt = 1000, -- the cloud layer floor is at 1000
	SpaceFrom = 1150,
	SpaceAt = 1700, -- the space floor is at 1675
	Sky = { -- bright pastel air up in the clouds
		Brightness = 3,
		Exposure = 0.1,
		Density = 0.2,
		AtmColor = Color3.fromRGB(225, 240, 255),
		Haze = 0.2,
		Saturation = 0.08,
	},
	Space = { -- dusk, then a dark purple night with lots of stars
		ClockTime = 21.5,
		Brightness = 1.9,
		Ambient = Color3.fromRGB(125, 95, 185),
		OutdoorAmbient = Color3.fromRGB(140, 105, 200),
		Exposure = 0.05,
		Density = 0.36,
		AtmColor = Color3.fromRGB(110, 60, 180),
		Decay = Color3.fromRGB(60, 20, 120),
		Haze = 1.6,
		Glare = 0.3,
		Tint = Color3.fromRGB(225, 205, 255),
		Saturation = 0.15,
		Stars = 5000,
	},
}

return Look
