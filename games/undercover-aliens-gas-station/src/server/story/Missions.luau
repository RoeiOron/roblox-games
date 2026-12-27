--!strict
-- Missions: Command back home thinks Earth is worth invading and wants INTEL. From day 2 (once the
-- guided tutorial is over) the daily goals top-left are 2 spy missions + 1 "keep your cover" money
-- goal. Every finished mission pays Alien Points + Intel; Intel fills Invasion Stage 1
-- (Config.IntelGoal). The quest title shows it: "Operation Earth · Intel 40/100".
-- Spy actions are new (key F, hold), made here so Customers / Fuel stay untouched:
--   eavesdrop   a prompt on every walk-in human while the mission is open: they mutter something weird
--   tracker     a prompt on every car waiting at a pump: a blinking on the roof
--   (either one can be noticed: Config.SpyNoticeChance -> the human complains, suspicion goes up)
-- The other missions use what already exists (Objectives.fromNotify): analyse trash = human DNA, a Camera photo, a Taser zap.
-- Saved on the station (StationState): intel, missionDay + missionDone (so a rejoin can't pay a mission twice), missionIntro, stage1.

local Players = game:GetService("Players")

local Util = require(script.Parent.Parent.util.Util)

local Missions = {}

type Def = { key: string, text: string, goal: number, need: string?, spy: boolean? }

-- the spy missions; `need` = an upgrade the station must own for it to be picked
local POOL: { Def } = {
	{ key = "listen", text = "👂 Eavesdrop on 2 humans (hold F)", goal = 2, spy = true },
	{ key = "bugcar", text = "📡 Plant a tracker on a car (hold F)", goal = 1, spy = true },
	{ key = "dna", text = "🧬 Analyse 5 trash pieces (human DNA)", goal = 5 },
	{ key = "photo", text = "📷 Photograph a human for the file", goal = 1, need = "Camera" },
	{ key = "zap", text = "⚡ Zap a human with the Taser", goal = 1, need = "Taser" },
}
local NAMES: { [string]: string } = {
	listen = "Eavesdrop",
	bugcar = "Car tracker",
	dna = "Human DNA",
	photo = "Photo file",
	zap = "Taser test",
	earn = "Keep your cover",
	raid = "Lab raid",
}

-- what humans mutter when you listen in
local OVERHEARD = {
	"...I think the cashier has too many fingers...",
	"...my cat does my taxes now...",
	"...the moon is just a big lamp, right?...",
	"...these pickles taste like SPACE...",
	"...I parked my car on the roof again...",
	"...why does this gas station hum at night?...",
	"...my password is password123...",
	"...I saw a green guy wearing a FAKE mustache...",
	"...the president is coming to town next week...",
	"...the army base down the road has a secret lab...",
}
local CAUGHT_LISTEN = { "😠 Were you LISTENING?!", "🤨 Personal space, weirdo!", "😳 Why are you so close?!" }
local CAUGHT_CAR = { "😠 HEY! What did you stick on my car?!", "🤨 Don't touch my car, buddy!" }

local cfg: any
local state: any
local notify: (Player?, string, string?) -> ()
local deps: any
local station: any
local rng = Random.new()
local acc = 0

local function isOpen(key: string): boolean
	local list = deps.Objectives.openTasks()
	return list[key] == true
end

local function apFor(day: number): number
	return math.min(cfg.MissionApMax, cfg.MissionApBase + cfg.MissionApPerDay * day)
end

-- today's missions: 2 spy missions (at least one of the new spy actions) + the cover goal. Seeded by the day, so a
-- rejoin shows the same list.
local function pick(day: number): { Def }
	local r = Random.new(day * 7919 + 13)
	local avail: { Def } = {}
	for _, d in POOL do
		if not d.need or state:level(d.need) > 0 then
			table.insert(avail, d)
		end
	end
	local spy: { Def } = {}
	local other: { Def } = {}
	for _, d in avail do
		table.insert(if d.spy then spy else other, d)
	end
	local first = spy[r:NextInteger(1, #spy)]
	local rest: { Def } = {}
	for _, d in avail do
		if d ~= first then
			table.insert(rest, d)
		end
	end
	-- the first mission day introduces both spy actions
	local second = if (state.intel or 0) == 0
			and #(state.missionDone or {}) == 0
			and #spy >= 2
		then (if first.key == "listen" then spy[2] else spy[1])
		else rest[r:NextInteger(1, #rest)]
	if second == first then
		second = rest[1]
	end
	local _ = other
	return { first, second }
end

-- the daily quest's rows (Objectives calls this from day 2 on)
function Missions.tasks(day: number): { any }
	if state.missionDay ~= day then
		state.missionDay = day
		state.missionDone = {}
		state.dirty = true
	end
	local done = state.missionDone :: { string }
	local tasks = {}
	-- Invasion Stage 1 unlocked: the lab raid comes first (files taken are saved, so it never starts over)
	if (state.stage1 or 0) == 1 then
		local n = deps.labFiles()
		table.insert(
			tasks,
			{
				id = "raidfile",
				key = "raid",
				text = "📁 Raid the lab: steal 3 TOP SECRET files (store closed)",
				goal = 3,
				count = math.min(n, 3),
			}
		)
	end
	for _, d in pick(day) do
		local finished = table.find(done, d.key) ~= nil
		table.insert(
			tasks,
			{ id = d.key, key = d.key, text = d.text, goal = d.goal, count = if finished then d.goal else 0 }
		)
	end
	local earnGoal = 5000 + day * 2500
	table.insert(tasks, {
		id = "earn",
		key = "earn",
		text = "🕶 Keep your cover: earn money",
		goal = earnGoal,
		count = if table.find(done, "earn") then earnGoal else 0,
	})
	-- the first time a station gets missions: Dad tells the story
	if not state.missionIntro then
		state.missionIntro = true
		state.dirty = true
		task.delay(2.5, function()
			notify(
				nil,
				'👽 Dad: "BIG news from home! Command thinks Earth is worth INVADING. They want intel: do the spy missions top-left every day. Hold F near humans and cars to spy. And DON\'T blow our cover!"',
				"info"
			)
		end)
		pcall(deps.funnel, "MissionsUnlocked", day)
	end
	return tasks
end

function Missions.title(): string
	local goal = cfg.IntelGoal
	if (state.stage1 or 0) >= 2 then
		return "🛸 Operation Earth · Stage 1 done!"
	elseif (state.stage1 or 0) == 1 then
		return "🛸 Operation Earth · RAID THE LAB!"
	end
	return string.format("🛸 Operation Earth · Intel %d/%d", math.min(state.intel or 0, goal), goal)
end

-- a mission row reached its goal (Objectives calls this once per row)
function Missions.done(key: string)
	local done = state.missionDone :: { string }
	if table.find(done, key) then
		return
	end
	table.insert(done, key)
	if key == "raid" then
		-- the chapter finale (the files were the last step); it isn't a daily mission
		table.remove(done, #done)
		if (state.stage1 or 0) == 1 then
			state.stage1 = 2
			state.dirty = true
			pcall(deps.funnel, "LabRaidDone", state.day)
			deps.onRaidDone()
		end
		return
	end
	local intel = if key == "earn" then cfg.CoverIntel else cfg.MissionIntel
	local apText = ""
	if key ~= "earn" then
		local before = state.ap
		state:addAp(apFor(state.day))
		apText = string.format(" +%d %s ·", state.ap - before, cfg.PointsName)
	end
	state.intel = (state.intel or 0) + intel
	state.dirty = true
	notify(nil, string.format("🛰 MISSION COMPLETE: %s!%s +%d Intel", NAMES[key] or key, apText, intel), "ok")
	pcall(deps.funnel, "MissionDone", state.day)
	if (state.intel or 0) >= cfg.IntelGoal and (state.stage1 or 0) == 0 then
		state.stage1 = 1
		state.dirty = true
		pcall(deps.funnel, "Stage1Ready", state.day)
		task.delay(2, function()
			deps.onStage1()
		end)
	end
end

-- Spy prompts

local function bubble(at: BasePart, text: string, secs: number)
	local old = at:FindFirstChild("SpyBubble")
	if old then
		old:Destroy()
	end
	local l = Util.billboard(at, "SpyBubble", UDim2.fromScale(8, 1.6), Vector3.new(0, 4.6, 0), 60)
	l.Text = text
	task.delay(secs, function()
		local g = l.Parent and l.Parent.Parent
		if g then
			g:Destroy()
		end
	end)
end

local function spyPrompt(part: BasePart, action: string, hold: number): ProximityPrompt
	local p = Util.prompt(part, action, "🛸 Spy mission", hold, Enum.KeyCode.F)
	p.Name = "SpyPrompt"
	p.GamepadKeyCode = Enum.KeyCode.ButtonY
	p.MaxActivationDistance = 10
	p.UIOffset = Vector2.new(0, -40)
	p:SetAttribute("HideWhen", "Nozzle") -- never in the way while you hold the pump nozzle
	return p
end

local function noticed(): boolean
	return rng:NextNumber() < cfg.SpyNoticeChance
end

local function customerPrompts(open: boolean)
	local live = station:FindFirstChild("LiveCustomers")
	if not live then
		return
	end
	for _, m in live:GetChildren() do
		local root = m:IsA("Model") and m:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local p = root:FindFirstChild("SpyPrompt")
			if not open or m:GetAttribute("Overheard") then
				if p then
					p:Destroy()
				end
			elseif not p then
				local np = spyPrompt(root, "Eavesdrop", 1.2)
				np.Triggered:Connect(function(plr: Player)
					if m:GetAttribute("Overheard") or not isOpen("listen") then
						return
					end
					m:SetAttribute("Overheard", true)
					np:Destroy()
					local line = OVERHEARD[rng:NextInteger(1, #OVERHEARD)]
					if noticed() then
						bubble(root, CAUGHT_LISTEN[rng:NextInteger(1, #CAUGHT_LISTEN)], 3)
						deps.onSuspicion(cfg.SpyNoticeSuspicion)
						notify(
							plr,
							"👀 They noticed you listening! (suspicion up) You still got it: " .. line,
							"warn"
						)
					else
						bubble(root, line, 4)
						notify(plr, "👂 Intel: " .. line, "info")
					end
					deps.Objectives.event("listen")
				end)
			end
		end
	end
end

-- a car waiting at a pump = a part in LiveFuel that carries the "Attach nozzle" prompt
local function carPrompts(open: boolean)
	local live = station:FindFirstChild("LiveFuel")
	if not live then
		return
	end
	for _, body in live:GetChildren() do
		if body:IsA("BasePart") then
			local nozzle = false
			for _, c in body:GetChildren() do
				if c:IsA("ProximityPrompt") and c.Name ~= "SpyPrompt" and c.Enabled then
					nozzle = true
				end
			end
			local p = body:FindFirstChild("SpyPrompt")
			if not open or not nozzle or body:GetAttribute("Tracked") then
				if p then
					p:Destroy()
				end
			elseif not p then
				local np = spyPrompt(body, "Plant tracker", 1.5)
				np.Triggered:Connect(function(plr: Player)
					if body:GetAttribute("Tracked") or not isOpen("bugcar") then
						return
					end
					body:SetAttribute("Tracked", true)
					np:Destroy()
					-- a little blinking dish on the roof for the rest of its visit
					local g = Instance.new("BillboardGui")
					g.Name = "Tracker"
					g.Size = UDim2.fromOffset(44, 44)
					g.StudsOffset = Vector3.new(0, body.Size.Y / 2 + 1.2, 0)
					g.MaxDistance = 60
					local t = Instance.new("TextLabel")
					t.BackgroundTransparency = 1
					t.Size = UDim2.fromScale(1, 1)
					t.TextScaled = true
					t.Text = "📡"
					t.Parent = g
					g.Parent = body
					task.spawn(function()
						while g.Parent do
							t.TextTransparency = if t.TextTransparency > 0 then 0 else 0.7
							task.wait(0.5)
						end
					end)
					if noticed() then
						bubble(body, CAUGHT_CAR[rng:NextInteger(1, #CAUGHT_CAR)], 3)
						deps.onSuspicion(cfg.SpyNoticeSuspicion)
						notify(plr, "👀 The driver saw you! (suspicion up) The tracker still works.", "warn")
					else
						notify(plr, "📡 Tracker planted. Command can follow this car now.", "info")
					end
					deps.Objectives.event("bugcar")
				end)
			end
		end
	end
end

function Missions.tick(dt: number)
	acc += dt
	if acc < 0.5 then
		return
	end
	acc = 0
	local day = state.phase == "Day"
	customerPrompts(day and isOpen("listen"))
	carPrompts(day and isOpen("bugcar"))
end

function Missions.init(c: any, s: any, n: (Player?, string, string?) -> (), d: any)
	cfg, state, notify, deps = c, s, n, d
	station = workspace:WaitForChild("Station")
	if type(state.missionDone) ~= "table" then
		state.missionDone = {}
	end
	local _ = Players
end

return Missions
