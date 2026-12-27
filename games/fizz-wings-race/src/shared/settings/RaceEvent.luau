--!strict
-- The race for everyone, every few minutes.

local RaceEvent = {}

-- Everyone races with the SAME gear and Fizz (Gear = indexes into Config.Flight.Bottles / Wings), picked per map so the course is possible but not easy.
RaceEvent.RaceEvent = {
	Enabled = true,
	SlotSeconds = 480, -- same UTC clock on every server
	JoinSeconds = 10, -- the pop-up
	CountdownSeconds = 2.4, -- now 3-2-1 at CountTick each, then GO
	CountTick = 0.75, -- seconds per digit of every race countdown (start + rewind)
	CountColors = {
		[3] = Color3.fromRGB(255, 70, 80),
		[2] = Color3.fromRGB(255, 170, 40),
		[1] = Color3.fromRGB(255, 230, 60),
		Go = Color3.fromRGB(90, 235, 110),
	},
	MaxRaceSeconds = 150, -- the race timer (shown on screen); the race ends when the FIRST racer finishes or this runs out, whichever comes first
	EndOnFirstFinish = true,
	MissMargin = 14,
	RewindHoldSeconds = 2.25, -- 3-2-1 at CountTick each -- after a missed ring / crash: wait this long on the last ring (3-2-1 on screen), then launch -- studs past a ring's D (+ speed x latency) before a missed ring sends you back to the last one
	ResultsSeconds = 6,
	FixedFizz = 100000, -- everyone races with this Fizz (takeoff pressure and top speed)
	Charge = 0.6, -- launch charge for every racer
	Rewards = { Place = { 0, 0, 0 }, Finish = 0, Join = 0 }, -- no Wins at all; the only prize is the 1st-place wheel
	HoldAtStart = true, -- racers are frozen on the start pad until GO (released together)
	FinishReturnSeconds = 0.8, -- a finisher is sent to the lobby spawn this long after the finish line (no result card)
	Maps = {
		{ Id = "RACE1", Name = "Fizz Grand Prix", Gear = { Bottle = 5, Wings = 5 } },
	},
	LegacyMaps = { -- The race ran on the hard levels; kept for reference, not used
		{ Id = "L7", Name = "Block Alley", Gear = { Bottle = 7, Wings = 6 } },
		{ Id = "L8", Name = "Under the Bed", Gear = { Bottle = 7, Wings = 7 } },
		{ Id = "L9", Name = "Giant Toy Room", Gear = { Bottle = 8, Wings = 8 } },
	},
	Ui = {
		Open = "RACE! {map}",
		Join = "JOIN RACE",
		Joined = "You're in! Get ready...",
		Go = "GO!",
		Results = "{name} wins the race!",
		Finished = "🏁 You finished #{place}!",
		MissedRing = "⭕ You missed a ring! Back to the last one", -- every ring is a must (FlightService.raceRewind)
		NeedAllRings = "⭕ Take EVERY ring to finish! Back to the last one",
		Rewind = "💥 Back to your last ring!",
		Place = "🏁 You finished #{place}!",
		NoFinish = "⏱ Race over! Better luck next time",
		NotEnough = "🏁 Not enough racers (need {need}) - race cancelled",
	},
	MinPlayers = 2,
}

return RaceEvent
