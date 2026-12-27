--!strict
-- Music and sound effects.

local Sounds = {}

-- MUSIC + SOUND EFFECTS (Sounds, client). All Roblox Creator Store audio that the
-- licensed libraries / sound makers share for free. Swap any id here to change a sound.
Sounds.Audio = {
	MusicVolume = 0.3,
	Fade = 2.5, -- seconds to crossfade between layer tracks
	Music = {
		Earth = "rbxassetid://1839151002", -- "Positive People" (APM Music): cheerful
		Sky = "rbxassetid://114324848766177", -- "Peaceful Sky Cascade": airy
		Space = "rbxassetid://81981967403687", -- "Serenity Beyond Stars": calm space
	},
	-- the track follows your camera's height (studs): Sky from here, Space from here
	SkyFrom = 700,
	SpaceFrom = 1400,
	Sfx = {
		Click = { Id = "rbxassetid://12221976", Volume = 0.45 }, -- Roblox clickfast
		Pick = { Id = "rbxassetid://140323850218372", Volume = 0.55 }, -- pop
		Sell = { Id = "rbxassetid://135483737426662", Volume = 0.7 }, -- coins
		Buy = { Id = "rbxassetid://116120982042508", Volume = 0.6 }, -- coin ding
		Grow = { Id = "rbxassetid://112485797063762", Volume = 0.6 }, -- level up
		Evolve = { Id = "rbxassetid://1836860398", Volume = 0.55 }, -- "Winning Spirit" sting (APM)
		Replant = { Id = "rbxassetid://1839881844", Volume = 0.6 }, -- "Spinning Around" sting (APM)
		Hatch = { Id = "rbxassetid://4612374393", Volume = 0.65 }, -- sparkle
		Reward = { Id = "rbxassetid://103516326607012", Volume = 0.55 }, -- achievement bell
		Nope = { Id = "rbxassetid://12221976", Volume = 0.6, Speed = 0.45 }, -- low click
	},
}

return Sounds
