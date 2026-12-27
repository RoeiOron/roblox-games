--!strict
-- Stepping on your own plate: the griddle stack becomes coins, bought and stolen pancakes take free slots.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Characters = require(Shared.logic.Characters)
local Format = require(Shared.logic.Format)
local PancakeKinds = require(Shared.logic.PancakeKinds)
local PancakePrices = require(Shared.logic.PancakePrices)
local PlateMath = require(Shared.logic.PlateMath)
local RebirthMath = require(Shared.logic.RebirthMath)

local Server = script.Parent.Parent
local PlayerData = require(Server.data.PlayerData)
local Discoveries = require(Server.index.Discoveries)
local CarriedStack = require(Server.pancakes.CarriedStack)
local Plates = require(Server.plates.Plates)
local Quests = require(Server.quests.Quests)

local Remotes = ReplicatedStorage.Remotes
local Notify = Remotes.Notify :: RemoteEvent
local Sfx = Remotes.Sfx :: RemoteEvent

local Banking = {}

local readyAt: { [Player]: number } = {}

local function placeItems(profile: any, session: PlayerData.Session): (number, number)
	local placed, income = 0, 0
	local slots = PlateMath.slotsFor(profile)
	while #session.Carry > 0 and #profile.Slots < slots do
		local kind = table.remove(session.Carry) :: string
		table.insert(profile.Slots, kind)
		placed += 1
		income += PancakePrices.income(kind)
	end
	return placed, income
end

local function bank(player: Player)
	local session = PlayerData.getSession(player)
	local profile = PlayerData.getProfile(player)
	if not session or not profile or (#session.Stack == 0 and #session.Carry == 0) then
		return
	end
	local n, value = #session.Stack, 0
	for _, kind in ipairs(session.Stack) do
		value += PancakeKinds.value(kind)
	end
	table.clear(session.Stack)
	local coins = math.floor(value * RebirthMath.incomeMultiplier(profile.Rebirths) * PlayerData.coinMultiplier(player))
	profile.Coins += coins
	profile.TotalBanked += value
	if n > 0 then
		Quests.progress(player, "bank", n)
	end
	local placed, income = placeItems(profile, session)
	PlayerData.sync(player)
	CarriedStack.refresh(player)
	Plates.render(player)

	local isFull = #session.Carry > 0
	local message = {}
	if n > 0 then
		table.insert(message, ("%d pancakes → +$%s"):format(n, Format.short(coins)))
	end
	if placed > 0 then
		table.insert(message, ("%d placed on the plate (+$%s/s)"):format(placed, Format.short(income)))
	end
	if isFull then
		table.insert(message, "plate FULL - sell a pancake (walk up to it, Q)")
	end
	Notify:FireClient(player, table.concat(message, "  ·  "), if isFull and placed == 0 then "bad" else "good")
	Sfx:FireClient(player, "bank")
end

-- Puts a bought pancake straight on the plate, or on the head if the plate is full.
-- If both are full it still goes on the plate: something that was paid for is never lost.
function Banking.grantKind(player: Player, kind: string): string
	local profile = PlayerData.getProfile(player)
	if not profile then
		return "none"
	end
	if #profile.Slots >= PlateMath.slotsFor(profile) and CarriedStack.giveCarry(player, kind) then
		CarriedStack.refresh(player)
		return "head"
	end
	table.insert(profile.Slots, kind)
	local reward = Discoveries.record(player, kind)
	if reward > 0 then
		Notify:FireClient(player, ("NEW: %s discovered!  +%d coins"):format(PancakeKinds.name(kind), reward), "event")
	end
	PlayerData.sync(player)
	Plates.render(player)
	return "plate"
end

function Banking.init()
	for _, plate in ipairs(workspace.Plates:GetChildren()) do
		plate.Touched:Connect(function(hit)
			local player = Characters.fromTouch(hit)
			if not player or plate:GetAttribute("Owner") ~= player.UserId then
				return
			end
			local now = os.clock()
			if (readyAt[player] or 0) <= now then
				readyAt[player] = now + 0.5 -- Touched fires for every body part
				bank(player)
			end
		end)
	end
	Players.PlayerRemoving:Connect(function(player)
		readyAt[player] = nil
	end)
end

return Banking
