--!strict
-- Edit it here; Config.lua requires it.
return {
	NotAvailableHere = "Not available in your region", -- Wins Packs where paid random items are restricted
	BarFull = "FIZZ BAR FULL! Rebirth to raise your cap ♻️", -- once per rebirth cycle
	BarFullNeedsLevel = "FIZZ BAR FULL! Reach Level {level} to rebirth ⬆️", -- bar full, level too low
	PackBarFull = "Your Fizz bar is already full - rebirth first!",
	AutoRebirthNeedsPass = "Auto Rebirth is a gamepass!",
	AutoRebirthOn = "Auto Rebirth ON",
	AutoRebirthOff = "Auto Rebirth OFF",
	Explode = "TOO GREEDY! 💥",
	Secret = "SECRET LAUNCH! 🌈",
	NewBest = "NEW BEST!",
	NotEnoughWins = "Not enough Wins!",
	TripleNeedsFinish = "Clear a level first - the 3x button waits on its clear card! 🏆",
	NotEnoughFizz = "Not enough Fizz!",
	BottleNeedsCap = "Your Fizz bar can't hold {price} yet - rebirth to raise the cap! ♻️", -- {price}
	FizzOffer = "Need {missing} more Fizz? Grab a {name}!", -- {missing} {name}
	TripleGranted = "3x WINS! +{amount} Wins 🏆", -- {amount}
	WingsBought = "Bought {name}!", -- {name}
	WingsEquipped = "Equipped {name}", -- {name}
	ComingSoon = "COMING SOON!",
	JoinGroup = "Join the group for +10% Fizz!",
	LevelUp = "LEVEL UP! Lv. {level} · Power {power}", -- {level} {power}
	BottleBought = "Bought {name}!", -- {name}
	BottleEquipped = "Equipped {name}", -- {name}
	PetsFull = "Your pet inventory is full!",
	PetSlotsFull = "All pet slots are full! Unequip one first.",
	EggTooFar = "Get closer to the egg stand!",
	NeedTripleHatch = "You need the Triple Hatch pass!",
	PetsDeleted = "Deleted {count} pets", -- {count}
	RebirthDone = "REBIRTH! Fizz multiplier is now {mult}", -- {mult} = Format.Mult
	RebirthNotReady = "Not enough Fizz to rebirth yet!",
	RebirthNeedsLevel = "Reach Level {level} to rebirth! Keep shaking ⬆️",
	RebirthBusy = "Finish your launch before you rebirth!",
	WorldLocked = "Reach {fizz} Fizz to unlock {name}!", -- {fizz} = Format.Number, {name} = world name
	TeleportBusyPad = "Leave the launch pad first!",
	TeleportBusyLaunch = "Wait until your launch is over!",
	TeleportCooldown = "Slow down! Try again in a moment.",
	TeleportFailed = "Can't teleport there right now.",
	-- Step 8 (purchases)
	PassUnlocked = "{name} unlocked! 🎉", -- {name}
	AlreadyOwned = "You already own {name}!", -- {name}
	FizzGranted = "+{amount} Fizz! 🥤", -- {amount} = Format.Number
	WinsGranted = "+{amount} Wins! 🏆",
	BoostGranted = "{name} active · {time} left!", -- {name} {time}
	UltraGranted = "ULTRA PACK unlocked! 🎁 Enjoy!",
	BundleGranted = "{name} unlocked! 🎁 2x boosts are on!", -- {name}
	ServerBoostGranted = "🌐 {name} started a SERVER BOOST! 2x Fizz for everyone for {time}!", -- {name} {time}
	TrainPadGranted = "{mult}x Fizz Pad unlocked! 🏋️ Stand on it to train!", -- {mult}
	FizzPadGranted = "+{step} Fizz pad unlocked and equipped! 🥤", -- {step}
	OfflineBoostGranted = "Offline x10! +{amount} Fizz extra 🎁", -- {amount} = the extra Fizz that fit in the bar
	RebirthSkipGranted = "Rebirth skipped ahead! ♻️ Now {mult} - your Fizz is kept!", -- {mult} = the new multiplier
	WinsOffer = "Need {missing} more Wins? Grab a {name}!", -- {missing} {name}
	-- Step 9 (free rewards)
	GiftNotReady = "That gift is not ready yet!",
	GiftClaimed = "You already claimed that gift!",
	DailyNotReady = "Come back tomorrow for your next reward!",
	DailyPetsFull = "Your pet inventory is full! Make room to claim the Daily pet.",
	DailyClaimed = "Daily reward day {day}! {reward}", -- {day} {reward}
	CodeOk = "Code accepted! {reward}", -- {reward}
	CodeUsed = "You already used that code!",
	CodeInvalid = "That code doesn't exist.",
	CodeExpired = "That code has expired.",
	PetGranted = "{name} joined your team! 🐾", -- {name}
	RewardFailed = "Can't give that reward right now.",
	RewardBarFull = "Your Fizz bar is full! Rebirth first, then claim this ♻️", -- a Fizz reward would add +0: refused, nothing is used up
}
