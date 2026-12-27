--!strict
-- Limited-time events: ONE file switches an event on and off and holds every number, text and colour of it.
--   Events.IsActive(name) -> boolean        the ONLY switch the rest of the game reads (server and client).
--                                            The server (EventService) decides and publishes its verdict as the ReplicatedStorage
--                                            attribute Events.<name>.Attribute, so the clients never trust their own clock.
--   Events.WindowOpen(name, now?) -> boolean Enabled and StartsAt <= now < EndsAt (UTC, os.time())
--   Events.SecondsLeft(name, now?) -> number  until EndsAt (0 when over)
--   Events.Day(now?) -> number                UTC day number (os.time() // 86400): daily resets (hunt, first clears)
--   Events.Get(name) -> table?
-- Halloween 2026: real-stat event gear, → UTC, leftover Pumpkins → 5 Wins each, the secret tier
-- opens after Level 3. Turning the event off gives back today's game exactly: nothing of it is baked
-- into the place.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Events = {}

local DAY = 86400

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local ORANGE = rgb(255, 140, 30)
local PURPLE = rgb(120, 60, 190)
local GREEN = rgb(120, 255, 90)

-- Lobby-local spots are offsets from Config.Flight.Lobby.Center (the floor top is y 0). World spots are absolute.
-- Hunt spots are ray STARTS: HalloweenKit drops each one straight down onto whatever is below (ground, ledge, treetop).
Events.Halloween = {
	Enabled = true, -- master switch: false = the event never runs (publish with false to kill it)
	StartsAt = 1792800000, -- UTC: turns itself on (no re-publish needed)
	EndsAt = 1794096000, -- UTC: turns itself off (shop closes, Pumpkins convert to Wins)
	StudioForce = nil :: boolean?, -- true / false overrides the window in Studio only (tests); /event on|off sets it live
	Key = "halloween2026", -- profile.events[Key]: next year = a new key; owned items stay owned
	Attribute = "Event_Halloween", -- ReplicatedStorage attribute = the server's verdict (true / false)
	CheckSeconds = 60, -- the server re-checks the window this often (crossing StartsAt / EndsAt builds / tears down live)
	Currency = { Id = "pumpkins", Name = "Pumpkins", Icon = "🎃", Color = ORANGE },
	Colors = { Orange = ORANGE, Purple = PURPLE, Green = GREEN, Night = rgb(40, 24, 64) },
	EndConvert = 5, -- Wins per leftover Pumpkin when the event is over (once per player, on the next join after EndsAt)
	DoubleDays = { 20757 }, -- UTC day numbers with 2x Pumpkins: 20757 = (Halloween night)
	BadgeKey = "Halloween2026", -- Config.BadgeIds key (0 = skip): joining while the event is on

	-- How many Pumpkins each action pays (all paid by the server). Target: an active player ~250–350 per hour.
	Sources = {
		RingEvery = 3, -- every 3rd Fizz ring of a world level (L1–L9) is a ring ...
		RingPumpkins = 1, -- ... worth this many Pumpkins
		RingLaugh = { Sound = "EvilLaugh", Volume = 0.9, Pitch = 1.1, MaxSeconds = 1.1, FadeSeconds = 0.3 }, -- ... and passing one plays a SHORT evil laugh
		Clear = { Gold = 12, Silver = 8, Bronze = 5, None = 3 }, -- a level clear, by medal
		FirstClearMult = 2, -- the first clear of each level per UTC day pays this many times more
		Hunt = 15, -- one hidden pumpkin (respawns for each player every UTC day)
		HuntRadius = 14, -- studs: the server accepts a pickup this close to the pumpkin (+ latency slack)
	},
	Boost = { Mult = 2, Seconds = 900 }, -- the BOO code: 2x Pumpkins for 15 minutes

	-- Limited-edition shop (bought with Pumpkins only, kept forever). Kind Bottle / Wings = an entry of Config.Bottles /
	-- Config.Flight.Wings with Event = "Halloween" (Index); Trail / Hat = profile.cosmetics; Egg = Config.Eggs (Price in Pumpkins).
	Shop = {
		-- Robux rows (Robux = Config.Products key): a MEGA PACK with every event item, and the limited Vampire
		-- Wings. EventService never sells them for Pumpkins.
		{
			Id = "HalloweenBundle",
			Kind = "Bundle",
			Robux = "HalloweenBundle",
			Icon = "PumpkinHead",
			Includes = { "VampireWings", "BatWings", "PumpkinSpice", "PumpkinHead", "GhostTrail" },
			Name = "HALLOWEEN MEGA PACK",
			Info = "🦇 Vampire + Bat Wings, Pumpkin Spice, Pumpkin Head, Ghost Trail",
		},
		{
			Id = "VampireWings",
			Kind = "Wings",
			Index = 14,
			Robux = "GearWings14",
			Name = "Vampire Wings",
			Info = "🩸 Glide 13 · red sparkles + mist · LIMITED",
		},
		{
			Id = "GhostTrail",
			Kind = "Trail",
			Name = "Ghost Trail",
			Cost = 150,
			Info = "👻 A pale ghostly trail behind you",
		},
		{
			Id = "PumpkinHead",
			Kind = "Hat",
			Name = "Pumpkin Head",
			Cost = 300,
			Info = "🎃 A glowing jack-o'-lantern head",
		},
		{
			Id = "PumpkinSpice",
			Kind = "Bottle",
			Index = 9,
			Name = "Pumpkin Spice Soda",
			Cost = 600,
			Info = "🥤 x5 Fizz per shake (= Foam Cannon)",
		}, -- bottles give no fuel any more
		{
			Id = "BatWings",
			Kind = "Wings",
			Index = 9,
			Name = "Bat Wings",
			Cost = 900,
			Info = "✈️ Glide 8.8 (= Jet Wings)",
		},
		{
			Id = "HauntedEgg",
			Kind = "Egg",
			Name = "Haunted Egg",
			Cost = 120,
			Info = "🥚 Hatch it at the 🎃 stand in the Launch Lane plaza",
		},
	},

	-- Cosmetics (EventService puts them on the character)
	Cosmetics = {
		GhostTrail = {
			Colors = { rgb(200, 235, 255), rgb(150, 120, 255) },
			Lifetime = 0.7,
			Width = 2.2, -- studs between the two attachments (centred on the torso)
			Transparency = 0.35, -- start (fades to 1)
			LightEmission = 0.6,
		},
		PumpkinHead = { Scale = 1.3, Color = ORANGE, Eyes = rgb(255, 220, 80), Stem = rgb(70, 120, 40) }, -- Scale x the head's largest side
	},

	-- Night look (Lighting): saved first and restored exactly when the event ends. Caves keep their own
	-- light rows.
	Night = {
		ClockTime = 18.4, -- sunset
		Brightness = 2.3,
		Ambient = rgb(150, 152, 196),
		OutdoorAmbient = rgb(146, 150, 200),
		ExposureCompensation = 0.3,
		Atmosphere = { Color = rgb(176, 146, 236), Decay = rgb(86, 62, 150), Density = 0.3, Haze = 1.2, Glare = 0.3 },
		MoonAngularSize = 0, -- the sky's own moon and sun discs are hidden: the lobby's big brick moon is the one moon
		SunAngularSize = 0,
	},

	-- Hidden pumpkins (+Sources.Hunt each, once per id per UTC day). 10 spots: 4 in the lobby, 4 in the
	-- Sky Meadow, 2 on the pumpkin clouds under the map (Workspace.UnderClouds; reachable since
	-- Bounds.Margin 150). The 12 dropped spots (L2 L4 L6 L8, M1 M3 M5 M6, H1-H6) are in
	-- ServerStorage.Backups.Events_Hunt10.
	Hunt = {
		{ Id = "L1", Area = "Lobby", Lobby = Vector3.new(150, 80, -122) },
		{ Id = "L3", Area = "Lobby", Lobby = Vector3.new(155, 80, 115) }, -- on a treetop
		{ Id = "L5", Area = "Lobby", Lobby = Vector3.new(-40, 80, 105) }, -- behind the portals, in the gap at the tier 2 arch
		{ Id = "L7", Area = "Lobby", Lobby = Vector3.new(-118, 80, -10) },
		{ Id = "M2", Area = "Meadow", World = Vector3.new(-2480, 60, 373) },
		{ Id = "M4", Area = "Meadow", World = Vector3.new(-3200, 60, -7) },
		{ Id = "M7", Area = "Meadow", World = Vector3.new(-2580, 60, -707) }, -- on a mountain terrace
		{ Id = "M8", Area = "Meadow", World = Vector3.new(-2880, 60, -287) },
		{ Id = "C1", Area = "Meadow", World = Vector3.new(-2142, -120, -300) }, -- on the pumpkin cloud under the east side
		{ Id = "C2", Area = "Meadow", World = Vector3.new(-3442, -160, 99) }, -- on the pumpkin cloud under the west side
	} :: { any }, -- (rows have either Lobby or World)
	HuntAreas = { "Lobby", "Meadow" },
	HuntAreaNames = {
		Lobby = "🏠 Main lobby",
		Plaza = "🚀 Launch Lane plaza",
		Meadow = "🏝️ Sky Meadow",
		Caves = "⛰️ Tier caves",
	},

	-- Decoration (server/events/HalloweenKit builds it into Workspace.Event.Halloween while the event is on)
	Decor = {
		MaxParts = 2500, -- warns above (lobby ≤ 900, lane ≤ 900, hubs ≤ 300, plaza ≤ 400)
		Lights = 8, -- PointLights near the spawn (jack-o'-lanterns); none on phones (client turns them off)
		Lobby = {
			-- the fountain's water turns bubbling green; a Lego cauldron stands in its lower pool in front of the column (the fountain
			-- is at (0, 0, -24); in the top bowl the cauldron hid the first Portal Line arch from the spawn)
			CauldronAt = Vector3.new(-12, 0, -31), -- (left of the fountain's soda bottle, in the pool: both stay in view from the spawn)
			CauldronRadius = 4.4, -- (the belly is 1.15 x this: it fits the pool between the column and the front rim)
			ArchJacks = 3, -- a jack-o'-lantern on both pillars of the first Portal Line arches (the first pair lit)
			FountainWater = rgb(110, 255, 90), -- the fountain's water parts are tinted this while the event is on
			JackRadius = 70, -- jack-o'-lanterns flank every gate path this far from the fountain (70: between the path lamps)
			JackSide = 9,
			SpawnJacks = {
				Vector3.new(-9, 0, -72),
				Vector3.new(9, 0, -72),
				Vector3.new(-9, 0, -54),
				Vector3.new(9, 0, -54),
			},
			Trees = {
				Vector3.new(-136, 0, -62),
				Vector3.new(138, 0, -66),
				Vector3.new(-152, 0, -30),
				Vector3.new(152, 0, -100),
				Vector3.new(-92, 0, -120),
				Vector3.new(94, 0, -122),
				Vector3.new(-150, 0, -112),
				Vector3.new(60, 0, -128),
			},
			Graveyard = { Center = Vector3.new(-112, 0, -96), Count = 7, Spread = 22 },
			GiantPumpkin = Vector3.new(-62, 0, -70),
			Board = Vector3.new(74, 0, 30), -- event board: countdown + "Top Pumpkins" hint
			BoardFace = Vector3.new(0, 0, -24), -- the board looks at the spawn
			CandyCorn = { Vector3.new(-48, 0, -78), Vector3.new(-76, 0, -60) },
			-- (-300, 420, 1100): over the Portal Line, in the gap of the ridge cut seen from the avenue, and out
			-- of the launch lane's view
			Moon = { Offset = Vector3.new(-300, 420, 1100), Diameter = 230, Color = rgb(255, 244, 205), Halo = 1.5 },
		},
		Plaza = {
			EggStand = { At = Vector3.new(-2720, 0, 876), Face = Vector3.new(-1, 0, 0), Template = "SodaEgg" }, -- -- the Haunted Egg stand (a recoloured clone)
			Jacks = { Vector3.new(-2640, 0, 905), Vector3.new(-2690, 0, 905), Vector3.new(-2740, 0, 905) },
			Trees = {},
			Graves = { Center = Vector3.new(-2610, 0, 850), Count = 3, Spread = 10 },
		},
		Lane = {
			FromZ = 140,
			ToZ = 1100,
			Every = 60,
			X = 44, -- props along both lane edges (alternating), lane x = ±X
			Kinds = { "PumpkinS", "Scarecrow", "PumpkinL", "Grave", "WitchHat", "PumpkinM" },
		},
		Hubs = { "W1", "W2", "W3" }, -- a glowing pumpkin next to every start pad + jacks on the arrival tower
	},

	-- Texts (EN). One font everywhere (Config.UiStyle).
	Ui = {
		Button = "🎃 EVENT",
		ButtonTimer = "{time}",
		Counter = "🎃 {n}",
		Title = "🎃  Halloween",
		Tabs = {
			{ Key = "Shop", Text = "🛒 SHOP" },
			{ Key = "Hunt", Text = "🔦 HUNT" },
			{ Key = "Info", Text = "📜 INFO" },
		},
		Header = "🎃 {n} Pumpkins  ·  Ends in {time}",
		HeaderDouble = "🎃 {n} Pumpkins  ·  ⚡ 2x PUMPKINS ⚡",
		Buy = "🎃 {cost}",
		Owned = "OWNED",
		Equip = "EQUIP",
		Equipped = "EQUIPPED",
		Unequip = "TAKE OFF",
		Hatch = "🎃 {cost} each",
		Limited = "LIMITED 2026",
		HuntTotal = "Found today: {found} / {total}  ·  +{each} 🎃 each",
		HuntArea = "{name}: {found} / {total}",
		HuntTip = "Hidden pumpkins glow in the dark. They come back every day (00:00 UTC).",
		Info = {
			"🎃 Earn Pumpkins: 🎃 rings in levels (every 3rd ring) · clear a level (+5 / +8 / +12 by medal, 2x on the first clear of each level each day) · hidden pumpkins (+5)",
			"🛒 Spend them in the SHOP: limited 2026 gear you keep forever",
			"🥚 Find EVERY hidden pumpkin in a day = a free Haunted Egg · Daily reward day 2 is a Haunted Egg too",
			"🎁 Codes: SPOOKY · BOO",
			"⚡ Oct 31: 2x Pumpkins all day!",
			"⏰ When the event ends, every leftover 🎃 becomes 5 🏆 Wins",
			"👀 Something bubbles in the cauldron…",
		},
		Gain = "+{n} 🎃",
		RingGain = "+{n} 🎃",
		ClearGain = "🎃 +{n} Pumpkins!",
		ClearGainFirst = "🎃 +{n} Pumpkins! (first clear today x2)",
		HuntGain = "🎃 Hidden pumpkin! +{n}",
		HuntAll = "🎃 You found every hidden pumpkin today!",
		HuntEgg = "🥚 Free Haunted Egg! You hatched {name}!",
		HuntEggFull = "🥚 Your pets are full! Make room to get the free Haunted Egg",
		Bought = "🎃 {name} is yours!",
		NotEnough = "Not enough 🎃 Pumpkins (you need {need})",
		Closed = "The Halloween shop is closed",
		Converted = "🎃 Your {n} Pumpkins became {wins} 🏆 Wins!",
		BoostOn = "⚡ 2x Pumpkins for {time}!",
		BoardTitle = "🎃 HALLOWEEN EVENT",
		BoardLine = "Ends in {time}",
		BoardSub = "Find hidden pumpkins · 🎃 rings · limited gear",
		SignHappy = "🎃 HAPPY HALLOWEEN",
		EggStandTitle = "🎃 HAUNTED EGG",
		Started = "🎃 The Halloween event has started!",
		Ended = "🎃 The Halloween event is over. Thanks for playing!",
	},
}

function Events.Get(name: string): any
	local e = (Events :: any)[name]
	return if type(e) == "table" and e.Key ~= nil then e else nil
end

function Events.Day(now: number?): number
	return (now or os.time()) // DAY
end

function Events.WindowOpen(name: string, now: number?): boolean
	local e = Events.Get(name)
	if not e or e.Enabled ~= true then
		return false
	end
	local t = now or os.time()
	return t >= e.StartsAt and t < e.EndsAt
end

function Events.SecondsLeft(name: string, now: number?): number
	local e = Events.Get(name)
	if not e then
		return 0
	end
	return math.max(0, e.EndsAt - (now or os.time()))
end

-- The server's verdict (EventService sets the attribute); before it is set, the window decides.
function Events.IsActive(name: string): boolean
	local e = Events.Get(name)
	if not e then
		return false
	end
	local verdict = ReplicatedStorage:GetAttribute(e.Attribute)
	if type(verdict) == "boolean" then
		return verdict
	end
	return Events.WindowOpen(name)
end

-- 2x Pumpkins today?
function Events.IsDoubleDay(name: string, now: number?): boolean
	local e = Events.Get(name)
	return e ~= nil and table.find(e.DoubleDays, Events.Day(now)) ~= nil
end

-- The event currency a player holds, from the replicated / saved profile field `events` (profile.events[Key].pumpkins)
function Events.Balance(eventsField: any, name: string): number
	local e = Events.Get(name)
	local wallet = e and type(eventsField) == "table" and eventsField[e.Key]
	return if type(wallet) == "table" then (tonumber(wallet.pumpkins) or 0) else 0
end

-- "3d 4h" / "4h 12m" / "12m"
function Events.FormatLeft(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	local d, h, m = s // DAY, (s % DAY) // 3600, (s % 3600) // 60
	if d > 0 then
		return `{d}d {h}h`
	elseif h > 0 then
		return `{h}h {m}m`
	end
	return `{math.max(m, 1)}m`
end

return Events
