--!strict
-- Edit it here; Config.lua requires it.
return {
	ClockTime = 14, -- early afternoon: warm sun, short shadows
	GeographicLatitude = 30,
	Brightness = 2.4,
	Ambient = Color3.fromRGB(112, 108, 122), -- caves: the Ambient fills what the sun cannot reach
	OutdoorAmbient = Color3.fromRGB(160, 160, 172),
	ColorShift_Top = Color3.fromRGB(255, 244, 222), -- a warm sun tint on top faces
	ColorShift_Bottom = Color3.fromRGB(0, 0, 0),
	EnvironmentDiffuseScale = 0.5,
	EnvironmentSpecularScale = 0.35,
	ExposureCompensation = 0,
	GlobalShadows = true,
	ShadowSoftness = 0.25,
	Atmosphere = {
		Name = "Atmosphere",
		Density = 0.27,
		Offset = 0.1,
		Color = Color3.fromRGB(198, 216, 240),
		Decay = Color3.fromRGB(104, 130, 172),
		Glare = 0.1,
		Haze = 0.9,
	},
	ColorCorrectionEffect = {
		Name = "LookGrade",
		Enabled = true,
		Brightness = 0.02,
		Contrast = 0.08,
		Saturation = 0.16,
		TintColor = Color3.fromRGB(255, 252, 246),
	},
	BloomEffect = { Name = "LookBloom", Enabled = true, Intensity = 0.55, Size = 24, Threshold = 1.6 }, -- neon glows, bright floors do not wash out
	SunRaysEffect = { Name = "LookSunRays", Enabled = true, Intensity = 0.035, Spread = 0.55 },
	-- AreaLookController (client): in a tier hub or its levels the look blends to a cave preset (the cave shell casts no shadows,
	-- so the sun would light the inside like outdoors): a dimmer sun, a theme-tinted ambient, no haze, more bloom and contrast.
	Areas = {
		Enabled = true,
		BlendSeconds = 0.8,
		LobbyOnly = { Tag = "LobbyOnly", MaxX = -2000 }, -- parts with this tag (the Halloween moon) show only west of MaxX (the main lobby)
		Worlds = { -- by world X range: each tier's hub + levels live in their own X band (built extents: W1 1209-3888, W2 4341-7716, W3 8229-11204)
			-- (the caves were "navy on navy" and the crystal hub averaged 54/255 brightness;
			-- a brighter, more neutral ambient keeps each theme's own colours)
			W1 = {
				MinX = 1150,
				MaxX = 4000,
				Preset = "Cave",
				Tint = { Ambient = Color3.fromRGB(100, 104, 126), OutdoorAmbient = Color3.fromRGB(96, 100, 122) },
			},
			W2 = {
				MinX = 4250,
				MaxX = 7800,
				Preset = "Cave",
				Tint = { Ambient = Color3.fromRGB(124, 104, 84), OutdoorAmbient = Color3.fromRGB(114, 96, 78) },
			},
			W3 = {
				MinX = 8150,
				MaxX = 11300,
				Preset = "Cave",
				Tint = { Ambient = Color3.fromRGB(114, 108, 128), OutdoorAmbient = Color3.fromRGB(106, 100, 120) },
			},
		},
		Presets = {
			Cave = {
				ClockTime = 14, -- a cave is lit the same at any outdoor time (Halloween night's sunset left the caves almost black)
				Brightness = 1.5,
				ExposureCompensation = 0,
				EnvironmentDiffuseScale = 0.45,
				EnvironmentSpecularScale = 0.3,
				Atmosphere = { Density = 0.1, Haze = 0, Glare = 0 },
				BloomEffect = { Intensity = 0.7, Threshold = 1.35 },
				ColorCorrectionEffect = { Contrast = 0.12, Saturation = 0.18 },
			},
		},
	},
}
