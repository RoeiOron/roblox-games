--!strict
-- The photo tasks.

local Photos = {}

-- Goo / trash
-- Camera photo line (Alien Points)
-- Every day 3 photo tasks: humans with a given hair, top and bottom colour (Appearances tags each customer).
-- pay per trait = round((PhotoPay + PhotoFramingBonus * framing) * (PhotoFlashMult with Bang-Flash!)), framing 0..1 =
--   half "centred" (1 - aim error / PhotoMaxAngle) + half "close" ((PhotoRange - distance) / (PhotoRange - 6))
--   -> 35.. 67.5 a trait, 70.. 135 with the flash
Photos.PhotoTraits = 3
Photos.PhotoPay = 35
Photos.PhotoFramingBonus = 32.5
Photos.PhotoFlashMult = 2
Photos.PhotoRange = 40 -- studs from your head to theirs
Photos.PhotoMaxAngle = 22 -- degrees between where you aim and the human's head
Photos.PhotoCooldown = 1.2 -- seconds between shots
Photos.PhotoAimFov = 38 -- camera field of view while aiming (normal 70)
Photos.PoseChance = 0.45 -- Posing Billboard: a leaving customer stops to pose for PoseTime seconds
Photos.PoseTime = 7
Photos.BoothChance = 0.6 -- Photobooth: a leaving customer with one of today's traits uses it
Photos.BoothTime = 4
-- colours of the traits (UI swatches); names match Appearances' tags
Photos.TraitColors = {
	black = Color3.fromRGB(35, 35, 38),
	brown = Color3.fromRGB(110, 70, 40),
	blonde = Color3.fromRGB(235, 200, 110),
	red = Color3.fromRGB(200, 50, 40),
	orange = Color3.fromRGB(235, 140, 40),
	blue = Color3.fromRGB(50, 100, 210),
	grey = Color3.fromRGB(130, 130, 135),
	white = Color3.fromRGB(240, 240, 240),
	green = Color3.fromRGB(50, 160, 70),
	beige = Color3.fromRGB(205, 180, 135),
}

return Photos
