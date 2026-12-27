--!strict
-- Robux receipts. A purchase is saved with the player, so it is granted only once.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Formulas: any = require(ReplicatedStorage.Shared.logic.Formulas)
local DataService = require(script.Parent.Parent.data.DataService)
local StateService = require(script.Parent.Parent.data.StateService)
local TelemetryService = require(script.Parent.Parent.analytics.TelemetryService)

local ShopState = require(script.Parent.ShopState)
local ServerBoost = require(script.Parent.ServerBoost)

local Purchases = {}

-- Products
local function addPet(p: any, petId: string, slots: number)
	local uid = HttpService:GenerateGUID(false)
	p.pets[uid] = { id = petId, locked = false } -- paid pet: allowed above the inventory cap
	if #p.equippedPets < slots then
		table.insert(p.equippedPets, uid)
	end
	p.specialPets[petId] = (tonumber(p.specialPets[petId]) or 0) + 1
end

local function extendBoost(p: any, key: string, seconds: number, now: number)
	p.boosts[key] = math.max(now, tonumber(p.boosts[key]) or 0) + seconds
end

-- Applies the product and records the receipt in ONE profile update. Returns granted, toast text, Wins added.
local function grantProduct(player: Player, key: string, purchaseId: string): (boolean, string?, number)
	local product = Config.Products[key]
	local profile = DataService.Get(player)
	if not product or not profile or not ShopState.M.DeterministicKinds[product.Kind] then
		return false, nil, 0
	end
	local ctx = ShopState.contextFor(player, profile)
	local slots = Formulas.PetSlots(ShopState.expanded(player))
	local now = os.time()
	local granted, message, winsAdded = false, nil :: string?, 0
	local offlineAdded = 0
	local ok = DataService.Update(player, function(p)
		if table.find(p.receipts, purchaseId) then
			granted = true -- another call already granted it
			return
		end
		local kind = product.Kind
		if kind == "Fizz" then
			local before = p.fizz -- bar fill: CapFraction x cap, clamped to the cap
			p.fizz = Formulas.ClampFizz(
				p.fizz,
				Formulas.FizzPackAmount(ctx, product.CapFraction or 1, product.LevelShare),
				p.rebirths
			)
			local amount = p.fizz - before
			p.totalFizzEarned += amount
			message = ShopState.fill(ShopState.T.FizzGranted, { amount = Format.Number(amount) })
		elseif kind == "Wins" then
			local amount = Formulas.WinsPackAmount(ctx, p.fizz, product.Size, product.Cover, product.Times)
			p.wins += amount
			p.totalWinsEarned += amount
			winsAdded = amount
			message = ShopState.fill(ShopState.T.WinsGranted, { amount = Format.Number(amount) })
		elseif kind == "Boost" then
			extendBoost(p, product.Boost, product.Seconds, now)
			message = ShopState.fill(
				ShopState.T.BoostGranted,
				{ name = product.Name, time = Format.Time(p.boosts[product.Boost] - now) }
			)
		elseif kind == "Ultra" then
			for _, boost in ipairs(ShopState.BOOST_KEYS) do
				extendBoost(p, boost, ShopState.ULTRA.BoostSeconds, now)
			end
			local pack = Config.Products[ShopState.ULTRA.FizzPack]
			local before = p.fizz -- bar fill, clamped to the cap
			p.fizz = Formulas.ClampFizz(
				p.fizz,
				Formulas.FizzPackAmount(ctx, pack.CapFraction or 1, pack.LevelShare),
				p.rebirths
			)
			local amount = p.fizz - before
			p.totalFizzEarned += amount
			addPet(p, ShopState.ULTRA.Pet, slots)
			p.ultraOffer.bought = p.ultraOffer.lastShown -- this offer is used up
			message = ShopState.T.UltraGranted
		elseif kind == "Pet" then -- a special pet for Robux (the shop sells the Daily Fizz Fox and the Ultra Cola Cat)
			local pet = Config.Pets[product.Pet]
			if not pet then
				return
			end
			addPet(p, product.Pet, slots)
			message = ShopState.fill(ShopState.T.PetGranted, { name = pet.Name })
		elseif kind == "Bundle" then -- PRO PACK: fixed timed boosts + a Fizz Pack bar fill
			for boostKey, seconds in pairs(product.Boosts or {}) do
				extendBoost(p, boostKey, seconds, now)
			end
			local pack = if product.FizzPack then Config.Products[product.FizzPack] else nil
			if pack then
				local before = p.fizz
				p.fizz = Formulas.ClampFizz(
					p.fizz,
					Formulas.FizzPackAmount(ctx, pack.CapFraction or 1, pack.LevelShare),
					p.rebirths
				)
				p.totalFizzEarned += p.fizz - before
			end
			message = ShopState.fill(ShopState.T.BundleGranted, { name = product.Name })
		elseif kind == "ServerBoost" then
			message = nil -- nothing is saved but the receipt; the whole server is told right after (HandleReceipt)
		elseif kind == "TrainPad" then -- a training pad, forever: TrainingService.IsUnlocked reads profile.trainUnlocked["T<tier>"]
			if type(p.trainUnlocked) ~= "table" then
				p.trainUnlocked = {}
			end
			p.trainUnlocked["T" .. tostring(product.Tier)] = true
			message = ShopState.fill(ShopState.T.TrainPadGranted, { mult = Format.Comma(product.Mult) })
		elseif kind == "FizzPad" then -- a number pad, forever: FizzPadService.Unlocked reads profile.padsBought["P<i>"]
			if type(p.padsBought) ~= "table" then
				p.padsBought = {}
			end
			p.padsBought["P" .. tostring(product.Index)] = true
			if (tonumber(p.equippedPad) or 1) < product.Index then
				p.equippedPad = product.Index
			end
			message = ShopState.fill(ShopState.T.FizzPadGranted, { step = Format.Number(product.Step) })
		elseif kind == "RebirthSkip" then -- one rebirth without the requirement; Fizz stays (the cap only grows with rebirths)
			p.rebirths += 1
			message =
				ShopState.fill(ShopState.T.RebirthSkipGranted, { mult = Format.Mult(Formulas.RebirthMult(p.rebirths)) })
		elseif kind == "OfflineBoost" then -- CLAIM 10X on the welcome-back popup: (Times - 1) x this session's offline Fizz on top, clamped to the bar
			local welcome = StateService.GetSession(player, "offlineWelcome")
			local base = if type(welcome) == "table" then (tonumber(welcome.amount) or 0) else 0
			local before = p.fizz
			p.fizz = Formulas.ClampFizz(p.fizz, base * ((product.Times or 10) - 1), p.rebirths)
			offlineAdded = p.fizz - before
			p.totalFizzEarned += offlineAdded
			message = ShopState.fill(ShopState.T.OfflineBoostGranted, { amount = Format.Number(offlineAdded) })
		elseif kind == "FinishTriple" then
			-- 3x WINS: pays (Times - 1) x the Wins of the clear on the card. No clear this session (bought late / rejoined) =
			-- the best course you cleared.
			local last = tonumber(StateService.GetSession(player, "lastFinishWins")) or 0
			if last <= 0 then
				for courseId in pairs(p.flight.best) do
					local course = Config.Flight.Courses[courseId]
					if course and course.Wins then
						last = math.max(last, course.Wins)
					end
				end
				if last <= 0 then
					last = Config.Flight.Rewards.FinishWins
				end
			end
			local amount = math.floor(last * ((product.Times or 3) - 1))
			p.wins += amount
			p.totalWinsEarned += amount
			winsAdded = amount
			message = ShopState.fill(ShopState.T.TripleGranted, { amount = Format.Number(amount) })
		elseif kind == "FlightRetry" then
			message = nil -- nothing to save but the receipt; HandleReceipt tells FlightService after the save
		elseif kind == "GearBottle" then -- A drink bought with Robux straight from the Backpack (forever, never downgrades the bottle in hand)
			local index = product.Index
			if type(p.bottles) ~= "table" then
				p.bottles = {}
			end
			p.bottles[index] = true
			if Formulas.BottleRank(index) > Formulas.BottleRank(p.equippedBottle) then
				p.equippedBottle = index
			end
			message = ShopState.fill(Config.Toasts.BottleBought, { name = Config.Bottles[index].Name })
		elseif kind == "GearWings" then -- Wings bought with Robux straight from the Backpack (forever, equipped at once)
			local index = product.Index
			local owned = p.flight.wingsOwned
			if type(owned) ~= "table" then
				owned = {}
				p.flight.wingsOwned = owned
			end
			owned[tostring(index)] = true
			p.flight.wings = index
			message = ShopState.fill(Config.Toasts.WingsBought, { name = Config.Flight.Wings[index].Name })
		elseif kind == "DoubleFizz" then -- the R$3 "2X FIZZ" card: doubles the Fizz you have now (clamped to the bar)
			local before = p.fizz
			p.fizz = Formulas.ClampFizz(p.fizz, p.fizz, p.rebirths)
			local amount = p.fizz - before
			p.totalFizzEarned += amount
			message = ShopState.fill(ShopState.T.FizzGranted, { amount = Format.Number(amount) })
		elseif kind == "EventBundle" then -- HALLOWEEN MEGA PACK: every event item at once, kept forever
			if type(p.cosmetics) ~= "table" then
				p.cosmetics = {}
			end
			if type(p.cosmetics.owned) ~= "table" then
				p.cosmetics.owned = {}
			end
			for _, id in ipairs(product.Cosmetics or {}) do
				p.cosmetics.owned[id] = true
			end
			if type(p.bottles) ~= "table" then
				p.bottles = {}
			end
			for _, index in ipairs(product.Bottles or {}) do
				p.bottles[index] = true
			end
			local owned = p.flight.wingsOwned
			if type(owned) ~= "table" then
				owned = { ["1"] = true }
				p.flight.wingsOwned = owned
			end
			for _, index in ipairs(product.Wings or {}) do
				owned[tostring(index)] = true
			end
			if product.EquipWings then
				p.flight.wings = product.EquipWings
			end
			message = ShopState.fill(Config.Toasts.WingsBought, { name = product.Name })
		end
		table.insert(p.receipts, purchaseId)
		while #p.receipts > Config.Save.MaxReceiptsStored do
			table.remove(p.receipts, 1)
		end
		granted = true
		return "receipts",
			"boosts",
			"pets",
			"equippedPets",
			"specialPets",
			"ultraOffer",
			"trainUnlocked",
			"padsBought",
			"equippedPad",
			"rebirths",
			"bottles",
			"equippedBottle",
			"flight",
			"cosmetics"
	end)
	if ok and granted and offlineAdded > 0 then -- the popup shows the new total and drops the offer
		local welcome = StateService.GetSession(player, "offlineWelcome")
		if type(welcome) == "table" then
			StateService.SetSession(player, "offlineWelcome", {
				amount = (tonumber(welcome.amount) or 0) + offlineAdded,
				seconds = welcome.seconds,
				id = welcome.id,
				boosted = true,
			})
		end
	end
	return ok and granted, message, winsAdded
end

function Purchases.HandleReceipt(player: Player, key: string, purchaseId: string): Enum.ProductPurchaseDecision
	local NOT_YET = Enum.ProductPurchaseDecision.NotProcessedYet
	if ShopState.inProgress[purchaseId] or player.Parent ~= Players then
		return NOT_YET
	end
	local profile = DataService.Get(player)
	if not profile then
		return NOT_YET
	end
	if table.find(profile.receipts, purchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted -- already granted (Roblox retried)
	end
	ShopState.inProgress[purchaseId] = true
	local fizzBefore = profile.fizz
	local ok, granted, message, winsAdded = pcall(grantProduct, player, key, purchaseId)
	if not ok or not granted then
		ShopState.inProgress[purchaseId] = nil
		warn(`[MonetizationService] Grant {key} ({purchaseId}) for {player.Name} failed: {granted}`)
		return NOT_YET
	end
	local saved = DataService.SaveNow(player)
	ShopState.inProgress[purchaseId] = nil
	if not saved then
		-- the receipt id is in the profile: a retry will answer PurchaseGranted without granting twice
		warn(`[MonetizationService] Save after {key} ({purchaseId}) failed for {player.Name}`)
		return NOT_YET
	end

	if key == "UltraPack" then
		StateService.SetSession(player, "ultraOfferEnds", 0)
	elseif key == "WinsTriple" then
		StateService.SetSession(player, "tripleDone", true) -- the clear card shows "3x WINS!" instead of the button
	end
	if message and player.Parent == Players then
		ShopState.notify(player, message, "Good")
	end
	local product = Config.Products[key]
	if product.Kind == "ServerBoost" then
		ServerBoost.StartServerBoost(player, product.Seconds)
	elseif product.Kind == "FlightRetry" then
		ShopState.FlightRetryPaid:Fire(player)
	end
	-- analytics: ShopPurchase 3 / Offer 3 / RobuxPurchase (real receipts only), plus the gameplay side of the grant (also for test receipts)
	local isTest = string.sub(purchaseId, 1, #ShopState.M.TestReceiptPrefix) == ShopState.M.TestReceiptPrefix
	TelemetryService.Purchased(player, key, product.Price, isTest)
	local current = DataService.Get(player)
	if current and product.Kind == "RebirthSkip" then
		TelemetryService.Rebirthed(
			player,
			current.rebirths,
			"Skip",
			current.fizz / math.max(1, Formulas.FizzCap(current.rebirths - 1))
		)
	elseif current and current.fizz > fizzBefore then
		TelemetryService.Economy(player, "Source", "Fizz", current.fizz - fizzBefore, current.fizz, "IAP", key)
	end
	if product.Kind == "GearBottle" or product.Kind == "GearWings" or product.Kind == "EventBundle" then
		TelemetryService.Milestone(player, "FirstGearBought")
		if product.Kind ~= "GearBottle" then
			TelemetryService.Milestone(player, "FirstWingsBought")
		end
	end
	if winsAdded > 0 then
		TelemetryService.Economy(
			player,
			"Source",
			"Wins",
			winsAdded,
			current and current.wins or 0,
			if product.Kind == "FinishTriple" then "ContextualPurchase" else "IAP",
			key
		)
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function Purchases.processReceipt(info: any): Enum.ProductPurchaseDecision
	local key = ShopState.productById[info.ProductId]
	if not key then
		warn(`[MonetizationService] Receipt for unknown product {info.ProductId}`)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- granted when they come back
	end
	local deadline = os.clock() + ShopState.M.ReceiptDataWaitSeconds
	while not DataService.Get(player) and player.Parent == Players and os.clock() < deadline do
		task.wait(0.2)
	end
	return Purchases.HandleReceipt(player, key, tostring(info.PurchaseId))
end

return Purchases
