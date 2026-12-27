--!strict
-- Candy: the Halloween currency. Trick-or-treaters pay in it, cleaning cobwebs earns a little; it buys event masks.
-- Per player, replicated as the player attribute "Candy"; saved in its own DataStore so removing the event leaves no trace
-- in the normal saves.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local Candy = {}
local store: DataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore("AlienHalloween_2026")
end)
local loaded: { [Player]: boolean } = {}
local dirty: { [Player]: boolean } = {}

function Candy.get(plr: Player): number
	return (plr:GetAttribute("Candy") :: number?) or 0
end
function Candy.add(plr: Player, n: number)
	if not loaded[plr] then
		return
	end
	plr:SetAttribute("Candy", math.max(0, Candy.get(plr) + n))
	dirty[plr] = true
end
function Candy.spend(plr: Player, n: number): boolean
	if Candy.get(plr) < n then
		return false
	end
	Candy.add(plr, -n)
	return true
end
-- Taser skins: the owned ids are a comma list in the player attribute "TaserSkins", the worn one is
-- "TaserSkin"
function Candy.hasSkin(plr: Player, id: string): boolean
	if id == "classic" then
		return true
	end
	for s in string.gmatch((plr:GetAttribute("TaserSkins") :: string?) or "", "[^,]+") do
		if s == id then
			return true
		end
	end
	return false
end
function Candy.grantSkin(plr: Player, id: string)
	if not loaded[plr] or Candy.hasSkin(plr, id) then
		return
	end
	local cur = (plr:GetAttribute("TaserSkins") :: string?) or ""
	plr:SetAttribute("TaserSkins", if cur == "" then id else cur .. "," .. id)
	dirty[plr] = true
end
function Candy.wearSkin(plr: Player, id: string)
	if loaded[plr] and Candy.hasSkin(plr, id) then
		plr:SetAttribute("TaserSkin", id)
		dirty[plr] = true
	end
end
local function save(plr: Player)
	if not store or not dirty[plr] then
		return
	end
	dirty[plr] = nil
	local n = Candy.get(plr)
	local skins = (plr:GetAttribute("TaserSkins") :: string?) or ""
	local skin = (plr:GetAttribute("TaserSkin") :: string?) or "classic"
	pcall(function()
		(store :: DataStore):UpdateAsync(tostring(plr.UserId), function(old)
			local t = if type(old) == "table" then old else {}
			t.candy = n
			t.skins = skins
			t.skin = skin
			return t
		end)
	end)
end
local function load(plr: Player)
	local n = 0
	local skins, skin = "", "classic"
	if store then
		local ok, data = pcall(function()
			return (store :: DataStore):GetAsync(tostring(plr.UserId))
		end)
		if ok and type(data) == "table" then
			n = math.max(0, math.floor(tonumber(data.candy) or 0))
			if type(data.skins) == "string" then
				skins = data.skins
			end
			if type(data.skin) == "string" then
				skin = data.skin
			end
		end
	end
	plr:SetAttribute("TaserSkins", skins)
	plr:SetAttribute("TaserSkin", skin)
	plr:SetAttribute("Candy", n)
	loaded[plr] = true
end
Players.PlayerAdded:Connect(function(p)
	task.spawn(load, p)
end)
for _, p in Players:GetPlayers() do
	task.spawn(load, p)
end
Players.PlayerRemoving:Connect(function(p)
	save(p)
	loaded[p], dirty[p] = nil, nil
end)
task.spawn(function()
	while true do
		task.wait(30)
		for _, p in Players:GetPlayers() do
			save(p)
		end
	end
end)
game:BindToClose(function()
	for _, p in Players:GetPlayers() do
		save(p)
	end
end)
return Candy
