--!strict
-- Look and layout of the shop window (ShopController + ShopSkin). Prices, names, effects and Ids stay
-- in Config (Config.Shop, Config.Passes, Config.Products); this module only says how the shop looks
-- and where each entry sits.

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local ShopUiConfig = {}

-- Uploaded pictures (Roblox asset ids as "rbxassetid://123"). Empty = not uploaded yet: the old 3D / emoji icon stays.
-- Rebirth: the glossy red + teal double-arrow picture replaces the rebirth icon everywhere:
-- RebirthIconController swaps the recycle emoji in HUD text, the window header and the shop card take
-- it through ArtDef.Image (ShopSkin.art).
ShopUiConfig.Images = {
	Rebirth = "rbxassetid://121538632595924",
	-- Training pad bottles: shop cards + Teleport pad rows; tier 1 (green, free) has none and keeps the 3D
	-- bottle.
	TrainPad2 = "rbxassetid://129229803036288", -- yellow 3x
	TrainPad3 = "rbxassetid://127793730536465", -- pink 10x (pad3_pink)
	TrainPad4 = "rbxassetid://100981516316511", -- blue 25x (pad4_blue)
	TrainPad5 = "rbxassetid://120619275268754", -- red 100x (pad5_red)
	TrainPad6 = "rbxassetid://106325931591673", -- purple 1000x (pad6_purple)
	FizzBottle = "rbxassetid://119896106227336", -- glowing blue-purple FIZZ bottle (Fizz boosts, Fizz packs, 2X FIZZ)
	Trophy = "rbxassetid://95814848640456", -- gold star trophy (Wins counter, 2x Wins, Wins boosts)
}

ShopUiConfig.Icons = {
	ChestLocked = "rbxassetid://132517067289058", -- icon_chest_locked
	Egg = "rbxassetid://84044434531696", -- icon_egg
	EventPumpkin = "rbxassetid://110066188780733", -- icon_event_pumpkin
	FastAuto = "rbxassetid://76909961998701", -- icon_fast_auto
	FountainBlue = "rbxassetid://121274147172591", -- icon_fountain_blue
	FountainGold = "rbxassetid://107084903696654", -- icon_fountain_gold
	FountainPink = "rbxassetid://87794275060402", -- icon_fountain_pink
	FountainRainbow = "rbxassetid://100304006046459", -- icon_fountain_rainbow
	FountainRed = "rbxassetid://126385563444104", -- icon_fountain_red
	FreeGift = "rbxassetid://109138981096005", -- icon_free_gift
	OfflineClock = "rbxassetid://80867134538094", -- icon_offline_clock
	PetCat = "rbxassetid://121404666256660", -- icon_pet_cat
	PetFox = "rbxassetid://135191118402636", -- icon_pet_fox
	PetsPaw = "rbxassetid://115999393426490", -- icon_pets_paw
	ServerBoost = "rbxassetid://118167415913749", -- icon_server_boost
	Settings = "rbxassetid://137584258417586", -- icon_settings
	SpawnHouse = "rbxassetid://120802584064395", -- icon_spawn_house
	TeleportWorlds = "rbxassetid://127354015662204", -- icon_teleport_worlds
	TripleHatch = "rbxassetid://91304107574026", -- icon_triple_hatch
	UltraChest = "rbxassetid://129470527396608", -- icon_ultra_chest
	VipCrown = "rbxassetid://99374422395364", -- icon_vip_crown
	WinsL = "rbxassetid://137720510648757", -- icon_wins_l
	WinsM = "rbxassetid://118456200135816", -- icon_wins_m
	WinsS = "rbxassetid://123904270885656", -- icon_wins_s
}

-- Empty = not uploaded yet: the 3D ShopArt icon shows instead.
ShopUiConfig.HudIcons = {
	Shop = "rbxassetid://86701252254064", -- hud_shop (red basket)
	Rebirth = "rbxassetid://86112565799565", -- hud_rebirth (fallback; Images.Rebirth wins)
	Gifts = "rbxassetid://98035819042368", -- hud_free (gift box)
	Teleport = "rbxassetid://103501757195820", -- hud_teleport (remote)
	Bottles = "rbxassetid://101286806741594", -- hud_backpack
	Shake = ShopUiConfig.Images.TrainPad6,
	Pets = "rbxassetid://84364652503299", -- hud_pets (paw)
	Daily = "rbxassetid://96599309980255", -- hud_daily (calendar)
	Trophy = ShopUiConfig.Images.Trophy, -- Wins counter + 2x Wins card
	Fizz = ShopUiConfig.Images.FizzBottle, -- 2X FIZZ card
}

ShopUiConfig.Ui = {
	Ink = rgb(20, 20, 28),
	WindowBody = rgb(54, 46, 42),
	BodyAlpha = 0.22, -- window body transparency (the blurred world shows through)
	MenuBlur = { Size = 18, LowFxFactor = 0.6, FadeSeconds = 0.18 }, -- MenuBlurController
	WindowStroke = rgb(35, 38, 50),
	WindowStrokeThickness = 4,
	HeaderTop = rgb(238, 84, 84), -- shop = red header (daily / inventory = yellow, teleport / rebirth = blue)
	HeaderBottom = rgb(212, 52, 58),
	HeaderDivider = 4, -- dark line under the header
	HeaderIcon = "🛒",
	HeaderArt = { Kind = "gift", Color = rgb(238, 70, 70) }, -- 3D header icon; the emoji is the fallback
	HeaderIconSize = 72,
	CloseTop = rgb(236, 70, 70),
	CloseBottom = rgb(196, 30, 36),
	BuyColors = { rgb(150, 230, 50), rgb(90, 185, 30) },
	RobuxPlate = { rgb(110, 205, 255), rgb(28, 118, 236) }, -- the blue button round every Robux price in the shop (tile look: dark outline, rounded)
	OwnedColors = { rgb(214, 214, 224), rgb(150, 150, 170) },
	EquippedColors = { rgb(255, 224, 84), rgb(244, 158, 30) }, -- yellow EQUIPPED button
	TagYellow = rgb(255, 232, 40),
	TagMagenta = rgb(240, 40, 200),
	TagGreen = rgb(110, 235, 60),
	SubText = rgb(232, 232, 244),
	ScrollBarColor = rgb(120, 124, 140),
	Corner = 4, -- Every shop / HUD corner is a few pixels at most
	ButtonCorner = 3,
	BarCorner = 3,
	StudCorner = 3,
	CardStroke = 4,
	TextStroke = 3.5,
	InnerInset = 4, -- light frame just inside the dark card outline
	InnerThickness = 2,
	InnerLighten = 0.4, -- how much lighter than the card's top colour
	CardShade = 0.55, -- dark shade over the bottom of every card: transparency at the bottom edge (1 = none)
	CardShadeHeight = 0.45, -- of the card height
	ShineAlpha = 0.74, -- top gloss strength
	Window = { Width = 700, Height = 540 }, -- px at HUD scale 1
	-- FrameManager scales every window up to Height of the screen height without passing Width of the
	-- screen width; scale clamped to [Min, Max] (Max keeps phones from overflowing).
	PanelFit = { Height = 0.86, Width = 0.62, Min = 1, Max = 1.8 },
	OfflineHud = { Size = Vector2.new(470, 34), Margin = Vector2.new(12, 8), Color = rgb(255, 255, 255), TextSize = 32 }, -- "YOU EARN X FIZZ/DAY OFFLINE" bottom-right (RewardsController)
	ScrollBar = 6,
	SectionGap = 10, -- between sections
	GridGap = 8, -- between cards
	SectionHeight = 46,
	SectionTextSize = 38,
	Tier = { -- card themes { top, bottom }
		-- saturated tops, deep bottoms; Skin.card adds a dark shade below
		Gold = { rgb(255, 210, 20), rgb(240, 90, 0) },
		Rose = { rgb(255, 90, 210), rgb(170, 20, 170) },
		Diamond = { rgb(70, 220, 255), rgb(20, 80, 230) },
		Ruby = { rgb(255, 50, 60), rgb(140, 0, 30) },
		Green = { rgb(60, 240, 60), rgb(0, 130, 40) },
		Blue = { rgb(40, 190, 255), rgb(10, 80, 220) },
		Purple = { rgb(170, 80, 255), rgb(70, 10, 170) },
		Ultra = { rgb(40, 220, 255), rgb(230, 30, 220) },
		Pro = { rgb(255, 235, 30), rgb(255, 100, 0) }, -- PRO PACK: yellow to orange
		ServerBoost = { rgb(255, 220, 20), rgb(0, 190, 180) }, -- yellow to teal
	},
	Rainbow = { rgb(255, 70, 70), rgb(255, 200, 40), rgb(80, 230, 80), rgb(60, 200, 255), rgb(170, 90, 255) },
	RainbowDegreesPerSecond = 45,
	StudSize = 18, -- header Lego-stud pattern: circle px, gap px, transparency (white on the red strip)
	StudGap = 6,
	StudAlpha = 0.86,
	CoinRim = rgb(36, 168, 76), -- our own price coin (hexagon built from frames, ShopSkin.coin): the green Robux hexagon: green rim, dark ring, bright face, black square
	CoinRing = rgb(14, 70, 34),
	CoinFace = rgb(70, 224, 108),
	CoinCore = rgb(10, 12, 14),
	RayAlpha = 0.88, -- sunburst behind card art: four faint squares turned 22.5 degrees apart
	RaySize = { Gym = 170, Pass = 130, Boost = 150, Server = 170 }, -- px
	BracketColor = rgb(255, 226, 90), -- gold corner brackets on the top boost cards
	RibbonMinPercent = 5, -- a "% OFF" ribbon shows only when the parts really cost this much more than the bundle
	Heights = { Bundle = 180, Gym = 144, GymWide = 108, Pass = 128, Boost = 176, Server = 124 },
	Rebirth = { -- Rebirth window content (ShopSkin.bar / rewardPanel / bigButton)
		Window = { Width = 460, Height = 392 },
		ResetsText = "Resets your Fizz",
		BarHeight = 36,
		BarBack = rgb(14, 34, 42),
		BarFill = { rgb(255, 200, 70), rgb(255, 138, 28) },
		BarReady = { rgb(150, 236, 70), rgb(66, 190, 44) },
		PanelHeight = 76,
		PanelTop = rgb(34, 104, 114),
		PanelBottom = rgb(22, 70, 82),
		CaptionColor = rgb(176, 230, 236),
		FromColor = rgb(255, 170, 50),
		ToColor = rgb(255, 222, 90),
		Title = "Rewards",
		CapTitle = "Fizz bar",
		MultTitle = "Multiplier",
		Skip = { -- purple SKIP REBIRTH button (product Config.Products.RebirthSkip) with the price badge on its corner and a caption below
			Product = "RebirthSkip",
			Text = "SKIP Rebirth",
			Caption = "KEEP YOUR FIZZ",
			CaptionColor = rgb(255, 226, 90),
			Colors = { rgb(190, 112, 255), rgb(112, 54, 214) },
			Height = 52,
			CaptionHeight = 22,
			Badge = { Width = 84, Height = 28 },
		},
	},
	DailyCard = { -- Daily window day cards (ShopSkin.dayCard)
		Window = { Width = 570, Height = 400 },
		Later = { rgb(150, 116, 82), rgb(98, 74, 52) },
		BigLater = { rgb(168, 108, 244), rgb(92, 52, 196) },
		Today = { rgb(255, 218, 74), rgb(255, 148, 30) },
		Done = { rgb(74, 164, 84), rgb(40, 104, 58) },
		SubColor = rgb(255, 240, 160),
		MarkColor = rgb(150, 255, 150),
		Art = {
			Fizz = { Kind = "bottle", Color = rgb(236, 64, 190) },
			Wins = { Kind = "trophy", Color = rgb(255, 205, 50) },
			Boost = { Kind = "bolt", Color = rgb(255, 214, 40) },
			Pet = { Kind = "paw", Color = rgb(255, 130, 224) },
		},
	},
	GearRows = { -- Gear window rows (BottlesController): coloured row per item, dark tile with a 3D icon
		Palettes = {
			{ rgb(255, 104, 100), rgb(190, 40, 56) },
			{ rgb(84, 196, 255), rgb(36, 112, 222) },
			{ rgb(104, 224, 92), rgb(40, 152, 58) },
			{ rgb(178, 116, 255), rgb(104, 58, 212) },
			{ rgb(255, 180, 74), rgb(230, 112, 32) },
			{ rgb(72, 218, 202), rgb(30, 142, 152) },
		},
		TileColor = rgb(22, 24, 46),
		TileStroke = rgb(255, 244, 210),
		TilePad = 8,
		InfoColor = rgb(255, 232, 40),
		-- Override Config.Hud.Bottles sizes.
		RowHeight = 104,
		RowGap = 10,
		ButtonSize = Vector2.new(148, 56),
		GradientRotation = 25, -- diagonal two-colour card (90 = top to bottom)
		-- See-through darker square of the row colour behind the icon, stud squares across the row, smaller
		-- name / info text (share of the row height), two small centred tabs with fixed colours + white
		-- outline when selected.
		TileFromRow = true,
		TileDarken = 0.35,
		TileAlpha = 0.45,
		Studs = true,
		StudsWidth = 700, -- px; the studs holder clips to the row
		Text = { NameY = 0.16, NameH = 0.34, InfoY = 0.52, InfoH = 0.26 },
		-- One distinct 3D icon per item (ShopArt builders.drink / builders.wings, n = the Config index)
		EquipSize = Vector2.new(76, 30),
		Price = {
			Size = Vector2.new(126, 40), -- yellow price button (also the width of the right column)
			-- affordable = green + white number
			Colors = { rgb(130, 240, 100), rgb(60, 190, 60) },
			TextColor = rgb(255, 255, 255),
			DimColors = { rgb(236, 214, 130), rgb(206, 164, 60) }, -- not enough yet (a softer yellow)
			DimText = rgb(196, 58, 58),
			LockedColors = { rgb(190, 120, 255), rgb(128, 70, 225) }, -- "REBIRTH xN"
			RobuxSize = Vector2.new(126, 34),
			RobuxColors = { rgb(176, 110, 255), rgb(112, 60, 230) }, -- purple R$ button
		},
		Art = { Bottles = "drink", Wings = "wings" },
		New = { Text = "NEW!", Color = rgb(255, 232, 40), Bottles = { 10, 11, 12, 13 }, Wings = { 10, 11, 12, 13 } },
		Limited = { Text = "LIMITED!", Color = rgb(255, 60, 90), Palette = { rgb(150, 20, 40), rgb(50, 6, 20) } }, -- Robux-only limited wings: red tag, dark blood-red row
		Tabs = {
			Width = 0.34, -- share of the window width (shrinks to fit three tabs)
			Gap = 0.03,
			Colors = {
				Bottles = { rgb(255, 232, 90), rgb(246, 186, 30) },
				Wings = { rgb(172, 112, 255), rgb(108, 58, 226) },
				Pets = { rgb(255, 140, 226), rgb(214, 70, 190) },
			},
			SelectedStroke = rgb(255, 255, 255),
			SelectedThickness = 4,
		},
	},
	PetRows = { -- Pets window rows (PetsController): row colour = rarity colour (lightened on top, darkened below), dark tile with the pet, EQUIP / EQUIPPED button
		RowHeight = 70,
		RowGap = 6,
		TilePad = 6,
		Lighten = 0.12,
		Darken = 0.38,
		TileColor = rgb(22, 24, 46),
		TileStroke = rgb(255, 244, 210),
		InfoColor = rgb(255, 250, 214),
		ButtonWidth = 86, -- The Equip button is about half its old size, like the Backpack rows
		ButtonHeight = 32,
	},
	EventRows = { -- Event window shop rows (EventController): the Gear row look with a 3D icon per item kind, plus a yellow LIMITED tag
		Palettes = {
			{ rgb(255, 160, 60), rgb(214, 88, 20) },
			{ rgb(178, 116, 255), rgb(104, 58, 212) },
		},
		Art = {
			Trail = { Kind = "bolt", Color = rgb(190, 150, 255) },
			Hat = { Kind = "pumpkin", Color = rgb(255, 140, 30) },
			Bottle = { Kind = "bottle", Color = rgb(255, 150, 40) },
			Wings = { Kind = "wing", Color = rgb(150, 90, 230) },
			Egg = { Kind = "egg", Color = rgb(120, 230, 110) },
		},
		Tag = {
			Text = "LIMITED",
			Width = 62,
			Height = 18,
			Rotation = -6,
			Colors = { rgb(255, 232, 90), rgb(250, 190, 36) },
		},
	},
	GoRow = { -- teleport / world rows (ShopSkin.goRow)
		Height = 68,
		Pad = 8,
		Stroke = 3,
		RowTop = rgb(44, 78, 128),
		RowBottom = rgb(28, 50, 90),
		TileColor = rgb(16, 30, 58),
		TileStroke = rgb(90, 146, 226),
		CaptionColor = rgb(168, 214, 255),
		PillWidth = 104,
	},
	StageRow = {
		Height = 66,
		Pad = 8,
		Stroke = 3,
		Gap = 6,
		DarkLeft = 0.3, -- how far the row colour is darkened at the left / right end (faded "scene" look)
		DarkRight = 0.62,
		ShineWidth = 46, -- soft diagonal shine over the row
		ShineAngle = 18,
		ShineAlpha = 0.91,
		NameLighten = 0.25, -- the big name = the row colour lightened
		CaptionColor = rgb(255, 255, 255),
		ButtonWidth = 92,
		ChipWidth = 90,
		ChipColors = { rgb(255, 214, 60), rgb(255, 150, 20) }, -- gold chip with the black outline
		NoIcon = true,
		Pastel = { LightTop = 0.68, LightBottom = 0.45, ImageAlpha = 0.3, PoolTop = 0.8, PoolBottom = 0.4 },
		NameColor = function(tint: Color3): Color3
			local h, s, _ = tint:ToHSV()
			return Color3.fromHSV(h, math.max(s, 0.6), 1) -- saturated, full brightness
		end,
		ChipTrophy = "🏆",
		ChipTrophyAlpha = 0.45,
	},
	Offline = {
		Title = "While OFFLINE you made:",
		Amount = "+{fizz} Fizz!",
		Claim = "Claim",
		TitleHeight = 36,
		PillHeight = 58,
		PillWidth = 0.72,
		ButtonHeight = 62,
		Gap = 8,
		-- The amount is plain big white text (no light plate, no bottle; Plate = true brings the old plate
		-- back), 24 px of air above the buttons, studs on Claim / CLAIM 10X.
		Plate = false,
		AmountHeight = 40,
		AmountMax = 40,
		ButtonStuds = { Size = 14, Gap = 5, Alpha = 0.8, Width = 201, FullWidth = 412 }, -- px; Width = one of two buttons in the 412 px content, FullWidth = a lone Claim
		PillColors = { rgb(246, 246, 250), rgb(184, 184, 198) },
		PillStroke = rgb(255, 255, 255),
		Art = { Kind = "bottle", Color = rgb(236, 64, 190) }, -- the Fizz bottle (same as the Fizz packs)
		Offer = { -- product Config.Products.OfflineBoost (Times x the Fizz of this welcome, clamped to the bar)
			Product = "OfflineBoost",
			Text = "CLAIM {times}X",
			Sub = "+{fizz} Fizz!",
			SubColor = rgb(255, 232, 40),
			Rainbow = { rgb(255, 214, 60), rgb(110, 232, 90), rgb(60, 190, 255), rgb(190, 90, 255) },
			Badge = { Width = 62, Height = 26 },
		},
	},
}

ShopUiConfig.Text = {
	PadName = "{color} Pad", -- training pad cards
	PadMult = "%sx Fizz/sec", -- 3x FIZZ/SEC (same words as the pad label in the world)
	BoostCard = "2x {what}", -- the time is the card title (10 MINUTES)
	BoostCardActive = "ACTIVE · {time}",
	UltraCard = "⏰ {time} left!",
	ProLine = "2x boosts + a Fizz refill!",
	ServerCard = "Lasts {min} min!",
	ServerCardActive = "ACTIVE · {time} left",
	ServerLine = "",
	ServerMid = "1x ⏩ 2x",
	RibbonFormat = "{pct}% OFF",
	NewTag = "NEW!",
}

-- Section order of the single scrolling list. Boost sections list their products in ShopUiConfig.BoostRows.
ShopUiConfig.Sections = {
	{ Id = "Bundles", Emoji = "✨", Title = "Bundles" },
	{ Id = "Pads", Emoji = "🏋️", Title = "Training Pads" },
	{ Id = "Passes", Emoji = "🎁", Title = "PASSES" },
	{ Id = "BoostsFizz", Emoji = "⚡", Title = "2X Fizz Boost" },
	{ Id = "BoostsWins", Emoji = "⚡", Title = "2X Wins Boost" },
	{ Id = "Server", Emoji = "", Title = "SERVER BOOST" },
	{ Id = "Packs", Emoji = "📦", Title = "Packs" },
}

ShopUiConfig.BoostRows = {
	BoostsFizz = { "FizzBoost10", "FizzBoost30", "FizzBoost60" },
	BoostsWins = { "WinsBoost10", "WinsBoost30", "WinsBoost60" },
}

-- Boost card art: what is boosted (fallback: Config.Shop.Icons).
ShopUiConfig.BoostIcons = { fizz2x = "🥤", wins2x = "🏆" }

-- Bundle rows. Titan Bundle tiles come from Config.Passes.TitanBundle.Includes; the ULTRA PACK row only shows while its offer runs.
-- Tile Value placeholders: {fizz2x} / {wins2x} = minutes of that boost in Product.Boosts, {pack} = bar fill of Product.FizzPack.
ShopUiConfig.Bundles = {
	{
		Key = "ProPack",
		IsPass = false,
		Tier = "Pro",
		Tag = "INSANE DEAL",
		Sub = "2x boosts + an S Fizz Box!",
		New = false,
		Tiles = {
			{ Label = "FIZZ", Icon = "TwoXFizz", Value = "2X · {fizz2x}", Tier = "Green" },
			{ Label = "WINS", Icon = "TwoXWins", Value = "2X · {wins2x}", Tier = "Purple" },
			{ Label = "FIZZ BOX", Icon = "FizzPackS", Value = "S", Tier = "Blue" }, -- = the HUD's S Fizz pack (Products.FizzPackS)
		},
	},
	{
		Key = "UltraPack",
		IsPass = false,
		Tier = "Ultra",
		Tag = "OVERPOWERED",
		Sub = "Boosts, a Fizz refill & an exclusive pet!",
		New = true,
		Tiles = {
			{ Label = "FIZZ", Icon = "TwoXFizz", Value = "2X · 1H", Tier = "Green" },
			{ Label = "WINS", Icon = "TwoXWins", Value = "2X · 1H", Tier = "Gold" },
			{ Label = "PET", Icon = "PetSlots", Value = "EXCLUSIVE", Tier = "Rose" },
		},
	},
	-- The special pets cost Robux and are sold here
	{
		Key = "FizzFoxPet",
		IsPass = false,
		Tier = "Pro",
		Tag = "SPECIAL PET",
		Sub = "Equip it for 2x Fizz!",
		New = true,
		Tiles = {
			{ Label = "PET", Icon = "FoxPet", Value = "FIZZ FOX", Tier = "Gold" },
			{ Label = "BONUS", Icon = "TwoXFizz", Value = "2x", Tier = "Green" },
		},
	},
	{
		Key = "ColaCatPet",
		IsPass = false,
		Tier = "Ultra",
		Tag = "SPECIAL PET",
		Sub = "Equip it for 2.5x Fizz!",
		New = true,
		Tiles = {
			{ Label = "PET", Icon = "CatPet", Value = "COLA CAT", Tier = "Rose" },
			{ Label = "BONUS", Icon = "TwoXFizz", Value = "2.5x", Tier = "Green" },
		},
	},
}

-- Tile text of Titan Bundle parts: { label, value, tier, icon }. Value nil -> derived from the pass multiplier (2X, x3); tier nil -> Tiers[key].
ShopUiConfig.TileText = {
	TwoXFizz = { "FIZZ" },
	TwoXWins = { "WINS" },
	FastAuto = { "AUTO", "FAST" },
	GoldFountain = { "BONUS", nil, "Purple", "💫" }, -- No fountains in the shop; the Titan part shows as a plain x3 Fizz bonus
}

-- Training pad cards in order (TrainingConfig tiers 2..6, products TrainPad<tier> in settings/shop/Products): two per row, the LAST one (x1000) full width.
ShopUiConfig.Pads = { "TrainPad2", "TrainPad3", "TrainPad4", "TrainPad5", "TrainPad6" }
ShopUiConfig.WidePad = "TrainPad6"
ShopUiConfig.PadIcon = "🏋️"

-- Passes that never show in the shop (pets are simplified to one equipped pet, no hatching: PetSlots / TripleHatch are retired;
-- No fountains in the shop, the training pads are sold instead. The fountain passes stay in
-- Config.Passes for the plaza displays and the Titan Bundle).
ShopUiConfig.Hidden = {
	TitanBundle = true, -- Not sold in the shop any more
	PetSlots = true,
	TripleHatch = true,
	GoldFountain = true,
	RoseFountain = true,
	DiamondFountain = true,
	RubyFountain = true,
	RainbowFountain = true,
}

-- Card theme per Config key ('Rainbow' = animated rainbow card).
ShopUiConfig.Tiers = {
	TitanBundle = "Gold",
	ProPack = "Pro",
	ServerBoost = "ServerBoost",
	GoldFountain = "Gold",
	RoseFountain = "Rose",
	DiamondFountain = "Diamond",
	RubyFountain = "Ruby",
	RainbowFountain = "Rainbow",
	TrainPad2 = "Gold", -- yellow pad
	TrainPad3 = "Rose", -- pink
	TrainPad4 = "Diamond", -- blue
	TrainPad5 = "Ruby", -- red
	TrainPad6 = "Rainbow", -- The x1000 pad is a rainbow card with the animated rainbow
	TwoXFizz = "Green",
	TwoXWins = "Gold",
	FastAuto = "Blue",
	VIP = "Purple",
	AutoRebirth = "Diamond",
	FizzBoost10 = "Green",
	FizzBoost30 = "Blue",
	FizzBoost60 = "Gold",
	WinsBoost10 = "Green",
	WinsBoost30 = "Blue",
	WinsBoost60 = "Gold",
	FizzPackS = "Green",
	FizzPackM = "Blue",
	FizzPackL = "Purple",
	WinsPackS = "Green",
	WinsPackM = "Blue",
	WinsPackL = "Purple",
}

-- 3D icon look (ShopArt builds each icon from parts in a ViewportFrame). Light comes from the upper left, the camera sees the front.
ShopUiConfig.Art3d = {
	Ambient = rgb(150, 150, 168),
	LightColor = rgb(255, 250, 240),
	LightDirection = Vector3.new(0.5, -0.8, -0.8),
	Fov = 30, -- degrees; the camera backs off until the whole icon fits
	Margin = 1.04, -- 1 = icon touches the frame edge
	Metal = rgb(205, 210, 225),
	DefaultColor = rgb(255, 205, 50),
}

-- 3D art per Config key: Kind = ShopArt builder (dumbbell, bottle, trophy, bolt, crown, globe, ring, paw, coins), Color = main colour, N = how many.
-- A key without an entry falls back to its emoji (Config.Shop.Icons).
local GOLD = rgb(255, 205, 50)
local FIZZ = rgb(236, 64, 190)
ShopUiConfig.Art = {
	-- Every pad is a Fizz soda bottle in the colour of the pad, like the bottles in the game
	TrainPad2 = { Kind = "bottle", Color = rgb(255, 206, 40), Image = ShopUiConfig.Images.TrainPad2 }, -- yellow pad
	TrainPad3 = { Kind = "bottle", Color = rgb(255, 92, 200), Image = ShopUiConfig.Images.TrainPad3 }, -- pink
	TrainPad4 = { Kind = "bottle", Color = rgb(60, 160, 255), Image = ShopUiConfig.Images.TrainPad4 }, -- blue
	TrainPad5 = { Kind = "bottle", Color = rgb(235, 50, 60), Image = ShopUiConfig.Images.TrainPad5 }, -- red
	TrainPad6 = { Kind = "bottle", Color = rgb(160, 90, 255), Image = ShopUiConfig.Images.TrainPad6 }, -- purple
	TwoXFizz = { Kind = "bottle", Color = FIZZ, Image = ShopUiConfig.Images.FizzBottle },
	TwoXWins = { Kind = "trophy", Color = GOLD, Image = ShopUiConfig.Images.Trophy },
	FastAuto = { Kind = "bolt", Color = FIZZ, Image = ShopUiConfig.Icons.FastAuto },
	VIP = { Kind = "crown", Color = GOLD, Image = ShopUiConfig.Icons.VipCrown },
	AutoRebirth = { Kind = "ring", Color = rgb(90, 235, 120), Image = ShopUiConfig.Images.Rebirth },
	GoldFountain = { Kind = "bottle", Color = GOLD, N = 3 }, -- Titan part "BONUS x3"
	PetSlots = { Kind = "paw", Color = rgb(255, 130, 224), Pet = "UltraColaCat" }, -- ULTRA PACK "exclusive pet" tile
	FoxPet = { Kind = "paw", Color = rgb(255, 150, 60), Pet = "DailyFizzFox" }, -- special pet cards: the HD pet in a viewport
	CatPet = { Kind = "paw", Color = rgb(255, 90, 90), Pet = "UltraColaCat" },
	FizzBoost10 = { Kind = "bottle", Color = FIZZ, Image = ShopUiConfig.Images.FizzBottle },
	FizzBoost30 = { Kind = "bottle", Color = FIZZ, N = 2, Image = ShopUiConfig.Images.FizzBottle },
	FizzBoost60 = { Kind = "bottle", Color = FIZZ, N = 3, Image = ShopUiConfig.Images.FizzBottle },
	WinsBoost10 = { Kind = "trophy", Color = GOLD, Image = ShopUiConfig.Images.Trophy },
	WinsBoost30 = { Kind = "trophy", Color = GOLD, N = 2, Image = ShopUiConfig.Images.Trophy },
	WinsBoost60 = { Kind = "trophy", Color = GOLD, N = 3, Image = ShopUiConfig.Images.Trophy },
	FizzPackS = { Kind = "bottle", Color = FIZZ, N = 1, Image = ShopUiConfig.Images.FizzBottle },
	FizzPackM = { Kind = "bottle", Color = FIZZ, N = 2, Image = ShopUiConfig.Images.FizzBottle },
	FizzPackL = { Kind = "bottle", Color = FIZZ, N = 3, Image = ShopUiConfig.Images.FizzBottle },
	WinsPackS = { Kind = "trophy", Color = GOLD, N = 1, Image = ShopUiConfig.Images.Trophy }, -- our trophy, 1 / 2 / 3 of them
	WinsPackM = { Kind = "trophy", Color = GOLD, N = 2, Image = ShopUiConfig.Images.Trophy },
	WinsPackL = { Kind = "trophy", Color = GOLD, N = 3, Image = ShopUiConfig.Images.Trophy },
	ServerBoost = { Kind = "globe", Color = rgb(60, 170, 255), Image = ShopUiConfig.Icons.ServerBoost },
}

-- Teleport window rows (TravelController): caption, GO text, per place a 3D icon (Art) in the dark tile; Worlds = the WORLDS row and the world cards.
ShopUiConfig.Teleport = {
	Caption = "Teleport to",
	Go = "Go",
	-- faded picture of each place behind its row. "" = pastel colour only.
	Scenes = { Spawn = "", ShakeZone = "", LaunchPads = "", EggShop = "", Worlds = "" },
	GoColors = { rgb(120, 235, 70), rgb(58, 178, 40) },
	Places = {
		Spawn = { Kind = "house", Color = rgb(255, 112, 96), Image = ShopUiConfig.Icons.SpawnHouse },
		ShakeZone = { Kind = "bottle", Color = rgb(236, 64, 190) },
		LaunchPads = { Kind = "bolt", Color = rgb(255, 214, 40) },
		EggShop = { Kind = "egg", Color = rgb(255, 150, 70), Image = ShopUiConfig.Icons.Egg },
	},
	-- One row per training pad under the places. GO when the pad is owned (tier 1 is free), otherwise a
	-- purple price button that prompts the pad product (TrainPad<tier>). {mult} / {color} come from
	-- TrainingConfig.Tiers.
	Pads = {
		Show = false,
		Header = "TRAINING PADS",
		HeaderColor = rgb(255, 222, 130),
		HeaderHeight = 26,
		ArtKind = "bottle", -- the row icon is a Fizz bottle in the colour of the pad (TrainingConfig.Tiers[i].Bottle)
		Chip = "{mult}x Fizz", -- the gold chip
		Name = "{color} Pad",
		GoColors = { rgb(120, 235, 70), rgb(58, 178, 40) },
		LockedColors = { rgb(190, 120, 255), rgb(128, 70, 225) },
	},
	Worlds = { Kind = "globe", Color = rgb(60, 170, 255) },
	WorldsGoColors = { rgb(255, 176, 70), rgb(240, 120, 30) },
	Tints = {
		rgb(120, 200, 255),
		rgb(255, 150, 90),
		rgb(120, 230, 100),
		rgb(255, 110, 200),
		rgb(190, 130, 255),
		rgb(255, 90, 90),
	}, -- row colours for rows without art colour (world cards)
}

-- Header colours and dark body per window colour.
ShopUiConfig.Themes = {
	-- Every window has the same see-through blackish-brown body (Ui.WindowBody); only the header colour
	-- differs
	Red = { HeaderTop = rgb(255, 70, 70), HeaderBottom = rgb(200, 20, 40), Body = rgb(54, 46, 42) }, -- deeper red
	Blue = { HeaderTop = rgb(84, 200, 255), HeaderBottom = rgb(44, 150, 240), Body = rgb(54, 46, 42) },
	Teal = { HeaderTop = rgb(84, 200, 255), HeaderBottom = rgb(44, 150, 240), Body = rgb(54, 46, 42) }, -- blue header
	Yellow = { HeaderTop = rgb(255, 230, 80), HeaderBottom = rgb(250, 190, 36), Body = rgb(54, 46, 42) },
	Purple = { HeaderTop = rgb(176, 120, 255), HeaderBottom = rgb(120, 70, 220), Body = rgb(54, 46, 42) },
	Green = { HeaderTop = rgb(110, 230, 90), HeaderBottom = rgb(56, 180, 60), Body = rgb(54, 46, 42) },
	Orange = { HeaderTop = rgb(255, 170, 64), HeaderBottom = rgb(238, 104, 24), Body = rgb(54, 46, 42) }, -- Halloween event window
	Brown = { HeaderTop = rgb(84, 200, 255), HeaderBottom = rgb(44, 150, 240), Body = rgb(54, 46, 42) }, -- blue header
}

ShopUiConfig.Ui.Themes = ShopUiConfig.Themes -- ShopSkin.dress reads the themes through the Ui table

-- The other HUD windows (WindowStyler -> ShopSkin.dress): Theme = colour above, Art = 3D header icon, Icon = emoji fallback, Title = optional new title.
ShopUiConfig.Windows = {
	Teleport = {
		Theme = "Brown",
		Art = { Kind = "pad", Color = rgb(80, 200, 255), Image = ShopUiConfig.HudIcons.Teleport },
		Icon = "🌀",
	},
	Worlds = { Theme = "Brown", Art = { Kind = "globe", Color = rgb(60, 170, 255) }, Icon = "🌍" },
	Rebirth = {
		Theme = "Teal",
		Art = { Kind = "ring", Color = rgb(90, 235, 120), Image = ShopUiConfig.Images.Rebirth },
		Icon = "♻️",
	},
	Offline = {
		Theme = "Blue",
		Art = { Kind = "clock", Color = rgb(255, 205, 50), Image = ShopUiConfig.Icons.OfflineClock },
		Icon = "⏰",
	},
	Daily = { Theme = "Yellow", Art = { Kind = "gift", Color = rgb(238, 70, 70) }, Icon = "📅" },
	Gifts = {
		Theme = "Green",
		Art = { Kind = "gift", Color = rgb(70, 170, 255), Image = ShopUiConfig.Icons.FreeGift },
		Icon = "🎁",
	},
	Pets = {
		Theme = "Yellow",
		Art = { Kind = "paw", Color = rgb(255, 130, 224), Image = ShopUiConfig.Icons.PetsPaw },
		Icon = "🐾",
	},
	Bottles = {
		Theme = "Yellow",
		Art = { Kind = "backpack", Color = rgb(186, 92, 46), Image = ShopUiConfig.HudIcons.Bottles },
		Icon = "🎒",
		Title = "Inventory",
	},
	Settings = {
		Theme = "Purple",
		Art = { Kind = "cog", Color = rgb(200, 206, 226), Image = ShopUiConfig.Icons.Settings },
		Icon = "⚙️",
	},
	Event = {
		Theme = "Orange",
		Art = { Kind = "pumpkin", Color = rgb(255, 140, 30), Image = ShopUiConfig.Icons.EventPumpkin },
		Icon = "🎃",
		Title = "Halloween",
	}, -- clone of the Gear frame (EventController), dressed here
	Hatch = { Theme = "Yellow", Art = { Kind = "egg", Color = rgb(255, 130, 224) }, Icon = "🥚" }, -- clone of the Pets frame (HatchController); the title is the egg name
}

-- Order = LayoutOrder in the 2-column grid. Gotham Heavy matched it best in a side-by-side test
-- (Fredoka / Montserrat / Builder Sans / Luckiest Guy / Denk One / Nunito were worse). HudSkin applies
-- it at runtime (Config.UiStyle.Font is still read by builders; this overrides it). WhitenCream: cream
-- text becomes pure white.
ShopUiConfig.Font = {
	Enabled = true,
	World = true, -- BillboardGui / SurfaceGui labels in the world too
	Family = "rbxasset://fonts/families/GothamSSm.json",
	Weight = Enum.FontWeight.Heavy,
	WhitenCream = true,
}

-- Height budget: the HUD scale guarantees >= Config.Hud.FitHeight (579) logical px of screen height; Left.Y + Pct + 4 rows + counters must fit in it.
ShopUiConfig.HudSkin = {
	Cell = 64,
	Gap = 8,
	-- TileFraction = tile / screen height, kept at every window size by HudSkin (the HUD scale itself is
	-- capped at Config.Hud.MaxScale). Cell above is only the base the tile text / tags scale from.
	Left = { X = 10, Y = 58, TileFraction = 0.115, GapFraction = 0.12, CellMin = 64, CellMax = 132 }, -- A bit bigger -- top-left corner of the block (under the settings button)
	FrameColor = rgb(26, 28, 48),
	FrameThickness = 5,
	Corner = 14,
	RimInset = 5, -- bright inner rim (lighter top colour) just inside the dark frame
	RimThickness = 2.5,
	RimAlpha = 0.25,
	StudCell = 16, -- stud squares: cell px, square = Fill of the cell, outline alpha
	StudFill = 0.62,
	StudAlpha = 0.72,
	Icon = { Size = 0.62, Y = 0.38 }, -- Icon box = share of the tile, centre height share
	Studs = false,
	Hidden = { "Pets", "Daily" }, -- grid buttons that are gone from the HUD (Pets is a Backpack tab now, Daily is retired)
	Caption = { Height = 0.26, Y = 0.84, Max = 18, Stroke = 3 }, -- Smaller text -- centre height share
	Glow = 0.55, -- soft dark shadow under each tile (ImageTransparency-like alpha)
	NewTag = { Text = "NEW!", Color = rgb(255, 236, 40), Width = 48, Height = 20, Rotation = -9, Max = 18 },
	Pct = { Height = 18, Max = 18 }, -- the "96%" over Rebirth
	Buttons = {
		Shop = {
			Order = 1,
			Colors = { rgb(255, 120, 196), rgb(222, 30, 110) },
			Rotation = 90,
			Art = { Kind = "basket", Color = rgb(236, 40, 80), Image = ShopUiConfig.HudIcons.Shop },
			New = true,
		},
		Rebirth = {
			Order = 2,
			Colors = { rgb(232, 196, 148), rgb(176, 124, 74) },
			Rotation = 90,
			Art = {
				Kind = "ring",
				Color = rgb(240, 50, 80),
				Image = if ShopUiConfig.Images.Rebirth ~= ""
					then ShopUiConfig.Images.Rebirth
					else ShopUiConfig.HudIcons.Rebirth,
			},
		},
		Gifts = {
			Order = 3,
			Colors = { rgb(140, 80, 255), rgb(255, 150, 40) },
			Rotation = 35,
			Art = { Kind = "gift", Color = rgb(255, 180, 40), Image = ShopUiConfig.HudIcons.Gifts },
		},
		Teleport = {
			Order = 4,
			Colors = { rgb(140, 220, 255), rgb(30, 110, 235) },
			Rotation = 90,
			Art = { Kind = "pad", Color = rgb(255, 80, 90), Image = ShopUiConfig.HudIcons.Teleport },
		},
		Bottles = {
			Order = 5,
			Colors = { rgb(255, 222, 110), rgb(250, 156, 30) },
			Rotation = 90,
			Art = { Kind = "backpack", Color = rgb(186, 92, 46), Image = ShopUiConfig.HudIcons.Bottles },
			New = true,
		},
		Shake = {
			Order = 6,
			Colors = { rgb(255, 255, 255), rgb(198, 202, 216) },
			Rotation = 90,
			Art = { Kind = "bottle", Color = rgb(236, 64, 190), Image = ShopUiConfig.HudIcons.Shake },
		},
	},
	Counters = { Top = 6, Wins = 44, Rebirths = 44, Max = 48, Small = 18, Stroke = 3.5, Hide = { "RankLine" } },
	Topbar = {
		Size = 44,
		Gap = 8,
		Color = rgb(18, 18, 24),
		Alpha = 0.3,
		Art = { Kind = "cog", Color = rgb(255, 255, 255) },
	}, -- settings gear in the Roblox top bar -- row heights px; Max = biggest text px; Small = rank / boost / event lines
	Right = {
		TouchScale = 0.5, -- on touch devices the whole right column (offer cards + tiles) is drawn at this scale: very small
		Width = 160,
		Gap = 10,
		Card = 86, -- height of the two offer cards
		Small = 44, -- height of the other small buttons (anything that is not a tile below)
		-- SHAKE / AUTO / AUTO REBIRTH / EVENT are square tiles in the left menu's frame (dark outline, bright
		-- rim, big icon, caption), two per row under the offer cards.
		Tile = 76, -- px; two tiles + TileGap = Width
		TileGap = 8,
		TileOnColor = rgb(120, 255, 90),
		TileOffColor = rgb(255, 255, 255),
		Tiles = {
			ShakeNow = {
				Caption = "SHAKE",
				Top = rgb(255, 255, 255),
				Colors = { rgb(255, 255, 255), rgb(198, 202, 216) },
				Art = { Kind = "bottle", Color = rgb(236, 64, 190), Image = ShopUiConfig.HudIcons.Shake },
			},
			Auto = {
				Caption = "AUTO",
				Top = rgb(248, 127, 127),
				Art = { Kind = "bolt", Color = rgb(255, 214, 40), Image = ShopUiConfig.Icons.FastAuto },
			},
			AutoRebirth = {
				Caption = "AUTO\nREBIRTH",
				Top = rgb(248, 127, 127),
				Art = {
					Kind = "ring",
					Color = rgb(240, 50, 80),
					Image = if ShopUiConfig.Images.Rebirth ~= ""
						then ShopUiConfig.Images.Rebirth
						else ShopUiConfig.HudIcons.Rebirth,
				},
			},
			EventButton = {
				Caption = "EVENT",
				Top = rgb(255, 170, 64),
				Colors = { rgb(255, 170, 64), rgb(190, 90, 230) },
				Art = { Kind = "pumpkin", Color = rgb(255, 140, 30), Image = ShopUiConfig.Icons.EventPumpkin },
			},
		},
		Quick = {
			Colors = { rgb(255, 236, 80), rgb(255, 150, 30) },
			Art = { Kind = "bottle", Color = rgb(236, 64, 190), N = 2, Image = ShopUiConfig.HudIcons.Fizz },
			PriceColor = rgb(150, 255, 70),
		},
		Pass = {
			Colors = { rgb(255, 80, 170), rgb(150, 80, 255) },
			Art = { Kind = "trophy", Color = rgb(255, 205, 50), Image = ShopUiConfig.HudIcons.Trophy },
			Pass = "TwoXWins",
			PriceColor = rgb(150, 255, 70),
		},
		NameRainbow = true, -- the big offer word in rainbow letters
		-- one offer card that swaps between AUTO REBIRTH (a pass: "ONLY R$199", then ON / OFF) and AUTO SHAKE
		-- (free ON / OFF) every Interval seconds
		AutoOffer = {
			Interval = 10,
			OnText = "ON",
			OffText = "OFF",
			Rebirth = {
				Caption = "AUTO\nREBIRTH",
				Colors = { rgb(255, 120, 120), rgb(214, 40, 110) },
				PriceColor = rgb(150, 255, 70),
				Art = {
					Kind = "ring",
					Color = rgb(240, 50, 80),
					Image = if ShopUiConfig.Images.Rebirth ~= ""
						then ShopUiConfig.Images.Rebirth
						else ShopUiConfig.HudIcons.Rebirth,
				},
			},
			Shake = {
				Caption = "AUTO\nSHAKE",
				Colors = { rgb(110, 235, 160), rgb(30, 160, 215) },
				PriceColor = rgb(150, 255, 70),
				Art = { Kind = "bolt", Color = rgb(255, 214, 40), Image = ShopUiConfig.Icons.FastAuto },
			},
		},
		-- colour waves on every right-side offer card (a brighter band travels over the gradient) + a white shine sweep
		Wave = { Bands = 8, Waves = 1.5, Speed = 0.45, Lighten = 0.32, ShineSeconds = 0.9, ShineEvery = 3.2 },
	},
}

-- Cards with gold corner brackets (the biggest boost of each ladder).
ShopUiConfig.Brackets = { FizzBoost60 = true, WinsBoost60 = true }

-- Small corner tags on cards.
ShopUiConfig.Tags = { TrainPad6 = "MAX", VIP = "" }

-- Short card titles for boost / pack cards (fallback: the Config name).
ShopUiConfig.Short = {
	FizzBoost10 = "10 MINUTES",
	FizzBoost30 = "30 MINUTES",
	FizzBoost60 = "1 HOUR",
	WinsBoost10 = "10 MINUTES",
	WinsBoost30 = "30 MINUTES",
	WinsBoost60 = "1 HOUR",
	FizzPackS = "FIZZ S",
	FizzPackM = "FIZZ M",
	FizzPackL = "FIZZ L",
	WinsPackS = "WINS S",
	WinsPackM = "WINS M",
	WinsPackL = "WINS L",
}

-- Wing orbs: the Backpack Wings rows show a wind orb per wing instead of the 3D wing. Images =
-- uploaded wing_orb_<Id>.png ("" = not uploaded: the 3D model stays). Level 0..5 = how flashy the
-- picture is drawn; in the game Level >= BorderFrom gets a gold glowing rim on the tile and Level >=
-- PulseFrom a slow breathing pulse (bigger per level).
ShopUiConfig.WingOrbs = {
	Images = {
		-- Uploaded to the Oron Labs group (Asset Manager names wing_orb_<Id>)
		Cardboard = "rbxassetid://101874620245093",
		PaperPlane = "rbxassetid://98277775170641",
		Wooden = "rbxassetid://78619245647208",
		Feather = "rbxassetid://108314668730686",
		Metal = "rbxassetid://85946414124581",
		Jet = "rbxassetid://124814477126492",
		Dragon = "rbxassetid://95063098806407",
		Rainbow = "rbxassetid://81947170241779",
		Angel = "rbxassetid://129086750555996",
		Crystal = "rbxassetid://92600401951198",
		Phoenix = "rbxassetid://117299161745789",
		Galaxy = "rbxassetid://70442471582152",
		Bat = "rbxassetid://109430742218509",
		Vampire = "rbxassetid://92120479610520",
	},
	Levels = {
		Cardboard = 0,
		PaperPlane = 0,
		Wooden = 1,
		Feather = 1,
		Metal = 2,
		Jet = 2,
		Dragon = 3,
		Rainbow = 3,
		Bat = 3,
		Angel = 4,
		Crystal = 4,
		Phoenix = 5,
		Galaxy = 5,
		Vampire = 5,
	},
	BorderFrom = 3,
	BorderColor = Color3.fromRGB(255, 214, 74),
	BorderThickness = 2,
	PulseFrom = 3,
	PulseScale = 0.04, -- +4% at level 3, +6% at 4, +8% at 5
	PulseSeconds = 1.1,
	Scale = 1.3, -- picture size as a share of the tile (the effects may spill over the tile edge)
}

return ShopUiConfig
