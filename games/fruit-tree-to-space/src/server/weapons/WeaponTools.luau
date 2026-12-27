--!strict
-- Owning, buying and holding a weapon.

local ServerStorage = game:GetService("ServerStorage")
local DataService = require(script.Parent.Parent.data.DataService)
local MonetizationService = require(script.Parent.Parent.shop.MonetizationService)

local WeaponState = require(script.Parent.WeaponState)

local WeaponTools = {}

-- owning
function WeaponTools.Owns(player: Player, key: string): boolean
	local w = WeaponState.W[key]
	if type(w) ~= "table" then
		return false
	end
	if w.Free then
		return true
	end
	if w.Pass then
		return player:GetAttribute("Pass_" .. w.Pass) == true
	end
	return DataService.ListHas(player, "Weapons", key)
end

-- the attribute the window reads: "Bat,Slingshot,..."
local function refreshOwned(player: Player)
	local list = {}
	for _, k in WeaponState.W.Order do
		if WeaponTools.Owns(player, k) then
			table.insert(list, k)
		end
	end
	player:SetAttribute("WeaponsOwned", table.concat(list, ","))
end

local GRIPS = {
	Axe = CFrame.new(0, 0, -1.2) * CFrame.Angles(math.rad(90), 0, 0),
	Slingshot = CFrame.new(0, -0.45, 0),
	Bomb = CFrame.new(0, -0.2, 0),
	Blaster = CFrame.new(0, -0.55, 0.35),
	Rocket = CFrame.new(0, -0.45, 0.6),
}
local function makeTool(key: string): Tool?
	local w = WeaponState.W[key]
	local src = w
		and w.Model
		and ServerStorage:FindFirstChild("RagdollWeapons")
		and ServerStorage.RagdollWeapons:FindFirstChild(w.Model)
	local mesh = src and (src:IsA("BasePart") and src or src:FindFirstChildWhichIsA("BasePart", true))
	if not mesh then
		return nil
	end
	local tool = Instance.new("Tool")
	tool.Name = key
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.ToolTip = w.Icon .. " " .. w.Display
	tool:SetAttribute("Weapon", key)
	local h = mesh:Clone()
	h.Name = "Handle"
	h.Anchored = false
	h.CanCollide = false
	h.CanTouch = false
	h.CanQuery = false
	h.Massless = true
	h.Parent = tool
	tool.Grip = GRIPS[key] or CFrame.new()
	return tool
end

function WeaponTools.give(player: Player)
	local bp = player:FindFirstChildOfClass("Backpack")
	local char = player.Character
	if not bp then
		return
	end
	for _, k in WeaponState.W.Order do
		if
			k ~= "Bat"
			and WeaponTools.Owns(player, k)
			and not bp:FindFirstChild(k)
			and not (char and char:FindFirstChild(k))
		then
			local t = makeTool(k)
			if t then
				t.Parent = bp
			end
		end
	end
	if not WeaponTools.Owns(player, DataService.Get(player, "Weapon")) then
		DataService.Set(player, "Weapon", "Bat")
	end
	refreshOwned(player)
end

function WeaponTools.select(player: Player, key: string)
	if WeaponTools.Owns(player, key) then
		DataService.Set(player, "Weapon", key)
		WeaponTools.give(player)
		WeaponState.remote:FireClient(player, "Selected", key)
	end
end

function WeaponTools.buy(player: Player, key: string)
	local w = WeaponState.W[key]
	if type(w) ~= "table" or not DataService.IsLoaded(player) then
		return
	end
	if WeaponTools.Owns(player, key) then
		WeaponTools.select(player, key)
		return
	end
	if w.Pass then
		MonetizationService.PromptNamedPass(player, w.Pass) -- (Roblox confirms; OnPassGranted gives it)
		return
	end
	local price = w.Coins or 0
	if DataService.Get(player, "Coins") < price then
		WeaponState.remote:FireClient(player, "Broke", key, price)
		return
	end
	DataService.Add(player, "Coins", -price)
	DataService.ListAdd(player, "Weapons", key)
	WeaponState.logEvent(player, "Weapon_Buy_" .. key)
	WeaponTools.select(player, key)
	WeaponState.remote:FireClient(player, "Bought", key)
end

return WeaponTools
