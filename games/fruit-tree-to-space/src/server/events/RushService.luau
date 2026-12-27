--!strict
--[[
	RushService — FRUIT RUSH: a short race on the World Tree for everyone in the server.

	TIMELINE (Config.Rush): Idle -> "Soon" (1-min heads-up, banner) -> "Live" (2.5 min) -> results
	-> Idle until the next one (~30 min). Shown to clients through Workspace attributes:
	  RushState ("Idle"/"Soon"/"Live"), RushAt (server time it starts), RushEnds,
	  RushTop (JSON top 3: { {n = name, s = score, id = userId} })
	and the player attribute RushScore.

	THE WORLD TREE BECOMES CLIMBABLE: it gets the same attributes a plot tree has (Center,
	TrunkRadius, TrunkBottomY, TreeHeight) + GrabRange (its roots are wide) + FairClimbSpeed.
	the HUD uses FairClimbSpeed for everyone on the World Tree (always, not only in a rush),
	and sets you down outside the roots at the bottom (ExitRadius, BaseTopY).

	SERVER-AUTHORITATIVE PICKUPS: the client never says "I picked a fruit". The server checks
	every few frames who is close enough to which fruit. A player who jumps an impossible
	distance between checks (teleport/exploit) can't pick for a second.
	Prizes are given here, once, when the rush ends (Config.Rush: per fruit + podium).
]]

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local AnnounceService = require(script.Parent.Parent.social.AnnounceService)
local RewardUtil = require(script.Parent.Parent.rewards.RewardUtil)

local RushService = {}
local R = Config.Rush

local TICK = 0.15 -- seconds between pickup checks
local MAX_STEP = 60 -- studs a character may move between two checks (falling included)
local STAR = Color3.fromRGB(255, 214, 60)
local SUPER = Color3.fromRGB(255, 110, 220)
local BANNER = Color3.fromRGB(255, 225, 90)

local remote: RemoteEvent? -- server -> client: ("Pick", points, position) / ("Result", info)
local folder: Folder
local state = "Idle"
local nextAt = 0
local endsAt = 0
local scores: { [Player]: number } = {}
local reachedAt: { [Player]: number } = {} -- tie-break: who reached their score first
local fruits: { [BasePart]: { points: number, born: number } } = {}
local fruitCount = 0
local lastPos: { [Player]: Vector3 } = {}
local blockedUntil: { [Player]: number } = {}
local topDirty = false
local rng = Random.new()

local tree: Model?
local center = Vector3.zero
local trunkR, topY = 17, 180
local altar: Vector3?

local function now(): number
	return workspace:GetServerTimeNow()
end

local function setState(s: string)
	state = s
	workspace:SetAttribute("RushState", s)
end

-- The World Tree: climbable + climbers pass through its bark (players walking still collide)
local function setupTree()
	tree = workspace.World:FindFirstChild("WorldTree")
	if not tree then
		warn("[Rush] World Tree not found")
		return
	end
	local core = tree:FindFirstChild("Core", true)
	if core then
		center = Vector3.new(core.Position.X, 0, core.Position.Z)
	end
	-- the top of the trunk = where you step off (raycast so it matches the real model)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { tree:FindFirstChild("Trunk") or tree }
	local hit = workspace:Raycast(center + Vector3.new(3, 500, 0), Vector3.new(0, -500, 0), params)
	if hit then
		topY = hit.Position.Y
	end
	tree:SetAttribute("Center", center)
	tree:SetAttribute("TrunkRadius", trunkR)
	tree:SetAttribute("TrunkBottomY", 0)
	tree:SetAttribute("TreeHeight", topY)
	tree:SetAttribute("GrabRange", 15) -- the wide roots stop you ~28 studs out: grab from there
	tree:SetAttribute("FairClimbSpeed", R.ClimbSpeed) -- everyone, always (the HUD)
	-- its root base is wide: climbers pass through it, so at the bottom (or jumping off low)
	-- the client sets you down on the ground this far out instead of letting go inside it
	tree:SetAttribute("ExitRadius", 38)
	tree:SetAttribute("BaseTopY", 9)
	for _, name in { "Trunk", "Roots", "Leaderboard" } do
		local f = tree:FindFirstChild(name)
		for _, d in f and f:GetDescendants() or {} do
			if d:IsA("BasePart") then
				d.CollisionGroup = "TreeDecor"
			end
		end
	end
	local a = tree:FindFirstChild("SeedAltar")
	altar = a and a:GetPivot().Position or nil
end

-- Star Fruit
-- how far out the REAL bark is at this angle + height (climbers hug it: the HUD keeps
-- them at bark + 1.5). nil = no bark hit (then TrunkRadius is used).
local barkParams: RaycastParams? = nil
local function barkAt(a: number, y: number): number?
	if not tree then
		return nil
	end
	if not barkParams then
		local p = RaycastParams.new()
		p.FilterType = Enum.RaycastFilterType.Include
		p.RespectCanCollide = true
		local list = {}
		local trunk = tree:FindFirstChild("Trunk")
		for _, d in trunk and trunk:GetDescendants() or {} do
			if d:IsA("BasePart") and d.Name == "Bark" then
				table.insert(list, d)
			end
		end
		p.FilterDescendantsInstances = list
		barkParams = p
	end
	local dir = Vector3.new(math.cos(a), 0, math.sin(a))
	local hit = workspace:Raycast(center + dir * 70 + Vector3.new(0, y, 0), -dir * 70, barkParams)
	if not hit then
		return nil
	end
	return Vector3.new(hit.Position.X - center.X, 0, hit.Position.Z - center.Z).Magnitude
end

local function spawnFruit()
	local pos, points
	if rng:NextNumber() > R.GroundShare then
		-- on the trunk, just in front of the bark, where climbers hang
		local y = rng:NextNumber(58, topY - 4)
		local a = rng:NextNumber(0, math.pi * 2)
		local bark = barkAt(a, y)
		local r = bark and (bark + rng:NextNumber(1.1, 1.7)) or (trunkR + rng:NextNumber(2.2, 3.4)) -- sits ON the bark
		pos = center + Vector3.new(math.cos(a) * r, y, math.sin(a) * r)
		points = y >= R.HighFrom and 2 or 1
	else
		-- on the ground around the roots (for anyone walking by)
		for _ = 1, 6 do
			local a = rng:NextNumber(0, math.pi * 2)
			local r = rng:NextNumber(37, 56)
			pos = center + Vector3.new(math.cos(a) * r, 1.6, math.sin(a) * r)
			if not altar or (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(altar.X, 0, altar.Z)).Magnitude > 9 then
				break
			end
		end
		points = 1
	end
	local p = Instance.new("Part")
	p.Name = points == 2 and "SuperStar" or "StarFruit"
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.one * (points == 2 and 3.2 or 2.6)
	p.Color = points == 2 and SUPER or STAR
	p.Material = Enum.Material.Neon
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Position = pos
	p:SetAttribute("Points", points)
	p.Parent = folder
	fruits[p] = { points = points, born = now() }
	fruitCount += 1
end

local function removeFruit(p: BasePart)
	if fruits[p] then
		fruits[p] = nil
		fruitCount -= 1
	end
	p:Destroy()
end

local function clearFruit()
	for p in fruits do
		p:Destroy()
	end
	table.clear(fruits)
	fruitCount = 0
end

-- Scores
local function ranking(): { { player: Player, score: number } }
	local list = {}
	for plr, s in scores do
		if plr.Parent and s > 0 then
			table.insert(list, { player = plr, score = s })
		end
	end
	table.sort(list, function(a, b)
		if a.score ~= b.score then
			return a.score > b.score
		end
		return (reachedAt[a.player] or 0) < (reachedAt[b.player] or 0)
	end)
	return list
end

local function publishTop()
	local top = {}
	for i, row in ranking() do
		if i > 3 then
			break
		end
		table.insert(top, { n = row.player.DisplayName, s = row.score, id = row.player.UserId })
	end
	workspace:SetAttribute("RushTop", HttpService:JSONEncode(top))
end

local function collect(plr: Player, p: BasePart, points: number)
	local pos = p.Position
	removeFruit(p)
	scores[plr] = (scores[plr] or 0) + points
	reachedAt[plr] = now()
	plr:SetAttribute("RushScore", scores[plr])
	topDirty = true
	if remote then
		remote:FireClient(plr, "Pick", points, pos)
	end
end

-- Start / end
local function startRush()
	setState("Live")
	endsAt = now() + R.Duration
	workspace:SetAttribute("RushEnds", endsAt)
	table.clear(scores)
	table.clear(reachedAt)
	for _, plr in Players:GetPlayers() do
		plr:SetAttribute("RushScore", 0)
	end
	workspace:SetAttribute("RushTop", "[]")
	clearFruit()
	for _ = 1, R.StartFruit do
		spawnFruit()
	end
	AnnounceService.All("🌟 FRUIT RUSH! Climb the World Tree and grab the most Star Fruit!", BANNER)
end

local function endRush()
	setState("Idle")
	clearFruit()
	local list = ranking()
	local podium = #list >= R.MinPlayersForPodium
	local top = {}
	for i, row in list do
		if i > 3 then
			break
		end
		table.insert(top, { n = row.player.DisplayName, s = row.score, id = row.player.UserId })
	end
	workspace:SetAttribute("RushTop", HttpService:JSONEncode(top))
	local rankOf = {}
	for i, row in list do
		rankOf[row.player] = i
		local prize = podium and R.Podium[i] or nil
		local reward = {
			Cash = math.min(row.score, R.FruitCashCap) * R.CashPerFruit + (prize and prize.Cash or 0),
			Item = prize and prize.Item or R.ThanksItem,
		}
		row.prize = RewardUtil.Grant(row.player, reward)
	end
	-- everyone gets the results (also the ones who didn't play: "next rush in 30:00")
	for _, plr in Players:GetPlayers() do
		local i = rankOf[plr]
		if remote then
			remote:FireClient(plr, "Result", {
				rank = i,
				score = scores[plr] or 0,
				prize = i and list[i].prize or nil,
				podium = podium,
				players = #list,
				top = top,
			})
		end
	end
	if podium then
		local w = list[1]
		AnnounceService.All(
			string.format("🏆 %s won the Fruit Rush with %d Star Fruit!", w.player.DisplayName, w.score),
			BANNER,
			w.player
		)
	elseif #list == 1 then
		AnnounceService.All(
			string.format("🌟 Fruit Rush over! %s grabbed %d Star Fruit.", list[1].player.DisplayName, list[1].score),
			BANNER
		)
	end
	nextAt = now() + R.Interval
	workspace:SetAttribute("RushAt", nextAt)
end

-- Loops
local acc, spawnAcc = 0, 0
local function onHeartbeat(dt: number)
	if state ~= "Live" then
		return
	end
	acc += dt
	spawnAcc += dt
	if acc < TICK then
		return
	end
	acc = 0
	local t = now()
	for _, plr in Players:GetPlayers() do
		local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 then
			local pos = root.Position
			local prev = lastPos[plr]
			lastPos[plr] = pos
			if prev and (pos - prev).Magnitude > MAX_STEP then
				blockedUntil[plr] = t + 1 -- impossible jump: no pickups for a moment
			end
			if (blockedUntil[plr] or 0) < t then
				for p, info in fruits do
					if (p.Position - pos).Magnitude < R.PickRange then
						collect(plr, p, info.points)
					end
				end
			end
		end
	end
	-- old fruit moves somewhere else, and the tree refills
	for p, info in fruits do
		if t - info.born > R.FruitLife then
			removeFruit(p)
		end
	end
	while spawnAcc >= R.SpawnEvery do
		spawnAcc -= R.SpawnEvery
		if fruitCount < R.MaxFruit then
			spawnFruit()
		end
	end
end

function RushService.Start(remotes: Folder)
	local r = Instance.new("RemoteEvent")
	r.Name = "Rush"
	r.Parent = remotes
	remote = r
	folder = Instance.new("Folder")
	folder.Name = "RushFruit"
	folder.Parent = workspace
	setupTree()
	setState("Idle")
	workspace:SetAttribute("RushTop", "[]")
	if R.Enabled == false then
		-- no more rushes: the World Tree stays climbable (setupTree), nothing is scheduled
		workspace:SetAttribute("RushAt", 0)
		return
	end
	nextAt = now() + R.FirstAfter
	workspace:SetAttribute("RushAt", nextAt)
	RunService.Heartbeat:Connect(onHeartbeat)
	task.spawn(function()
		local earlyFor = 0 -- the rush (its nextAt) we already gave the 5-minute heads-up for
		while true do
			task.wait(0.5)
			local t = now()
			-- global heads-ups instead of the left-column chip: 5 min, 1 min, and the last 10 s count down on
			-- everyone's screen (Rush, from the RushAt attribute)
			if
				state == "Idle"
				and earlyFor ~= nextAt
				and t >= nextAt - R.EarlyWarning
				and t < nextAt - R.Warning - 20
			then
				earlyFor = nextAt
				AnnounceService.All("🌟 FRUIT RUSH at the World Tree in 5 minutes!", BANNER)
			end
			if state == "Idle" and t >= nextAt - R.Warning then
				setState("Soon")
				local left = math.ceil(nextAt - t)
				AnnounceService.All(
					string.format(
						"🌟 FRUIT RUSH at the World Tree in %s! Get ready!",
						left >= 50 and "1 minute" or (left .. " seconds")
					),
					BANNER
				)
			elseif state == "Soon" and t >= nextAt then
				startRush()
			elseif state == "Live" then
				if topDirty then
					topDirty = false
					publishTop()
				end
				if t >= endsAt then
					endRush()
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(plr)
		scores[plr] = nil
		reachedAt[plr] = nil
		lastPos[plr] = nil
		blockedUntil[plr] = nil
		topDirty = true
	end)
end

-- STUDIO TEST HOOKS: ("start" = heads-up now, live in `secs`), ("end" = finish now)
function RushService.Dev(action: string, secs: number?)
	if action == "start" then
		clearFruit()
		setState("Idle")
		nextAt = now() + (secs or 5)
		workspace:SetAttribute("RushAt", nextAt)
	elseif action == "end" and state == "Live" then
		endsAt = now()
	end
end

return RushService
