--!strict
-- Names of the messages between server and client, and how often each may be sent.

local Remotes = {}

Remotes.Tags = {
	LaunchPad = "LaunchPad",
	BottlePad = "BottlePad",
	EggStand = "EggStand",
	ShakeZone = "ShakeZone",
	Zone = "Zone",
	Portal = "Portal",
	Leaderboard = "Leaderboard",
	FountainDisplay = "FountainDisplay",
	TitanStatue = "TitanStatue",
	SpawnPoint = "SpawnPoint",
	FlightPad = "FlightPad", -- F1: launch pad of a flight course (LaunchService charge, FlightService flight)
	TutorialGate = "TutorialGate", -- the lobby's Launch Lane gate trigger: the first tutorial arrow points to it
	FizzPad = "FizzPad", -- number pads of the Fizz stand (tutorial arrow target)
	LaneProp = "LaneProp", -- a Lego tree / house / tower standing in the launch lane's flight corridor (breaks when a launch hits it)
	MeadowSpin = "MeadowSpin", -- Sky Meadow model that turns slowly in place (windmill blades, lighthouse beam): attributes Axis ("X"|"Y"|"Z", local), Rpm
}

-- Remotes and rate limits (max calls per second per player)
Remotes.RemoteEvents = {
	-- client -> server
	"Shake",
	"Curl",
	"ToggleAuto",
	"StartCharge",
	"ReleaseCharge",
	"LaunchAgain",
	"BuyBottle",
	"EquipBottle",
	"BuyWings",
	"EquipWings",
	"HatchEgg",
	"EquipPet",
	"UnequipPet",
	"EquipBest",
	"DeletePets",
	"LockPet",
	"Rebirth",
	"ClaimGift",
	"ClaimDaily",
	"RedeemCode",
	"ThrowBomb",
	"Teleport",
	"SetSetting",
	"LeavePad",
	"NeedWins",
	"TutorialDone",
	"ToggleAutoRebirth",
	"FlightEvent", -- F1: ring / boost ring / checkpoint / finish / end / restart / quit reports
	"RaceJoin", -- race event: the player pressed JOIN in the pop-up
	"LaneSteer", -- lane air minigame: client -> server steer axis -1..1
	"LaneAir", -- lane air minigame: server -> client coins, rings, pick-ups
	"SetFlightSpeed", -- F1: Custom Speed box (percent of MAX)
	"HubFly", -- hub free-fly look: "hover" | "glide" | "off" (server shows hug / spray / wings to everyone)
	"StudioTestBuy", -- Studio only (admin): test purchase of a product / pass that still has Id 0; ignored on live servers
	"EventAction", -- events: "Buy" itemId · "Equip" itemId · "Hunt" spotId (EventService validates everything)
	-- server -> client
	"StateUpdate",
	"Notify",
	"LaunchResult",
	"LaunchFx",
	"HatchResult",
	"Offer",
	"FlightState", -- F1: start / ring ack / restart / result / hub
	"EventState", -- events (EventService): gains, shop results, end conversion (the active flag is a ReplicatedStorage attribute)
}

Remotes.RateLimits = {
	ThrowBomb = 3, -- Sky Meadow bombs (MeadowService also has its own cooldown)
	Shake = 10, -- ShakeService additionally caps at Shake.MaxPerSecond
	Curl = 4, -- HUD SHAKE tile: manual bicep curl on / off (TrainingService)
	ToggleAuto = 2,
	StartCharge = 3,
	ReleaseCharge = 3,
	LaunchAgain = 2,
	BuyBottle = 4,
	EquipBottle = 4,
	BuyWings = 4,
	EquipWings = 4,
	HatchEgg = 3,
	EquipPet = 8,
	UnequipPet = 8,
	EquipBest = 2,
	DeletePets = 2,
	LockPet = 6,
	Rebirth = 1,
	ClaimGift = 3,
	ClaimDaily = 2,
	RedeemCode = 2,
	Teleport = 1,
	SetSetting = 6,
	LeavePad = 2,
	TutorialDone = 2,
	ToggleAutoRebirth = 2,
	NeedWins = 2, -- client says "I can't afford this egg": the server may offer a Wins Pack (smart prompt)
	FlightEvent = 20, -- rings can come close together
	RaceJoin = 2, -- race event: press JOIN
	LaneSteer = 12, -- lane air minigame steer axis updates
	SetFlightSpeed = 4,
	HubFly = 8,
	StudioTestBuy = 2,
	EventAction = 6,
}

return Remotes
