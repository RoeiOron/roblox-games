--!strict
-- DailyGift: the daily gift wheel in the lobby. One spin per UTC day; the prize is stored as "pending"
-- and paid into the player's own station the next time they start it (Station calls consumePending
-- at boot), because the lobby must never write the station save (it has a session lock).
-- DataStore "AlienDaily_v1", key "Daily_<userId>" = { day = last claim (UTC day number), streak = n, pend = { cash = cents, ap = n }? }
-- In Studio (or when the DataStore is unavailable) a per-session table is used so the whole flow can be tested.

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local DailyGift = {}

local store: GlobalDataStore? = nil
if not RunService:IsStudio() then
	pcall(function()
		store = DataStoreService:GetDataStore("AlienDaily_v1")
	end)
end
local mem: { [number]: any } = {}
DailyGift._mem = mem -- Studio tests poke this

export type Prize = { label: string, kind: string, base: number, weight: number }
-- the wheel (clockwise from the top): 8 slices
DailyGift.PRIZES = {
	{ label = "AP", kind = "ap", base = 60, weight = 18 },
	{ label = "CASH", kind = "cash", base = 10000, weight = 16 },
	{ label = "AP", kind = "ap", base = 100, weight = 16 },
	{ label = "CASH", kind = "cash", base = 20000, weight = 14 },
	{ label = "AP", kind = "ap", base = 80, weight = 14 },
	{ label = "CASH", kind = "cash", base = 15000, weight = 12 },
	{ label = "AP", kind = "ap", base = 180, weight = 8 },
	{ label = "JACKPOT", kind = "ap", base = 400, weight = 2 },
} :: { Prize }

local function today(): number
	return math.floor(os.time() / 86400)
end
DailyGift.today = today

-- amount after the streak bonus (+25% per streak day, up to day 7 = x2.5)
function DailyGift.amount(p: Prize, streak: number): number
	local mult = 1 + 0.25 * (math.clamp(streak, 1, 7) - 1)
	if p.kind == "cash" then
		return math.floor(p.base * mult / 100 + 0.5) * 100
	end
	return math.floor(p.base * mult + 0.5)
end

function DailyGift.text(p: Prize, amount: number): string
	local t = if p.kind == "cash" then string.format("$%d", amount / 100) else string.format("+%d 👽", amount)
	if p.label == "JACKPOT" then
		return "🎉 JACKPOT " .. t
	end
	return t
end

-- runs fn(old record) -> new record (or nil = leave unchanged) atomically; returns false when the store failed
local function update(userId: number, fn: (any) -> any): boolean
	if store then
		local ok = pcall(function()
			(store :: GlobalDataStore):UpdateAsync("Daily_" .. userId, function(old)
				return fn(old)
			end)
		end)
		return ok
	end
	local new = fn(mem[userId])
	if new ~= nil then
		mem[userId] = new
	end
	return true
end

-- { ready = bool, streak = n } for the lobby sign (read only)
function DailyGift.status(userId: number): (boolean, number)
	local rec: any = nil
	if store then
		local ok, data = pcall(function()
			return (store :: GlobalDataStore):GetAsync("Daily_" .. userId)
		end)
		if not ok then
			return false, 0
		end
		rec = data
	else
		rec = mem[userId]
	end
	if type(rec) ~= "table" then
		return true, 0
	end
	local streak = tonumber(rec.streak) or 0
	if (tonumber(rec.day) or 0) < today() - 1 then
		streak = 0
	end
	return (tonumber(rec.day) or 0) < today(), streak
end

-- spin: returns nil when the store failed, { already = true } when today's gift is taken, else the prize
function DailyGift.claim(userId: number, rng: Random): any
	local result: any = nil
	local ok = update(userId, function(old)
		local rec = if type(old) == "table" then old else { day = 0, streak = 0 }
		local day = today()
		if (tonumber(rec.day) or 0) >= day then
			result = { already = true }
			return nil
		end
		local streak = if (tonumber(rec.day) or 0) == day - 1 then (tonumber(rec.streak) or 0) + 1 else 1
		local total = 0
		for _, p in DailyGift.PRIZES do
			total += p.weight
		end
		local roll = rng:NextNumber(0, total)
		local index = 1
		for i, p in DailyGift.PRIZES do
			roll -= p.weight
			if roll <= 0 then
				index = i
				break
			end
		end
		local prize = DailyGift.PRIZES[index]
		local amount = DailyGift.amount(prize, streak)
		local pend = if type(rec.pend) == "table" then rec.pend else {}
		if prize.kind == "cash" then
			pend.cash = (tonumber(pend.cash) or 0) + amount
		else
			pend.ap = (tonumber(pend.ap) or 0) + amount
		end
		rec.day, rec.streak, rec.pend = day, streak, pend
		result =
			{ index = index, text = DailyGift.text(prize, amount), kind = prize.kind, amount = amount, streak = streak }
		return rec
	end)
	if not ok then
		return nil
	end
	return result
end

-- the game server: take what is waiting ({ cash = cents, ap = n } or nil)
function DailyGift.consumePending(userId: number): { cash: number?, ap: number? }?
	local got: any = nil
	update(userId, function(old)
		if type(old) == "table" and type(old.pend) == "table" and (old.pend.cash or old.pend.ap) then
			got = old.pend
			old.pend = nil
			return old
		end
		return nil
	end)
	if got == nil and RunService:IsStudio() then
		-- Studio tests: workspace attributes StudioDailyAp / StudioDailyCash fake a waiting prize
		local ap, cash = workspace:GetAttribute("StudioDailyAp"), workspace:GetAttribute("StudioDailyCash")
		if ap or cash then
			workspace:SetAttribute("StudioDailyAp", nil)
			workspace:SetAttribute("StudioDailyCash", nil)
			got = { ap = tonumber(ap), cash = tonumber(cash) }
		end
	end
	return got
end

-- seconds until the next UTC midnight
function DailyGift.secondsLeft(): number
	return (today() + 1) * 86400 - os.time()
end

return DailyGift
