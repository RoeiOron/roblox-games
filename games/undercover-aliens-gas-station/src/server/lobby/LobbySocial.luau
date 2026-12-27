--!strict
-- LobbySocial: the lobby's social corner.
--   * a DANCE FLOOR on the east side: step on it and the floor lights up for everybody (attribute DiscoOn on the model);
--     the more people dance, the wilder the lights (client LobbySocial does the visuals and makes you dance)
--   * emote bubbles: Remotes.LobbyEmote (client -> server) puts an emoji over the sender's head for everybody to see
--   * friends: when two friends are in the same lobby, both get a "your friend is here" notice
-- Server side so everything is shared; nothing is saved.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mode = require(ReplicatedStorage.Shared.logic.Mode)
if Mode.get() ~= "Lobby" then
	return nil
end

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Util = require(script.Parent.Parent.util.Util)
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local function remote(name: string): RemoteEvent
	local r = remotes:FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = remotes
	end
	return r :: RemoteEvent
end
local EmoteRemote = remote("LobbyEmote")
local NotifyRemote = remote("Notify")
local lobby = Workspace:WaitForChild("Lobby")

-- the dance floor
local CENTER = Vector3.new(30, 500, 14)
local N, TILE = 4, 3.2
local floor = Instance.new("Model")
floor.Name = "DanceFloor"
local base = Instance.new("Part")
base.Name = "Base"
base.Anchored = true
base.CanCollide = true
base.Size = Vector3.new(N * TILE + 1, 0.4, N * TILE + 1)
base.CFrame = CFrame.new(CENTER + Vector3.new(0, 0.2, 0))
base.Color = Color3.fromRGB(14, 16, 26)
base.Material = Enum.Material.Metal
base.Parent = floor
for ix = 1, N do
	for iz = 1, N do
		local t = Instance.new("Part")
		t.Name = "Tile"
		t.Anchored = true
		t.CanCollide = false
		t.CastShadow = false
		t.Size = Vector3.new(TILE - 0.25, 0.12, TILE - 0.25)
		t.CFrame = CFrame.new(CENTER + Vector3.new((ix - (N + 1) / 2) * TILE, 0.46, (iz - (N + 1) / 2) * TILE))
		t.Color = Color3.fromRGB(40, 50, 70)
		t.Material = Enum.Material.Neon
		t:SetAttribute("Phase", (ix + iz * 2) % 7)
		t.Parent = floor
	end
end
local anchor = Instance.new("Part")
anchor.Name = "SignAnchor"
anchor.Anchored = true
anchor.CanCollide = false
anchor.Transparency = 1
anchor.Size = Vector3.new(1, 1, 1)
anchor.CFrame = CFrame.new(CENTER + Vector3.new(0, 5.5, 0))
anchor.Parent = floor
local gui = Instance.new("BillboardGui")
gui.Adornee = anchor
gui.Size = UDim2.fromScale(9, 3)
gui.LightInfluence = 0
gui.Brightness = 2
gui.MaxDistance = 160
gui.Parent = anchor
local t1 = Instance.new("TextLabel")
t1.Size = UDim2.fromScale(1, 0.55)
t1.BackgroundTransparency = 1
t1.Font = Enum.Font.FredokaOne
t1.TextScaled = true
t1.Text = "🪩 DANCE FLOOR"
t1.TextColor3 = Color3.fromRGB(255, 120, 230)
t1.TextStrokeTransparency = 0
t1.TextStrokeColor3 = Color3.fromRGB(50, 0, 50)
t1.Parent = gui
local t2 = Instance.new("TextLabel")
t2.Position = UDim2.fromScale(0, 0.58)
t2.Size = UDim2.fromScale(1, 0.36)
t2.BackgroundTransparency = 1
t2.Font = Enum.Font.FredokaOne
t2.TextScaled = true
t2.Text = "STEP ON IT WITH YOUR FRIENDS"
t2.TextColor3 = Color3.new(1, 1, 1)
t2.TextStrokeTransparency = 0.2
t2.Parent = gui
floor.PrimaryPart = base
floor.Parent = lobby

local HALF = N * TILE / 2 + 0.5
local function onFloor(root: BasePart): boolean
	local d = root.Position - CENTER
	return math.abs(d.X) <= HALF and math.abs(d.Z) <= HALF and d.Y > -2 and d.Y < 7
end

task.spawn(function()
	while true do
		local count = 0
		for _, plr in Players:GetPlayers() do
			local root = Util.rootOf(plr)
			local on = root ~= nil and onFloor(root :: BasePart)
			if plr:GetAttribute("Dancing") ~= on then
				plr:SetAttribute("Dancing", on)
			end
			if on then
				count += 1
			end
		end
		if floor:GetAttribute("Dancers") ~= count then
			floor:SetAttribute("Dancers", count)
		end
		task.wait(0.4)
	end
end)

-- emote bubbles
local EMOTES: { [string]: string } = { wave = "👋", dance = "💃", laugh = "😂", cheer = "🎉", point = "👉" }
local lastEmote: { [Player]: number } = {}
EmoteRemote.OnServerEvent:Connect(function(plr: Player, name: any)
	if type(name) ~= "string" or not EMOTES[name] then
		return
	end
	local t = os.clock()
	if t - (lastEmote[plr] or 0) < 1 then
		return
	end
	lastEmote[plr] = t
	local root = Util.rootOf(plr)
	if not root then
		return
	end
	local old = root:FindFirstChild("EmoteBubble")
	if old then
		old:Destroy()
	end
	local l = Util.billboard(root :: BasePart, "EmoteBubble", UDim2.fromScale(2.2, 2.2), Vector3.new(0, 4.4, 0), 80)
	l.Text = EMOTES[name]
	task.delay(2.4, function()
		local g = l.Parent and l.Parent.Parent
		if g then
			g:Destroy()
		end
	end)
end)
Players.PlayerRemoving:Connect(function(p)
	lastEmote[p] = nil
end)

-- friends in the same lobby
local function greetFriends(newcomer: Player)
	task.wait(6) -- let the film / the lobby settle first
	for _, other in Players:GetPlayers() do
		if other ~= newcomer and other.Parent and newcomer.Parent then
			local ok, friends = pcall(function()
				return newcomer:IsFriendsWith(other.UserId)
			end)
			if ok and friends then
				NotifyRemote:FireClient(
					newcomer,
					"👋 Your friend "
						.. other.DisplayName
						.. " is in this lobby! Party up, or meet on the dance floor.",
					"ok"
				)
				NotifyRemote:FireClient(
					other,
					"👋 Your friend " .. newcomer.DisplayName .. " just joined the lobby!",
					"ok"
				)
			end
		end
	end
end
Players.PlayerAdded:Connect(function(p)
	task.spawn(greetFriends, p)
end)

return nil
