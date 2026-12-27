--!strict
-- Spawn points and the travel window.

local Travel = {}

-- Places, teleport, tags
Travel.SpawnPoints = {
	Spawn = "Spawn",
	LaunchPads = "LaunchPads",
	EggShop = "EggShop",
}

Travel.TeleportCooldownSeconds = 2

-- Teleport + worlds (TravelService server, TravelController client).
-- Teleport remote keys: a Config.SpawnPoints key, or WorldKeyPrefix .. worldId ("World2").
-- Plaza places belong to PlazaWorld (the world the shared plaza is in): teleporting there sets currentWorld to it.
Travel.Teleport = {
	PlazaWorld = 1,
	WorldKeyPrefix = "World",
	PortalTouchCooldownSeconds = 3, -- per player: a Portal touch is handled at most this often (no toast spam)
	StreamTimeoutSeconds = 4, -- RequestStreamAroundAsync timeout (only used with StreamingEnabled)
	CharacterWaitSeconds = 5, -- respawn: how long to wait for the HumanoidRootPart before moving to the world spawn
	Places = { -- Teleport panel buttons, top to bottom (Key = Config.SpawnPoints key)
		{ Key = "Spawn", Icon = "🏠", Text = "Spawn" },
		-- The old gray Shake Zone (vending machine) is deleted; SHAKE curls anywhere now { Key = "LaunchPads",
		-- Icon = "", Text = "Launch Pads" }
		{ Key = "EggShop", Icon = "🥚", Text = "Egg Shop" },
	},
	WorldsButton = { Icon = "🌍", Text = "Worlds" }, -- last button: opens the Worlds panel
	ButtonHeight = 64, -- px at HUD scale 1 (5 buttons must fit the panel's Content height 380)
	ButtonGap = 8,
	ButtonTextSize = 30,
	PlaceColors = { Color3.fromRGB(127, 189, 255), Color3.fromRGB(72, 160, 255) }, -- HUD blue (top, bottom)
	WorldsColors = { Color3.fromRGB(255, 182, 105), Color3.fromRGB(255, 150, 40) }, -- HUD orange
}

-- Worlds panel (TravelController, Window_Worlds): one card per Config.Worlds entry
Travel.WorldsUi = {
	CardHeight = 92,
	CardGap = 8,
	ButtonSize = Vector2.new(130, 48),
	ButtonTextSize = 22,
	TitleHeight = 32,
	SubHeight = 26,
	TextPadding = 14,
	Title = "World {id} · {name}",
	HereSuffix = "  📍", -- added to the title of the world you are in
	Starter = "Starter world",
	Requires = "Requires {fizz} Fizz",
	Go = "GO",
	Locked = "🔒 LOCKED",
	Soon = "COMING SOON",
	SubColor = Color3.fromRGB(190, 190, 205),
	GoColors = { Color3.fromRGB(134, 226, 144), Color3.fromRGB(82, 214, 96) },
	LockedColors = { Color3.fromRGB(248, 127, 127), Color3.fromRGB(245, 72, 72) },
	SoonColors = { Color3.fromRGB(200, 200, 215), Color3.fromRGB(150, 150, 170) },
}

return Travel
