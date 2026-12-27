--!strict
--[[
	BugService — bugs attack YOUR tree. Numbers: Config.Bugs. Path maths:
	ReplicatedStorage.SkyTree.BugPath.
	  • A wave: a few cute bugs fly onto your tree near you (fruit within FruitBand of your height),
	  crawl to a fruit and EAT it (the fruit is destroyed; never coins or levels). The first wave
	  comes right after your first Grow (Apple Lv1 -> Lv2), then every Gap seconds while you're at
	  your own tree. Never before your first sale (the tutorial stays calm). Never for owners of the
	  AFK Auto Farm pass.
	  • The server never moves bug models: each one carries its path as attributes, every client animates
	    it (BugPath); the server uses the same maths to check swats.
	  • remote "Bugs" (client -> server): ("Swat", bug) = YOUR bat hit it. ("Spray", bug) = a puff of
	  your Bug Spray reached it: it shrinks, gets more bubbles and holds still (its path waits); the
	  last puff pops it. Thrown fruit swats go through ToyService. (server -> owner): ("Wave", count)
	  • remote "BugsFx" (server -> all): ("Swat", pos, coins, gold, userId) / ("Eat", pos, userId)
	  • Coins per bug = Reward x one fruit's base value x your cash boosts (Config.SellMultiplier).
	  • Analytics custom events: Bugs_FirstWave, Bugs_FirstSwat, at leave Bugs_Swatted / Bugs_FruitEaten / Bugs_Waves.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AnalyticsService = game:GetService("AnalyticsService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local BugPath = require(ReplicatedStorage.SkyTree.Shared.logic.BugPath)
local DataService = require(script.Parent.Parent.data.DataService)
local PlotService = require(script.Parent.Parent.plots.PlotService)

local B = Config.Bugs
local BugService = {}

local folder: Folder
local remote: RemoteEvent
local fx: RemoteEvent
local notify: RemoteEvent?
local rng = Random.new()
local nextWave: { [Player]: number } = {}
-- BullyService sets these: every 2nd wave is a thief raid
BugService.OnRaid = nil :: ((Player, Model) -> boolean)?
BugService.RaidActive = nil :: ((Player) -> boolean)?
local waveCount: { [Player]: number } = {}
local lastSwat: { [Player]: number } = {}
local stats = {} -- [Player] = { swats, eaten, waves }

local function now(): number
	return workspace:GetServerTimeNow()
end

local function logEvent(player: Player, name: string, value: number?)
	local fields = {
		[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = "Tree "
			.. tostring(player:GetAttribute("TreeTier") or "?"),
	}
	pcall(AnalyticsService.LogCustomEvent, AnalyticsService, player, name, value or 1, fields)
end

local function statsOf(player: Player)
	local s = stats[player]
	if not s then
		s = { swats = 0, eaten = 0, waves = 0 }
		stats[player] = s
	end
	return s
end

local function seen(player: Player, hint: string): boolean
	for e in string.gmatch(player:GetAttribute("SeenHints") or "", "[^,]+") do
		if e == hint then
			return true
		end
	end
	return false
end

-- the bug (a cartoon ladybug; golden = x10). Model space: -Z = head, +Y = its back (away from the bark)
local INK = Color3.fromRGB(20, 20, 28)
local function piece(
	model: Model,
	name: string,
	size: Vector3,
	color: Color3,
	cf: CFrame,
	round: boolean?,
	material: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = cf
	if round then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	end
	p.Parent = model
	return p
end

-- a mean purple beetle, not a red ladybug: red bugs looked like the red apples they eat. Lime spots,
-- white eyes with red pupils, angry brows, and see-through wings the clients flap while it flies
-- (parts named Wing*, attribute "Off").
local function buildBug(gold: boolean): Model
	local s = B.Scale
	local m = Instance.new("Model")
	m.Name = gold and "GoldenBug" or "Bug"
	local shell = gold and Color3.fromRGB(255, 200, 40) or Color3.fromRGB(125, 55, 200)
	local spotC = gold and Color3.fromRGB(255, 245, 190) or Color3.fromRGB(170, 255, 60)
	local body = piece(
		m,
		"Body",
		Vector3.new(1.3, 0.8, 1.6) * s,
		shell,
		CFrame.new(0, 0.4 * s, 0),
		true,
		gold and Enum.Material.Neon or nil
	)
	piece(m, "Head", Vector3.new(0.75, 0.6, 0.6) * s, INK, CFrame.new(0, 0.38 * s, -0.95 * s), true)
	for _, x in { -0.2, 0.2 } do
		piece(
			m,
			"Eye",
			Vector3.new(0.26, 0.26, 0.2) * s,
			Color3.new(1, 1, 1),
			CFrame.new(x * s, 0.55 * s, -1.2 * s),
			true
		)
		piece(
			m,
			"Pupil",
			Vector3.new(0.11, 0.11, 0.08) * s,
			Color3.fromRGB(230, 30, 30),
			CFrame.new(x * s, 0.56 * s, -1.3 * s),
			true,
			Enum.Material.Neon
		)
		-- angry brows (inner ends down)
		piece(
			m,
			"Brow",
			Vector3.new(0.22, 0.05, 0.05) * s,
			Color3.fromRGB(10, 10, 14),
			CFrame.new(x * s, 0.7 * s, -1.24 * s) * CFrame.Angles(0, 0, x > 0 and 0.45 or -0.45)
		)
	end
	piece(m, "Line", Vector3.new(0.07, 0.05, 1.45) * s, INK, CFrame.new(0, 0.8 * s, 0.05 * s))
	for _, p in { { -0.32, -0.25 }, { 0.32, -0.25 }, { -0.33, 0.4 }, { 0.33, 0.4 } } do
		piece(m, "Spot", Vector3.new(0.34, 0.12, 0.34) * s, spotC, CFrame.new(p[1] * s, 0.76 * s, p[2] * s), true)
	end
	for _, side in { -1, 1 } do
		local off = CFrame.new(side * 0.55 * s, 0.85 * s, 0.1 * s) * CFrame.Angles(0, side * 0.35, 0)
		local w = piece(
			m,
			side < 0 and "WingL" or "WingR",
			Vector3.new(1.1, 0.04, 0.7) * s,
			Color3.fromRGB(210, 240, 255),
			off,
			true,
			Enum.Material.Glass
		)
		w.Transparency = 0.45
		w:SetAttribute("Off", off)
		w:SetAttribute("Side", side)
	end
	for _, side in { -1, 1 } do
		for _, z in { -0.45, 0, 0.45 } do
			piece(
				m,
				"Leg",
				Vector3.new(0.75, 0.09, 0.09) * s,
				INK,
				CFrame.new(side * 0.8 * s, 0.12 * s, z * s) * CFrame.Angles(0, z * side * 0.6, side * 0.35)
			)
		end
		piece(
			m,
			"Antenna",
			Vector3.new(0.06, 0.06, 0.6) * s,
			INK,
			CFrame.new(side * 0.17 * s, 0.7 * s, -1.35 * s) * CFrame.Angles(math.rad(35), side * 0.35, 0)
		)
	end
	if gold then
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		pe.Rate = 14
		pe.Lifetime = NumberRange.new(0.5, 0.9)
		pe.Speed = NumberRange.new(1, 3)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Size = NumberSequence.new(0.5, 0)
		pe.LightEmission = 1
		pe.Color = ColorSequence.new(Color3.fromRGB(255, 230, 120))
		pe.Parent = body
	end
	m.PrimaryPart = body
	m.WorldPivot = CFrame.new()
	return m
end

-- a wave
local function rootOf(player: Player): BasePart?
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function nearTree(player: Player, plot: Model): boolean
	local root = rootOf(player)
	if not root then
		return false
	end
	local c = PlotService.GetCenter(plot)
	return Vector3.new(root.Position.X - c.X, 0, root.Position.Z - c.Z).Magnitude <= B.NearTree
end

local function bugsOf(player: Player): { Instance }
	local list = {}
	for _, b in folder:GetChildren() do
		if b:GetAttribute("Owner") == player.UserId then
			table.insert(list, b)
		end
	end
	return list
end
BugService.BugsOf = bugsOf

local function pickFruits(plot: Model, player: Player, n: number)
	local root = rootOf(player)
	if not root then
		return {}
	end
	local list = {}
	for _, fname in { "TreeFruit", "GroundFruit" } do
		local f = plot:FindFirstChild(fname)
		for _, fruit in f and f:GetChildren() or {} do
			if
				fruit:IsA("BasePart")
				and not fruit:GetAttribute("BugTarget")
				and fruit:FindFirstChild("PickupPrompt")
			then
				local dy = math.abs(fruit.Position.Y - root.Position.Y)
				if dy <= B.FruitBand then
					-- the fruit nearest YOU first: the swarm lands where you can reach it
					local d = (fruit.Position - root.Position).Magnitude
					table.insert(list, { fruit = fruit, d = d + rng:NextNumber() * 8, ground = fname == "GroundFruit" })
				end
			end
		end
	end
	table.sort(list, function(a, b)
		return a.d < b.d
	end)
	local out = {}
	for i = 1, math.min(n, #list) do
		out[i] = list[i]
	end
	return out
end

local function clearTarget(bug: Instance)
	local tv = bug:FindFirstChild("Target")
	local fruit = tv and (tv :: ObjectValue).Value
	if fruit then
		fruit:SetAttribute("BugTarget", nil)
	end
end

-- `swarm` = where the whole wave flies in from (one cloud); `share` = 0 for the first bug on a fruit,
-- 1 for a second one (it sits beside the first)
local function spawnBug(player: Player, plot: Model, target, t0: number, swarm: Vector3?, share: number?)
	local fruit: BasePart = target.fruit
	local center = PlotService.GetCenter(plot)
	local fp = fruit.Position
	local out = Vector3.new(fp.X - center.X, 0, fp.Z - center.Z)
	out = out.Magnitude > 0.1 and out.Unit or Vector3.xAxis
	local side = Vector3.new(-out.Z, 0, out.X) * (rng:NextNumber() < 0.5 and -1 or 1)
	local k = share or 0
	local spawn, land, fruitAt, normal
	local S = B.Scale or 1
	if target.ground then
		fruitAt = fp + out * 0.8 * S + side * k * 2.2 * S
		land = fp + side * (5 + k * 3) * S * 0.5 + out * 1.5 * S
		normal = Vector3.yAxis
		spawn = land + out * 22 + side * 8 + Vector3.new(0, 14, 0)
	else
		local radius = plot:GetAttribute("TrunkRadius") or 4
		local base = plot:GetAttribute("TrunkBottomY") or center.Y
		local trunk = Vector3.new(center.X, 0, center.Z) + out * (radius + 0.2)
		land = Vector3.new(trunk.X, math.max(base + 2, fp.Y - 7 - k * 2.5), trunk.Z) + side * (1.2 + k * 2.4)
		fruitAt = Vector3.new(trunk.X, fp.Y - 1 - k * 1.6 * S, trunk.Z) + out * 0.6 + side * k * 1.4 * S
		normal = out
		spawn = land + out * 26 + side * 10 + Vector3.new(0, 10, 0)
	end
	if swarm then -- the whole wave comes from one buzzing cloud
		local sp = B.Swarm.Spread
		spawn = swarm + Vector3.new(rng:NextNumber(-sp, sp), rng:NextNumber(-sp, sp) * 0.5, rng:NextNumber(-sp, sp))
	end
	local _ = fruit
	local gold = rng:NextNumber() < B.GoldChance
	local bug = buildBug(gold)
	bug:SetAttribute("Owner", player.UserId)
	bug:SetAttribute("Gold", gold)
	bug:SetAttribute("T0", t0)
	bug:SetAttribute("Spawn", spawn)
	bug:SetAttribute("Land", land)
	bug:SetAttribute("FruitAt", fruitAt)
	bug:SetAttribute("Normal", normal)
	local tv = Instance.new("ObjectValue")
	tv.Name = "Target"
	tv.Value = fruit
	tv.Parent = bug
	fruit:SetAttribute("BugTarget", true)
	bug:SetAttribute("Share", k)
	bug:PivotTo(CFrame.new(spawn) + Vector3.new(0, -500, 0)) -- out of sight until a client animates it
	bug.Parent = folder
	-- (eating + leaving: see tick() below; a sprayed bug's clock is held back, so it eats later)
end

-- every bug: eat when its (possibly held-back) clock says so, then leave and go
local function tick()
	local t = now()
	for _, bug in folder:GetChildren() do
		local t0 = bug:GetAttribute("T0")
		if typeof(t0) == "number" then
			local s = t - t0
			if s >= BugPath.EatAt() and not bug:GetAttribute("Ate") then
				bug:SetAttribute("Ate", true)
				local tv = bug:FindFirstChild("Target")
				local fruit = tv and (tv :: ObjectValue).Value
				if fruit and fruit.Parent and fruit:FindFirstChild("PickupPrompt") then
					local pos = (fruit :: BasePart).Position
					fruit:Destroy()
					local owner = Players:GetPlayerByUserId(bug:GetAttribute("Owner") or 0)
					fx:FireAllClients("Eat", pos, bug:GetAttribute("Owner"))
					if owner then
						statsOf(owner).eaten += 1
					end
				else
					clearTarget(bug)
				end
			elseif s >= BugPath.Total() + 0.2 then
				bug:Destroy()
			end
		end
	end
end

local function startWave(player: Player, plot: Model): boolean
	local n = rng:NextInteger(B.Count[1], B.Count[2])
	local fruits = pickFruits(plot, player, n)
	if #fruits == 0 then
		return false
	end
	-- not enough fruit near you: 2 bugs share a fruit (never more)
	local targets, shares = {}, {}
	for i = 1, math.min(n, #fruits * 2) do
		local j = ((i - 1) % #fruits) + 1
		targets[i] = fruits[j]
		shares[i] = i > #fruits and 1 or 0
	end
	-- one cloud out past your tree, on your side, a bit above you
	local center = PlotService.GetCenter(plot)
	local root = rootOf(player)
	local swarm: Vector3? = nil
	if root and B.Swarm then
		local dir = Vector3.new(root.Position.X - center.X, 0, root.Position.Z - center.Z)
		dir = dir.Magnitude > 1 and dir.Unit or Vector3.xAxis
		local yaw = CFrame.Angles(0, rng:NextNumber(-0.9, 0.9), 0)
		dir = yaw:VectorToWorldSpace(dir)
		swarm = Vector3.new(center.X, root.Position.Y, center.Z) + dir * B.Swarm.Out + Vector3.new(0, B.Swarm.Up, 0)
	end
	local st = statsOf(player)
	st.waves += 1
	if st.waves == 1 then
		logEvent(player, "Bugs_FirstWave")
	end
	local t = now() + 1.2 -- (a moment for the alarm before they arrive)
	for i, tg in targets do
		spawnBug(player, plot, tg, t + (i - 1) * B.Stagger, swarm, shares[i])
	end
	remote:FireClient(player, "Wave", #targets, swarm)
	return true
end

-- swats
-- `how` = "Bat" (the client saw its bat hit it: distance-checked here) or "Fruit" (ToyService's own
-- server-side projectile hit it: already checked)
function BugService.Swat(player: Player, bug: any, how: string): boolean
	if typeof(bug) ~= "Instance" or bug.Parent ~= folder or bug:GetAttribute("Owner") ~= player.UserId then
		return false
	end
	local t = now()
	local cf, phase = BugPath.State(bug, t)
	if not cf or phase == "Leave" then
		return false
	end
	if how == "Bat" then
		if t - (lastSwat[player] or 0) < 0.2 then
			return false
		end
		local root = rootOf(player)
		if not root or (root.Position - cf.Position).Magnitude > B.SwatRange then
			return false
		end
	end
	if how ~= "Spray" then
		lastSwat[player] = t
	end
	local tier = math.max(1, DataService.Get(player, "TreeTier") or 1)
	local level = DataService.Get(player, "TreeLevel") or 1
	local gold = bug:GetAttribute("Gold") == true
	local coins = Config.FruitBaseValue(tier, level)
		* B.Reward
		* (gold and B.GoldMult or 1)
		* Config.SellMultiplier(player)
	coins = math.max(1, math.floor(coins + 0.5))
	DataService.Add(player, "Coins", coins)
	clearTarget(bug)
	bug:Destroy()
	fx:FireAllClients("Swat", cf.Position, coins, gold, player.UserId, how)
	local st = statsOf(player)
	st.swats += 1
	if st.swats == 1 then
		logEvent(player, "Bugs_FirstSwat")
	end
	return true
end

-- one puff of YOUR spray reached `bug` (the client checks the mist cone; we check distance + rate)
local lastPuff = setmetatable({}, { __mode = "k" }) -- [bug] = os.clock()
local function spray(player: Player, bug: any)
	local S = B.Spray
	if typeof(bug) ~= "Instance" or bug.Parent ~= folder or bug:GetAttribute("Owner") ~= player.UserId then
		return
	end
	local c = os.clock()
	if c - (lastPuff[bug] or 0) < S.Interval * 0.7 then
		return
	end
	local t = now()
	local cf, phase = BugPath.State(bug, t)
	local root = rootOf(player)
	if not (cf and root) or phase == "Leave" or (root.Position - cf.Position).Magnitude > S.Range + 4 then
		return
	end
	lastPuff[bug] = c
	local hits = (bug:GetAttribute("Sprayed") or 0) + 1
	if hits >= S.Puffs then
		BugService.Swat(player, bug, "Spray")
		return
	end
	bug:SetAttribute("Sprayed", hits)
	-- it holds still while you spray it: its whole timeline waits
	if phase ~= "Wait" then
		bug:SetAttribute("T0", (bug:GetAttribute("T0") or t) + S.Interval * 1.2)
	end
end

-- no bugs while the AFK Farm switch is ON (pass owners with it OFF get bugs like everyone). The
-- client's chip tells us ("Afk", on).
local function afkOn(player: Player): boolean
	return player:GetAttribute("Pass_AutoFarm") == true and player:GetAttribute("AfkFarmOn") == true
end

function BugService.Start(remotes: Folder)
	if not B.Enabled then
		return
	end
	folder = Instance.new("Folder")
	folder.Name = "SkyTreeBugs"
	folder.Parent = workspace
	remote = Instance.new("RemoteEvent")
	remote.Name = "Bugs"
	remote.Parent = remotes
	fx = Instance.new("RemoteEvent")
	fx.Name = "BugsFx"
	fx.Parent = remotes
	notify = remotes:FindFirstChild("Notify") :: RemoteEvent?

	remote.OnServerEvent:Connect(function(player, action, bug)
		local char = player.Character
		if action == "Swat" then
			if char and char:FindFirstChild("Bat") then -- only with the bat in your hand
				BugService.Swat(player, bug, "Bat")
			end
		elseif action == "Spray" then
			if char and char:FindFirstChild("BugSpray") then -- only with the spray in your hand
				spray(player, bug)
			end
		elseif action == "Afk" then -- (bug = true / false: the AFK Farm switch)
			player:SetAttribute("AfkFarmOn", bug == true or nil)
		end
	end)

	local function onPlayer(player: Player)
		-- the first wave 2 min after joining (players leave around 4 min), then every Gap
		nextWave[player] = now() + (B.FirstWave or rng:NextNumber(B.Gap[1], B.Gap[2]))
		-- switched AFK Farm ON mid-wave: their bugs fly off at once
		local function afkCheck()
			if afkOn(player) then
				for _, b in bugsOf(player) do
					clearTarget(b)
					b:Destroy()
				end
			end
		end
		player:GetAttributeChangedSignal("Pass_AutoFarm"):Connect(afkCheck)
		player:GetAttributeChangedSignal("AfkFarmOn"):Connect(afkCheck)
		local lastLevel = player:GetAttribute("TreeLevel")
		player:GetAttributeChangedSignal("TreeLevel"):Connect(function()
			local lv = player:GetAttribute("TreeLevel")
			-- the first Grow on the first tree: bugs come right away (the Lv2 -> Lv3 drop)
			if
				lastLevel == 1
				and lv == 2
				and (player:GetAttribute("TreeTier") or 0) == 1
				and (player:GetAttribute("Replants") or 0) == 0
			then
				nextWave[player] = math.min(nextWave[player] or math.huge, now() + B.AfterLv2)
			end
			lastLevel = lv
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in Players:GetPlayers() do
		onPlayer(p)
	end
	Players.PlayerRemoving:Connect(function(player)
		for _, b in bugsOf(player) do
			clearTarget(b)
			b:Destroy()
		end
		nextWave[player] = nil
		waveCount[player] = nil
		lastSwat[player] = nil
		local s = stats[player]
		stats[player] = nil
		if s then
			if s.swats > 0 then
				logEvent(player, "Bugs_Swatted", s.swats)
			end
			if s.eaten > 0 then
				logEvent(player, "Bugs_FruitEaten", s.eaten)
			end
			if s.waves > 0 then
				logEvent(player, "Bugs_Waves", s.waves)
			end
		end
	end)

	task.spawn(function()
		while true do
			task.wait(0.25)
			tick()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			local t = now()
			for _, player in Players:GetPlayers() do
				local due = nextWave[player]
				if
					due
					and t >= due
					and (player:GetAttribute("TreeTier") or 0) >= 1
					and seen(player, "FirstSell")
					and not afkOn(player) -- no bugs while the AFK Farm switch is ON
					and #bugsOf(player) == 0
					and not (BugService.RaidActive and BugService.RaidActive(player))
				then
					local plot = PlotService.GetPlot(player)
					if plot and nearTree(player, plot) then
						-- bugs, thieves, bugs, thieves... (a raid that can't start = bugs this time)
						local n = (waveCount[player] or 0) + 1
						local raided = n % 2 == 0 and BugService.OnRaid ~= nil and BugService.OnRaid(player, plot)
						if raided or startWave(player, plot) then
							waveCount[player] = n
							nextWave[player] = t + rng:NextNumber(B.Gap[1], B.Gap[2])
						else
							nextWave[player] = t + 20 -- no fruit near you right now: try again soon
						end
					end
				end
			end
		end
	end)
end

-- Studio test hook: a wave on this player's tree now
function BugService.Dev(player: Player)
	local plot = PlotService.GetPlot(player)
	if plot then
		startWave(player, plot)
	end
end

return BugService
