--!strict
-- LobbyIntro: brand-new players watch the story intro the moment they join, IN the lobby server, then
-- stay in the lobby and press SOLO. The film (Client.Intro) needs the real gas station map, which
-- lobby servers keep parked, so the map is brought out only while somebody watches, and the player's
-- streaming focus is moved to the crash site. introSeen is saved to the same DataStore field the
-- station server reads (CrewProgress), so the intro never plays twice.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mode = require(ReplicatedStorage.Shared.logic.Mode)
if Mode.get() ~= "Lobby" then
	return nil
end

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.settings) :: any
local Funnel = require(script.Parent.Parent.analytics.Funnel)

local remotes = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage
local Remote = remotes:FindFirstChild("Arrival") :: RemoteEvent?
if not Remote then
	local r = Instance.new("RemoteEvent")
	r.Name = "Arrival"
	r.Parent = remotes
	Remote = r
end
local Arrival = Remote :: RemoteEvent

local crewStore: DataStore? = nil
pcall(function()
	crewStore = DataStoreService:GetDataStore(Config.CrewStore)
end)

-- true = never saw the intro, false = saw it, nil = can't tell (DataStore trouble: show nothing)
local function isNewPlayer(plr: Player): boolean?
	if RunService:IsStudio() then
		return workspace:GetAttribute("StudioIntro") == true -- Studio has no DataStore: opt in to test the film
	end
	local s = crewStore
	if not s then
		return nil
	end
	local ok, data = pcall(function()
		return (s :: DataStore):GetAsync(tostring(plr.UserId))
	end)
	if not ok then
		return nil
	end
	if type(data) ~= "table" then
		return true
	end
	local tag = Config.ResetSaves and Config.ResetSaves[plr.UserId]
	if tag and data._reset ~= tag then
		return true
	end
	return data.introSeen ~= true
end

local function markSeen(plr: Player)
	local s = crewStore
	if not s then
		return
	end
	pcall(function()
		(s :: DataStore):UpdateAsync(tostring(plr.UserId), function(old)
			local t = if type(old) == "table" then old else {}
			local tag = Config.ResetSaves and Config.ResetSaves[plr.UserId]
			if tag and t._reset ~= tag then
				-- the one-time wipe the station server would have done on its first save
				t.earned, t.paidLevel, t.bank, t._reset = 0, 1, 0, tag
			end
			t.introSeen = true
			return t
		end)
	end)
end

-- the gas station map comes out of storage while at least one player watches the film
local parked = ServerStorage:WaitForChild("ParkedMap")
local watchers = 0
local function stationOut(): Instance?
	local st = workspace:FindFirstChild("Station")
	if st then
		return st
	end
	local p = parked:FindFirstChild("Station")
	if p then
		p.Parent = workspace
	end
	return p
end
local function stationAway()
	task.delay(6, function()
		if watchers == 0 then
			local st = workspace:FindFirstChild("Station")
			if st then
				st.Parent = parked
			end
		end
	end)
end

local ready: { [Player]: boolean } = {}
local waiting: { [Player]: boolean } = {}
local skippedBy: { [Player]: boolean } = {}
Arrival.OnServerEvent:Connect(function(plr, msg)
	if type(msg) ~= "table" then
		return
	end
	if msg.stage == "ready" then
		ready[plr] = true
	elseif msg.stage == "introDone" and waiting[plr] then
		waiting[plr] = nil
		skippedBy[plr] = msg.skipped == true
	end
end)

local function run(plr: Player)
	local new = isNewPlayer(plr)
	if new ~= true or not plr.Parent then
		return
	end
	local char = plr.Character or plr.CharacterAdded:Wait()
	local root = char:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not root then
		return
	end
	watchers += 1
	local st = stationOut()
	local focus = st and st:FindFirstChild("CrashSite") and (st :: any).CrashSite:FindFirstChild("CrashSpawn")
	if focus and focus:IsA("BasePart") then
		plr.ReplicationFocus = focus
	end
	-- wait for the client script to be listening
	local t0 = os.clock()
	while plr.Parent and not ready[plr] and os.clock() - t0 < 20 do
		task.wait(0.2)
	end
	if plr.Parent and ready[plr] then
		root.Anchored = true -- stand still in the lobby while the film plays
		waiting[plr] = true
		Arrival:FireClient(plr, { stage = "intro" })
		local t1 = os.clock()
		while plr.Parent and waiting[plr] and os.clock() - t1 < 120 do
			task.wait(0.2)
		end
		waiting[plr] = nil
		if plr.Parent then
			markSeen(plr)
			Funnel.step(plr, "intro")
			if skippedBy[plr] then
				Funnel.event(plr, "IntroSkipped")
			end
			plr:SetAttribute("IntroSeen", true)
		end
	end
	skippedBy[plr] = nil
	if plr.Parent then
		plr.ReplicationFocus = nil
		if root.Parent then
			root.Anchored = false
		end
		local nr = remotes:FindFirstChild("Notify") :: RemoteEvent?
		if nr then
			nr:FireClient(plr, "Welcome, alien! Your gas station is waiting...", "ok")
		end
		-- the lobby leaks players: whoever just watched the film gets a 5 s "launching your game" countdown
		-- (with CANCEL). Matchmaker listens for the attribute and runs it.
		task.delay(0.5, function()
			if plr.Parent and not plr:GetAttribute("Teleporting") then
				plr:SetAttribute("AutoStartSolo", true)
				Funnel.event(plr, "AutoStartSolo")
			end
		end)
	end
	watchers -= 1
	if watchers == 0 then
		stationAway()
	end
end

Players.PlayerAdded:Connect(function(p)
	task.spawn(run, p)
end)
for _, p in Players:GetPlayers() do
	task.spawn(run, p)
end
Players.PlayerRemoving:Connect(function(p)
	ready[p], waiting[p], skippedBy[p] = nil, nil, nil
end)

return nil
