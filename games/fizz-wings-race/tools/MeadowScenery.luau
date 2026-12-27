--!strict
-- Sky Meadow scenery (Fuel1): the big Lego landmarks, giant trees, clouds and hot-air balloons of the free-fly field
-- (Config.Flight.Meadow: Landmarks, GiantTrees, Clouds, Balloons). CourseBuilder.BuildMeadow() calls MeadowScenery.Build(meadowModel).
-- Everything is solid (land on a roof, a canopy, a cloud or a balloon basket to refuel) except the small details (windows, flags,
-- bubbles) and the turning parts (windmill blades, lighthouse beam), which are decoration. Turning parts are Models tagged
-- Config.Tags.MeadowSpin (attributes Axis, Rpm): SkyLifeController turns them on the client.
-- Landmarks are fixed (Config) and face -Z at Yaw 0; Yaw 180 faces the arrival pad. Random pieces use Config...Meadow.SceneSeed.
-- Run alone (Command Bar, Edit): require(script.Parent.CourseBuilder).BuildMeadow()   (rebuilds the whole meadow)

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.settings)
local K = require(ServerStorage.StyleKit.LegoKit)

local F: any = Config.Flight
local M: any = F.Meadow
local G: any = F.Tunnels.Ground
local P = K.Palette

local MeadowScenery = {}

local C = {
	White = Color3.fromRGB(255, 255, 255),
	Gold = P.Gold,
	GoldDark = Color3.fromRGB(230, 170, 30),
	Red = Color3.fromRGB(235, 60, 60),
	Orange = Color3.fromRGB(255, 140, 30),
	Yellow = Color3.fromRGB(255, 220, 60),
	Green = Color3.fromRGB(90, 200, 90),
	Blue = Color3.fromRGB(60, 120, 235),
	Sky = Color3.fromRGB(96, 214, 255),
	Purple = Color3.fromRGB(150, 90, 235),
	Pink = Color3.fromRGB(255, 130, 190),
	Skin = Color3.fromRGB(255, 214, 170),
	Dark = Color3.fromRGB(35, 35, 45),
	Glass = Color3.fromRGB(150, 215, 255),
	Brick = Color3.fromRGB(205, 90, 75),
	Sand = Color3.fromRGB(240, 214, 140),
	SandDark = Color3.fromRGB(226, 196, 120),
	Fur = Color3.fromRGB(196, 140, 84),
	FurDark = Color3.fromRGB(150, 98, 56),
}

type Put = (
	name: string,
	x: number,
	y: number,
	z: number,
	w: number,
	h: number,
	d: number,
	color: Color3,
	solid: boolean?,
	material: Enum.Material?
) -> Part

local function model(parent: Instance, name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

-- put(name, x, y, z, w, h, d, color, solid?, material?): a block centred at (x, y, z) in `base`'s frame, everything x `sc`.
-- solid == false -> decoration (no collision / query / shadow).
local function maker(parent: Instance, base: CFrame, sc: number): Put
	return function(name, x, y, z, w, h, d, color, solid, material)
		local props: { [string]: any } = {
			Name = name,
			Size = Vector3.new(w, h, d) * sc,
			CFrame = base * CFrame.new(x * sc, y * sc, z * sc),
			Color = color,
		}
		if material then
			props.Material = material
		end
		if solid == false then
			props.CastShadow = false
			return K.Deco(parent, props)
		end
		return K.Part(parent, props)
	end
end

-- ground frame of a landmark (lm.Y lifts it: the floating sky castle)
local function frame(lm: any): CFrame
	return CFrame.new(lm.X, G.Y + (lm.Y or 0), lm.Z) * CFrame.Angles(0, math.rad(lm.Yaw or 0), 0)
end

-- the built height (world Y of the highest point) of each landmark, filled by Build(); sky pieces stay out of a landmark's footprint below it
local tops: { [any]: number } = {}

-- long-range text on a K.Sign
local function widen(sign: Instance)
	for _, d in ipairs(sign:GetDescendants()) do
		if d:IsA("SurfaceGui") then
			d.MaxDistance = 3000
		end
	end
end

local function spin(m: Model, primary: BasePart, axis: string, rpm: number)
	m.PrimaryPart = primary
	m:SetAttribute("Axis", axis)
	m:SetAttribute("Rpm", rpm)
	CollectionService:AddTag(m, Config.Tags.MeadowSpin)
end

-- a hand-held Fizz bottle, bottom at y (decoration)
local function smallBottle(put: Put, x: number, y: number, z: number, k: number)
	put("Bottle", x, y + 7 * k, z, 8 * k, 14 * k, 8 * k, C.Sky, false)
	put("BottleLabel", x, y + 6 * k, z, 8.4 * k, 5 * k, 8.4 * k, C.White, false)
	put("BottleNeck", x, y + 17 * k, z, 4 * k, 6 * k, 4 * k, K.Shade(C.Sky, 0.25), false)
	put("BottleCap", x, y + 21 * k, z, 5 * k, 2 * k, 5 * k, C.Gold, false)
end

-- Landmarks. (parent, base = ground frame of the landmark, lm = the Config entry, rng)
local function welcome(parent: Instance, base: CFrame, _lm: any, _rng: Random)
	local m = model(parent, "WelcomeGate")
	local H = 24 -- soft launch: 80% of the old height (30), same width
	K.Gate(m, base, { Width = 40, Height = H, Color = P.StoneA, Style = "Open" })
	local sign = K.Sign(
		m,
		base * CFrame.new(0, H + 10, -3.2),
		"SKY MEADOW",
		{ Width = 44, Height = 10, Posts = false, Lift = 0, Color = C.Sky, Frame = C.White, TextColor = C.White }
	)
	widen(sign)
end

local function hero(parent: Instance, base: CFrame, lm: any, _rng: Random)
	local m = model(parent, "HeroStatue")
	local put = maker(m, base, lm.Scale or 1)
	local v = lm.Variant or 1
	local shirt = if v == 1 then C.Yellow else C.Sky
	local pants = if v == 1 then C.Blue else C.Red
	local hair = if v == 1 then P.Trunk else C.Dark
	put("Plinth", 0, 2, 0, 32, 4, 32, P.StoneA)
	put("Plinth", 0, 7, 0, 26, 6, 26, P.StoneB)
	put("PlinthCap", 0, 10.5, 0, 28, 1, 28, P.StoneLight)
	for _, s in ipairs({ -1, 1 }) do
		put("Leg", s * 5.5, 22, 0, 9, 22, 9, pants)
		put("Boot", s * 5.5, 12.5, -1.5, 10, 3, 12, C.Dark)
	end
	put("Torso", 0, 44, 0, 24, 22, 13, shirt)
	put("Belt", 0, 34.5, 0, 24.6, 3, 13.6, C.Dark)
	put("Buckle", 0, 34.5, -7, 4, 3, 0.8, C.Gold, false)
	put("Emblem", 0, 47, -6.9, 8, 8, 0.8, C.Gold, false)
	put("EmblemDot", 0, 47, -7.4, 3.2, 3.2, 0.8, C.Red, false)
	-- left arm down, right arm up holding a bottle
	put("Arm", -15, 45, 0, 6, 20, 7, shirt)
	put("Hand", -15, 33.5, 0, 6, 5, 6, C.Skin)
	put("Arm", 15, 57, 0, 6, 22, 7, shirt)
	put("Hand", 15, 71, 0, 6, 6, 6, C.Skin)
	smallBottle(put, 15, 74, 0, 1.5)
	-- head
	put("Head", 0, 62, 0, 13, 13, 13, C.Skin)
	put("Hair", 0, 70.5, 0, 14, 4, 14, hair)
	put("Fringe", 0, 67.5, -6.9, 14, 3, 1.4, hair, false)
	for _, s in ipairs({ -1, 1 }) do
		put("Eye", s * 3.2, 63, -6.9, 2.2, 2.6, 0.8, C.Dark, false)
	end
	put("Mouth", 0, 58.5, -6.9, 6, 1.2, 0.8, C.Red, false)
	-- stepped wings on the back
	for _, s in ipairs({ -1, 1 }) do
		put("Wing", s * 14, 52, 10, 3, 26, 10, C.White)
		put("Wing", s * 18, 49, 11, 3, 20, 9, P.Cream)
		put("Wing", s * 22, 46, 12, 3, 14, 8, C.White)
	end
end

local function bottleMonument(parent: Instance, base: CFrame, lm: any, rng: Random)
	local m = model(parent, "BottleMonument")
	local put = maker(m, base, lm.Scale or 1)
	local liquid = C.Sky
	put("Plinth", 0, 3, 0, 56, 6, 56, P.StoneA)
	put("Plinth", 0, 8, 0, 46, 4, 46, P.StoneB)
	put("Body", 0, 40, 0, 30, 60, 30, liquid)
	put("BodyBase", 0, 11.5, 0, 31, 3, 31, K.Shade(liquid, -0.25), false)
	put("Label", 0, 38, 0, 30.8, 22, 30.8, C.White, false)
	put("LabelStripe", 0, 28.5, 0, 31, 3, 31, C.Red, false)
	put("LabelStripe", 0, 47.5, 0, 31, 3, 31, C.Red, false)
	put("Shoulder", 0, 73, 0, 26, 6, 26, liquid)
	put("Shoulder", 0, 79, 0, 20, 6, 20, liquid)
	put("Neck", 0, 94, 0, 12, 24, 12, K.Shade(liquid, 0.2))
	put("Lip", 0, 108, 0, 16, 4, 16, C.White)
	put("Cap", 0, 113, 0, 15, 6, 15, C.Gold)
	put("CapTop", 0, 117, 0, 11, 2, 11, C.GoldDark)
	local sign = K.Sign(
		m,
		base * CFrame.new(0, 28, -15.8),
		"FIZZ",
		{ Width = 24, Height = 14, Posts = false, Lift = 0, Color = C.Red, Frame = C.White, TextColor = C.White }
	)
	widen(sign)
	for i = 1, 9 do -- bubbles rising from the cap
		local a, r, s = rng:NextNumber(0, 2 * math.pi), rng:NextNumber(8, 22), rng:NextNumber(2, 4.5)
		put(
			"Bubble",
			math.cos(a) * r,
			122 + rng:NextNumber(0, 36),
			math.sin(a) * r,
			s,
			s,
			s,
			if i % 2 == 0 then C.White else C.Glass,
			false
		)
	end
end

local function wingsMonument(parent: Instance, base: CFrame, lm: any, _rng: Random)
	local m = model(parent, "WingsMonument")
	local put = maker(m, base, lm.Scale or 1)
	put("Plinth", 0, 3, 0, 36, 6, 36, P.StoneA)
	put("Plinth", 0, 9, 0, 28, 6, 28, P.StoneB)
	put("Pillar", 0, 42, 0, 10, 60, 10, P.StoneLight)
	put("PillarBand", 0, 30, 0, 11, 3, 11, C.Gold, false)
	put("PillarBand", 0, 56, 0, 11, 3, 11, C.Gold, false)
	put("Orb", 0, 80, 0, 16, 16, 16, C.Gold)
	for _, s in ipairs({ -1, 1 }) do
		for i = 0, 7 do -- pixel wing: long feathers at the bottom, short ones on top
			local len = 52 - i * 6
			put("Feather", s * (8 + len / 2), 66 + i * 6.2, 0, len, 5.4, 7, if i % 2 == 0 then C.White else P.Cream)
		end
		put("Trim", s * 34, 63, 0, 52, 1.2, 7.4, C.Gold, false)
	end
end

local function petStatue(parent: Instance, base: CFrame, lm: any, _rng: Random)
	local m = model(parent, "PetStatue")
	local put = maker(m, base, lm.Scale or 1)
	put("Plinth", 0, 2, 0, 34, 4, 34, P.StoneA)
	put("Plinth", 0, 7, 0, 28, 6, 28, P.StoneB)
	put("PlinthCap", 0, 10.5, 0, 30, 1, 30, P.StoneLight)
	for _, s in ipairs({ -1, 1 }) do -- upright on two legs
		put("Leg", s * 5, 20, 0, 8, 18, 8, C.FurDark)
		put("Foot", s * 5, 12.5, -1.5, 9, 3, 11, C.Fur)
	end
	put("Body", 0, 39, 0, 20, 20, 14, C.Fur)
	put("Belly", 0, 38, -7.2, 14, 14, 0.8, P.Cream, false)
	put("Collar", 0, 49.5, 0, 21, 3, 15, C.Red)
	put("Tag", 0, 47, -7.8, 3, 3, 0.8, C.Gold, false)
	for _, s in ipairs({ -1, 1 }) do -- arms hold the bottle in front
		put("Arm", s * 8, 41, -8, 5, 5, 14, C.Fur)
	end
	smallBottle(put, 0, 32, -15, 1.4)
	put("Head", 0, 58, -1, 18, 15, 15, C.Fur)
	put("Snout", 0, 54.5, -10, 9, 7, 6, P.Cream)
	put("Nose", 0, 56.5, -13.2, 4, 3, 2, C.Dark, false)
	for _, s in ipairs({ -1, 1 }) do
		put("Eye", s * 4.5, 60.5, -8.6, 2.4, 3, 0.8, C.Dark, false)
		put("Ear", s * 8.5, 69, -1, 5, 10, 4, C.FurDark)
		put("EarInner", s * 8.5, 68.5, -3.2, 3, 7, 0.6, C.Pink, false)
	end
	put("Tail", 0, 34, 12, 4, 4, 10, C.Fur)
	put("Tail", 0, 41, 16, 4, 10, 4, C.Fur)
end

local function rainbow(parent: Instance, base: CFrame, _lm: any, _rng: Random)
	local m = model(parent, "Rainbow")
	local bands = { C.Red, C.Orange, C.Yellow, C.Green, C.Sky, C.Purple }
	local R, T, D, N = 100, 6, 10, 16
	for bi, color in ipairs(bands) do
		local r = R - (bi - 0.5) * T
		for i = 0, N do
			local th = math.pi * i / N
			local arc = math.pi * r / N * 1.12
			K.Part(
				m,
				{
					Name = "Band",
					Size = Vector3.new(T, arc, D),
					CFrame = base * CFrame.new(r * math.cos(th), r * math.sin(th), 0) * CFrame.Angles(0, 0, th),
					Color = color,
				}
			)
		end
	end
	local put = maker(m, base, 1)
	for _, s in ipairs({ -1, 1 }) do -- cloud feet
		put("Cloud", s * 82, 4, 0, 40, 8, 20, C.White)
		put("Cloud", s * 94, 10, 2, 22, 8, 14, C.White)
		put("Cloud", s * 72, 11, -1, 18, 6, 12, P.Cream)
	end
end

local function trophy(parent: Instance, base: CFrame, lm: any, _rng: Random)
	local m = model(parent, "Trophy")
	local put = maker(m, base, lm.Scale or 1)
	put("Base", 0, 2, 0, 44, 4, 44, P.StoneA)
	put("Base", 0, 6, 0, 36, 4, 36, P.StoneB)
	put("Base", 0, 10, 0, 28, 4, 28, C.GoldDark)
	put("Stem", 0, 24, 0, 8, 24, 8, C.Gold)
	put("Knob", 0, 30, 0, 14, 4, 14, C.GoldDark)
	local y = 36
	for _, w in ipairs({ 16, 20, 24, 28, 30, 30 }) do -- the cup widens layer by layer
		put("Cup", 0, y + 3, 0, w, 6, w, C.Gold)
		y += 6
	end
	put("Rim", 0, 73, 0, 32, 2, 32, C.GoldDark)
	for _, s in ipairs({ -1, 1 }) do
		put("Handle", s * 19, 62, 0, 4, 4, 6, C.GoldDark)
		put("Handle", s * 22, 54, 0, 4, 16, 6, C.GoldDark)
		put("Handle", s * 19, 46, 0, 4, 4, 6, C.GoldDark)
	end
	put("StarA", 0, 84, 0, 14, 4, 3, C.Yellow, false, Enum.Material.Neon)
	put("StarB", 0, 84, 0, 4, 14, 3, C.Yellow, false, Enum.Material.Neon)
	put("StarC", 0, 84, 0, 8, 8, 3, C.Yellow, false, Enum.Material.Neon)
end

local function windmill(parent: Instance, base: CFrame, lm: any, _rng: Random)
	local m = model(parent, "Windmill")
	local sc: number = lm.Scale or 1
	local put = maker(m, base, sc)
	for i, w in ipairs({ 24, 21, 18, 15 }) do
		put("Tower", 0, (i - 0.5) * 16, 0, w, 16, w, if i == 1 then C.Brick else P.Cream)
	end
	put("Roof", 0, 66, 0, 18, 4, 18, C.Red)
	put("Roof", 0, 70, 0, 13, 4, 13, C.Red)
	put("Roof", 0, 74, 0, 8, 4, 8, C.Red)
	put("RoofTip", 0, 77.5, 0, 3, 3, 3, C.Gold)
	put("Door", 0, 5, -12.3, 6, 10, 1, P.WoodDark, false)
	put("Window", 0, 28, -10.8, 4, 5, 1, C.Glass, false)
	put("Window", 0, 46, -9.3, 4, 5, 1, C.Glass, false)
	put("Axle", 0, 56, -9, 5, 5, 8, P.Iron)
	local blades = model(m, "Blades")
	local hubCF = base * CFrame.new(0, 56 * sc, -13.5 * sc)
	local hub = K.Deco(blades, { Name = "Hub", Size = Vector3.new(7, 7, 4) * sc, CFrame = hubCF, Color = P.Iron })
	for k = 0, 3 do
		local at = hubCF * CFrame.Angles(0, 0, k * math.pi / 2)
		K.Deco(
			blades,
			{
				Name = "Arm",
				Size = Vector3.new(2.4, 38, 1.6) * sc,
				CFrame = at * CFrame.new(0, 19 * sc, 0),
				Color = P.WoodDark,
			}
		)
		K.Deco(
			blades,
			{
				Name = "Sail",
				Size = Vector3.new(8, 26, 0.8) * sc,
				CFrame = at * CFrame.new(5.6 * sc, 24 * sc, -0.6 * sc),
				Color = C.White,
			}
		)
	end
	spin(blades, hub, "Z", 3)
end

local function lighthouse(parent: Instance, base: CFrame, lm: any, _rng: Random)
	local m = model(parent, "Lighthouse")
	local sc: number = lm.Scale or 1
	local put = maker(m, base, sc)
	put("Base", 0, 3, 0, 34, 6, 34, P.StoneA)
	put("Base", 0, 8, 0, 28, 4, 28, P.StoneB)
	for i = 0, 5 do
		local w = 22 - i * 1.4
		put("Tower", 0, 10 + (i + 0.5) * 16, 0, w, 16, w, if i % 2 == 0 then C.White else C.Red)
	end
	put("Door", 0, 16, -11.3, 5, 10, 1, P.WoodDark, false)
	put("Gallery", 0, 108, 0, 30, 4, 30, C.Dark)
	for _, s in ipairs({ -1, 1 }) do
		put("Rail", s * 14.5, 112, 0, 1, 4, 30, P.Iron, false)
		put("Rail", 0, 112, s * 14.5, 30, 4, 1, P.Iron, false)
	end
	put("LampRoom", 0, 118, 0, 14, 12, 14, C.Glass, true, Enum.Material.Glass)
	put("Light", 0, 118, 0, 7, 8, 7, C.Yellow, false, Enum.Material.Neon)
	put("Roof", 0, 126, 0, 18, 4, 18, C.Red)
	put("Roof", 0, 130, 0, 12, 4, 12, C.Red)
	put("RoofTip", 0, 133.5, 0, 6, 3, 6, C.Gold)
	local beacon = model(m, "Beacon")
	local at = base * CFrame.new(0, 118 * sc, 0)
	local core = K.Deco(
		beacon,
		{ Name = "Core", Size = Vector3.new(3, 3, 3) * sc, CFrame = at, Color = C.Yellow, Material = Enum.Material.Neon }
	)
	K.Deco(
		beacon,
		{
			Name = "Beam",
			Size = Vector3.new(5, 4, 120) * sc,
			CFrame = at,
			Color = C.Yellow,
			Material = Enum.Material.Neon,
			Transparency = 0.55,
			CastShadow = false,
		}
	)
	spin(beacon, core, "Y", 7)
end

-- Setback tiers { share of the height, width factor }: a low block is one box, a mid tower gets one setback, a tall tower two.
-- Every setback ledge is solid (land on it to refuel); the window bands, corner pilasters, crown and mast are decoration or thin.
local function tiersFor(h: number): { { number } }
	if h <= 150 then
		return { { 1, 1 } }
	elseif h <= 300 then
		return { { 0.72, 1 }, { 0.28, 0.66 } }
	end
	return { { 0.55, 1 }, { 0.3, 0.76 }, { 0.15, 0.5 } }
end

local function skyscraper(parent: Instance, base: CFrame, w: number, d: number, h: number, wall: Color3)
	local m = model(parent, "Skyscraper")
	local put = maker(m, base, 1)
	local tiers = tiersFor(h)
	local y0, topW, topD = 0, w, d
	for i, t in ipairs(tiers) do
		local th, tw, td = h * t[1], w * t[2], d * t[2]
		put("Body", 0, y0 + th / 2, 0, tw, th, td, K.Shade(wall, -0.05 * (i - 1)))
		if th >= 60 then -- a darker frame up the four corners
			for _, sx in ipairs({ -1, 1 }) do
				for _, sz in ipairs({ -1, 1 }) do
					put("Pilaster", sx * tw / 2, y0 + th / 2, sz * td / 2, 2.6, th, 2.6, K.Shade(wall, -0.28))
				end
			end
		end
		local y = y0 + 8
		while y < y0 + th - 4 do
			put("Windows", 0, y, 0, tw + 0.8, 3, td + 0.8, C.Glass, false)
			y += 12
		end
		if i < #tiers then
			put("Ledge", 0, y0 + th, 0, tw + 3, 1.6, td + 3, K.Shade(wall, -0.32))
		end
		y0 += th
		topW, topD = tw, td
	end
	put("Cap", 0, h + 1, 0, topW + 2, 2, topD + 2, K.Shade(wall, -0.3))
	if h >= 200 then
		put("Crown", 0, h + 2.4, 0, topW + 2.6, 0.8, topD + 2.6, C.Sky, false, Enum.Material.Neon)
	end
	local mast = if h >= 300 then 36 elseif h >= 150 then 22 else 12
	put("Antenna", 0, h + 2 + mast / 2, 0, 1.2, mast, 1.2, P.Iron, false)
	put("Beacon", 0, h + 2.5 + mast, 0, 2.4, 2.4, 2.4, C.Red, false, Enum.Material.Neon)
	put("Door", 0, 3, -d / 2 - 0.2, 6, 6, 0.8, C.Dark, false)
	put("Awning", 0, 8, -d / 2 - 1.6, math.min(14, w * 0.5), 1, 3.6, C.Red, false)
end

-- The skyline: 8 towers (the first, in the middle, is the "FIZZ" tower) and 6 low blocks round the edge of a 210 plaza.
-- Heights are final studs; the landmark's HeightScale (Config) multiplies them (tuning knob, 1 = as listed).
local CITY_HALF = 105
local CITY_BLOCKS = { -- { dx, dz, w, d, h }
	{ 6, 8, 36, 36, 455 },
	{ -34, -52, 32, 30, 367 },
	{ -56, 18, 34, 34, 315 },
	{ 46, -44, 34, 32, 262 },
	{ -26, 62, 30, 30, 245 },
	{ 48, 54, 30, 28, 192 },
	{ 76, 6, 26, 26, 157 },
	{ -84, -38, 26, 26, 210 },
	{ -86, 62, 24, 24, 70 },
	{ 84, -82, 22, 22, 60 },
	{ 2, -92, 26, 22, 80 },
	{ 34, 94, 26, 18, 50 },
	{ 88, 58, 20, 20, 45 },
	{ -88, -88, 20, 20, 55 },
}

local function city(parent: Instance, base: CFrame, lm: any, rng: Random)
	local m = model(parent, "City")
	local put = maker(m, base, 1)
	local hs: number = lm.HeightScale or 1
	put("Plaza", 0, 0.5, 0, 2 * CITY_HALF, 1, 2 * CITY_HALF, P.StoneLight)
	put("Road", 0, 1.05, 0, 2 * CITY_HALF, 0.2, 10, P.StoneB, false)
	put("Road", 0, 1.05, 0, 10, 0.2, 2 * CITY_HALF, P.StoneB, false)
	local walls = {
		Color3.fromRGB(120, 150, 200),
		Color3.fromRGB(200, 205, 215),
		Color3.fromRGB(90, 95, 110),
		Color3.fromRGB(235, 150, 70),
		C.Brick,
		Color3.fromRGB(110, 190, 200),
	}
	for i, b in ipairs(CITY_BLOCKS) do
		local h = b[5] * hs
		skyscraper(m, base * CFrame.new(b[1], 1, b[2]), b[3], b[4], h, walls[(i + rng:NextInteger(0, 2)) % #walls + 1])
		if i == 1 then -- the big sign on the centre tower, on its second tier, facing the field
			local tier = tiersFor(h)[2]
			local shrink = if tier then tier[2] else 1
			local sign = K.Sign(
				m,
				base * CFrame.new(b[1], 1 + h * 0.7, b[2] - b[4] * shrink / 2 - 0.6),
				"FIZZ",
				{ Width = 22, Height = 7, Posts = false, Lift = 0, Color = C.Sky, Frame = C.White, TextColor = C.White }
			)
			widen(sign)
		end
	end
	-- street lamps along the two roads, never inside a building
	for _, side in ipairs({ -7, 7 }) do
		for step = -4, 4 do
			for _, axis in ipairs({ "x", "z" }) do
				local lx = if axis == "x" then step * 22 else side
				local lz = if axis == "x" then side else step * 22
				local inside = false
				for _, b in ipairs(CITY_BLOCKS) do
					if math.abs(lx - b[1]) < b[3] / 2 + 3 and math.abs(lz - b[2]) < b[4] / 2 + 3 then
						inside = true
						break
					end
				end
				if
					not inside
					and math.abs(lx) < CITY_HALF - 4
					and math.abs(lz) < CITY_HALF - 4
					and not (axis == "z" and step == 0)
					and not (axis == "x" and step == 0)
				then
					put("LampPole", lx, 8, lz, 1.2, 14, 1.2, P.Iron, false)
					put("LampHead", lx, 15.5, lz, 3.2, 1.6, 3.2, C.Yellow, false, Enum.Material.Neon)
				end
			end
		end
	end
end

local function castle(parent: Instance, base: CFrame, lm: any, _rng: Random)
	local m = model(parent, "Castle")
	local put = maker(m, base, lm.Scale or 1)
	local stone, stone2 = P.StoneA, P.StoneB
	put("Yard", 0, 0.5, 0, 92, 1, 92, P.StoneLight)
	-- curtain wall (the front, -Z, has a gate)
	put("WallBack", 0, 14, 50, 100, 28, 8, stone)
	put("WallLeft", -50, 14, 0, 8, 28, 100, stone)
	put("WallRight", 50, 14, 0, 8, 28, 100, stone)
	put("WallFront", -30, 14, -50, 40, 28, 8, stone)
	put("WallFront", 30, 14, -50, 40, 28, 8, stone)
	put("Lintel", 0, 24, -50, 20, 8, 8, stone2)
	for k = -1, 1 do
		put("Bar", k * 5, 9, -50.5, 1, 18, 1, P.Iron, false)
	end
	put("Bridge", 0, 1, -68, 20, 2, 30, P.Wood)
	for i = -4, 4 do -- crenellations along the wall tops
		put("Merlon", i * 10, 30.5, 50, 5, 5, 6, stone2, false)
		put("Merlon", -50, 30.5, i * 10, 6, 5, 5, stone2, false)
		put("Merlon", 50, 30.5, i * 10, 6, 5, 5, stone2, false)
		if math.abs(i) >= 2 then
			put("Merlon", i * 10, 30.5, -50, 5, 5, 6, stone2, false)
		end
	end
	-- four corner towers with stepped roofs, a slit window and a flag
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			local x, z = sx * 50, sz * 50
			put("Tower", x, 23, z, 20, 46, 20, stone2)
			put("TowerRing", x, 47.5, z, 24, 3, 24, stone)
			for _, cx in ipairs({ -1, 1 }) do
				for _, cz in ipairs({ -1, 1 }) do
					put("Merlon", x + cx * 10, 51.5, z + cz * 10, 5, 5, 5, stone, false)
				end
			end
			put("Roof", x, 52.5, z, 18, 3, 18, C.Blue)
			put("Roof", x, 55.5, z, 12, 3, 12, C.Blue)
			put("Roof", x, 58.5, z, 6, 3, 6, C.Blue)
			put("Pole", x, 66, z, 0.8, 12, 0.8, P.Iron, false)
			put("Flag", x + 3, 69, z, 6, 4, 0.5, C.Red, false)
			put("Slit", x, 32, z - 10.3, 3, 8, 0.8, C.Dark, false)
		end
	end
	-- the keep
	local kz = 12
	put("Keep", 0, 32, kz, 36, 64, 34, stone)
	put("KeepBand", 0, 22, kz, 36.8, 2.4, 34.8, stone2, false)
	put("KeepBand", 0, 44, kz, 36.8, 2.4, 34.8, stone2, false)
	for _, wx in ipairs({ -9, 9 }) do
		put("Window", wx, 34, kz - 17.2, 5, 8, 0.8, C.Glass, false)
	end
	put("Window", 0, 54, kz - 17.2, 6, 8, 0.8, C.Glass, false)
	put("Door", 0, 7, kz - 17.2, 8, 14, 0.8, P.WoodDark, false)
	put("KeepRoof", 0, 66, kz, 40, 4, 38, C.Red)
	put("KeepRoof", 0, 70, kz, 30, 4, 28, C.Red)
	put("KeepRoof", 0, 74, kz, 20, 4, 18, C.Red)
	put("KeepRoof", 0, 78, kz, 10, 4, 8, C.Red)
	put("Pole", 0, 90, kz, 1, 20, 1, P.Iron, false)
	put("Flag", 5, 96, kz, 10, 6, 0.6, C.Gold, false)
	for _, tx in ipairs({ -16, 16 }) do
		for _, tz in ipairs({ -1, 1 }) do
			put("Turret", tx, 71, kz + tz * 15, 10, 14, 10, stone2)
			put("TurretRoof", tx, 79.5, kz + tz * 15, 12, 3, 12, C.Blue)
		end
	end
end

local function pyramid(parent: Instance, base: CFrame, lm: any, _rng: Random)
	local m = model(parent, "Pyramid")
	local put = maker(m, base, lm.Scale or 1)
	local layers = 14
	for i = 0, layers - 1 do
		local w = 110 - i * 7.4
		put("Layer", 0, 2.5 + i * 5, 0, w, 5, w, if i % 2 == 0 then C.Sand else C.SandDark)
	end
	put("Cap", 0, 2.5 + layers * 5 + 0.5, 0, 7, 6, 7, C.Gold)
	put("Door", 0, 7, -57, 12, 14, 3, C.Dark, false)
	put("Lintel", 0, 15.5, -57, 18, 3, 4, C.SandDark)
	for _, s in ipairs({ -1, 1 }) do
		for i = 0, 5 do
			local w = 40 - i * 6.4
			put("Mini", s * 78, 2.5 + i * 5, 20, w, 5, w, if i % 2 == 0 then C.Sand else C.SandDark)
		end
	end
end

-- Mountains round the field + the floating sky castle (Fuel1 "wow" pass)
local WATER = Color3.fromRGB(96, 200, 255)
local WATER_DEEP = Color3.fromRGB(70, 170, 245)
local MOUNTAIN_LAYER = 22 -- height of one terrace (studs)

-- n growing insets from 0 up to just below `total` (random step weights, concave profile): every terrace sits inside the one below it
local function stepInsets(r: Random, n: number, total: number): { number }
	local weights: { number } = {}
	local sum = 0
	for i = 1, n do
		weights[i] = r:NextNumber(0.55, 1.45)
		sum += weights[i]
	end
	local out: { number } = {}
	local acc = 0
	for i = 1, n do
		out[i] = total * (acc / sum) ^ 1.2
		acc += weights[i]
	end
	return out
end

-- grass foot, dirt, stone, snow cap; two tones that alternate terrace by terrace (the Lego brick look). a = height share 0..1
local function terraceColor(a: number, i: number): Color3
	local even = i % 2 == 0
	if a < 0.12 then
		return if even then P.GrassA else P.GrassB
	elseif a < 0.3 then
		return if even then P.DirtA else P.DirtB
	elseif a < 0.7 then
		return if even then P.StoneA else P.StoneB
	end
	return if even then P.Snow else P.SnowA
end

type Terrace = { x0: number, x1: number, z0: number, z1: number, cy: number, lh: number }

-- Config entry: X, Z, Yaw (front = -Z faces the field), Width (local X), Depth (local Z), Height, Seed, Foot (trees / rocks round the base),
-- Fall (a waterfall down the front of the main peak into a pond). All terraces are solid: land on any ledge to refuel.
local function mountain(parent: Instance, base: CFrame, lm: any, _rng: Random)
	local m = model(parent, "Mountain")
	local put = maker(m, base, 1)
	local r = Random.new(lm.Seed or 1)
	local W: number, D: number, H: number = lm.Width, lm.Depth, lm.Height
	-- the main peak and its lower shoulders, one of three layouts by seed: { x share, z share, size share, height share }
	local layout = (lm.Seed or 1) % 3
	-- (every peak stays inside the footprint: |share| + size / 2 <= 0.5, so the Keep circles and the ground bounds hold)
	local peaks = if layout == 0
		then { { 0, 0, 1, 1 }, { -0.19, 0.19, 0.62, 0.62 }, { 0.25, -0.25, 0.5, 0.48 } }
		elseif layout == 1 then {
			{ 0.08, 0, 0.84, 1 },
			{ -0.2, 0.15, 0.6, 0.78 },
			{ 0.26, -0.25, 0.48, 0.42 },
			{ -0.05, 0.32, 0.36, 0.3 },
		}
		else {
			{ -0.08, 0.02, 0.84, 1 },
			{ 0.2, 0.06, 0.6, 0.66 },
			{ -0.28, -0.26, 0.44, 0.4 },
			{ 0.15, -0.3, 0.4, 0.3 },
		}
	local main: { Terrace } = {}
	local summitX, summitZ, summitY = 0, 0, 0
	for pi, pk in ipairs(peaks) do
		local pw, pd, ph = W * pk[3], D * pk[3], H * pk[4]
		local n = math.max(4, math.floor(ph / MOUNTAIN_LAYER + 0.5))
		local lh = ph / n
		local inL, inR = stepInsets(r, n, pw * 0.45), stepInsets(r, n, pw * 0.45)
		local inF, inB = stepInsets(r, n, pd * 0.45), stepInsets(r, n, pd * 0.45)
		for i = 1, n do
			local x0, x1 = -pw / 2 + inL[i], pw / 2 - inR[i]
			local z0, z1 = -pd / 2 + inF[i], pd / 2 - inB[i]
			local cy = (i - 0.5) * lh
			local cx, cz = pk[1] * W + (x0 + x1) / 2, pk[2] * D + (z0 + z1) / 2
			put("Terrace", cx, cy, cz, x1 - x0, lh, z1 - z0, terraceColor(cy / H, i + pi))
			if pi == 1 then
				table.insert(main, { x0 = x0, x1 = x1, z0 = z0, z1 = z1, cy = cy, lh = lh })
				summitX, summitZ, summitY = cx, cz, i * lh
			end
		end
	end
	-- snow overhang where the white starts, a pole and a gold flag on the summit
	for i, t in ipairs(main) do
		if t.cy / H >= 0.7 then
			put(
				"SnowSkirt",
				(t.x0 + t.x1) / 2,
				(i - 1) * t.lh + 3,
				(t.z0 + t.z1) / 2,
				t.x1 - t.x0 + 3,
				6,
				t.z1 - t.z0 + 3,
				P.Snow
			)
			break
		end
	end
	put("Pole", summitX, summitY + 12, summitZ, 1.2, 24, 1.2, P.Iron, false)
	put("Flag", summitX + 7, summitY + 19, summitZ, 12, 7, 0.6, C.Gold, false)
	-- waterfall: one thin sheet per terrace down the front, into a pond at the foot
	local pondX, pondZ = 0, 0
	if lm.Fall then
		local fx = (lm.FallX or -0.12) * W
		for i = math.floor(#main * 0.66), 1, -1 do
			local t = main[i]
			if fx - 6 > t.x0 + 1 and fx + 6 < t.x1 - 1 then
				K.Deco(
					m,
					{
						Name = "Fall",
						Size = Vector3.new(9, t.lh + 0.4, 1.6),
						CFrame = base * CFrame.new(fx, t.cy, t.z0 - 0.8),
						Color = WATER,
						Material = Enum.Material.Neon,
						Transparency = 0.3,
						CastShadow = false,
					}
				)
			end
		end
		pondX, pondZ = fx, main[1].z0 - 18
		K.RoundBox(m, base * CFrame.new(pondX, 0.45, pondZ), Vector3.new(36, 0.9, 30), WATER_DEEP, 0.3, "Pond")
	end
	-- trees and boulders round the foot: front and sides, hugging the footprint, inside the ground, off the pond and other landmarks
	for k = 1, lm.Foot or 0 do
		local scale = if k % 3 == 0 then r:NextNumber(2.2, 3.4) else r:NextNumber(2.6, 4)
		local seed = r:NextInteger(1, 999)
		local x, z
		if r:NextNumber() < 0.6 then
			x, z = r:NextNumber(-W / 2, W / 2), -D / 2 - r:NextNumber(6, 16)
		else
			x, z = (if r:NextNumber() < 0.5 then -1 else 1) * (W / 2 + r:NextNumber(6, 16)), r:NextNumber(-D / 2, D / 2)
		end
		local at = base * CFrame.new(x, 0, z)
		local wp = at.Position
		local reach = (if k % 3 == 0 then 7 else 10) * scale -- canopy / boulder half width
		local ok = wp.X > G.MinX + reach and wp.X < G.MaxX - reach and wp.Z > G.FarZ + reach and wp.Z < G.NearZ - reach
		for _, isl in ipairs(M.Islands) do -- a tree is up to ~27 x scale tall: keep out from under low islands
			if
				isl[2] - isl[4] < 28 * scale
				and (Vector2.new(wp.X, wp.Z) - Vector2.new(isl[1], isl[3])).Magnitude < isl[4] + reach
			then
				ok = false
			end
		end
		if ok and lm.Fall and (Vector2.new(x, z) - Vector2.new(pondX, pondZ)).Magnitude < 30 then
			ok = false
		end
		if ok then
			for _, other in ipairs(M.Landmarks) do
				if other ~= lm then
					for _, kp in ipairs(other.Keep or { { 0, 0, other.R } }) do
						if
							kp[3] > 0
							and (Vector2.new(wp.X, wp.Z) - Vector2.new(other.X + kp[1], other.Z + kp[2])).Magnitude
								< kp[3] + reach
						then
							ok = false
							break
						end
					end
				end
				if not ok then
					break
				end
			end
		end
		if ok then
			if k % 3 == 0 then
				K.Rock(m, at, { Scale = scale, Seed = seed })
			else
				K.Tree(m, at, { Scale = scale, Seed = seed })
			end
		end
	end
end

-- Config entry: X, Z, Y (height of the island top above the ground), Yaw, Radius (half the island), Scale (of the castle), R / Keep.
-- A square grass island on stepped dirt and rock spikes, the Castle on top, a ring of trees and flowers, and a waterfall from a stone
-- spout at the front rim (-Z, the gate side) all the way down to a pond on the ground. Everything but the water and flowers is solid.
local function skyCastle(parent: Instance, base: CFrame, lm: any, rng: Random)
	local m = model(parent, "SkyCastle")
	local put = maker(m, base, 1)
	local R: number = lm.Radius or 84
	K.RoundBox(m, base * CFrame.new(0, -3, 0), Vector3.new(2 * R, 6, 2 * R), P.Grass, 1.5, "Top")
	local TERRACES, TH = 9, 9
	for j = 1, TERRACES do
		local k = 1 - 0.1 * j
		K.RoundBox(
			m,
			base * CFrame.new(0, -6 - (j - 0.5) * TH, 0),
			Vector3.new(2 * R * k, TH, 2 * R * k),
			if j % 2 == 1 then P.DirtA else P.DirtB,
			1.5,
			"Dirt"
		)
	end
	local bottom = -6 - TERRACES * TH
	for _, s in ipairs({ { 0, 0, 14, 44 }, { -9, 6, 8, 30 }, { 8, -7, 9, 26 }, { 5, 10, 6, 20 }, { -6, -9, 7, 22 } }) do
		put("Spike", s[1], bottom - s[4] / 2, s[2], s[3], s[4], s[3], P.DirtB)
	end
	local cs: number = lm.Scale or 0.8
	castle(m, base, { Scale = cs }, rng)
	-- a stone path from the drawbridge to the front rim (where the waterfall pours off)
	local bridgeEnd = -(68 + 15) * cs
	put("Path", 0, 0.2, (bridgeEnd - R) / 2, 9, 0.4, R + bridgeEnd, P.StoneLight, false)
	-- trees and flowers on the apron (never on the path)
	for k = 1, 8 do
		local a = k / 8 * 2 * math.pi + rng:NextNumber(-0.2, 0.2)
		local dist = rng:NextNumber(R * 0.72, R * 0.9)
		local tx, tz = math.cos(a) * dist, math.sin(a) * dist
		if not (math.abs(tx) < 16 and tz < 0) then
			K.Tree(
				m,
				base * CFrame.new(tx, 0, tz),
				{
					Scale = rng:NextNumber(1.3, 1.8),
					Seed = rng:NextInteger(1, 999),
					Leaf = M.IslandTops[rng:NextInteger(1, 2)],
				}
			)
		end
	end
	for _ = 1, 24 do
		local a, dist = rng:NextNumber(0, 2 * math.pi), rng:NextNumber(R * 0.5, R * 0.9)
		put(
			"Flower",
			math.cos(a) * dist,
			0.6,
			math.sin(a) * dist,
			1.4,
			1.2,
			1.4,
			M.Flowers[rng:NextInteger(1, #M.Flowers)],
			false
		)
	end
	-- waterfall from the front rim to the ground (its own model: the island's box stays up in the sky)
	local drop: number = (lm.Y or 0) - 1
	if drop > 20 then
		local zf = -(R + 5)
		put("Spout", 0, -2.5, zf + 3, 14, 5, 12, P.StoneB)
		local fm = model(parent, "SkyCastleFall")
		local fallLen = drop - 5
		local at = base * CFrame.new(0, -5 - fallLen / 2, zf)
		K.Deco(
			fm,
			{
				Name = "Fall",
				Size = Vector3.new(10, fallLen, 3),
				CFrame = at,
				Color = WATER,
				Material = Enum.Material.Neon,
				Transparency = 0.3,
				CastShadow = false,
			}
		)
		K.Deco(
			fm,
			{
				Name = "FallCore",
				Size = Vector3.new(4, fallLen, 3.4),
				CFrame = at,
				Color = C.White,
				Material = Enum.Material.Neon,
				Transparency = 0.45,
				CastShadow = false,
			}
		)
		local ground = base * CFrame.new(0, -(lm.Y or 0), zf)
		K.RoundBox(fm, ground * CFrame.new(0, 0.45, 0), Vector3.new(44, 0.9, 44), WATER_DEEP, 0.3, "Pond")
		for _, mist in ipairs({ { 0, 4, 0, 26, 8, 26 }, { 6, 9, -3, 16, 8, 16 }, { -7, 7, 4, 14, 7, 14 } }) do
			K.Deco(
				fm,
				{
					Name = "Mist",
					Size = Vector3.new(mist[4], mist[5], mist[6]),
					CFrame = ground * CFrame.new(mist[1], mist[2], mist[3]),
					Color = C.White,
					Transparency = 0.55,
					CastShadow = false,
				}
			)
		end
	end
end

-- A knight statue on a plinth (the two guards of the ground Castle's gate): plumed helmet, both hands on a sword planted in front, a shield leaning at its side.
local function knight(parent: Instance, base: CFrame, lm: any, _rng: Random)
	local m = model(parent, "Knight")
	local put = maker(m, base, lm.Scale or 1)
	local armor, armor2 = Color3.fromRGB(178, 184, 198), Color3.fromRGB(124, 130, 148)
	put("Plinth", 0, 2, 0, 32, 4, 32, P.StoneA)
	put("Plinth", 0, 7, 0, 26, 6, 26, P.StoneB)
	put("PlinthCap", 0, 10.5, 0, 28, 1, 28, P.StoneLight)
	for _, s in ipairs({ -1, 1 }) do
		put("Boot", s * 5.5, 13, -1.5, 9, 4, 12, armor2)
		put("Leg", s * 5.5, 22, 0, 8, 16, 8, armor)
		put("Knee", s * 5.5, 21, -4.6, 6, 5, 1.4, armor2, false)
	end
	put("Skirt", 0, 31.5, 0, 23, 4, 13, armor2)
	put("Torso", 0, 41, 0, 22, 16, 12, armor)
	put("Chest", 0, 42, -6.4, 14, 9, 1, armor2, false)
	put("Emblem", 0, 42, -7, 5, 5, 0.8, C.Red, false)
	for _, s in ipairs({ -1, 1 }) do
		put("Pauldron", s * 13.5, 47.5, 0, 8, 6, 12, armor2)
		put("Arm", s * 14.5, 41, 0, 6, 14, 7, armor)
		put("Forearm", s * 8, 38.5, -6, 12, 5, 7, armor)
	end
	put("Blade", 0, 22, -8, 2.4, 22, 1.2, C.White)
	put("Guard", 0, 33.5, -8, 12, 2, 3, C.Gold)
	put("Grip", 0, 37.5, -8, 2.4, 6, 2.4, P.WoodDark)
	put("Pommel", 0, 41.5, -8, 4, 3, 4, C.Gold)
	local side = if lm.Variant == 2 then 1 else -1 -- Variant 2 = the mirror twin (shield on the other side)
	put("Shield", side * 12, 24, -6, 3, 24, 14, C.Blue)
	put("ShieldEmblem", side * 13.7, 26, -6, 0.8, 8, 8, C.Gold, false)
	put("Neck", 0, 51, 0, 6, 3, 6, armor2)
	put("Head", 0, 57.5, 0, 12, 11, 12, armor)
	put("Visor", 0, 58, -6.2, 9, 2, 0.8, C.Dark, false)
	put("VisorBar", 0, 55.5, -6.2, 1.2, 4, 0.8, C.Dark, false)
	put("Crest", 0, 64.5, 0, 2.4, 4, 13, C.Red)
	put("Plume", 0, 68.5, 3, 3, 5, 9, C.Red)
end

-- The sky station: a landing deck with a hub tower, solar panels on booms and a turning ring, far above the sky castle (lm.Y = deck level).
-- Clouds in between are stepping stones; a big bottle reaches it. Deck, hub, dome, booms and panels are solid (land and refuel);
-- the ring (model "Ring", tagged MeadowSpin), its windows, the grid lines, lights, mast and beacon are decoration.
local function station(parent: Instance, base: CFrame, lm: any, _rng: Random)
	local m = model(parent, "Station")
	local sc: number = lm.Scale or 1
	local put = maker(m, base, sc)
	local steel = Color3.fromRGB(150, 158, 175)
	local panelBlue = Color3.fromRGB(36, 64, 140)
	put("Deck", 0, 2, 0, 120, 4, 120, steel)
	put("DeckTop", 0, 4.6, 0, 108, 1.2, 108, P.StoneLight)
	for _, s in ipairs({ -1, 1 }) do
		put("EdgeLight", s * 57, 5.4, 0, 1.6, 0.8, 100, C.Sky, false, Enum.Material.Neon)
		put("EdgeLight", 0, 5.4, s * 57, 100, 0.8, 1.6, C.Sky, false, Enum.Material.Neon)
		for _, z in ipairs({ -1, 1 }) do
			put("LandingPad", s * 38, 5.3, z * 38, 20, 0.6, 20, C.Yellow, false, Enum.Material.Neon)
			put("LandingPad", s * 38, 5.7, z * 38, 14, 0.6, 14, steel, false)
		end
	end
	-- hub tower with window rows and the sign on the arrival side (-Z)
	put("Hub", 0, 26, 0, 44, 44, 44, C.White)
	put("HubBand", 0, 10, 0, 45.2, 4, 45.2, C.Blue, false)
	put("HubBand", 0, 46, 0, 45.2, 4, 45.2, C.Blue, false)
	put("HubWindows", 0, 18, 0, 45.2, 3, 45.2, C.Glass, false, Enum.Material.Neon)
	put("HubWindows", 0, 41, 0, 45.2, 3, 45.2, C.Glass, false, Enum.Material.Neon)
	local sign = K.Sign(
		m,
		base * CFrame.new(0, 29.5 * sc, -22.8 * sc),
		"FIZZ STATION",
		{
			Width = 34 * sc,
			Height = 8 * sc,
			Posts = false,
			Lift = 0,
			Color = C.Blue,
			Frame = C.White,
			TextColor = C.White,
		}
	)
	widen(sign)
	put("Dome", 0, 53, 0, 36, 10, 36, C.Glass, true, Enum.Material.Glass)
	put("Dome", 0, 62, 0, 24, 8, 24, C.Glass, true, Enum.Material.Glass)
	put("DomeCap", 0, 67.5, 0, 14, 3, 14, steel)
	put("Mast", 0, 84, 0, 3, 30, 3, P.Iron, false)
	put("Beacon", 0, 100.5, 0, 5, 5, 5, C.Red, false, Enum.Material.Neon)
	-- engine under the deck
	put("Engine", 0, -8, 0, 40, 16, 40, C.Dark)
	put("Nozzle", 0, -19, 0, 28, 6, 28, P.Iron)
	put("EngineGlow", 0, -22.6, 0, 22, 1.6, 22, C.Sky, false, Enum.Material.Neon)
	-- solar panels on two long booms
	for _, s in ipairs({ -1, 1 }) do
		put("Boom", s * 87, 26, 0, 130, 4, 4, P.Iron)
		for _, px in ipairs({ 88, 132 }) do
			put("Panel", s * px, 26, 0, 40, 50, 2, panelBlue)
			for gx = -1, 1 do
				put("PanelGrid", s * px + gx * 13, 26, -1.2, 0.8, 48, 0.4, C.Sky, false, Enum.Material.Neon)
			end
			put("PanelGrid", s * px, 26, -1.2, 38, 0.8, 0.4, C.Sky, false, Enum.Material.Neon)
		end
	end
	-- the turning ring round the mast (decoration: a real spinner would not stay in step with the server)
	local ringY, ringR, segs = 78 * sc, 66 * sc, 16
	local centre = Vector3.new(0, ringY, 0)
	local ring = model(m, "Ring")
	local axis = K.Deco(
		ring,
		{ Name = "RingHub", Size = Vector3.new(9, 9, 9) * sc, CFrame = base * CFrame.new(centre), Color = P.Iron }
	)
	local len = 2 * math.pi * ringR / segs * 1.06
	for i = 0, segs - 1 do
		local th = i / segs * 2 * math.pi
		local at = base * CFrame.lookAt(Vector3.new(ringR * math.cos(th), ringY, ringR * math.sin(th)), centre)
		K.Deco(
			ring,
			{
				Name = "Segment",
				Size = Vector3.new(len, 10 * sc, 12 * sc),
				CFrame = at,
				Color = if i % 2 == 0 then C.White else steel,
			}
		)
		if i % 2 == 0 then
			K.Deco(
				ring,
				{
					Name = "RingWindow",
					Size = Vector3.new(len * 0.7, 3 * sc, 0.8 * sc),
					CFrame = at * CFrame.new(0, 1 * sc, -6.2 * sc),
					Color = C.Sky,
					Material = Enum.Material.Neon,
				}
			)
		end
	end
	for k = 0, 3 do
		local th = k * math.pi / 2
		local mid = Vector3.new(ringR * 0.5 * math.cos(th), ringY, ringR * 0.5 * math.sin(th))
		K.Deco(
			ring,
			{
				Name = "Spoke",
				Size = Vector3.new(3 * sc, 3 * sc, ringR - 6 * sc),
				CFrame = base * CFrame.lookAt(mid, centre),
				Color = P.Iron,
			}
		)
	end
	spin(ring, axis, "Y", 2)
end

local BUILD: { [string]: (Instance, CFrame, any, Random) -> () } = {
	Welcome = welcome,
	Hero = hero,
	Bottle = bottleMonument,
	Wings = wingsMonument,
	Pet = petStatue,
	Rainbow = rainbow,
	Trophy = trophy,
	Windmill = windmill,
	Lighthouse = lighthouse,
	City = city,
	Castle = castle,
	Pyramid = pyramid,
	Mountain = mountain,
	SkyCastle = skyCastle,
	Knight = knight,
	Station = station,
}

-- Random pieces: giant trees, clouds, hot-air balloons
local function farFromIslands(x: number, y: number, z: number, margin: number, flat: boolean): boolean
	for _, s in ipairs(M.Islands) do
		local d = if flat
			then (Vector2.new(x, z) - Vector2.new(s[1], s[3])).Magnitude
			else (Vector3.new(x, y, z) - Vector3.new(s[1], s[2], s[3])).Magnitude
		if d < s[4] + margin then
			return false
		end
	end
	return true
end

-- true when (x, z) at height y stays out of every landmark's footprint (its Keep circles); above a landmark's built top the sky is free
local function clearOfLandmarks(x: number, z: number, y: number, margin: number): boolean
	for _, lm in ipairs(M.Landmarks) do
		-- GroundFree: a landmark floating far above (the station) leaves the ground below it to the random pieces
		if lm.GroundFree and y < (lm.Y or 0) - 100 - margin then
			continue
		end
		if y < (tops[lm] or 340) + margin then
			for _, k in ipairs(lm.Keep or { { 0, 0, lm.R } }) do
				if
					k[3] > 0
					and (Vector2.new(x, z) - Vector2.new(lm.X + k[1], lm.Z + k[2])).Magnitude < k[3] + margin
				then
					return false
				end
			end
		end
	end
	return true
end

local function clearOfPonds(x: number, z: number, margin: number): boolean
	for _, p in ipairs(M.Ponds) do
		if (Vector2.new(x, z) - Vector2.new(p[1], p[2])).Magnitude < p[3] + margin then
			return false
		end
	end
	return true
end

local function inSpiral(x: number, z: number, margin: number): boolean
	local pl = M.Platforms
	return (Vector2.new(x, z) - Vector2.new(pl.Center.X, pl.Center.Z)).Magnitude < pl.Radius + margin
end

local function giantTrees(parent: Instance, rng: Random)
	local cfg = M.GiantTrees
	local folder = model(parent, "GiantTrees")
	local placed: { Vector3 } = {}
	local tries = 0
	while #placed < cfg.Count and tries < 1500 do
		tries += 1
		local s = rng:NextNumber(cfg.ScaleMin, cfg.ScaleMax)
		local edge = 8 * s + 12 -- the canopy stays inside the ground
		local x = rng:NextNumber(G.MinX + edge, G.MaxX - edge)
		local z = rng:NextNumber(G.FarZ + edge, G.NearZ - math.max(80, edge + 20))
		local ok = clearOfPonds(x, z, 40 + 7 * s)
			and clearOfLandmarks(x, z, 0, 8 + 10 * s)
			and not inSpiral(x, z, 60 + 7 * s)
			and farFromIslands(x, 0, z, 9 * s + 14, true)
			and (Vector2.new(x, z) - Vector2.new(M.Arrive.X, M.Arrive.Z)).Magnitude > 100
		if ok then
			for _, q in ipairs(placed) do
				if (Vector2.new(x, z) - Vector2.new(q.X, q.Z)).Magnitude < cfg.MinGap then
					ok = false
					break
				end
			end
		end
		if ok then
			table.insert(placed, Vector3.new(x, 0, z))
			K.Tree(
				folder,
				Vector3.new(x, G.Y, z),
				{ Scale = s, Seed = rng:NextInteger(1, 9999), Leaf = M.IslandTops[rng:NextInteger(1, 2)] }
			)
		end
	end
	if #placed < cfg.Count then
		warn(`[MeadowScenery] placed {#placed}/{cfg.Count} giant trees`)
	end
end

-- a random point in the sky: inside the walls, clear of islands, landmarks and the spiral
local function skySpot(rng: Random, minY: number, maxY: number, radius: number, taken: { Vector3 }): Vector3?
	for _ = 1, 40 do
		local x = rng:NextNumber(G.MinX + 50 + radius, G.MaxX - 50 - radius)
		local z = rng:NextNumber(G.FarZ + 50 + radius, G.NearZ - 60 - radius)
		local y = rng:NextNumber(minY, maxY)
		local ok = farFromIslands(x, y, z, M.SceneryKeepIslands + radius, false)
		if ok then
			ok = clearOfLandmarks(x, z, y, radius + 20) and (y >= 340 or not inSpiral(x, z, 60 + radius))
		end
		if ok then
			for _, q in ipairs(taken) do
				if (Vector3.new(x, y, z) - q).Magnitude < 70 + radius then
					ok = false
					break
				end
			end
		end
		if ok then
			return Vector3.new(x, y, z)
		end
	end
	return nil
end

local function clouds(parent: Instance, rng: Random, taken: { Vector3 })
	local cfg = M.Clouds
	local folder = model(parent, "Clouds")
	for _ = 1, cfg.Count do
		local s = rng:NextNumber(cfg.Scale.Min, cfg.Scale.Max)
		local at = skySpot(rng, cfg.MinY, cfg.MaxY, 22 * s, taken)
		if at then
			table.insert(taken, at)
			local m = model(folder, "Cloud")
			local put = maker(m, CFrame.new(at) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0), s)
			put("Puff", 0, 0, 0, 26, 7, 15, C.White)
			put("Puff", -3, 5, 0, 15, 6, 11, C.White)
			put("Puff", 9, 4, 1, 11, 5, 9, P.Cream)
			put("Puff", -11, 2, -1, 10, 5, 10, P.Cream)
		end
	end
end

local function balloons(parent: Instance, rng: Random, taken: { Vector3 })
	local cfg = M.Balloons
	local folder = model(parent, "Balloons")
	local colors = { C.Red, C.Yellow, C.Sky, C.Purple, C.Green, C.Orange, C.Pink }
	for i = 1, cfg.Count do
		local s = rng:NextNumber(2.4, 3.4)
		local at = skySpot(rng, cfg.MinY, cfg.MaxY, 14 * s, taken)
		if at then
			table.insert(taken, at)
			local m = model(folder, "Balloon")
			local base = CFrame.new(at) * CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0)
			local put = maker(m, base, s)
			local color = colors[(i - 1) % #colors + 1]
			K.RoundBox(m, base * CFrame.new(0, 7 * s, 0), Vector3.new(11, 13, 11) * s, color, 1.5 * s, "Envelope")
			put("Stripe", 0, 7, 0, 11.3, 2.4, 11.3, C.White, false)
			put("Stripe", 0, 10.5, 0, 11.1, 1.6, 11.1, C.White, false)
			put("Basket", 0, -3.5, 0, 3.6, 2.6, 3.6, P.Wood)
			for _, sx in ipairs({ -1, 1 }) do
				for _, sz in ipairs({ -1, 1 }) do
					put("Rope", sx * 1.3, 0.2, sz * 1.3, 0.4, 5.6, 0.4, P.WoodDark, false)
				end
			end
		end
	end
end

-- Entry point
function MeadowScenery.Build(root: Instance): Model
	local scene = Instance.new("Model")
	scene.Name = "Scenery"
	local rng = Random.new(M.SceneSeed)
	table.clear(tops)
	for _, lm in ipairs(M.Landmarks) do
		local fn = BUILD[lm.Kind]
		if fn then
			local known: { [Instance]: boolean } = {}
			for _, child in ipairs(scene:GetChildren()) do
				known[child] = true
			end
			fn(scene, frame(lm), lm, rng)
			local top = 0
			for _, child in ipairs(scene:GetChildren()) do
				if not known[child] and child:IsA("Model") then
					local cf, size = child:GetBoundingBox()
					top = math.max(top, cf.Y + size.Y / 2)
				end
			end
			tops[lm] = top
		else
			warn(`[MeadowScenery] unknown landmark kind "{lm.Kind}"`)
		end
	end
	giantTrees(scene, rng)
	local skyTaken: { Vector3 } = {}
	clouds(scene, rng, skyTaken)
	balloons(scene, rng, skyTaken)
	local parts = 0
	for _, d in ipairs(scene:GetDescendants()) do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	print(`[MeadowScenery] {parts} parts`)
	if parts > M.SceneryParts then
		warn(`[MeadowScenery] {parts} parts is more than Config.Flight.Meadow.SceneryParts ({M.SceneryParts})`)
	end
	scene.Parent = root
	return scene
end

return MeadowScenery
