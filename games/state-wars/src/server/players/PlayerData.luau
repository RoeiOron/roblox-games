--!strict
-- Saved profile: level progress, wins, coins, upgrades, chosen character.
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local Campaign = require(ReplicatedStorage.Shared.Campaign)

export type Profile = {
	Level: number,
	Wins: number,
	Coins: number,
	Char: string,
	Upgrades: { [string]: number },
	Shape: string,
	Color: string,
	Trail: string,
	Owned: { [string]: boolean },
	LastSeen: number,
	Gems: number,
	Tokens: number,
	Heroes: { [string]: { lvl: number, cards: number } }, -- every owned general / unit / base (name kept from the first roster)
	ColorChosen: boolean,
	FreePackAt: number,
	Unit: string, -- equipped unit (troop look + passive)
	Base: string, -- equipped base
	FreeAt: { [string]: number }, -- shop: next free claim time per free item
	OfferDay: number, -- daily offers: the day the bought-flags belong to
	OffersBought: { [string]: boolean },
	CoinBoost: boolean, -- bought a bundle: +50% coins from battles
	Bought: { [string]: boolean }, -- one-time bundles / mythics already bought
	Receipts: { string }, -- last processed Robux PurchaseIds (idempotent grants)
	FfaWins: number,
	TeamWins: number,
	Pic: string, -- profile picture id (Config.Pics), "" = Roblox avatar head
	Pics: { [string]: boolean }, -- animals bought
	Achs: { [string]: boolean }, -- achievements earned
	Captures: number,
	Sent: number,
	LossRow: number, -- losses in a row (any mode)
	RouteVer: number, -- campaign route the Level number belongs to (Campaign.RouteVersion)
	GemsDay: number, -- UTC day of GemsToday
	GemsToday: number, -- free gems earned that day (cap Config.FreeGemsPerDay)
	Tut: { [string]: boolean }, -- first-time guide steps done: match (won the guided first battle), mode (saw GAME MODE), squad (first base upgrade), up (first upgrade), shop (first free pack), ab (first hero power)
	LoginDay: number, -- daily reward: UTC day of the last visit
	Streak: number, -- days in a row
	DailyPending: number, -- Config.DailyRewards index waiting to be collected (0 = none)
	PlayDay: number, -- lucky wheel: UTC day of PlayToday
	PlayToday: number, -- seconds played that day
	FreeSpinDay: number, -- UTC day the free spin was used
	Spins: number, -- bought spins not used yet
}

local DataService = {}

local store: DataStore? = nil
local ok, err = pcall(function()
	store = DataStoreService:GetDataStore(Config.DataStoreName)
end)
if not ok then
	warn("[DataService] DataStore unavailable, session-only profiles:", err)
end

local profiles: { [Player]: Profile } = {}
local loadFailed: { [Player]: boolean } = {}

local function defaultProfile(): Profile
	return {
		Level = 1,
		Wins = 0,
		Coins = 0,
		Char = "",
		Gems = 0,
		Tokens = 0,
		Heroes = {},
		ColorChosen = true,
		FreePackAt = 0,
		Tut = {},
		LoginDay = 0,
		Streak = 0,
		DailyPending = 0,
		PlayDay = 0,
		PlayToday = 0,
		FreeSpinDay = 0,
		Spins = 0, -- ColorChosen: new players skip the colour picker
		Unit = Config.DefaultUnit,
		Base = Config.DefaultBase,
		FreeAt = {},
		OfferDay = 0,
		OffersBought = {},
		CoinBoost = false,
		Bought = {},
		Receipts = {},
		FfaWins = 0,
		TeamWins = 0,
		Pic = "",
		Pics = {},
		Achs = {},
		Captures = 0,
		Sent = 0,
		LossRow = 0,
		RouteVer = Campaign.RouteVersion,
		GemsDay = 0,
		GemsToday = 0,
		Upgrades = { StartUnits = 0, Production = 0, Capacity = 0 },
		Shape = "Circle",
		Trail = "Dots",
		Color = "Blue",
		Owned = { Circle = true, Dots = true, Blue = true, Red = true },
		LastSeen = 0,
	}
end

function DataService.load(player: Player): Profile
	local data, loaded = nil, store == nil
	if store then
		for attempt = 1, 2 do
			local ok2, res = pcall(function()
				return (store :: DataStore):GetAsync("u_" .. player.UserId)
			end)
			if ok2 then
				data = res
				loaded = true
				break
			end
			warn("[DataService] GetAsync failed:", res)
			task.wait(attempt)
		end
	end
	local p = defaultProfile()
	if type(data) == "table" then
		for k, v in data do
			if
				(
					k == "Upgrades"
					or k == "Owned"
					or k == "Heroes"
					or k == "FreeAt"
					or k == "OffersBought"
					or k == "Bought"
					or k == "Tut"
				) and type(v) == "table"
			then
				for uk, uv in v do
					(p :: any)[k][uk] = uv
				end
			else
				(p :: any)[k] = v
			end
		end
	end
	-- Re-cut: 26 levels per lap became 32; keep each player on the region they were about to play
	if type(data) == "table" and (tonumber(data.RouteVer) or 1) < Campaign.RouteVersion then
		p.Level = Campaign.migrateLevel(tonumber(p.Level) or 1)
	end
	p.RouteVer = Campaign.RouteVersion
	-- Tutorial: players from before it skip the steps they have already done
	if type(data) == "table" and data.Tut == nil then
		if (tonumber(p.Level) or 1) > 1 or (tonumber(p.Wins) or 0) > 0 then
			p.Tut.match, p.Tut.mode, p.Tut.squad = true, true, true
		end
		for _, lv in p.Upgrades do
			if lv > 0 then
				p.Tut.up = true
			end
		end
		if (tonumber(p.FreePackAt) or 0) > 0 then
			p.Tut.shop = true
		end
		if p.Char ~= "" and (tonumber(p.Level) or 1) > Config.FirstHeroLevel then
			p.Tut.ab = true
		end
	end
	-- Base shapes and unit styles were removed from SKINS; refund what was bought, back to the defaults
	if not (p :: any).SkinRefund then
		local back = 0
		for _, list in { Config.Shapes, Config.Trails } do
			for _, it in list do
				if it.price > 0 and p.Owned[it.id] then
					back += it.price
					p.Owned[it.id] = nil
				end
			end
		end
		p.Coins += back
		p.Shape, p.Trail = "Circle", "Dots"
		(p :: any).SkinRefund = true
	end
	-- Old hero ids become the new generals (levels and cards kept)
	for old, newId in Config.HeroRename do
		local h = p.Heroes[old]
		if h then
			p.Heroes[old] = nil
			if not p.Heroes[newId] then
				p.Heroes[newId] = h
			end
		end
	end
	if Config.HeroRename[p.Char] then
		p.Char = Config.HeroRename[p.Char]
	end
	for id in p.Heroes do
		if not Config.Item(id) then
			p.Heroes[id] = nil
		end
	end
	-- the starter unit and base are always owned
	for _, id in { Config.DefaultUnit, Config.DefaultBase } do
		if not p.Heroes[id] then
			p.Heroes[id] = { lvl = 1, cards = 0 }
		end
	end
	if not Config.Character(p.Char) or not p.Heroes[p.Char] then
		p.Char = ""
	end -- old "General" saves
	if not (Config.Item(p.Unit) and p.Heroes[p.Unit]) then
		p.Unit = Config.DefaultUnit
	end
	if not (Config.Item(p.Base) and p.Heroes[p.Base]) then
		p.Base = Config.DefaultBase
	end
	if not loaded then
		loadFailed[player] = true
		warn("[DataService] Running session-only profile for", player.Name)
	end
	profiles[player] = p
	return p
end

-- another player's saved stats (friends list). ok = false: no request budget or an error, try later; data nil = never played
function DataService.peek(userId: number): (boolean, any)
	if not store then
		return true, nil
	end
	if DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.GetAsync) < 8 then
		return false, nil
	end
	local ok2, res = pcall(function()
		return (store :: DataStore):GetAsync("u_" .. userId)
	end)
	if not ok2 then
		return false, nil
	end
	if type(res) ~= "table" then
		return true, nil
	end
	local lv = tonumber(res.Level) or 1
	if (tonumber(res.RouteVer) or 1) < Campaign.RouteVersion then
		lv = Campaign.migrateLevel(lv)
	end -- not joined since the re-cut
	return true, { lv = lv, ffa = res.FfaWins or 0, team = res.TeamWins or 0, pic = res.Pic or "" }
end

function DataService.get(player: Player): Profile?
	return profiles[player]
end

function DataService.save(player: Player)
	local p = profiles[player]
	if not p then
		return
	end
	p.LastSeen = os.time()
	if not store or loadFailed[player] then
		return
	end
	for attempt = 1, 3 do
		local ok2, e = pcall(function()
			(store :: DataStore):SetAsync("u_" .. player.UserId, p)
		end)
		if ok2 then
			return
		end
		warn("[DataService] SetAsync failed:", e)
		task.wait(attempt * 2)
	end
end

function DataService.release(player: Player)
	DataService.save(player)
	profiles[player] = nil
	loadFailed[player] = nil
end

function DataService.all(): { Player }
	local list = {}
	for p in profiles do
		list[#list + 1] = p
	end
	return list
end

return DataService
