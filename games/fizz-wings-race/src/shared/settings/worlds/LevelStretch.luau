--!strict
-- Called from Shared.Config (before the ring policy): require(script.Parent.LevelStretch)(Config).
return function(Config: any)
	-- LEVEL STRETCH: inside each tier the 2nd and 3rd level are longer. A course's path points are
	-- stretched horizontally away from its first point (the cave mouth stays at the hub, heights unchanged
	-- = a gentler slope, so it needs more glide) and every D along it (rings, boost / refuel rings,
	-- checkpoints, finish, cave size keys, cave pillars, guides) is multiplied by the same factor; medal
	-- times too. L3 is only x1.3 (x1.8 would run into Level 4's cave in World 2); L9 (the toy room) keeps
	-- its size. Runs before the ring policy, so RingsAll / RingMap use the stretched rings.
	-- Formulas.MinRings: the finish only counts with this share of the rings (FlightService)
	Config.Flight.MinRingsShare = 0.75
	Config.Flight.Ui.ResultTitles.FewRings = "NOT ENOUGH RINGS! ⭕"
	Config.Flight.Ui.FewRingsHint = "Fly through {need} of the {total} rings to finish"
	Config.Flight.Ui.NeedRingsToast = "⭕ Reach {need} rings to finish!"
	Config.Flight.LevelStretch = Config.Flight.LevelStretch or { L2 = 1.4, L3 = 1.3, L5 = 1.4, L6 = 1.8, L8 = 1.4 }
	for id, s in pairs(Config.Flight.LevelStretch) do
		local c = Config.Flight.Courses[id]
		if c and c.Path and not c.Stretched then
			c.Stretched = s
			local P = c.Path.Points
			local o = P[1]
			for i = 2, #P do
				P[i] = { o[1] + (P[i][1] - o[1]) * s, P[i][2], o[3] + (P[i][3] - o[3]) * s }
			end
			local function triples(list: any, at: number)
				for _, v in ipairs(list or {}) do
					v[at] *= s
				end
			end
			triples(c.Rings, 3)
			triples(c.BoostRings, 3)
			triples(c.RefuelRings, 3)
			triples(c.Guides, 3)
			if c.Cave then
				triples(c.Cave.Size, 1)
				triples(c.Cave.Pillars, 1)
			end
			for _, g in ipairs(c.Checkpoints or {}) do
				g.D *= s
			end
			if c.Finish then
				c.Finish.D *= s
			end
			if c.Medals then
				for k, v in pairs(c.Medals) do
					c.Medals[k] = math.floor(v * s * 10 + 0.5) / 10
				end
			end
		end
	end -- GARDEN LEVELS: the course data stays exactly the same
	-- the whole course moves to open sky by Offset (Path.Origin; the flight start teleports there from the hub pad) and
	-- tools/GardenBuilder swaps the cave for a backyard (grass walls where the cave walls were). Open = no ceiling.
	-- Style: "Grass" (L1 backyard jungle) | "Hedge" (L2 mower run) | "Flowers" (L3 flower bed); Gate = the sign on the entrance gate;
	-- Mower = { From, To } (L2: a tunnel through a giant lawn mower); the offsets keep the three gardens far apart.
	Config.Flight.Gardens = Config.Flight.Gardens
		or {
			L1 = {
				Offset = Vector3.new(28000, 0, 0),
				Style = "Grass",
				Gate = "BACKYARD JUNGLE",
				HoseArches = { 260, 760, 1180 },
				Name = "Level 1 · Backyard Jungle",
			},
			L2 = {
				Offset = Vector3.new(34000, 0, 0),
				Style = "Hedge",
				Gate = "MOWER RUN",
				Mower = { From = 470, To = 740 },
				Name = "Level 2 · Mower Run",
			},
			L3 = {
				Offset = Vector3.new(42000, 0, 0),
				Style = "Flowers",
				Gate = "FLOWER BED",
				Name = "Level 3 · Flower Bed",
			},
			-- WORLD 2 (beach) + WORLD 3 (kid's room), built by tools/ThemeBuilder: Style Dunes | Castle | Desk | UnderBed | Toy,
			-- Piece = { From, To, Kind = "Keep" | "Train" } is a tunnel through a giant sand keep / toy train
			L4 = {
				Offset = Vector3.new(50000, 0, 0),
				Style = "Dunes",
				Gate = "BEACH RUN",
				Name = "Level 4 · Beach Run",
			},
			L5 = {
				Offset = Vector3.new(58000, 0, 0),
				Style = "Castle",
				Gate = "SANDCASTLE CANYON",
				Name = "Level 5 · Sandcastle Canyon",
			},
			L6 = {
				Offset = Vector3.new(66000, 0, 0),
				Style = "Castle",
				Gate = "THE SAND KEEP",
				Piece = { From = 620, To = 900, Kind = "Keep" },
				Name = "Level 6 · The Sand Keep",
			},
			L7 = {
				Offset = Vector3.new(74000, 0, 0),
				Style = "Desk",
				Gate = "HOMEWORK RUN",
				Name = "Level 7 · Desk Top",
			},
			L8 = {
				Offset = Vector3.new(82000, 0, 0),
				Style = "UnderBed",
				Gate = "UNDER THE BED",
				Name = "Level 8 · Under the Bed",
			},
		}
	for id, g in pairs(Config.Flight.Gardens) do
		local c = Config.Flight.Courses[id]
		if c and c.Path and not c.Garden then
			c.Garden = true
			c.Path.Origin = CFrame.new(g.Offset)
			c.Name = g.Name or c.Name
			if c.Cave then
				c.Cave.Open = { { -200, 100000 } } -- open sky: only the sides (and the floor) are walls
			end
		end
	end
end
