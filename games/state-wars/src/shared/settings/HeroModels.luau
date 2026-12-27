--!strict
-- Avatar parts and poses used to build the general statues in Studio.

local HeroModels = {}

-- Hero avatars (Roblox catalog items on an R15 body). Built into statues in Studio by
-- tools/HeroBuilder and stored as ReplicatedStorage.HeroModels.<id>; the client clones them
-- into ViewportFrames for cards, the battle portrait and the lobby. ids are catalog asset ids.
HeroModels.HeroLooks = {
	Eagle = {
		hats = "88543828986073",
		face = "136591222747465",
		back = "121785649643592",
		torso = Color3.fromRGB(96, 112, 62),
		arms = Color3.fromRGB(96, 112, 62),
		legs = Color3.fromRGB(70, 82, 46),
		head = Color3.fromRGB(234, 184, 146),
		pose = "Salute",
	},
	Nobu = {
		hats = "8569514",
		back = "9057436918",
		torso = Color3.fromRGB(150, 30, 35),
		arms = Color3.fromRGB(35, 35, 40),
		legs = Color3.fromRGB(35, 35, 40),
		head = Color3.fromRGB(234, 184, 146),
		pose = "Proud",
	},
	Maximus = {
		hats = "10832171",
		back = "2257540882",
		shoulder = "204490728",
		torso = Color3.fromRGB(170, 35, 35),
		arms = Color3.fromRGB(214, 160, 120),
		legs = Color3.fromRGB(120, 80, 45),
		head = Color3.fromRGB(214, 160, 120),
		pose = "Guard",
	},
	Louis = {
		hats = "11453654,94218155858623",
		back = "2316683608",
		torso = Color3.fromRGB(40, 60, 160),
		arms = Color3.fromRGB(40, 60, 160),
		legs = Color3.fromRGB(240, 240, 245),
		head = Color3.fromRGB(245, 205, 175),
		pose = "Proud",
	},
	Zero = {
		hats = "1323384",
		back = "1213427141",
		face = "72016269",
		torso = Color3.fromRGB(150, 210, 240),
		arms = Color3.fromRGB(150, 210, 240),
		legs = Color3.fromRGB(235, 245, 255),
		head = Color3.fromRGB(205, 230, 245),
		pose = "Cast",
	},
	Mort = {
		hats = "15860821010",
		face = "15860866406",
		back = "2163546691",
		torso = Color3.fromRGB(35, 35, 40),
		arms = Color3.fromRGB(35, 35, 40),
		legs = Color3.fromRGB(55, 55, 60),
		head = Color3.fromRGB(200, 205, 190),
		pose = "Lean",
	},
}
-- avatars for the lobby upgrade cards (same builder; stored as HeroModels.Up_<id>)
HeroModels.UpgradeLooks = {
	StartUnits = {
		hats = "25308700",
		torso = Color3.fromRGB(64, 132, 230),
		arms = Color3.fromRGB(64, 132, 230),
		legs = Color3.fromRGB(45, 60, 110),
		head = Color3.fromRGB(234, 184, 146),
		pose = "Salute",
	},
	Production = {
		hats = "17408283",
		torso = Color3.fromRGB(240, 120, 40),
		arms = Color3.fromRGB(240, 120, 40),
		legs = Color3.fromRGB(70, 80, 110),
		head = Color3.fromRGB(234, 184, 146),
		pose = "Proud",
	},
}
-- joint offsets (applied on top of the rest pose) for each named pose
HeroModels.HeroPoses = {
	Salute = { RightShoulder = { 15, 0, 95 }, RightElbow = { 115, 0, 0 } },
	Ready = {
		RightShoulder = { 40, 0, -20 },
		LeftShoulder = { 40, 0, 20 },
		RightElbow = { 50, 0, 0 },
		LeftElbow = { 50, 0, 0 },
	},
	Guard = { LeftShoulder = { 70, 0, 10 }, LeftElbow = { 60, 0, 0 }, RightShoulder = { 10, 0, -10 } },
	Proud = {
		RightShoulder = { 0, 0, -25 },
		LeftShoulder = { 0, 0, 25 },
		RightElbow = { 30, 0, 0 },
		LeftElbow = { 30, 0, 0 },
	},
	Cast = {
		RightShoulder = { 100, 0, -10 },
		LeftShoulder = { 100, 0, 10 },
		RightElbow = { 20, 0, 0 },
		LeftElbow = { 20, 0, 0 },
	},
	Lean = { RightShoulder = { 20, 0, -10 }, LeftShoulder = { 15, 0, 15 }, Waist = { 8, 0, 0 } },
}

return HeroModels
