--!strict
-- Fruit thieves: the first lesson, raids and the admin command.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local PlotService = require(script.Parent.Parent.plots.PlotService)
local B = Config.Bully

local ThiefState = require(script.Parent.ThiefState)
type Trunk = { c: Vector3, r: number, base: number }
type Climb = { trunk: Trunk, a: number, y: number, R: number, bottom: number }
type Bully = ThiefState.Bully

local ThiefSpawn = require(script.Parent.ThiefSpawn)
local ThiefEnd = require(script.Parent.ThiefEnd)
local ThiefBehaviour = require(script.Parent.ThiefBehaviour)

require(script.Parent.ThiefLook)
require(script.Parent.ThiefClimbing)

local BullyService = {}

-- tutorial / raids / admin troll
local function seenTutorial(player: Player): boolean
	for e in string.gmatch(tostring(DataService.Get(player, "SeenHints") or ""), "[^,]+") do
		if e == "TreeBully" then
			return true
		end
	end
	return false
end

function BullyService.Tutorial(player: Player, force: boolean?)
	if
		not (B.On and B.Tutorial and ThiefState.R)
		or ThiefState.tutorialFor[player]
		or (seenTutorial(player) and not force)
	then
		return
	end
	local plot = PlotService.GetPlot(player)
	if not plot then
		return
	end
	local c = PlotService.GetCenter(plot)
	local root = ThiefState.rootOf(player.Character)
	local dir = root and ThiefState.flat(root.Position - c) or ThiefState.flat(-c)
	dir = dir.Magnitude > 1 and dir.Unit or Vector3.new(0, 0, 1)
	-- between your tree and you (PlantService stood you 42 studs out, looking at the tree)
	local b = ThiefSpawn.spawnThief(player, "Tutorial", c + dir * 27, 1, plot)
	if b then
		ThiefState.tutorialFor[player] = b.model
		player:SetAttribute("ThiefGotAway", 0)
		if ThiefState.bugsRemote then
			ThiefState.bugsRemote:FireClient(player, "Thief", 1)
		end
		ThiefState.logEvent(player, "Bully_TutorialSpawn")
	end
end

function BullyService.RaidActive(player: Player): boolean
	return (ThiefState.raidFor[player] or 0) > 0 or ThiefState.tutorialFor[player] ~= nil
end

-- a thief raid on this player's tree (BugService calls it for every 2nd wave); false = couldn't
function BullyService.Raid(player: Player, plot: Model): boolean
	if not (B.On and B.Raids and ThiefState.R) or BullyService.RaidActive(player) then
		return false
	end
	local trunk = ThiefState.trunkOf(plot)
	if not trunk or #ThiefBehaviour.fruitsOn(plot) == 0 then
		return false
	end
	local root = ThiefState.rootOf(player.Character)
	local dir = root and ThiefState.flat(root.Position - trunk.c) or Vector3.zero
	dir = dir.Magnitude > 1 and dir.Unit or Vector3.new(0, 0, 1)
	local tier = ThiefState.tierOf(player)
	local n = B.Count[tier] or 1
	local spawned = 0
	for i = 1, n do
		local yaw = CFrame.Angles(0, (i - (n + 1) / 2) * 0.55, 0)
		local at = trunk.c + yaw:VectorToWorldSpace(dir) * (trunk.r + 22)
		if
			ThiefSpawn.spawnThief(
				player,
				"Raid",
				Vector3.new(at.X, root and root.Position.Y or trunk.base, at.Z),
				tier,
				plot
			)
		then
			spawned += 1
		end
	end
	if spawned == 0 then
		return false
	end
	ThiefState.raidFor[player] = spawned
	player:SetAttribute("ThiefGotAway", 0)
	if ThiefState.bugsRemote then
		ThiefState.bugsRemote:FireClient(player, "Thief", spawned)
	end
	ThiefState.logEvent(player, "Thief_Raid")
	return true
end

function BullyService.Troll(target: Player, count: number?): number
	local n = math.clamp(math.floor(count or 1), 1, B.MaxTroll)
	for i = 1, n do
		task.delay((i - 1) * 0.35, function()
			local r = ThiefState.rootOf(target.Character)
			if target.Parent and r then
				ThiefSpawn.spawnThief(
					target,
					"Troll",
					ThiefSpawn.frontSpot(r, 11 + math.random() * 4),
					ThiefState.tierOf(target),
					nil
				)
			end
		end)
	end
	return n
end

function BullyService.StopAll()
	for _, b in ThiefState.bullies do
		ThiefEnd.finish(b, "Leave")
	end
end

local adminCache: { [Player]: boolean } = {}
local function isAdmin(p: Player): boolean
	if RunService:IsStudio() or table.find(B.Admins, p.UserId) then
		return true
	end
	if adminCache[p] == nil then
		local ok, rank = pcall(p.GetRankInGroup, p, game.CreatorId)
		adminCache[p] = game.CreatorType == Enum.CreatorType.Group and ok and rank >= 255
	end
	return adminCache[p]
end

local function findPlayer(q: string): Player?
	q = q:lower()
	for _, p in Players:GetPlayers() do
		if p.Name:lower() == q or p.DisplayName:lower() == q then
			return p
		end
	end
	for _, p in Players:GetPlayers() do
		if p.Name:lower():sub(1, #q) == q or p.DisplayName:lower():sub(1, #q) == q then
			return p
		end
	end
	return nil
end

local lastCmd: { [Player]: { text: string, t: number } } = {}
local function runCommand(p: Player, text: string)
	if not isAdmin(p) then
		return
	end
	-- (the chat command and Player.Chatted can both see one message: run it once)
	local lc = lastCmd[p]
	if lc and lc.text == text and os.clock() - lc.t < 1.5 then
		return
	end
	lastCmd[p] = { text = text, t = os.clock() }
	local args = {}
	for w in string.gmatch(text, "%S+") do
		table.insert(args, w)
	end
	local name = args[2]
	if not name then
		ThiefState.tell(p, "😠 /bully <name> [count]   ·   /bully stop")
		return
	end
	if name:lower() == "stop" then
		BullyService.StopAll()
		ThiefState.tell(p, "🧹 All bullies gone")
		return
	end
	local target = name:lower() == "me" and p or findPlayer(name)
	if not target then
		ThiefState.tell(p, "❓ Nobody called " .. name .. " here")
		return
	end
	local n = BullyService.Troll(target, tonumber(args[3]) or 1)
	ThiefState.tell(p, string.format("😠 %d bull%s on %s", n, n == 1 and "y" or "ies", target.DisplayName))
end
local function onCommand(source: TextSource, text: string)
	local p = Players:GetPlayerByUserId(source.UserId)
	if p then
		runCommand(p, text)
	end
end

-- Studio test hook (DevCmd "bully"): a = "tutorial" / "raid" / "stop" / a player name (nil = you), b = count
function BullyService.Dev(player: Player, a: any, b: any)
	if a == "tutorial" then
		BullyService.Tutorial(player, true)
	elseif a == "raid" then
		local plot = PlotService.GetPlot(player)
		if plot then
			ThiefState.raidFor[player] = 0
			BullyService.Raid(player, plot)
		end
	elseif a == "stop" then
		BullyService.StopAll()
	elseif a == "hit" then -- (b = damage) hit every thief on me as if I punched it
		for m, bb in ThiefState.bullies do
			if bb.target == player and ThiefState.R.Damage then
				ThiefState.R.Damage(m, tonumber(b) or 999, player)
			end
		end
	else
		local t = typeof(a) == "string" and findPlayer(a) or player
		BullyService.Troll(t :: Player, tonumber(b) or 1)
	end
end

function BullyService.Start(ragdollService, brain, remotes: Folder, plantService, bugService)
	ThiefState.R = ragdollService
	ThiefState.Brain = brain
	ThiefState.R.OnBoss = ThiefEnd.onBoss
	ThiefState.R.BossResist = ThiefEnd.resist
	ThiefState.notify = remotes:FindFirstChild("Notify") :: RemoteEvent?
	ThiefState.fx = remotes:FindFirstChild("RagdollFx") :: RemoteEvent?
	ThiefState.bugsRemote = remotes:FindFirstChild("Bugs") :: RemoteEvent?
	if plantService and B.Tutorial then
		plantService.OnPlanted = function(player: Player)
			task.delay(B.TutorialDelay, function()
				if player.Parent then
					BullyService.Tutorial(player)
				end
			end)
		end
	end
	if bugService and B.Raids then
		bugService.OnRaid = BullyService.Raid
		bugService.RaidActive = BullyService.RaidActive
	end
	-- the admin chat command (not autocompleted, not shown to anyone else)
	local ok, err = pcall(function()
		local cmd = Instance.new("TextChatCommand")
		cmd.Name = "SkyTreeBully"
		cmd.PrimaryAlias = "/bully"
		cmd.SecondaryAlias = "/troll"
		local anyCmd: any = cmd
		pcall(function()
			anyCmd.AutocompleteVisible = false
		end)
		pcall(function()
			anyCmd.DeliverMessage = false
		end)
		cmd.Parent = TextChatService:FindFirstChild("TextChatCommands") or TextChatService
		cmd.Triggered:Connect(onCommand)
	end)
	if not ok then
		warn("[Bully] no chat command:", err)
	end
	-- fallback: the old chat event; runCommand ignores the double
	local function hookChat(p: Player)
		p.Chatted:Connect(function(msg)
			local head = string.lower(string.match(msg, "^%s*(%S+)") or "")
			if head == "/bully" or head == "/troll" then
				runCommand(p, msg)
			end
		end)
	end
	Players.PlayerAdded:Connect(hookChat)
	for _, p in Players:GetPlayers() do
		hookChat(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		lastCmd[p] = nil
		adminCache[p] = nil
		ThiefState.tutorialFor[p] = nil
		ThiefState.raidFor[p] = nil
		for _, b in ThiefState.bullies do
			if b.target == p then
				ThiefEnd.finish(b, "Leave")
			end
		end
	end)
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(ThiefState.TICK)
			local now = os.clock()
			local dt = math.clamp(now - last, 0.05, 0.5)
			last = now
			for _, b in ThiefState.bullies do
				local ok2, e = pcall(ThiefBehaviour.step, b, now, dt)
				if not ok2 then
					warn("[Bully]", e)
				end
			end
		end
	end)
end

return BullyService
