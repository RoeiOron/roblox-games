--!strict
-- CrewProgress: every player's OWN progress, wherever they play (their station or someone else's crew).
--   * the money a player personally brings in (their sales at the register, the cars they fuel, tidy bonuses)
--     adds up in their own save (DataStore Config.CrewStore, key = userId) — helpers in a Quick Match crew
--     earn their own progress too, not only the station owner
--   * a crew rank from that total (Config.CrewRanks), shown over their head; ranking up is announced
--   * the lobby's top money-makers board ranks these personal totals (OrderedDataStore Config.TopEarnersStore)
--   * levels (Config.CrewLevelXp): XP = personal dollars; every Config.CrewLevelReward levels = one free disguise
--     unlock (Looks.grantCredit); "Lv N · Rank" over the head
--   * helpers' bank: Config.CrewHelperShare of what a player earns in SOMEONE ELSE's station is banked and paid
--     into their own station's cash the next time they host (Station sets the payer via setOwner)
-- Without DataStores (Studio) it runs for the session only.

local DataStoreService = game:GetService("DataStoreService")
local LookService = require(script.Parent.Looks)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local CrewProgress = {}

local cfg: any
local notify: (Player?, string, string?) -> ()
local store: DataStore? = nil
local top: OrderedDataStore? = nil
local earned: { [Player]: number } = {} -- cents, lifetime
local loaded: { [Player]: boolean } = {}
local lastTop: { [Player]: number } = {}

local bank: { [Player]: number } = {} -- cents waiting for this player's own station
local paidLevel: { [Player]: number } = {} -- highest level whose disguise reward was given
local introSeen: { [Player]: boolean } = {} -- watched the story intro (Client.Intro) once
local ownerUserId: number? = nil
local payToStation: ((Player, number) -> boolean)? = nil

local function rankOf(cents: number): (number, string)
	local dollars = cents / 100
	local idx, name = 1, cfg.CrewRanks[1].name
	for i, r in cfg.CrewRanks do
		if dollars >= r.from then
			idx, name = i, r.name
		end
	end
	return idx, name
end

-- level from lifetime cents: level n needs CrewLevelXp * n * (n-1) dollars
local function levelOf(cents: number): number
	local dollars = cents / 100
	local k = cfg.CrewLevelXp or 25
	local n = math.floor((1 + math.sqrt(1 + 4 * dollars / k)) / 2)
	return math.clamp(n, 1, cfg.CrewLevelMax or 60)
end

local function levelStart(n: number): number -- dollars
	return (cfg.CrewLevelXp or 25) * n * (n - 1)
end

local function showRank(plr: Player)
	local cents = earned[plr] or 0
	local _, name = rankOf(cents)
	local lvl = levelOf(cents)
	plr:SetAttribute("CrewRank", name)
	plr:SetAttribute("CrewLevel", lvl)
	plr:SetAttribute("CrewXp", math.floor(cents / 100))
	plr:SetAttribute("CrewXpFrom", levelStart(lvl))
	plr:SetAttribute("CrewXpTo", levelStart(lvl + 1))
	plr:SetAttribute("CrewBank", bank[plr] or 0)
	local char = plr.Character
	local head = char and char:FindFirstChild("Head")
	if not head then
		return
	end
	local bb = head:FindFirstChild("CrewRankTag") :: BillboardGui?
	if not bb then
		local b = Instance.new("BillboardGui")
		b.Name = "CrewRankTag"
		b.Size = UDim2.fromOffset(180, 26)
		b.StudsOffset = Vector3.new(0, 2.6, 0)
		b.MaxDistance = 60
		local l = Instance.new("TextLabel")
		l.Name = "Text"
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.TextScaled = true
		l.Font = Enum.Font.GothamBold
		l.TextColor3 = Color3.fromRGB(255, 220, 90)
		l.TextStrokeTransparency = 0.3
		l.Parent = b
		b.Parent = head
		bb = b
	end
	((bb :: BillboardGui):FindFirstChild("Text") :: TextLabel).Text = string.format("⭐ Lv %d · %s", lvl, name)
end

local function save(plr: Player)
	if not store or not loaded[plr] then
		return
	end
	local value = earned[plr] or 0
	local b = bank[plr] or 0
	local pl = paidLevel[plr] or 1
	local s = store :: DataStore
	pcall(function()
		s:UpdateAsync(tostring(plr.UserId), function(old)
			local t = if type(old) == "table" then old else {}
			local tag = cfg.ResetSaves and cfg.ResetSaves[plr.UserId]
			if tag and t._reset ~= tag then
				t.earned = value -- one-time wipe (Config.ResetSaves)
				t.paidLevel = pl
				t._reset = tag
			else
				t.earned = math.max(tonumber(t.earned) or 0, value)
				t.paidLevel = math.max(tonumber(t.paidLevel) or 1, pl)
			end
			t.bank = b -- only one server holds a player at a time, so the live value wins
			if introSeen[plr] then
				t.introSeen = true
			end
			return t
		end)
	end)
	if top then
		local tp = top :: OrderedDataStore
		pcall(function()
			tp:SetAsync(tostring(plr.UserId), math.floor(value / 100))
		end)
	end
end

-- free disguise unlocks for levels reached (retried until Looks has loaded the player)
local function giveRewards(plr: Player)
	if not loaded[plr] then
		return
	end
	local every = cfg.CrewLevelReward or 2
	local lvl = levelOf(earned[plr] or 0)
	local given = false
	while (paidLevel[plr] or 1) < lvl do
		local nextLvl = (paidLevel[plr] or 1) + 1
		if nextLvl % every == 0 then
			if not LookService.grantCredit(plr) then
				break -- looks not loaded yet: try again later
			end
			notify(
				plr,
				string.format(
					"🎁 Level %d reward: a FREE disguise unlock! Tap any locked mask or colour at the Disguise Lab.",
					nextLvl
				),
				"upgrade"
			)
		end
		paidLevel[plr] = nextLvl
		given = true
	end
	if given then
		task.spawn(save, plr)
	end
end

-- the banked helper money goes into this player's own station when they host it
local function tryPay(plr: Player)
	local b = bank[plr] or 0
	if b <= 0 or not loaded[plr] or plr.UserId ~= ownerUserId or not payToStation then
		return
	end
	if (payToStation :: any)(plr, b) then
		bank[plr] = 0
		showRank(plr)
		task.spawn(save, plr)
	end
end

local function load(plr: Player)
	local value, b, pl = 0, 0, 1
	if store then
		local s = store :: DataStore
		local ok, data = pcall(function()
			return s:GetAsync(tostring(plr.UserId))
		end)
		local tag = cfg.ResetSaves and cfg.ResetSaves[plr.UserId]
		if ok and type(data) == "table" and not (tag and data._reset ~= tag) then
			value = math.max(0, math.floor(tonumber(data.earned) or 0))
			b = math.max(0, math.floor(tonumber(data.bank) or 0))
			pl = math.max(1, math.floor(tonumber(data.paidLevel) or 0))
			if data.paidLevel == nil then
				pl = levelOf(value) -- saves from before levels: no back-pay
			end
			if data.introSeen == true then
				introSeen[plr] = true
			end
		end
		loaded[plr] = ok or RunService:IsStudio() -- Studio without API access: session-only, still testable
	else
		loaded[plr] = RunService:IsStudio() -- Studio without API access: run the session so it can be tested
	end
	-- money credited while the load was running is kept
	earned[plr] = value + (earned[plr] or 0)
	bank[plr] = b + (bank[plr] or 0)
	-- players we couldn't load (live DataStore trouble) skip the intro rather than see it again
	plr:SetAttribute("IntroSeen", introSeen[plr] == true or not loaded[plr])
	paidLevel[plr] = pl
	showRank(plr)
	giveRewards(plr)
	tryPay(plr)
end

-- this player personally brought `cents` in
function CrewProgress.credit(plr: Player, cents: number)
	if cents <= 0 or cents ~= cents or not plr.Parent then
		return
	end
	local beforeRank = rankOf(earned[plr] or 0)
	local beforeLvl = levelOf(earned[plr] or 0)
	earned[plr] = (earned[plr] or 0) + math.floor(cents)
	if ownerUserId and plr.UserId ~= ownerUserId then
		bank[plr] = (bank[plr] or 0) + math.floor(cents * (cfg.CrewHelperShare or 0.5))
	end
	local afterRank, name = rankOf(earned[plr])
	local afterLvl = levelOf(earned[plr])
	if afterRank > beforeRank then
		notify(nil, "⭐ " .. plr.DisplayName .. " is now a " .. name .. "!", "upgrade")
	elseif afterLvl > beforeLvl then
		notify(plr, string.format("⭐ Level up! You're level %d.", afterLvl), "upgrade")
	end
	showRank(plr)
	if afterLvl > beforeLvl then
		giveRewards(plr)
	end
	-- keep the lobby board fresh, at most every couple of minutes per player
	if os.clock() - (lastTop[plr] or 0) > 120 then
		lastTop[plr] = os.clock()
		task.spawn(save, plr)
	end
end

-- Arrival: the story intro was shown (or skipped) — never again
function CrewProgress.markIntro(plr: Player)
	introSeen[plr] = true
	plr:SetAttribute("IntroSeen", true)
	task.spawn(save, plr)
end

-- Station: whose station this server runs, and how to pay banked helper money into it
function CrewProgress.setOwner(userId: number, pay: (Player, number) -> boolean)
	ownerUserId, payToStation = userId, pay
	local p = Players:GetPlayerByUserId(userId)
	if p then
		task.spawn(tryPay, p)
	end
end

-- end of a shift: tell each helper what went into their own station's bank; save everyone
function CrewProgress.dayEnd()
	for _, p in Players:GetPlayers() do
		if ownerUserId and p.UserId ~= ownerUserId and (bank[p] or 0) > 0 then
			notify(
				p,
				string.format(
					"💼 $%.2f is waiting for YOUR station — it's paid in when you host your next shift.",
					(bank[p] or 0) / 100
				),
				"info"
			)
		end
		giveRewards(p)
		task.spawn(save, p)
	end
end

function CrewProgress.init(c: any, n: (Player?, string, string?) -> ())
	cfg, notify = c, n
	pcall(function()
		store = DataStoreService:GetDataStore(cfg.CrewStore)
		top = DataStoreService:GetOrderedDataStore(cfg.TopEarnersStore)
	end)
	local function added(plr: Player)
		task.spawn(load, plr)
		plr.CharacterAdded:Connect(function()
			task.wait(0.5)
			showRank(plr)
		end)
	end
	for _, p in Players:GetPlayers() do
		added(p)
	end
	Players.PlayerAdded:Connect(added)
	Players.PlayerRemoving:Connect(function(plr)
		save(plr)
		earned[plr], loaded[plr], lastTop[plr], bank[plr], paidLevel[plr], introSeen[plr] = nil, nil, nil, nil, nil, nil
	end)
	game:BindToClose(function()
		for _, p in Players:GetPlayers() do
			save(p)
		end
	end)
	-- rewards that waited for the player's looks to load
	task.spawn(function()
		while true do
			task.wait(10)
			for _, p in Players:GetPlayers() do
				giveRewards(p)
			end
		end
	end)
end

return CrewProgress
