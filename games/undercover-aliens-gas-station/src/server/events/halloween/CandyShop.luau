--!strict
-- CandyShop (server): the Halloween shop panel (client: client/events/halloween/CandyShop).
--   * Prank Taser skins, bought with candy and saved (Candy.grantSkin / wearSkin)
--   * the Freeze Ray (400 R$ Developer Product, Server.FreezeRay)
-- Remote: ReplicatedStorage.Halloween.CandyShop  { op = "skin" | "wear" | "freeze", id = string }. Replies { msg = string }.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Candy = require(script.Parent.Candy)
local TaserModel = require(script.Parent.Parent.Parent.gadgets.TaserModel) :: any
local FreezeRay = require(script.Parent.Parent.Parent.gadgets.FreezeRay) :: any
local C = require(ReplicatedStorage.Shared.halloween.HalloweenConfig) :: any

local remote = Instance.new("RemoteEvent")
remote.Name = "CandyShop"
remote.Parent = ReplicatedStorage.Halloween

local function say(plr: Player, text: string)
	remote:FireClient(plr, { msg = text })
end

local function repaint(plr: Player)
	local skin = plr:GetAttribute("TaserSkin") :: string?
	for _, c in { plr:FindFirstChildOfClass("Backpack"), plr.Character } do
		if c then
			for _, t in c:GetChildren() do
				if t:IsA("Tool") and (t.Name == "Taser" or t.Name == "Prank Taser") then
					TaserModel.paint(t, skin)
				end
			end
		end
	end
end

local function watch(plr: Player)
	plr:GetAttributeChangedSignal("TaserSkin"):Connect(function()
		repaint(plr)
	end)
end
Players.PlayerAdded:Connect(watch)
for _, p in Players:GetPlayers() do
	watch(p)
end

remote.OnServerEvent:Connect(function(plr: Player, req: any)
	if type(req) ~= "table" or type(req.op) ~= "string" then
		return
	end
	if req.op == "skin" or req.op == "wear" then
		local id = req.id
		local skin = if type(id) == "string" then TaserModel.SKINS[id] else nil
		if not skin then
			return
		end
		if Candy.hasSkin(plr, id) then
			Candy.wearSkin(plr, id)
			say(plr, "Equipped: " .. skin.name .. " Taser")
		elseif req.op == "skin" then
			if not C.on() then
				say(plr, "The Halloween event is over.")
			elseif Candy.spend(plr, skin.cost) then
				Candy.grantSkin(plr, id)
				Candy.wearSkin(plr, id)
				say(plr, "Bought the " .. skin.name .. " Taser skin!")
			else
				say(plr, string.format("You need %d candy (you have %d).", skin.cost, Candy.get(plr)))
			end
		end
	elseif req.op == "freeze" then
		if not C.on() and not FreezeRay.owns(plr) then
			say(plr, "The Freeze Ray was a limited edition and is gone.")
			return
		end
		local err = FreezeRay.buy(plr)
		if err then
			say(plr, err)
		end
	end
end)

return nil
