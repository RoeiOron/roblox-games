--!strict
-- Sound effects and the radio.

local Sounds = {}

-- Background music (client/Music): Roblox music library tracks, looped, quiet; a button mutes it
-- one-shot sound effects (Creator Store, Pro Sound Effects)
Sounds.Sfx = {
	Pour = 9117644357, -- plastic jug glugs: pouring a jerry can into a pump
	Place = 9117217063, -- a light tap: one product put on a shelf
	Honk = 9114402335, -- short car horn: a car pulled up at a pump and is waiting
	Puke = 117814113731490, -- "Vomit Barf Throwing up": goo appears
	Boom = 138533090376585, -- "Explosion Blast Impact Boom": a wrong-fuel car blows up
}
-- Background music = the radio (Music.client). Station 1 is "Shuffle Mix": the whole list shuffled, a soft fade
-- between songs, ⏭ skips. Picking a single song in the menu loops just that one. All tracks are free Creator Store
-- audio (APM / DistroKid official), allowed in any experience.
Sounds.Music = {
	Lobby = {
		volume = 0.35,
		tracks = {
			{ id = 71884603725918, name = "Nebula Nights" },
			{ id = 140533822783920, name = "Space Ambient" },
			{ id = 102039057339088, name = "Zero Gravity" },
			{ id = 140041908508788, name = "Slow Breathing Aurora" },
			{ id = 134433077845062, name = "Return Signal" },
		},
	},
	Game = {
		volume = 0.2,
		tracks = {
			{ id = 1841647093, name = "Life in an Elevator" },
			{ id = 117496769617516, name = "Elevator Jazz Groove" },
			{ id = 121615455804057, name = "Warm Elevator Jazz" },
			{ id = 9046863253, name = "Poolside" },
			{ id = 9046862941, name = "Sunset Chill" },
			{ id = 136898642923218, name = "Cosmic Cafe" },
			{ id = 85922328966318, name = "Galactic Market" },
			{ id = 112590752615111, name = "Highway of Easy" },
		},
	},
}
Sounds.MusicFade = 1.5 -- seconds of fade between songs

return Sounds
