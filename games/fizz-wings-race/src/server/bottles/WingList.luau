--!strict
-- Every pair of wings: shape, colours and size.

local WingList = {}

-- Shared data (same as the preview script)
-- Rows from the hinge downwards: { length, width, innerX }
WingList.ROWS = {
	{ 0.40, 0.70, 0.00 },
	{ 0.50, 0.88, 0.00 },
	{ 0.55, 0.95, 0.02 },
	{ 0.55, 0.92, 0.04 },
	{ 0.50, 0.82, 0.07 },
	{ 0.45, 0.66, 0.11 },
	{ 0.40, 0.46, 0.15 },
	{ 0.30, 0.26, 0.19 },
}
WingList.THICK = 0.22

function WingList.rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

WingList.RAINBOW = {
	WingList.rgb(255, 70, 70),
	WingList.rgb(255, 160, 50),
	WingList.rgb(255, 230, 60),
	WingList.rgb(80, 220, 90),
	WingList.rgb(70, 150, 255),
	WingList.rgb(170, 90, 255),
	WingList.rgb(255, 110, 200),
	WingList.rgb(255, 255, 255),
}

-- Order = tier 1..8. Ids must match Config.Wings.
WingList.Tiers = {
	{
		Id = "Cardboard",
		Scale = 1.00,
		Main = WingList.rgb(196, 154, 108),
		Edge = WingList.rgb(150, 110, 70),
		Rib = WingList.rgb(225, 205, 160),
		Extra = "tape",
		Trail = { WingList.rgb(225, 205, 160), WingList.rgb(196, 154, 108) },
	},
	{
		Id = "PaperPlane",
		Scale = 1.04,
		Main = WingList.rgb(245, 245, 240),
		Edge = WingList.rgb(200, 205, 215),
		Rib = WingList.rgb(150, 190, 240),
		Extra = "fold",
		Trail = { WingList.rgb(255, 255, 255), WingList.rgb(150, 190, 240) },
	},
	{
		Id = "Wooden",
		Scale = 1.08,
		Main = WingList.rgb(170, 115, 65),
		Edge = WingList.rgb(110, 72, 40),
		Rib = WingList.rgb(200, 150, 90),
		Extra = "planks",
		Trail = { WingList.rgb(200, 150, 90), WingList.rgb(110, 72, 40) },
	},
	{
		Id = "Feather",
		Scale = 1.12,
		Main = WingList.rgb(250, 250, 252),
		Edge = WingList.rgb(225, 230, 240),
		Rib = WingList.rgb(255, 215, 120),
		Extra = "feathers",
		Trail = { WingList.rgb(255, 255, 255), WingList.rgb(255, 215, 120) },
	},
	{
		Id = "Metal",
		Scale = 1.17,
		Main = WingList.rgb(160, 168, 180),
		Edge = WingList.rgb(95, 100, 115),
		Rib = WingList.rgb(90, 200, 255),
		Extra = "rivets",
		Trail = { WingList.rgb(90, 200, 255), WingList.rgb(160, 168, 180) },
	},
	{
		Id = "Jet",
		Scale = 1.22,
		Main = WingList.rgb(70, 80, 95),
		Edge = WingList.rgb(245, 140, 40),
		Rib = WingList.rgb(255, 90, 60),
		Extra = "jet",
		Trail = { WingList.rgb(255, 140, 40), WingList.rgb(255, 90, 60) },
		-- Fx = glowing edges + particles + light, built into the model (everyone sees them). Each tier up gets
		-- a stronger look.
		Fx = {
			Sparks = {
				Texture = "fire",
				Colors = { WingList.rgb(255, 230, 120), WingList.rgb(255, 90, 30) },
				Rate = 16,
				Size = 0.3,
				Speed = { 2, 4 },
				Accel = Vector3.new(0, -6, 0),
				Life = { 0.25, 0.5 },
			},
			Light = { Color = WingList.rgb(255, 140, 40), Range = 6, Brightness = 1 },
		},
	},
	{
		Id = "Dragon",
		Scale = 1.28,
		Main = WingList.rgb(170, 35, 45),
		Edge = WingList.rgb(60, 20, 30),
		Rib = WingList.rgb(255, 170, 60),
		Extra = "spikes",
		Trail = { WingList.rgb(255, 170, 60), WingList.rgb(170, 35, 45) },
		Fx = {
			Edge = WingList.rgb(255, 110, 30), -- lava-glow edges, rising embers, dark smoke
			Sparks = {
				Texture = "fire",
				Colors = { WingList.rgb(255, 200, 80), WingList.rgb(255, 60, 20) },
				Rate = 14,
				Size = 0.28,
				Speed = { 0.5, 1.5 },
				Accel = Vector3.new(0, 4, 0),
				Life = { 0.8, 1.4 },
			},
			Mist = {
				Colors = { WingList.rgb(70, 30, 30), WingList.rgb(20, 10, 10) },
				Rate = 5,
				Size = { 0.5, 1.4 },
				Accel = Vector3.new(0, 2, 0),
				Alpha = 0.6,
			},
			Light = { Color = WingList.rgb(255, 110, 30), Range = 8, Brightness = 1.4 },
		},
	},
	{
		Id = "Rainbow",
		Scale = 1.35,
		Main = WingList.rgb(255, 255, 255),
		Edge = WingList.rgb(255, 255, 255),
		Rib = WingList.rgb(255, 255, 255),
		Extra = "rainbow",
		Trail = { WingList.rgb(255, 70, 70), WingList.rgb(70, 150, 255) },
		Fx = {
			Edge = WingList.rgb(255, 255, 255), -- glowing white edges + rainbow sparkles
			Sparks = { Rainbow = true, Rate = 22, Size = 0.32, Speed = { 0.5, 2 }, Life = { 0.8, 1.6 } },
			Light = { Color = WingList.rgb(255, 210, 255), Range = 8, Brightness = 1.2 },
		},
	},
	-- Four more tiers (Config.Flight.Wings indexes 10-13). Extra = "palette": the feathers cycle through
	-- tier.Palette (Glow = neon feathers)
	{
		Id = "Angel",
		Scale = 1.42,
		Main = WingList.rgb(255, 255, 255),
		Edge = WingList.rgb(255, 238, 180),
		Rib = WingList.rgb(255, 215, 90),
		Extra = "feathers",
		Trail = { WingList.rgb(255, 255, 255), WingList.rgb(255, 215, 90) },
		Fx = {
			Edge = WingList.rgb(255, 215, 90), -- holy: gold glowing edges, gold sparkles drifting down, soft white light rising
			Sparks = {
				Colors = { WingList.rgb(255, 240, 160), WingList.rgb(255, 200, 60) },
				Rate = 18,
				Size = 0.34,
				Speed = { 0.3, 1 },
				Accel = Vector3.new(0, -1, 0),
				Life = { 1.2, 2 },
			},
			Mist = {
				Colors = { WingList.rgb(255, 255, 255), WingList.rgb(255, 240, 200) },
				Rate = 5,
				Size = { 0.4, 1.2 },
				Accel = Vector3.new(0, 2.5, 0),
				Alpha = 0.7,
				Emission = 1,
			},
			Light = { Color = WingList.rgb(255, 235, 170), Range = 10, Brightness = 1.6 },
		},
	},
	{
		Id = "Crystal",
		Scale = 1.48,
		Main = WingList.rgb(140, 215, 255),
		Edge = WingList.rgb(90, 170, 255),
		Rib = WingList.rgb(230, 250, 255),
		Extra = "palette",
		Palette = { WingList.rgb(150, 225, 255), WingList.rgb(215, 248, 255), WingList.rgb(110, 190, 255) },
		Trail = { WingList.rgb(200, 245, 255), WingList.rgb(110, 190, 255) },
		Fx = {
			Edge = WingList.rgb(120, 230, 255), -- ice: cyan glowing edges, white-blue twinkles, frost mist falling
			Sparks = {
				Colors = { WingList.rgb(255, 255, 255), WingList.rgb(120, 220, 255) },
				Rate = 24,
				Size = 0.3,
				Speed = { 0.3, 1.2 },
				Life = { 0.6, 1.4 },
			},
			Mist = {
				Colors = { WingList.rgb(200, 245, 255), WingList.rgb(120, 200, 255) },
				Rate = 6,
				Size = { 0.5, 1.5 },
				Accel = Vector3.new(0, -2, 0),
				Alpha = 0.65,
				Emission = 0.6,
			},
			Light = { Color = WingList.rgb(120, 220, 255), Range = 10, Brightness = 1.6 },
		},
	},
	{
		Id = "Phoenix",
		Scale = 1.54,
		Main = WingList.rgb(230, 60, 30),
		Edge = WingList.rgb(255, 140, 30),
		Rib = WingList.rgb(255, 220, 80),
		Extra = "palette",
		Glow = true,
		Palette = { WingList.rgb(255, 70, 30), WingList.rgb(255, 150, 30), WingList.rgb(255, 220, 70) },
		Trail = { WingList.rgb(255, 150, 30), WingList.rgb(255, 70, 30) },
		Fx = {
			Edge = WingList.rgb(255, 170, 40),
			Fire = { Color = WingList.rgb(255, 140, 30), Secondary = WingList.rgb(255, 40, 20) }, -- real flames on the wing tips + embers
			Sparks = {
				Texture = "fire",
				Colors = { WingList.rgb(255, 230, 100), WingList.rgb(255, 60, 20) },
				Rate = 26,
				Size = 0.32,
				Speed = { 1, 2.5 },
				Accel = Vector3.new(0, 5, 0),
				Life = { 0.6, 1.2 },
			},
			Light = { Color = WingList.rgb(255, 130, 40), Range = 12, Brightness = 2 },
		},
	},
	{
		Id = "Galaxy",
		Scale = 1.6,
		Main = WingList.rgb(50, 36, 130),
		Edge = WingList.rgb(255, 110, 220),
		Rib = WingList.rgb(255, 244, 150),
		Extra = "palette",
		Glow = true,
		Palette = { WingList.rgb(90, 60, 200), WingList.rgb(255, 110, 220), WingList.rgb(110, 220, 255) },
		Trail = { WingList.rgb(255, 110, 220), WingList.rgb(110, 220, 255) },
		Fx = {
			Edge = WingList.rgb(255, 120, 230), -- space: pink glowing edges, twinkling stars in 3 colours, a purple-blue nebula cloud
			Sparks = { Stars = true, Rate = 30, Size = 0.36, Speed = { 0.2, 1 }, Life = { 1, 2.2 } },
			Mist = {
				Colors = { WingList.rgb(150, 70, 255), WingList.rgb(60, 140, 255) },
				Rate = 7,
				Size = { 0.6, 1.8 },
				Accel = Vector3.new(0, 0.5, 0),
				Alpha = 0.6,
				Emission = 0.8,
			},
			Light = { Color = WingList.rgb(200, 110, 255), Range = 12, Brightness = 2 },
		},
	},
}

-- Event wings (Config.Flight.Wings entries with Event): built by WingForge.BuildEvent into the same folder, nothing else rebuilt.
WingList.EventTiers = {
	-- Halloween 2026: black membrane, purple edge, orange ribs, claws along the edge
	{
		Id = "Bat",
		Scale = 1.22,
		Main = WingList.rgb(40, 30, 52),
		Edge = WingList.rgb(120, 60, 190),
		Rib = WingList.rgb(255, 140, 30),
		Extra = "bat",
		Trail = { WingList.rgb(170, 90, 255), WingList.rgb(255, 140, 30) },
	},
	-- VAMPIRE WINGS, limited, Robux only (R$249): big black bat wings, glowing blood-red veins and edge,
	-- gold claws, crimson sparkles + a dark red mist drifting off them and a red glow (FX built into the
	-- model, so everyone sees them)
	{
		Id = "Vampire",
		Scale = 1.5,
		Main = WingList.rgb(22, 10, 18),
		Edge = WingList.rgb(200, 0, 40),
		Rib = WingList.rgb(255, 30, 60),
		Extra = "vampire",
		Finger = WingList.rgb(255, 20, 50),
		Claw = WingList.rgb(255, 205, 70),
		Trail = { WingList.rgb(255, 20, 50), WingList.rgb(90, 0, 20) },
	},
}

-- Hinge position (torso-local) per rig. Wings sit on the upper back, nearly touching in the middle.
WingList.HingeOffset = {
	R15 = Vector3.new(0.08, 0.55, 0.55), -- UpperTorso is ~1.6 tall
	R6 = Vector3.new(0.08, 0.80, 0.55), -- Torso is 2 tall
}

return WingList
