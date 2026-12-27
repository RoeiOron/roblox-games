--!strict
-- LobbySocial: the emote bar (wave / dance / laugh / cheer / point) and the dance floor visuals.
-- Emotes use Roblox's built-in emote system (Humanoid:PlayEmote); the emoji bubble is made by the
-- server (LobbySocial) so everybody sees it. The disco tiles are coloured locally (nothing
-- replicates).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Lobby" then
	return nil
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local emoteRemote = remotes:WaitForChild("LobbyEmote", 30) :: RemoteEvent?

-- emote bar
local EMOTES =
	{ { "wave", "👋" }, { "dance", "💃" }, { "laugh", "😂" }, { "cheer", "🎉" }, { "point", "👉" } }

local gui = Instance.new("ScreenGui")
gui.Name = "EmoteBar"
gui.ResetOnSpawn = false
gui.DisplayOrder = 30
gui.Parent = player:WaitForChild("PlayerGui")

local bar = Instance.new("Frame")
bar.AnchorPoint = Vector2.new(0.5, 1)
bar.Size = UDim2.fromOffset(#EMOTES * 60 + 12, 66)
bar.BackgroundColor3 = Color3.fromRGB(14, 22, 30)
bar.BackgroundTransparency = 0.25
bar.BorderSizePixel = 0
bar.Parent = gui
Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 18)
local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.VerticalAlignment = Enum.VerticalAlignment.Center
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = bar

-- Roblox's own R15 emote animations (usable by every experience); the alien rigs have no registered emotes, so
-- Humanoid:PlayEmote is tried first and these are the fallback.
local EMOTE_ANIMS: { [string]: string } = {
	wave = "rbxassetid://507770239",
	point = "rbxassetid://507770453",
	dance = "rbxassetid://507771019",
	laugh = "rbxassetid://507770818",
	cheer = "rbxassetid://507770677",
}
local currentTrack: AnimationTrack? = nil
local function playEmote(name: string)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	local h = hum :: Humanoid
	local ok, played = pcall(function()
		return h:PlayEmote(name)
	end)
	if ok and played then
		return
	end
	local id = EMOTE_ANIMS[name]
	local animator = h:FindFirstChildOfClass("Animator")
	if not id or not animator then
		return
	end
	if currentTrack then
		currentTrack:Stop(0.15)
	end
	local anim = Instance.new("Animation")
	anim.AnimationId = id
	local track = (animator :: Animator):LoadAnimation(anim)
	track.Priority = Enum.AnimationPriority.Action
	track.Looped = name == "dance"
	track:Play(0.15)
	currentTrack = track
	-- walking away ends the emote
	local conn: RBXScriptConnection? = nil
	conn = h.Running:Connect(function(speed: number)
		if
			speed > 2 and track.IsPlaying and name ~= "dance"
			or (speed > 2 and name == "dance" and player:GetAttribute("Dancing") ~= true)
		then
			track:Stop(0.2)
			if conn then
				conn:Disconnect()
			end
		end
	end)
	track.Stopped:Connect(function()
		if conn then
			conn:Disconnect()
		end
	end)
end

for order, e in EMOTES do
	local b = Instance.new("TextButton")
	b.Name = e[1]
	b.LayoutOrder = order
	b.Size = UDim2.fromOffset(54, 54)
	b.BackgroundColor3 = Color3.fromRGB(40, 56, 78)
	b.Font = Enum.Font.FredokaOne
	b.TextSize = 30
	b.Text = e[2]
	b.AutoButtonColor = true
	b.Parent = bar
	Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
	b.Activated:Connect(function()
		playEmote(e[1])
		if emoteRemote then
			emoteRemote:FireServer(e[1])
		end
	end)
end

local function place()
	local cam = Workspace.CurrentCamera
	local w = if cam then cam.ViewportSize.X else 1000
	-- narrow screens: lift the bar above the PARTY / INVITE FRIENDS buttons
	bar.Position = if w < 780 then UDim2.new(0.5, 0, 1, -92) else UDim2.new(0.5, 0, 1, -16)
end
place()
local camConn: RBXScriptConnection? = nil
local function hookCam()
	if camConn then
		camConn:Disconnect()
	end
	local cam = Workspace.CurrentCamera
	if cam then
		camConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(place)
	end
end
hookCam()
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	hookCam()
	place()
end)

-- the dance floor
local lobby = Workspace:WaitForChild("Lobby")
local floor = lobby:WaitForChild("DanceFloor", 30)
if not floor then
	return nil
end
local tiles: { BasePart } = {}
local function collect()
	table.clear(tiles)
	for _, c in floor:GetChildren() do
		if c.Name == "Tile" and c:IsA("BasePart") then
			table.insert(tiles, c)
		end
	end
end
collect()
floor.ChildAdded:Connect(function()
	task.defer(collect)
end)

-- standing on the floor = dancing (re-triggered, the built-in emote ends by itself)
task.spawn(function()
	while player.Parent do
		if player:GetAttribute("Dancing") == true then
			if not (currentTrack and currentTrack.IsPlaying) then
				playEmote("dance")
			end
			task.wait(2)
		else
			task.wait(0.5)
		end
	end
end)

RunService.Heartbeat:Connect(function()
	local dancers = tonumber(floor:GetAttribute("Dancers")) or 0
	local t = os.clock()
	local speed = if dancers > 0 then 0.5 + math.min(dancers, 6) * 0.1 else 0.12
	for _, tile in tiles do
		local ph = (tonumber(tile:GetAttribute("Phase")) or 0) / 7
		local hue = (t * speed + ph) % 1
		local val = if dancers > 0 then 1 else 0.35 + 0.15 * math.sin(t * 2 + ph * 6)
		tile.Color = Color3.fromHSV(hue, if dancers > 0 then 0.85 else 0.6, val)
	end
end)

return nil
