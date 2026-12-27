--!strict
-- Every sound and when it plays.

local SoundList = {}

-- Sounds (free Roblox-uploaded sounds from the Creator Store; 0 = skip)
-- A value is either a number (asset id) or a full SoundId string ("rbxasset://..." built-in sounds)
SoundList.Sounds = {
	Shake = 5852470908, -- "Cartoon bubble button Sound" (Creator Store, free, 0.2 s), pitch-jittered per shake / training rep
	ChargeLoop = "rbxasset://sounds/Rocket whoosh 01.wav", -- built-in, loops while the launch charges
	Launch = "rbxasset://sounds/Launching rocket.wav", -- built-in
	Explode = "rbxasset://sounds/collide.wav", -- from +1 Fat "Break"
	Land = "rbxasset://sounds/action_jump_land.mp3", -- from +1 Fat "Drop"
	Splash = "rbxasset://sounds/impact_water.mp3", -- pool / pond / ocean landing (built-in; set 0 if silent)
	Bounce = "rbxasset://sounds/action_jump.mp3", -- trampoline landing (built-in)
	Snow = 0,
	Cloud = 0,
	Wins = 1169806635, -- "Coin Collect 2 - SFX" (Everyedit, free to reuse)
	Hatch = 136137302295080, -- "Glass Bottle Cork Popping": the egg pops open
	Purchase = 116120982042508, -- "Coin Collecting Sound" (HiyomaOfficial)
	Click = 127036696152728, -- "UI_Button_Click_Ping_Sound" (meganemoja, free, 0.1 s): a clean soft UI click
	LevelUp = 0,
	Music = 115115619185822, -- "Relaxing Elevator Jazz Background Smooth Sounds" (DistroKid, no words); Config.Audio.MusicPlaylist plays the next tracks after it
	Wind = "rbxasset://sounds/action_falling.mp3", -- F1 flight wind loop (built-in)
	Boost = "rbxasset://sounds/Rocket whoosh 01.wav", -- F1 boost loop (built-in)
	Ring = 135483737426662, -- F1 gold ring: "Coin Collect" (G00byBBQSauce) like Sonic's rings; FlightController pitches it up with the ring streak
	BoostRing = "rbxasset://sounds/Launching rocket.wav", -- F1 blue boost ring (built-in)
	EvilLaugh = 9065926843, -- Halloween: the evil "wahahaha" through a ring (Creator Store "witch laugh sfx", ZapSplat; swap freely)
	-- bottle size levels (Config.BottleSize; Creator Store sound effects, swap freely)
	BottleInflate = 134057288, -- "Balloon Inflating": a level-up (pitch rises with the level, cut short)
	BottlePop = 136137302295080, -- "Glass Bottle Cork Popping": MAX size
	BottleDeflate = 93465447067139, -- "balloon-deflate-sounds": a rebirth lets the pressure out
}

-- Audio, tutorial, console, loading, performance
-- SoundController: every Config.Sounds key plays through the SFX group (Music through the Music group).
SoundList.Audio = {
	SfxVolume = 0.8, -- SoundGroup volume (the "SFX" setting off = 0)
	MusicVolume = 0.35,
	MusicPlaylist = { 115115619185822, 117496769617516, 132319769870114 }, -- elevator jazz x2 + "Quiet Lobby Music" (all DistroKid, instrumental), played in a loop
	MusicFadeSeconds = 1.5, -- music fades in / out when the Music setting flips or the game starts
	-- seconds of a key to play, then a short fade
	CutSeconds = { BottleDeflate = 0.5 },
	CutFade = 0.08,
	KeyVolumes = { -- per key multiplier (default 1)
		Shake = 0.5,
		ChargeLoop = 0.6,
		Launch = 0.9,
		Explode = 1,
		Land = 0.8,
		Splash = 0.8,
		Bounce = 0.8,
		Snow = 0.8,
		Cloud = 0.8,
		Wins = 0.7,
		Hatch = 0.9,
		Purchase = 0.8,
		Click = 0.5,
		Wind = 0.7,
		Boost = 0.45,
		Ring = 0.6,
		BoostRing = 0.5,
	},
	ShakePitchJitter = 0.08, -- Shake sound: random pitch +/- this
	ShakeMinGap = 0.06, -- seconds between two Shake sounds (AUTO / fast clicking)
	ClickMinGap = 0.05, -- seconds between two UI clicks
	VoicesMax = 24, -- most one-shot sounds alive at once (the oldest is dropped)
	FallbackLifetime = 8, -- seconds: a one-shot with an unknown length is removed after this
}

return SoundList
