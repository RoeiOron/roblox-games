--!strict
-- Loading screen.

local Loading = {}

-- LoadingController: a full-screen cover with the game title that fades out once the HUD and the first state are ready.
Loading.Loading = {
	Title = "+1 FIZZ LAUNCH",
	Tagline = "Every shake = +1 meter!",
	Background = Color3.fromRGB(40, 150, 255),
	MinSeconds = 1.2, -- the cover stays at least this long
	MaxSeconds = 8, -- ... and goes away after this even if something is still loading
	FadeSeconds = 0.6,
	-- when the cover goes and you stand at the lobby spawn, the camera looks along the Portal Line this
	-- many degrees down; Radius = studs from MainSpawn
	SpawnAim = { Pitch = -6, Radius = 30 },
	TitleSize = 64,
	TaglineSize = 28,
	PreloadBatch = 25, -- assets per ContentProvider:PreloadAsync call
}

-- Performance numbers used by the Step 10 pass.
Loading.Perf = {
	MaxPetModelsDrawn = 60, -- PetController: most pet models parented to the world at once (closest owners first)
}

return Loading
