--!strict
-- Free rewards and retention. The server decides everything; the client only asks to claim.
--   Gifts     Config.PlaytimeGifts: session timer (server os.clock), claimed set lives only for the session.
--             ClaimGift(index). Replicated session state: giftsStart (unix), giftsClaimed ({["1"] = true}).
--   Daily     Config.Daily: 7-day streak on UTC days (Config.Rewards.DailyDaySeconds). A missed day restarts at day 1;
--             after day 7 the cycle starts again. Day 7 = DailyFizzFox once (PetService.GivePet), then its Fallback.
--             ClaimDaily. Replicated: dailyDay (today, UTC day number) and dailyNext (unix time the next day starts).
--   Codes     Config.Codes, RedeemCode(code): case-insensitive, once per player (profile.codes), optional `Expires` (unix).
--   Group     player:IsInGroup(Config.GroupId) on join and every Config.Group.RecheckSeconds -> session `inGroup`.
--             GroupId 0 = feature off: inGroup stays false and nothing is shown.
--   Offline   on join: Formulas.OfflineFizz for the time away -> session `offlineWelcome` ({amount, seconds, id}).
--   Grant     ONE function for every reward kind (Fizz / Wins / Boost / Pet), amounts from Formulas.RewardAmount.
-- Every timer goes through Formulas.Seconds (Config.Debug.FastTimers).
--
-- API
--   RewardsService.Grant(player, reward, source) -> (ok, text?)   source = "Gift" | "Daily" | "Code" | "Offline" (analytics)
--   RewardsService.ApplyOffline(player, secondsAway) -> number?    grants + shows the welcome popup; nil = nothing to give
--   RewardsService.TodayFor(player) -> number                      the Daily day number for this player (admin offset included)
--   RewardsService.RegisterKind(kind, fn)                          more reward kinds (events): fn(player, reward, source) -> (ok, text?)
-- A code with `Event = "<name>"` (Shared.Events) only works while that event is on.
-- Admin: /dailyskip (pretend a Daily day passed) · /rewardsreset (test helper: clears Daily progress, codes, boosts, the Daily pet, gift timers)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config: any = require(ReplicatedStorage.Shared.settings)
local Events = require(ReplicatedStorage.Shared.settings.features.Events)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Formulas: any = require(ReplicatedStorage.Shared.logic.Formulas)
local DataService = require(script.Parent.Parent.data.DataService)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local StateService = require(script.Parent.Parent.data.StateService)
local ShakeService = require(script.Parent.Parent.shaking.ShakeService)
local PetService = require(script.Parent.Parent.pets.PetService)
local TelemetryService = require(script.Parent.Parent.analytics.TelemetryService)

local RewardsService = { Priority = 12 }

local R = Config.Rewards
local T = Config.Toasts

local extraKinds: { [string]: (Player, any, string) -> (boolean, string?) } = {}

function RewardsService.RegisterKind(kind: string, fn: (Player, any, string) -> (boolean, string?))
	extraKinds[kind] = fn
end

type Runtime = {
	loadedAt: number, -- os.clock() when the data loaded (gift timers)
	claimed: { [number]: boolean }, -- gifts claimed this session
	dayOffset: number, -- /dailyskip
}

local runtime: { [Player]: Runtime } = {}

-- Helpers
local function fill(template: string, values: { [string]: string }): string
	return (string.gsub(template, "{(%w+)}", function(key)
		return values[key]
	end))
end

local function notify(player: Player, text: string, kind: string)
	RemoteService.Fire("Notify", player, text, kind)
end

-- pcall with Config.Rewards.Retries tries; the delay starts at RetryBaseDelay and doubles.
local function withRetries(label: string, fn: () -> any): (boolean, any)
	local delay = R.RetryBaseDelay
	local lastError: any = nil
	for attempt = 1, R.Retries do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastError = result
		if attempt < R.Retries then
			task.wait(delay)
			delay *= 2
		end
	end
	warn(`[RewardsService] {label} failed: {lastError}`)
	return false, lastError
end

local function validNumber(n: any): boolean
	return type(n) == "number" and n == n and n >= 0 and n < math.huge
end

-- Grant (one function for every reward kind)
function RewardsService.Grant(player: Player, reward: any, source: string): (boolean, string?)
	local profile = DataService.Get(player)
	if not profile or type(reward) ~= "table" then
		return false, nil
	end
	local kind = reward.Kind

	if kind == "Fizz" or kind == "Wins" then
		if kind == "Fizz" and profile.fizz >= Formulas.FizzCap(profile.rebirths) then
			return false, T.RewardBarFull -- a full bar would take +0: refuse, so no gift / Daily day / code is used up for nothing
		end
		local context = ShakeService.BuildContext(player, profile)
		local amount = Formulas.RewardAmount(reward, context, profile.fizz)
		if not validNumber(amount) then
			warn(`[RewardsService] Invalid {kind} reward amount ({amount}) for {player.Name}`)
			return false, nil
		end
		local balance = 0
		DataService.Update(player, function(p)
			if kind == "Fizz" then
				local before = p.fizz
				p.fizz = Formulas.ClampFizz(p.fizz, amount, p.rebirths) -- clamped to the Fizz cap
				amount = p.fizz - before -- the toast shows what was really added
				p.totalFizzEarned += amount
				balance = p.fizz
			else
				p.wins += amount
				p.totalWinsEarned += amount
				balance = p.wins
			end
		end)
		TelemetryService.LogEconomy(player, "Source", kind, amount, balance, source)
		return true, fill(if kind == "Fizz" then T.FizzGranted else T.WinsGranted, { amount = Format.Number(amount) })
	elseif kind == "Boost" then
		local key, seconds = reward.Boost, reward.Seconds
		if type(key) ~= "string" or R.BoostNames[key] == nil or not validNumber(seconds) or seconds <= 0 then
			return false, nil
		end
		local now = os.time()
		local left = 0
		DataService.Update(player, function(p)
			p.boosts[key] = math.max(now, tonumber(p.boosts[key]) or 0) + seconds -- stacks by extending
			left = p.boosts[key] - now
			return "boosts"
		end)
		return true, fill(T.BoostGranted, { name = R.BoostNames[key], time = Format.Time(left) })
	elseif kind == "Pet" then
		local petId = reward.Pet
		if type(petId) ~= "string" or Config.Pets[petId] == nil then
			return false, nil
		end
		local given = PetService.GivePet(player, petId)
		if not given then
			return false, T.PetsFull -- inventory full
		end
		DataService.Update(player, function(p)
			p.specialPets[petId] = (tonumber(p.specialPets[petId]) or 0) + 1
			return "specialPets"
		end)
		return true, fill(T.PetGranted, { name = Config.Pets[petId].Name })
	elseif kind == "Egg" then -- a free egg hatch, e.g. the Haunted Egg as Daily day 2 (only while its event is on)
		local egg = Formulas.GetEgg(reward.Egg)
		if not egg or (egg.Event and not Events.IsActive(egg.Event)) then
			return false, nil
		end
		local petId = PetService.GiveEggPet(player, reward.Egg)
		if not petId then
			return false, T.PetsFull
		end
		return true, fill(T.PetGranted, { name = Config.Pets[petId].Name })
	end

	local extra = extraKinds[kind]
	if extra then
		return extra(player, reward, source)
	end
	warn(`[RewardsService] Unknown reward kind "{kind}"`)
	return false, nil
end

-- Gifts
local function publishClaimed(player: Player)
	local state = runtime[player]
	if not state then
		return
	end
	local wire = {}
	for index in pairs(state.claimed) do
		wire[tostring(index)] = true -- string keys: sparse numeric tables do not survive remotes
	end
	StateService.SetSession(player, "giftsClaimed", wire)
end

local function claimGift(player: Player, index: number)
	local state = runtime[player]
	local gift = Config.PlaytimeGifts[index]
	if not state or not gift then
		return
	end
	if state.claimed[index] then
		notify(player, T.GiftClaimed, "Error")
		return
	end
	local need = Formulas.Seconds(gift.Minutes * 60) - R.GiftToleranceSeconds
	if os.clock() - state.loadedAt < need then
		notify(player, T.GiftNotReady, "Error")
		return
	end
	state.claimed[index] = true -- marked first: nothing below can be claimed twice
	local ok, text = RewardsService.Grant(player, gift.Reward, "Gift")
	if not ok then
		state.claimed[index] = nil
		notify(player, text or T.RewardFailed, "Error")
		return
	end
	publishClaimed(player)
	if text then
		notify(player, text, "Good")
	end
	TelemetryService.Count(player, "GiftClaimed", index, TelemetryService.Fields(player, "Gift" .. index))
	TelemetryService.Milestone(player, "FirstGiftClaim")
end

-- Daily
local function dayLength(): number
	return Formulas.Seconds(R.DailyDaySeconds)
end

local function realDay(): number
	return math.floor(os.time() / dayLength())
end

function RewardsService.TodayFor(player: Player): number
	local state = runtime[player]
	return realDay() + (if state then state.dayOffset else 0)
end

local function publishDay(player: Player)
	if not runtime[player] then
		return
	end
	local today = RewardsService.TodayFor(player)
	local nextAt = (realDay() + 1) * dayLength()
	if StateService.GetSession(player, "dailyDay") ~= today then
		StateService.SetSession(player, "dailyDay", today)
	end
	if StateService.GetSession(player, "dailyNext") ~= nextAt then
		StateService.SetSession(player, "dailyNext", nextAt)
	end
end

-- ready, today, streak the claim would make (a missed day restarts at 1)
local function dailyStatus(player: Player, profile: any): (boolean, number, number)
	local today = RewardsService.TodayFor(player)
	local last = tonumber(profile.daily.lastClaimDay) or 0
	local streak = tonumber(profile.daily.streak) or 0
	if last >= today then
		return false, today, streak
	end
	return true, today, if last > 0 and last == today - 1 then streak + 1 else 1
end

local function claimDaily(player: Player)
	local profile = DataService.Get(player)
	if not profile or not runtime[player] then
		return
	end
	local ready, today, newStreak = dailyStatus(player, profile)
	if not ready then
		notify(player, T.DailyNotReady, "Error")
		return
	end
	local calendarDay = (newStreak - 1) % #Config.Daily + 1
	local reward = Config.Daily[calendarDay]
	if reward.Kind == "Pet" and (tonumber(profile.specialPets[reward.Pet]) or 0) > 0 and reward.Fallback then
		reward = reward.Fallback -- the pet was already given once: a big pack instead
	end
	if reward.Kind == "Egg" and reward.Fallback then
		local egg = Formulas.GetEgg(reward.Egg)
		if not egg or (egg.Event and not Events.IsActive(egg.Event)) then
			reward = reward.Fallback -- the egg's event is off: the plain reward instead
		end
	end
	-- The claim is recorded FIRST (like codes and gifts), so two ClaimDaily calls can never both pay
	local oldStreak, oldDay = profile.daily.streak, profile.daily.lastClaimDay
	DataService.Update(player, function(p)
		p.daily.streak = newStreak
		p.daily.lastClaimDay = today
		return "daily"
	end)
	local ok, text = RewardsService.Grant(player, reward, "Daily")
	if not ok then
		DataService.Update(player, function(p)
			p.daily.streak = oldStreak
			p.daily.lastClaimDay = oldDay
			return "daily"
		end)
		notify(
			player,
			if reward.Kind == "Pet" or reward.Kind == "Egg" then T.DailyPetsFull else (text or T.RewardFailed),
			"Error"
		)
		return -- nothing was given and nothing was claimed
	end
	notify(player, fill(T.DailyClaimed, { day = tostring(calendarDay), reward = text or "" }), "Good")
	TelemetryService.Count(
		player,
		"DailyClaimed",
		newStreak,
		TelemetryService.Fields(player, if newStreak >= 7 then "D7+" else "D" .. newStreak)
	)
	TelemetryService.Milestone(player, "FirstDailyClaim")
	if newStreak >= 7 then
		TelemetryService.Milestone(player, "DailyDay7")
	end
	task.spawn(DataService.SaveNow, player)
end

-- Codes
local function redeem(player: Player, code: any)
	if not RemoteService.Is.String(code, Config.Hud.CodeMaxLength) then
		return
	end
	local key = string.upper(code :: string)
	local entry = if string.match(key, "^%w+$") then Config.Codes[key] else nil
	if not entry then
		notify(player, T.CodeInvalid, "Error")
		return
	end
	if (entry.Expires and os.time() > entry.Expires) or (entry.Event and not Events.IsActive(entry.Event)) then
		notify(player, T.CodeExpired, "Error")
		return
	end
	local profile = DataService.Get(player)
	if not profile then
		return
	end
	if profile.codes[key] then
		notify(player, T.CodeUsed, "Error")
		return
	end
	DataService.Update(player, function(p)
		p.codes[key] = true -- marked first: a second RedeemCode can never double-grant
		return "codes"
	end)
	local ok, text = RewardsService.Grant(player, entry.Reward, "Code")
	if not ok then
		DataService.Update(player, function(p)
			p.codes[key] = nil
			return "codes"
		end)
		notify(player, text or T.RewardFailed, "Error")
		return
	end
	notify(player, fill(T.CodeOk, { reward = text or "" }), "Good")
	TelemetryService.Milestone(player, "FirstCodeRedeemed")
	task.spawn(DataService.SaveNow, player)
end

-- Group bonus (GroupId 0 = off)
local function groupEnabled(): boolean
	return type(Config.GroupId) == "number" and Config.GroupId > 0
end

local function checkGroup(player: Player): boolean
	if not groupEnabled() then
		StateService.SetSession(player, "inGroup", false)
		return false
	end
	local ok, inGroup = withRetries(`IsInGroup {player.Name}`, function()
		return player:IsInGroup(Config.GroupId)
	end)
	if player.Parent ~= Players then
		return false
	end
	if ok then
		StateService.SetSession(player, "inGroup", inGroup == true)
		return inGroup == true
	end
	return StateService.GetSession(player, "inGroup") == true -- lookup failed: keep what we knew
end

local function groupLoop(player: Player)
	local waitSeconds = Formulas.Seconds(R.GroupToastDelaySeconds)
	while player.Parent == Players and runtime[player] do
		task.wait(waitSeconds)
		if player.Parent ~= Players then
			return
		end
		if not checkGroup(player) then
			notify(player, T.JoinGroup, "Default")
		end
		waitSeconds = Formulas.Seconds(Config.Group.RecheckSeconds)
	end
end

-- Offline earnings
function RewardsService.ApplyOffline(player: Player, secondsAway: number): number?
	local profile = DataService.Get(player)
	if not profile or not validNumber(secondsAway) then
		return nil
	end
	if secondsAway < Formulas.Seconds(Config.Offline.MinSecondsAway) then
		return nil
	end
	local amount = Formulas.OfflineFizz(ShakeService.BuildContext(player, profile), secondsAway)
	if not validNumber(amount) or amount <= 0 then
		return nil
	end
	local balance = 0
	DataService.Update(player, function(p)
		local before = p.fizz
		p.fizz = Formulas.ClampFizz(p.fizz, amount, p.rebirths) -- clamped to the Fizz cap
		amount = p.fizz - before -- the welcome popup shows what was really added
		p.totalFizzEarned += amount
		balance = p.fizz
	end)
	if amount <= 0 then
		return nil -- the bar was already full: no popup
	end
	TelemetryService.LogEconomy(player, "Source", "Fizz", amount, balance, "Offline")
	StateService.SetSession(player, "offlineWelcome", { amount = amount, seconds = secondsAway, id = os.time() })
	TelemetryService.OfferShown(player, "OfflineClaim10x") -- analytics: the welcome-back popup with CLAIM 10X
	return amount
end

-- Lifecycle
local function onLoaded(player: Player, profile: any)
	if runtime[player] then
		return
	end
	runtime[player] = { loadedAt = os.clock(), claimed = {}, dayOffset = 0 }
	StateService.SetSession(player, "giftsStart", os.time())
	publishClaimed(player)
	publishDay(player)

	local lastOnline = tonumber(profile.lastOnline) or 0 -- read before the first autosave overwrites it
	task.spawn(function()
		checkGroup(player) -- first: the Fizz multiplier (and so the offline amount) includes the group bonus
		if player.Parent ~= Players or not runtime[player] then
			return
		end
		if lastOnline > 0 then
			RewardsService.ApplyOffline(player, os.time() - lastOnline)
		end
		if groupEnabled() then
			groupLoop(player)
		end
	end)
end

local function registerAdmin()
	local AdminService: any = require(script.Parent.Parent.admin.AdminService)
	AdminService.RegisterCommand("dailyskip", function(player: Player)
		local state = runtime[player]
		if not state then
			return "Not ready yet"
		end
		state.dayOffset += R.AdminDays
		publishDay(player)
		return `Pretending {R.AdminDays} day passed (Daily day {RewardsService.TodayFor(player)}, this session only)`
	end)
	-- Undo for testing: Daily progress, used codes, boosts and the Daily pet (with its flag) are cleared; the gift timers restart.
	AdminService.RegisterCommand("rewardsreset", function(player: Player)
		local state = runtime[player]
		if not state then
			return "Not ready yet"
		end
		table.clear(state.claimed)
		state.dayOffset = 0
		state.loadedAt = os.clock()
		StateService.SetSession(player, "giftsStart", os.time())
		publishClaimed(player)
		publishDay(player)
		local dailyPet = Config.Daily[#Config.Daily].Pet
		DataService.Update(player, function(p)
			p.daily = { streak = 0, lastClaimDay = 0 }
			p.codes = {}
			p.boosts = { fizz2x = 0, wins2x = 0 }
			if dailyPet then
				p.specialPets[dailyPet] = nil
				for uid, pet in pairs(p.pets) do
					if pet.id == dailyPet then
						p.pets[uid] = nil
						local at = table.find(p.equippedPets, uid)
						if at then
							table.remove(p.equippedPets, at)
						end
					end
				end
			end
			return "daily", "codes", "boosts", "specialPets", "pets", "equippedPets"
		end)
		return "Rewards reset: Daily progress, codes, boosts, Daily pet, gift timers"
	end)
end

function RewardsService:Init() end

function RewardsService:Start()
	DataService.OnLoaded(onLoaded)
	Players.PlayerRemoving:Connect(function(player)
		runtime[player] = nil
	end)

	RemoteService.Connect("ClaimGift", function(player, index: any)
		if RemoteService.Is.Integer(index, 1, #Config.PlaytimeGifts) then
			claimGift(player, index)
		end
	end)
	RemoteService.Connect("ClaimDaily", claimDaily)
	RemoteService.Connect("RedeemCode", redeem)

	-- a new Daily day can start while someone is playing
	task.spawn(function()
		while true do
			task.wait(R.DailyCheckSeconds)
			for player in pairs(runtime) do
				publishDay(player)
			end
		end
	end)

	local ok, err = pcall(registerAdmin)
	if not ok then
		warn(`[RewardsService] Admin commands not registered: {err}`)
	end
end

return RewardsService
