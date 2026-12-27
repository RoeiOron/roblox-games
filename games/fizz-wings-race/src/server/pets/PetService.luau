--!strict
-- Pets and eggs. The server rolls, charges Wins and owns the inventory; clients only send intents.
--   Client -> server   HatchEgg(eggId, count 1|3) · EquipPet(uid) · UnequipPet(uid) · EquipBest()
--                      DeletePets({uid}) · LockPet(uid, locked)
--   Server -> client   HatchResult(eggId, { {uid = string, id = string} })
--   Data               profile.pets = { [uid] = { id, locked } }, profile.equippedPets = { uid }  (kept on Rebirth)
--   Rendering          player Attribute "EquippedPets" = "FizzyCat,LimeFox" (pet ids in equip order) -> PetController
--   Fizz bonus         nothing to do here: ShakeService.BuildContext reads profile.equippedPets on every shake
-- A new pet goes into a free slot at once (hatch and GivePet).
--
-- API
--   PetService.GivePet(player, petId, autoEquip?) -> (boolean, string?)   ok, uid. Fails when the inventory is full
--   PetService.HatchEgg(player, eggId, count) -> boolean
--   PetService.EquipBest(player)
--   PetService.CountPets(player) -> number

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config: any = require(ReplicatedStorage.Shared.settings)
local Events: any = require(ReplicatedStorage.Shared.settings.features.Events)
local Formulas: any = require(ReplicatedStorage.Shared.logic.Formulas)
local DataService = require(script.Parent.Parent.data.DataService)
local MonetizationService = require(script.Parent.Parent.shop.MonetizationService)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local TelemetryService = require(script.Parent.Parent.analytics.TelemetryService)

local PetService = { Priority = 12 }

local rng = Random.new() -- server RNG for every egg
local lastHatch: { [Player]: number } = {}

-- Helpers
local function fill(template: string, values: { [string]: string }): string
	return (string.gsub(template, "{(%w+)}", function(key)
		return values[key]
	end))
end

local function notify(player: Player, text: string, kind: string)
	RemoteService.Fire("Notify", player, text, kind)
end

local function countPets(profile: any): number
	local count = 0
	for _ in pairs(profile.pets) do
		count += 1
	end
	return count
end

local function slotsFor(player: Player): number
	return Formulas.PetSlots(MonetizationService.GetOwnedPasses(player))
end

local function distanceToBox(part: BasePart, position: Vector3): number
	local rel = part.CFrame:PointToObjectSpace(position)
	local half = part.Size / 2
	local outside = Vector3.new(
		math.max(math.abs(rel.X) - half.X, 0),
		math.max(math.abs(rel.Y) - half.Y, 0),
		math.max(math.abs(rel.Z) - half.Z, 0)
	)
	return outside.Magnitude
end

local function nearEggStand(player: Player, eggId: string): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return false
	end
	for _, stand in ipairs(CollectionService:GetTagged(Config.Tags.EggStand)) do
		if
			stand:IsA("BasePart")
			and stand:GetAttribute("EggId") == eggId
			and distanceToBox(stand, root.Position) <= Config.HatchMaxDistance
		then
			return true
		end
	end
	return false
end

-- Event eggs (Currency = "Pumpkins", Event = "<name>"): paid from profile.events[Events.<name>.Key].pumpkins, only while the
-- event is on (Shared.Events.IsActive). Returns the wallet table (created when missing) or nil for a normal egg.
local function eventWallet(p: any, egg: any): any?
	local e = egg.Currency and egg.Event and Events.Get(egg.Event)
	if not e then
		return nil
	end
	if type(p.events) ~= "table" then
		p.events = {}
	end
	local wallet = p.events[e.Key]
	if type(wallet) ~= "table" then
		wallet = { pumpkins = 0, earned = 0 }
		p.events[e.Key] = wallet
	end
	return wallet
end

-- Pet ids in equip order, for every client to draw.
local function syncAttribute(player: Player, profile: any)
	local ids: { string } = {}
	for _, uid in ipairs(profile.equippedPets) do
		local pet = profile.pets[uid]
		if pet then
			table.insert(ids, pet.id)
		end
	end
	player:SetAttribute("EquippedPets", table.concat(ids, ","))
end

-- Saved data may hold equipped uids that no longer exist, doubles, or more than the largest slot count.
local function sanitize(player: Player, profile: any)
	local maxSlots = Config.PetSlots.Base + Config.PetSlots.PassExtra
	local clean: { string } = {}
	local seen: { [string]: boolean } = {}
	for _, uid in ipairs(profile.equippedPets) do
		if type(uid) == "string" and profile.pets[uid] and not seen[uid] and #clean < maxSlots then
			seen[uid] = true
			table.insert(clean, uid)
		end
	end
	if #clean ~= #profile.equippedPets then
		DataService.Update(player, function(p)
			p.equippedPets = clean
			return "equippedPets"
		end)
	end
end

-- Inventory
function PetService.CountPets(player: Player): number
	local profile = DataService.Get(player)
	return if profile then countPets(profile) else 0
end

function PetService.GivePet(player: Player, petId: string, autoEquip: boolean?): (boolean, string?)
	local profile = DataService.Get(player)
	if not profile or Config.Pets[petId] == nil then
		return false, nil
	end
	if countPets(profile) >= Config.PetInventoryCap then
		return false, nil
	end
	local uid = HttpService:GenerateGUID(false)
	local slots = slotsFor(player)
	DataService.Update(player, function(p)
		p.pets[uid] = { id = petId, locked = false }
		if autoEquip ~= false and #p.equippedPets < slots then
			table.insert(p.equippedPets, uid)
		end
		return "pets", "equippedPets"
	end)
	return true, uid
end

-- A FREE hatch (Daily reward, finding every pumpkin): rolls the egg, adds the pet, shows the hatch
-- screen. Returns the pet id, or nil when the egg is unknown or the pet inventory is full.
function PetService.GiveEggPet(player: Player, eggId: string): string?
	local profile = DataService.Get(player)
	local egg = Formulas.GetEgg(eggId)
	if not profile or not egg or countPets(profile) >= Config.PetInventoryCap then
		return nil
	end
	local petId = Formulas.RollEgg(eggId, rng)
	if not petId or Config.Pets[petId] == nil then
		return nil
	end
	local ok, uid = PetService.GivePet(player, petId)
	if not ok or not uid then
		return nil
	end
	RemoteService.Fire("HatchResult", player, eggId, { { uid = uid, id = petId } })
	return petId
end

function PetService.HatchEgg(player: Player, eggId: string, count: number): boolean
	local profile = DataService.Get(player)
	local egg = Formulas.GetEgg(eggId)
	if not profile or not egg then
		return false
	end
	local event = egg.Event and Events.Get(egg.Event)
	if egg.Event and (not event or not Events.IsActive(egg.Event)) then
		notify(player, if event then event.Ui.Closed else Config.Toasts.EggTooFar, "Error")
		return false
	end
	if count ~= 1 then
		if count ~= Config.TripleHatchCount then
			return false
		end
		if not MonetizationService.HasPass(player, "TripleHatch") then
			notify(player, Config.Toasts.NeedTripleHatch, "Error")
			return false
		end
	end
	if not nearEggStand(player, eggId) then
		notify(player, Config.Toasts.EggTooFar, "Error")
		return false
	end
	local now = os.clock()
	if now - (lastHatch[player] or -math.huge) < Config.Hatch.ServerCooldown then
		return false
	end
	lastHatch[player] = now
	TelemetryService.HatchStep(player, eggId, "HatchPressed") -- analytics: Hatch 2

	local cost = egg.Price * count
	if countPets(profile) + count > Config.PetInventoryCap then
		notify(player, Config.Toasts.PetsFull, "Error")
		return false
	end

	local rolled: { string } = {}
	for i = 1, count do
		local petId = Formulas.RollEgg(eggId, rng)
		if not petId or Config.Pets[petId] == nil then
			return false
		end
		rolled[i] = petId
	end

	local slots = slotsFor(player)
	local results: { { uid: string, id: string } } = {}
	local balance = 0
	local paid = false
	DataService.Update(player, function(p)
		-- checked again inside the update so two quick requests can't both spend the same Wins / Pumpkins
		local wallet = eventWallet(p, egg)
		local have = if wallet then (tonumber(wallet.pumpkins) or 0) else p.wins
		if have < cost or countPets(p) + count > Config.PetInventoryCap then
			return
		end
		if wallet then
			wallet.pumpkins = have - cost
		else
			p.wins -= cost
		end
		for _, petId in ipairs(rolled) do
			local uid = HttpService:GenerateGUID(false)
			p.pets[uid] = { id = petId, locked = false }
			if #p.equippedPets < slots then
				table.insert(p.equippedPets, uid)
			end
			table.insert(results, { uid = uid, id = petId })
		end
		balance = if wallet then wallet.pumpkins else p.wins
		paid = true
		return "pets", "equippedPets", "events"
	end)
	if not paid then
		if event then
			notify(player, fill(event.Ui.NotEnough, { need = tostring(cost) }), "Error") -- Pumpkins are never sold
		else
			notify(player, Config.Toasts.NotEnoughWins, "Error")
			MonetizationService.OfferWinsFor(player, cost) -- smart prompt (rate-limited inside)
		end
		return false
	end

	RemoteService.Fire("HatchResult", player, eggId, results)
	TelemetryService.LogEconomy(
		player,
		"Sink",
		if event then "Pumpkins" else "Wins",
		cost,
		balance,
		"Egg",
		"Egg-" .. eggId
	)
	TelemetryService.LogFunnel(player, "FirstEgg")
	local hatched: { string } = {}
	for _, r in ipairs(results) do
		table.insert(hatched, r.uid)
	end
	TelemetryService.HatchStep(player, eggId, "Hatched", hatched) -- analytics: Hatch 3 (+ 4 when the new pet was auto-equipped)
	local after = DataService.Get(player)
	for _, uid in ipairs(hatched) do
		if after and table.find(after.equippedPets, uid) then
			TelemetryService.PetEquipped(player, uid)
		end
	end
	return true
end

local function equip(player: Player, uid: string)
	local profile = DataService.Get(player)
	if not profile or not profile.pets[uid] or table.find(profile.equippedPets, uid) then
		return
	end
	local slots = slotsFor(player)
	if #profile.equippedPets >= slots and slots > 1 then
		notify(player, Config.Toasts.PetSlotsFull, "Error")
		return
	end
	DataService.Update(player, function(p)
		if slots == 1 then
			p.equippedPets = { uid } -- one pet at a time: equipping another swaps it in
		else
			table.insert(p.equippedPets, uid)
		end
		return "equippedPets"
	end)
	TelemetryService.PetEquipped(player, uid) -- analytics: Hatch 4 / FirstPetEquipped
end

local function unequip(player: Player, uid: string)
	local profile = DataService.Get(player)
	if not profile then
		return
	end
	local index = table.find(profile.equippedPets, uid)
	if not index then
		return
	end
	DataService.Update(player, function(p)
		table.remove(p.equippedPets, index)
		return "equippedPets"
	end)
end

function PetService.EquipBest(player: Player)
	local profile = DataService.Get(player)
	if not profile then
		return
	end
	local items = {}
	for uid, pet in pairs(profile.pets) do
		table.insert(items, { uid = uid, id = pet.id, locked = pet.locked })
	end
	local best = Formulas.BestPetUids(items, slotsFor(player))
	DataService.Update(player, function(p)
		p.equippedPets = best
		return "equippedPets"
	end)
end

-- Locked and equipped pets are never deleted.
local function deletePets(player: Player, list: { string })
	local profile = DataService.Get(player)
	if not profile then
		return
	end
	local removed = 0
	DataService.Update(player, function(p)
		for _, uid in ipairs(list) do
			local pet = p.pets[uid]
			if pet and not pet.locked and not table.find(p.equippedPets, uid) then
				p.pets[uid] = nil
				removed += 1
			end
		end
		return "pets"
	end)
	if removed > 0 then
		notify(player, fill(Config.Toasts.PetsDeleted, { count = tostring(removed) }), "Good")
	end
end

local function setLocked(player: Player, uid: string, locked: boolean)
	local profile = DataService.Get(player)
	local pet = profile and profile.pets[uid]
	if not pet or (pet.locked == true) == locked then
		return
	end
	DataService.Update(player, function(p)
		p.pets[uid].locked = locked
		return "pets"
	end)
end

-- Lifecycle
function PetService:Init() end

function PetService:Start()
	DataService.OnLoaded(function(player, profile)
		sanitize(player, profile)
		syncAttribute(player, profile)
	end)
	DataService.Changed:Connect(function(player, changed, profile)
		if changed.pets or changed.equippedPets then
			syncAttribute(player, profile)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastHatch[player] = nil
	end)

	RemoteService.Connect("HatchEgg", function(player, eggId: any, count: any)
		if RemoteService.Is.String(eggId, 40) and RemoteService.Is.Integer(count, 1, Config.TripleHatchCount) then
			PetService.HatchEgg(player, eggId, count)
		end
	end)
	RemoteService.Connect("EquipPet", function(player, uid: any)
		if RemoteService.Is.String(uid, 64) then
			equip(player, uid)
		end
	end)
	RemoteService.Connect("UnequipPet", function(player, uid: any)
		if RemoteService.Is.String(uid, 64) then
			unequip(player, uid)
		end
	end)
	RemoteService.Connect("EquipBest", function(player)
		PetService.EquipBest(player)
	end)
	RemoteService.Connect("DeletePets", function(player, list: any)
		if type(list) ~= "table" then
			return
		end
		local safe: { string } = {}
		for _, uid in ipairs(list) do
			if #safe >= Config.PetInventoryCap then
				break -- Never walk a huge client list
			end
			if RemoteService.Is.String(uid, 64) then
				table.insert(safe, uid)
			end
		end
		if #safe > 0 then
			deletePets(player, safe)
		end
	end)
	RemoteService.Connect("LockPet", function(player, uid: any, locked: any)
		if RemoteService.Is.String(uid, 64) and RemoteService.Is.Boolean(locked) then
			setLocked(player, uid, locked)
		end
	end)
end

return PetService
