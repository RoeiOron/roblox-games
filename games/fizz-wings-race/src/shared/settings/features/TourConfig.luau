--!strict
-- Same rule as Config: numbers live here only.
return {
	-- the tutorial: a 3-2-1 race start (TutorialRaceService), then this tour from the lobby spawn
	TutorialRace = {
		Course = "TUT1", -- its own easy map "First Flight" (settings/worlds/TutorialMap), NOT the race event map
		Gear = "5/5", -- bottle / wings index for the run (like the race event)
		StartDelay = 0.5, -- seconds after the client is ready
		MaxSeconds = 60, -- the run ends here at the latest (a crash rewinds to the last checkpoint, so it can loop)
		ReturnDelay = 1.2, -- seconds between the end of the run and the lobby spawn
		Go = "GO!",
		Title = "🏁 YOUR FIRST RACE!", -- above the countdown
		Enjoy = "Enjoy! 🥤",
		-- a frozen card before the countdown: the WASD keys + "move using them"
		Wasd = {
			Title = "HOW TO MOVE",
			Keyboard = "Use W A S D to move and steer!",
			Touch = "Use the joystick to move and steer!",
			Button = "GOT IT!",
			AutoSeconds = 8, -- the card closes by itself after this
		},
		-- a card before the countdown: how to fly the race
		FlyCard = {
			Title = "HOW TO FLY",
			Visual = "boost",
			Lines = { "Steer with W A S D", "Hold CTRL (or SPACE) to BOOST!" },
			TouchLines = { "Steer with the joystick", "Hold the BOOST button to boost!" },
			Button = "GOT IT!",
			AutoSeconds = 10,
		},
		-- the same kind of card when you are back in the lobby: the whole game in 4 lines (then the arrows to the pad and the portal)
		LoopCard = {
			Title = "HOW TO PLAY",
			Lines = {
				"🥤 Stand on the pads to pump your FIZZ",
				"⬆️ More Fizz = higher level = more fuel",
				"🌀 Fly through the portals to win 🏆 WINS",
				"♻️ Fill the bar, then REBIRTH for a bigger multiplier!",
			},
			Button = "LET'S GO!",
			AutoSeconds = 14,
		},
		-- after the race: an arrow shows the training pad, then the portal. A step ends when you stand within
		-- Radius studs of the target (horizontally) for HoldSeconds, or after MaxSeconds. Target = instance
		-- path from workspace.
		Guide = {
			{
				Text = "💪 Stand on a TRAINING PAD to pump your Fizz!",
				Target = { "Map", "TrainingStations", "Station_1", "Tile" },
				Radius = 9,
				HoldSeconds = 2,
				MaxSeconds = 45,
			},
			{
				Text = "🌀 Now jump into the PORTAL and race!",
				Target = { "FlightCourses", "MainLobby", "TierPortal_1", "Trigger" },
				Radius = 16,
				HoldSeconds = 0,
				MaxSeconds = 45,
			},
		},
		GuideColor = Color3.fromRGB(255, 225, 60),
		GuideArrow = "⬇",
		GuideDone = "Have fun! 🥤",
	},
	StopSeconds = 4.5,
	MoveSeconds = 2.2,
	SkipText = "SKIP",
	-- Point = a bouncing arrow over this spot during the stop (the launch lane is only pointed at)
	Stops = {
		{
			Title = "MAIN LOBBY",
			Text = "Welcome to +1 Fizz! This is your home: every trip starts and ends here.",
			Look = Vector3.new(-2800, 0, 860),
			From = Vector3.new(-2800, 120, 600),
		},
		{
			Title = "LEVEL PORTALS",
			Text = "Every portal is a level: fly through the rings and beat the clock. Clear one to open the next!",
			Look = Vector3.new(-2800, 28, 990),
			From = Vector3.new(-2800, 60, 820),
		},
		{
			Title = "TRAINING PADS",
			Text = "Stand on the number pads and the gyms to pump your Fizz. More Fizz = more fuel and bigger launches!",
			Look = Vector3.new(-2800, 6, 795),
			From = Vector3.new(-2800, 55, 700),
		},
		{
			Title = "SKY MEADOW",
			Text = "Behind the spawn: the Sky Meadow. Fly free, throw bombs and break everything!",
			Look = Vector3.new(-2800, 20, 360),
			From = Vector3.new(-2800, 110, 640),
		},
		{
			Title = "ENJOY!",
			Text = "Shake, fly, rebirth and become the biggest Fizz! 🥤",
			Look = Vector3.new(-2800, 4, 770),
			From = Vector3.new(-2785, 30, 720),
		},
	},
}
