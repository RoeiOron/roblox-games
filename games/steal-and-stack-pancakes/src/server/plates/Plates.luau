--!strict
-- Gives every player a plate, keeps it up to date and lets the owner sell from it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Format = require(Shared.logic.Format)
local PancakeKinds = require(Shared.logic.PancakeKinds)
local PancakePrices = require(Shared.logic.PancakePrices)
local PlateMath = require(Shared.logic.PlateMath)

local Server = script.Parent.Parent
local PlayerData = require(Server.data.PlayerData)
local PlateDisplay = require(Server.plates.PlateDisplay)
local PlayerJoin = require(Server.players.PlayerJoin)

local Remotes = ReplicatedStorage.Remotes
local Notify = Remotes.Notify :: RemoteEvent
local Sfx = Remotes.Sfx :: RemoteEvent

local Plates = {}

local plateOf: { [Player]: BasePart } = {}
Plates.plateOf = plateOf

function Plates.ownerOf(plate: BasePart): Player?
	local id = plate:GetAttribute("Owner")
	if type(id) ~= "number" or id == 0 then
		return nil
	end
	return Players:GetPlayerByUserId(id)
end

function Plates.refreshSign(player: Player)
	local plate = plateOf[player]
	local profile = PlayerData.getProfile(player)
	local session = PlayerData.getSession(player)
	if not plate or not profile or not session then
		return
	end
	local crown = ""
	for _, kind in ipairs(profile.Slots) do
		if PancakeKinds.isLegendary(kind) then
			crown = "\n👑 " .. PancakeKinds.name(kind)
		end
	end
	PlateDisplay.setSign(
		plate,
		("%s\n%d/%d slots · +$%s/s%s"):format(
			player.DisplayName,
			#profile.Slots,
			PlateMath.slotsFor(profile),
			Format.short(PlayerData.incomeRate(player)),
			crown
		)
	)
	plate:SetAttribute("LockedUntil", session.PlateLockedUntil)
	PlateDisplay.showDome(plate, session.PlateLockedUntil > os.time())
end

local sell: (player: Player, slot: number, all: boolean) -> ()

-- Call after every change to a player's slots.
function Plates.render(player: Player)
	local plate = plateOf[player]
	local profile = PlayerData.getProfile(player)
	if not plate or not profile then
		return
	end
	PlateDisplay.drawSlots(plate, profile.Slots, PlateMath.slotsFor(profile), {
		player = player,
		sell = function(slot, all)
			sell(player, slot, all)
		end,
	})
	Plates.refreshSign(player)
end

-- Sells one slot, or every slot with the same kind.
function sell(player: Player, slot: number, all: boolean)
	local profile = PlayerData.getProfile(player)
	local kind = profile and profile.Slots[slot]
	if not profile or not kind then
		return
	end
	local sold = 0
	for i = #profile.Slots, 1, -1 do
		if i == slot or (all and profile.Slots[i] == kind) then
			table.remove(profile.Slots, i)
			sold += 1
		end
	end
	local coins = sold * PancakePrices.sellPrice(kind)
	profile.Coins += coins
	PlayerData.sync(player)
	Plates.render(player)
	Notify:FireClient(
		player,
		("Sold %d x %s for $%s"):format(sold, PancakeKinds.name(kind), Format.short(coins)),
		"good"
	)
	Sfx:FireClient(player, "bank")
end

local function assignPlate(player: Player)
	for _, plate in ipairs(workspace.Plates:GetChildren()) do
		if plate:IsA("BasePart") and plate:GetAttribute("Owner") == 0 then
			plate:SetAttribute("Owner", player.UserId)
			plateOf[player] = plate
			PlateDisplay.setRimColor(plate, Color3.fromHSV((player.UserId % 360) / 360, 0.6, 1))
			Plates.render(player)
			return
		end
	end
	warn("[Plates] no free plate for", player.Name)
end

function Plates.init()
	PlayerJoin.onEach(function(player: Player)
		PlayerData.waitUntilLoaded(player)
		assignPlate(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		local plate = plateOf[player]
		plateOf[player] = nil
		if plate then
			PlateDisplay.reset(plate)
		end
	end)
end

return Plates
