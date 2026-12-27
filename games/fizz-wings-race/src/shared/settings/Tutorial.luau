--!strict
-- The first minutes.

local Tutorial = {}

-- TutorialController: first join only, profile.tutorialDone. Steps run in order and complete by
-- themselves.
Tutorial.Tutorial = {
	StartDelaySeconds = 4, -- after the state arrived and the loading fade is gone
	ShakeTarget = 20, -- step 1 ends after this many shakes (profile.shakes counted from the tutorial start)
	BottleToBuy = 2, -- step 4 ends when this bottle index is owned (Glass Bottle)
	LobbyRadius = 300, -- studs from Flight.Lobby.Center: farther away = left the lobby (step "Gate" done)
	DoneToastSeconds = 4,
	DoneText = "Tutorial done! Have fun! 🎉",
	SkipText = "SKIP",
	Steps = {
		-- Target = the Config.Tags key of the part the arrow points to (bottle: the pad whose BottleIndex = BottleToBuy)
		{ Id = "Gate", Text = "Step on a glowing number pad!", Target = "FizzPad" }, -- The old gate is gone; done at the first shake
		{ Id = "Shake", Text = "Press SHAKE to shake your soda! ({done}/{total})", Target = "FizzPad" },
		{ Id = "Pad", Text = "Go to a LAUNCH PAD!", Target = "LaunchPad" },
		{ Id = "Launch", Text = "Hold LAUNCH... release in the green!", Target = "LaunchPad" },
		{
			Id = "Bottle",
			Text = "Win {done}/{total} 🏆, then open BACKPACK and buy a bigger bottle!",
			Target = "None",
		}, -- bottles cost Wins; no arrow: bought in the Backpack
	},
	TextColor = Color3.fromRGB(134, 226, 144), -- HUD green
	LineGap = 4, -- px under the NextGoal line
	SkipSize = Vector2.new(96, 34), -- px at HUD scale 1
	SkipColors = { Color3.fromRGB(255, 130, 130), Color3.fromRGB(235, 80, 80) },
	Beam = {
		Color = ColorSequence.new(Color3.fromRGB(134, 226, 144), Color3.fromRGB(255, 205, 50)),
		Width = 1.6,
		HeightOffset = 1, -- studs above the feet / target
		MaxDistance = 600, -- the beam is hidden when the target is farther than this
		PulseSeconds = 0.8,
	},
}

return Tutorial
