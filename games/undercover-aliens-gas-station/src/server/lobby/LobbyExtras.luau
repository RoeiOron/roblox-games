--!strict
-- LobbyExtras: makes the lobby worth staying in for a minute, and shows returning players where they
-- stand.
--   1. Progress: reads each joining player's saved station (read-only, NO lock) and sets the player attributes
--      SavedDay / SavedShip / HasStation / ProgressLoaded; the client (LobbyGuide) shows "CONTINUE - Day N - Ship n/5".
--   2. Lobby humans: 4 wandering "humans" with speech bubbles to troll.
--   3. Every player gets a free Loudspeaker and a Prank Taser in the lobby. They only work on the lobby humans, never on
--      other players (strangers share the lobby).
-- Studio tests: workspace attributes StudioDay / StudioShip fake a saved station.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mode = require(ReplicatedStorage.Shared.logic.Mode)
if Mode.get() ~= "Lobby" then
	return nil
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.settings) :: any
local Weirdos = require(script.Parent.Parent.customers.Appearances)
local Util = require(script.Parent.Parent.util.Util)

local rng = Random.new()

-- 1. Progress
local stationStore: GlobalDataStore? = nil
pcall(function()
	stationStore = DataStoreService:GetDataStore(Config.DataStoreName)
end)

local function loadProgress(plr: Player)
	local day, ship, has = 0, 0, false
	if RunService:IsStudio() and Workspace:GetAttribute("StudioDay") then
		day = tonumber(Workspace:GetAttribute("StudioDay")) or 1
		ship = tonumber(Workspace:GetAttribute("StudioShip")) or 0
		has = true
	elseif stationStore then
		local ok, data = pcall(function()
			return (stationStore :: GlobalDataStore):GetAsync("Station_" .. plr.UserId)
		end)
		if ok and type(data) == "table" and (data.cash ~= nil or data.upgrades ~= nil) then
			day = math.floor(tonumber(data.day) or 1)
			ship = math.floor(tonumber(data.shipParts) or 0)
			has = true
		end
	end
	if plr.Parent then
		plr:SetAttribute("SavedDay", day)
		plr:SetAttribute("SavedShip", math.clamp(ship, 0, Config.ShipPartsMax or 5))
		plr:SetAttribute("HasStation", has)
		plr:SetAttribute("ProgressLoaded", true)
	end
end
Players.PlayerAdded:Connect(function(p)
	task.spawn(loadProgress, p)
end)
for _, p in Players:GetPlayers() do
	task.spawn(loadProgress, p)
end

-- 2. Lobby humans
local FLOOR_Y = 500.2
local BOUNDS = { x = 42, z = 32 }
local folder = Instance.new("Folder")
folder.Name = "LobbyHumans"
folder.Parent = Workspace

local CHATTER = {
	"Nice night. Totally normal planet.",
	"Have you seen a flying saucer? Me neither.",
	"I LOVE this gas station!",
	"Is anyone else hearing a humming?",
	"I am 100% human 👍",
	"Where do I pay for the fuel?",
	"Why is everything green?",
	"I'm just here for the hot dogs.",
	"Do not look behind the globe.",
}
local STARTLE = {
	"😱 WHAT WAS THAT?!",
	"🙀 Who farted?!",
	"😳 Did you hear that?",
	"🫨 My ears!",
	"😵 AAAH!",
	"🤨 Was that the fridge?",
}

type Human = { model: Model, hum: Humanoid, root: BasePart, stunned: boolean }
local humans: { Human } = {}

local function say(root: BasePart, text: string, seconds: number)
	local old = root:FindFirstChild("Say")
	if old then
		old:Destroy()
	end
	local l = Util.billboard(root, "Say", UDim2.fromScale(3.2, 1.4), Vector3.new(0, 3.8, 0), 70)
	l.Text = text
	task.delay(seconds, function()
		local g = l.Parent and l.Parent.Parent
		if g then
			g:Destroy()
		end
	end)
end

local function randomSpot(): Vector3
	return Vector3.new(rng:NextNumber(-BOUNDS.x, BOUNDS.x), FLOOR_Y, rng:NextNumber(-BOUNDS.z, BOUNDS.z))
end

local function wander(h: Human)
	local nextTalk = os.clock() + rng:NextNumber(3, 9)
	while h.model.Parent do
		if h.stunned or h.hum.Health <= 0 then
			task.wait(0.3)
		else
			local to = randomSpot()
			h.hum:MoveTo(to)
			local t0 = os.clock()
			while h.model.Parent and not h.stunned and os.clock() - t0 < 7 and (h.root.Position - to).Magnitude > 3 do
				if os.clock() > nextTalk then
					nextTalk = os.clock() + rng:NextNumber(9, 16)
					say(h.root, CHATTER[rng:NextInteger(1, #CHATTER)], 3.5)
				end
				task.wait(0.3)
			end
			task.wait(rng:NextNumber(0.5, 3))
		end
	end
end

local function spawnHuman(i: number)
	local m = Weirdos.make(rng)
	m.Name = "LobbyHuman"
	local hum = m:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart
	hum.WalkSpeed = 9
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	m:SetAttribute("LobbyHuman", true)
	m:PivotTo(CFrame.new(Vector3.new(-30 + i * 20, FLOOR_Y, 8)))
	m.Parent = folder
	root:SetNetworkOwner(nil)
	Weirdos.animate(m)
	local h: Human = { model = m, hum = hum, root = root, stunned = false }
	table.insert(humans, h)
	task.spawn(wander, h)
end
for i = 1, 4 do
	task.spawn(spawnHuman, i)
end

-- 3. Free gadgets (lobby humans only)
local NOISES: { { any } } = { { "Honk", 0.55 }, { "Honk", 1 }, { "Honk", 1.8 }, { "Puke", 1.5 }, { "Puke", 0.7 } }
local ZAP_SOUND = "rbxassetid://9114238479"
local lastUse: { [Player]: number } = {}

local function rootOf(plr: Player): BasePart?
	return Util.rootOf(plr)
end

local function playAt(root: BasePart, soundId: string, speed: number, volume: number)
	local s = Instance.new("Sound")
	s.SoundId = soundId
	s.Volume = volume
	s.PlaybackSpeed = speed
	s.RollOffMaxDistance = 140
	s.Parent = root
	s:Play()
	task.delay(4, function()
		s:Destroy()
	end)
end

local function blast(plr: Player)
	local t = os.clock()
	if t - (lastUse[plr] or 0) < 3 then
		return
	end
	local root = rootOf(plr)
	if not root then
		return
	end
	lastUse[plr] = t
	local pick = NOISES[rng:NextInteger(1, #NOISES)]
	local id = (Config.Sfx or {})[pick[1]]
	if id then
		playAt(root, "rbxassetid://" .. tostring(id), pick[2], 1)
	end
	say(root, "📢 BLAAARP!", 1.4)
	for _, h in humans do
		if h.model.Parent and (h.root.Position - root.Position).Magnitude <= 45 then
			h.hum.Jump = true
			say(h.root, STARTLE[rng:NextInteger(1, #STARTLE)], 2.4)
		end
	end
end

local function zap(plr: Player)
	local t = os.clock()
	if t - (lastUse[plr] or 0) < 2 then
		return
	end
	local root = rootOf(plr)
	if not root then
		return
	end
	lastUse[plr] = t
	local best: Human? = nil
	local bestD = 14
	for _, h in humans do
		if h.model.Parent and not h.stunned then
			local to = h.root.Position - root.Position
			local d = to.Magnitude
			if d <= bestD and (d < 3 or to.Unit:Dot(root.CFrame.LookVector) > 0.25) then
				best, bestD = h, d
			end
		end
	end
	if not best then
		playAt(root, ZAP_SOUND, 1.6, 0.4)
		return
	end
	local h = best :: Human
	h.stunned = true
	h.hum.PlatformStand = true
	h.root.AssemblyLinearVelocity += (h.root.Position - root.Position).Unit * 14 + Vector3.new(0, 16, 0)
	h.root.AssemblyAngularVelocity = Vector3.new(rng:NextNumber(-7, 7), 0, rng:NextNumber(-7, 7))
	playAt(h.root, ZAP_SOUND, 1, 0.7)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(Color3.fromRGB(120, 220, 255), Color3.fromRGB(255, 255, 140))
	pe.LightEmission = 1
	pe.Size = NumberSequence.new(0.5, 0)
	pe.Lifetime = NumberRange.new(0.2, 0.4)
	pe.Rate = 60
	pe.Speed = NumberRange.new(6, 10)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Parent = h.root
	say(h.root, "⚡ BZZZT!", 1.8)
	task.delay(1.6, function()
		pe:Destroy()
		h.stunned = false
		if h.hum.Parent then
			h.hum.PlatformStand = false
			h.hum:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end)
end

local function giveTools(plr: Player)
	local bp = plr:WaitForChild("Backpack", 10)
	if not bp then
		return
	end
	local function make(name: string, tip: string, fn: (Player) -> ())
		if bp:FindFirstChild(name) or (plr.Character and plr.Character:FindFirstChild(name)) then
			return
		end
		local tool = Instance.new("Tool")
		tool.Name = name
		tool.ToolTip = tip
		tool.RequiresHandle = false
		tool.CanBeDropped = false
		if name == "Prank Taser" then
			pcall(function()
				require(script.Parent.Parent.gadgets.TaserModel).addTo(tool, plr:GetAttribute("TaserSkin") :: string?)
			end)
		end
		tool.Activated:Connect(function()
			fn(plr)
		end)
		tool.Parent = bp
	end
	make("Loudspeaker", "📢 Blast a silly noise: the lobby humans jump", blast)
	make("Prank Taser", "⚡ Zap a lobby human (aim and click)", zap)
end

Players.PlayerAdded:Connect(function(p)
	p.CharacterAdded:Connect(function()
		task.wait(0.5)
		giveTools(p)
	end)
end)
for _, p in Players:GetPlayers() do
	p.CharacterAdded:Connect(function()
		task.wait(0.5)
		giveTools(p)
	end)
	if p.Character then
		task.spawn(giveTools, p)
	end
end
Players.PlayerRemoving:Connect(function(p)
	lastUse[p] = nil
end)

-- tip for returning players, once, after they had a moment to look around
Players.PlayerAdded:Connect(function(p)
	task.delay(25, function()
		if p.Parent and p:GetAttribute("HasStation") == true and not p:GetAttribute("Teleporting") then
			local nr = ReplicatedStorage:FindFirstChild("Remotes")
				and (ReplicatedStorage.Remotes :: any):FindFirstChild("Notify")
			if nr then
				(nr :: RemoteEvent):FireClient(
					p,
					"😈 Psst: keys 1 and 2 are a Loudspeaker and a Prank Taser. Prank the humans, spin the 🎁 DAILY GIFT, or hit the 🪩 dance floor!",
					"info"
				)
			end
		end
	end)
end)

return nil
