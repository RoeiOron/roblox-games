--!strict
-- MaskShop: how the Halloween masks are unlocked (called by Server.Looks when a locked event mask is tapped in the lab).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")

local Looks = require(ReplicatedStorage.Shared.Looks)
local LookService = require(script.Parent.Parent.Parent.crew.Looks)
local Masks = require(script.Parent.HalloweenMasks)
local Candy = require(script.Parent.Candy)

local Shop = {}
local pending: { [Player]: number } = {}

local function say(plr: Player, text: string)
	local r = ReplicatedStorage:FindFirstChild("Remotes") and ReplicatedStorage.Remotes:FindFirstChild("LookShop")
	if r then
		(r :: RemoteEvent):FireClient(plr, { msg = text })
	end
end

local function inGroup(plr: Player): boolean
	local ok, res = pcall(function()
		return plr:IsInGroup(Masks.GROUP_ID)
	end)
	return ok and res == true
end

function Shop.tap(plr: Player, idx: number)
	local m = Looks.Masks[idx]
	if not m or not m.gate or not LookService.isLoadedFor(plr) then
		return
	end
	if m.gate == "group" then
		if inGroup(plr) then
			LookService.grant(plr, "mask", idx, true)
		else
			say(plr, "Join the Oron Labs group on Roblox to claim the Pumpkin Head for FREE!")
		end
	elseif m.gate == "candy" then
		local cost = m.cost or 0
		if Candy.spend(plr, cost) then
			if not LookService.grant(plr, "mask", idx, true) then
				Candy.add(plr, cost) -- couldn't save: give the candy back
				say(plr, "Couldn't save that, try again.")
			end
		else
			say(
				plr,
				string.format(
					"You need %d candy (you have %d). Hand out treats to trick-or-treaters and clear cobwebs!",
					cost,
					Candy.get(plr)
				)
			)
		end
	else
		local id = (Masks.PRODUCTS :: any)[m.hall or ""] or 0
		if id ~= 0 then
			pending[plr] = idx
			MarketplaceService:PromptProductPurchase(plr, id)
		elseif RunService:IsStudio() then
			LookService.grant(plr, "mask", idx, true) -- testing in Studio before the product exists
		else
			say(plr, "Limited edition mask: coming very soon!")
		end
	end
end

local started = false
function Shop.init()
	if started then
		return
	end
	started = true
	for hall, id in Masks.PRODUCTS :: { [string]: number } do
		if id ~= 0 then
			LookService.onReceipt(id, function(info: any)
				local plr = Players:GetPlayerByUserId(info.PlayerId)
				if not plr or not LookService.isLoadedFor(plr) then
					return Enum.ProductPurchaseDecision.NotProcessedYet
				end
				local idx
				for i, m in Looks.Masks do
					if m.hall == hall then
						idx = i
					end
				end
				if not idx then
					return Enum.ProductPurchaseDecision.NotProcessedYet
				end
				return if LookService.grant(plr, "mask", idx, true)
					then Enum.ProductPurchaseDecision.PurchaseGranted
					else Enum.ProductPurchaseDecision.NotProcessedYet
			end)
		end
	end
	-- group members get the pumpkin the moment their look has loaded (no need to tap it)
	local pumpkin
	for i, m in Looks.Masks do
		if m.gate == "group" then
			pumpkin = i
		end
	end
	local function check(plr: Player)
		local t0 = os.clock()
		while plr.Parent and not LookService.isLoadedFor(plr) and os.clock() - t0 < 60 do
			task.wait(1)
		end
		if plr.Parent and pumpkin and inGroup(plr) then
			LookService.grant(plr, "mask", pumpkin, false)
		end
	end
	Players.PlayerAdded:Connect(function(p)
		task.spawn(check, p)
	end)
	for _, p in Players:GetPlayers() do
		task.spawn(check, p)
	end
end

return Shop
