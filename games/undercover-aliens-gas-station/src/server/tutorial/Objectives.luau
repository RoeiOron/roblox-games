--!strict
-- Objectives: the quest chain shown top-left. One chain per station (the whole crew works on it). Each
-- quest has a title and 1–2 tasks; when every task is done the next quest starts. After the chain,
-- daily goals repeat. Progress is driven by Objectives.event(name, n) calls (and a few notify
-- messages), and the current quest index is saved as state.quest.

local Players = game:GetService("Players")

local Objectives = {}

type Task = { id: string, text: string, goal: number, count: number, key: string? } -- key: an Operation Earth mission (Missions)
type Quest = { title: string, tasks: { Task } }

-- event ids: order, pickup, stock, toss, open, sale, fuel, goo, refill, recycle, toilet, dayEnd, earn
-- The guided first day: a guided order (arrows, must include fuel) -> stock -> pour the fuel -> open
-- (the store can't open before) -> day 1 is shop customers only -> when they've all left, 2 cars one
-- after the other (step-by-step pump guide on the first) -> day 1 ends early -> at night: trash, then
-- goo, with arrows -> open day 2. `key` = what the guide arrows (Tutorial) point at; `hint` = Dad
-- explains as the quest starts. the first minute is SERVING, not logistics: the shelf starts stocked
-- (Tutorial.prestock), so it's wreck -> open the store -> serve the first customers, and only then
-- order -> carry the boxes in -> stock -> pour the fuel -> the 2 guided cars -> day 1 ends.
export type ChainQuest = { key: string, title: string, tasks: { { string } }, hint: string? }
local CHAIN: { ChainQuest } = {
	{
		key = "wreck",
		title = "Salvage",
		tasks = { { "wreck", "Grab the glowing part next to your crashed saucer" } },
		hint = "👽 Dad: \"Our saucer is wrecked, kiddo. See that glowing part? Grab it. We're fixing this ship and going HOME. Don't let me down again.\"",
	},
	{
		key = "open",
		title = "Open for Business",
		tasks = { { "open", "Flip the OPEN sign on the front door (E)" } },
		hint = '👽 Dad: "I stocked a shelf for you. Flip the OPEN sign on the front door and let the humans in!"',
	},
	{
		key = "sale",
		title = "Check out customers (politely)",
		tasks = { { "sale", "Serve the customers at the register", "3" } },
		hint = '👽 Dad: "Humans! Stand behind the counter: click their items to scan, take the cash or card, give the exact change. Act HUMAN."',
	},
	{
		key = "order",
		title = "Stocking Up",
		tasks = { { "order", "Open the Alien Screen in the back room and order what the arrows show" } },
		hint = '👽 Dad: "Nice work! The shelf is getting empty. Go to the Alien Screen in the back room, open the Shop and follow the arrows: more food AND a can of fuel for the pump."',
	},
	{
		key = "pickup",
		title = "Special Delivery",
		tasks = { { "pickup", "Grab a box from the truck behind the store" } },
	},
	{
		key = "stock",
		title = "Display Findings",
		tasks = {
			{ "stock", "Put the products on the shelf", "2" },
			{ "toss", "Throw the empty boxes in the dumpster", "2" },
		},
	},
	{
		key = "refill",
		title = "Running on Fumes",
		tasks = { { "refill", "Carry the jerry can to the pump and pour it in (E)" } },
	},
	{
		key = "fuel",
		title = "Fill 'Er Up",
		tasks = { { "fuel", "Refuel the 2 cars at the pump", "2" } },
		hint = '👽 Dad: "A car! Follow the arrows: take the nozzle, put it in the car, pick the fuel the driver wants, HOLD to pump up to the line, DETACH, hang it back."',
	},
	{ key = "dayEnd", title = "Closing Time", tasks = { { "dayEnd", "Finish your first day" } } },
	{
		key = "trash",
		title = "Leave No Trace",
		tasks = { { "recycle", "Pick up the trash and analyse it in the back room" } },
		hint = '👽 Dad: "Humans left TRASH. Pick it up (E), put it in the analyzer in the back room, press its button: Alien Points to spend on alien upgrades."',
	},
	{
		key = "goo",
		title = "Goo Patrol",
		tasks = { { "goo", "Grab a sponge boot in the restroom and scrub up your green goo" } },
	},
	{
		key = "open2",
		title = "Day 2",
		tasks = { { "open", "Flip the sign on the door to start the next day" } },
		hint = '👽 Dad: "Every day starts when you flip the sign on the front door. Check the Alien Screen for upgrades first!"',
	},
}
local QUEST_VER = 4 -- state.questVer: the chain above (v1 had 9 quests in another order; v3 starts with the ship part;
-- V4 = open + serve before the order)

local cfg: any
local state: any
local onChange: () -> ()
local current: Quest? = nil
local daily = false
local pouredEarly = false
local gooSpawner: (() -> ())? = nil -- set by Station: makes sure there is goo to scrub
local hinter: ((string) -> ())? = nil -- set by Station: Dad's message when a quest starts
local onDone: ((string) -> ())? = nil -- set by Station: a chain quest was completed (analytics funnel)

-- the goo quest can't be finished on a clean floor: ask for a puddle (a little after the quest appears)
local function needGoo()
	local q = current
	if not q or daily or not gooSpawner then
		return
	end
	for _, t in q.tasks do
		if t.id == "goo" and t.count < t.goal then
			local spawner = gooSpawner
			task.delay(2, function()
				if current == q and spawner then
					spawner()
				end
			end)
			return
		end
	end
end

local function build(index: number): Quest
	local def = CHAIN[index]
	local tasks = {}
	for _, t in def.tasks do
		table.insert(tasks, { id = t[1], text = t[2], goal = tonumber(t[3]) or 1, count = 0 })
	end
	return { title = def.title, tasks = tasks }
end

-- Operation Earth: from day 2 the daily goals are spy missions (Server.Missions); nil = the old goals
local missionsApi: any = nil
function Objectives.setMissions(m: any)
	missionsApi = m
	if daily then
		current = Objectives.dailyQuestFor(state.day)
		onChange()
	end
end

local function dailyQuest(day: number): Quest
	if missionsApi then
		local ok, tasks = pcall(missionsApi.tasks, day)
		if ok and tasks then
			return { title = missionsApi.title(), tasks = tasks }
		end
		warn("[Objectives] missions failed:", tasks)
	end
	return {
		title = string.format("Day %d Goals", day),
		tasks = {
			{ id = "earn", text = "Earn money today", goal = 5000 + day * 2500, count = 0 },
			{ id = "sale", text = string.format("Serve %d customers", 4 + day), goal = 4 + day, count = 0 },
			{ id = "fuel", text = string.format("Refuel %d cars", 2 + day), goal = 2 + day, count = 0 },
		},
	}
end

function Objectives.dailyQuestFor(day: number): Quest
	return dailyQuest(day)
end

local function setQuest()
	local i = state.quest or 1
	if i <= #CHAIN then
		daily = false
		current = build(i)
		local hint = CHAIN[i].hint
		if hint and hinter then
			(hinter :: (string) -> ())(hint)
		end
	else
		daily = true
		current = dailyQuest(state.day)
	end
	onChange()
	needGoo()
	if pouredEarly and not daily and i <= #CHAIN and CHAIN[i].key == "refill" then
		pouredEarly = false
		task.delay(0.5, function()
			Objectives.event("refill")
		end)
	end
	-- "Day 2: flip the sign" when the store is ALREADY open (the sign was flipped during the trash/goo
	-- lessons, or right as the previous quest finished): count it as done instead of getting stuck
	if not daily and i <= #CHAIN and CHAIN[i].key == "open2" and state.phase == "Day" then
		task.delay(0.5, function()
			if (state.quest or 1) == i and state.phase == "Day" then
				Objectives.event("open")
			end
		end)
	end
end

-- the guided chain's current step key ("order", "sale", ...), or nil once it's the daily goals
function Objectives.currentKey(): string?
	local i = state and state.quest or 1
	return if i <= #CHAIN then CHAIN[i].key else nil
end

function Objectives.indexOf(key: string): number
	for i, q in CHAIN do
		if q.key == key then
			return i
		end
	end
	return #CHAIN + 1
end

-- jump the chain forward to `key` (the tutorial moves on when the day-1 customers are gone, served or not)
function Objectives.skipTo(key: string)
	local i = Objectives.indexOf(key)
	if (state.quest or 1) < i then
		state.quest = i
		state.dirty = true
		setQuest()
	end
end

function Objectives.setHinter(fn: (string) -> ())
	hinter = fn
end

function Objectives.setOnDone(fn: (string) -> ())
	onDone = fn
end

function Objectives.setGooSpawner(fn: () -> ())
	gooSpawner = fn
	needGoo()
end

local function complete()
	if daily then
		-- daily goals reset when a new day starts (see Objectives.newDay)
		return
	end
	local def = CHAIN[state.quest or 1]
	if def and onDone then
		(onDone :: (string) -> ())(def.key)
	end
	state.quest = (state.quest or 1) + 1
	state.dirty = true
	task.delay(1.6, setQuest) -- let the ticks show before switching
end

function Objectives.event(id: string, n: number?)
	local q = current
	if not q then
		return
	end
	local changed = false
	local finished: { string } = {}
	for _, t in q.tasks do
		if t.id == id and t.count < t.goal then
			t.count = math.min(t.goal, t.count + (n or 1))
			changed = true
			if t.count >= t.goal and t.key then
				table.insert(finished, t.key :: string)
			end
		end
	end
	if not changed then
		return
	end
	-- a spy mission row just finished: pay it (Missions)
	if daily and missionsApi then
		for _, key in finished do
			local ok, err = pcall(missionsApi.done, key)
			if not ok then
				warn("[Objectives] mission reward failed:", err)
			end
		end
		q.title = missionsApi.title()
	end
	onChange()
	for _, t in q.tasks do
		if t.count < t.goal then
			return
		end
	end
	complete()
end

-- dev panel: finish every task of the current quest (tutorial: moves on to the next one)
function Objectives.skip()
	local q = current
	if not q then
		return
	end
	for _, t in q.tasks do
		if daily and missionsApi and t.key and t.count < t.goal then
			pcall(missionsApi.done, t.key) -- (dev panel on spy missions: pays them like the real thing)
		end
		t.count = t.goal
	end
	if daily and missionsApi then
		q.title = missionsApi.title()
	end
	onChange()
	complete()
end

-- the notify() stream already reports most of what players do
function Objectives.fromNotify(text: string, kind: string)
	if text:find("Order placed") then
		Objectives.event("order")
	elseif kind == "cash" and text:find("sale") then
		Objectives.event("sale")
		local cents = tonumber((text:gsub("[^%d]", "")))
		if cents then
			Objectives.event("earn", cents)
		end
	elseif kind == "cash" and text:find("fuel") then
		Objectives.event("fuel")
		local cents = tonumber((text:gsub("[^%d]", "")))
		if cents then
			Objectives.event("earn", cents)
		end
	elseif text:find("Goo cleaned") then
		Objectives.event("goo")
	elseif text:find("Poured") then
		if current and not daily and (state.quest or 1) < Objectives.indexOf("refill") then
			pouredEarly = true -- poured before the shelf step was done: counts when the refill step comes
		end
		Objectives.event("refill")
	elseif text:find("is OPEN") then
		Objectives.event("open")
	elseif kind == "ap" then
		Objectives.event("recycle")
		-- Operation Earth: analysed trash = human DNA samples, a Camera photo = a photo for the file
		local pieces = tonumber(text:match("Analysed (%d+)"))
		if pieces then
			Objectives.event("dna", pieces)
		end
		if text:find("📸") then
			Objectives.event("photo")
		end
	elseif text:find("You zapped a human") then
		Objectives.event("zap")
	elseif text:find("Toilet cleaned") then
		Objectives.event("toilet")
	end
end

function Objectives.newDay()
	if daily then
		current = dailyQuest(state.day)
		onChange()
	end
end

-- the daily rows still to do, by mission key (Missions: which spy prompts to show)
function Objectives.openTasks(): { [string]: boolean }
	local out = {}
	local q = current
	if q and daily then
		for _, t in q.tasks do
			if t.key and t.count < t.goal then
				out[t.key :: string] = true
			end
		end
	end
	return out
end

function Objectives.snapshot(): { [string]: any }?
	local q = current
	if not q then
		return nil
	end
	local tasks = {}
	for _, t in q.tasks do
		-- money tasks count in cents; send a ready-made "$12 / $125" so the HUD never prints raw cents
		local progress: string? = nil
		if t.id == "earn" then
			progress = string.format("$%d / $%d", t.count // 100, t.goal // 100)
		end
		table.insert(
			tasks,
			{ text = t.text, count = t.count, goal = t.goal, progress = progress, done = t.count >= t.goal }
		)
	end
	return { title = q.title, tasks = tasks, tutorial = not daily }
end

local function watchCarry(plr: Player)
	plr:GetAttributeChangedSignal("CarryLabel"):Connect(function()
		local label = plr:GetAttribute("CarryLabel")
		if type(label) ~= "string" then
			return
		end
		if label:find("stock a shelf") then
			Objectives.event("pickup")
		elseif label:find("Empty box") then
			Objectives.event("stock")
		end
	end)
	-- hands emptied after holding an empty box = tossed it
	local wasEmpty = false
	plr:GetAttributeChangedSignal("CarryLabel"):Connect(function()
		local label = plr:GetAttribute("CarryLabel")
		if type(label) == "string" and label:find("Empty box") then
			wasEmpty = true
		elseif wasEmpty and (label == nil or label == "") then
			wasEmpty = false
			Objectives.event("toss")
		else
			wasEmpty = false
		end
	end)
end

function Objectives.init(c: any, s: any, changed: () -> ())
	cfg, state, onChange = c, s, changed
	state.quest = state.quest or 1
	if state.questVer ~= QUEST_VER then
		-- an older chain: a station past day 1 skips the new tutorial; a day-1 one restarts it
		state.quest = if (state.day or 1) > 1 then #CHAIN + 1 else 1
		state.questVer = QUEST_VER
		state.dirty = true
	end
	for _, p in Players:GetPlayers() do
		watchCarry(p)
	end
	Players.PlayerAdded:Connect(watchCarry)
	setQuest()
end

return Objectives
