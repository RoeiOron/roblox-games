--!strict
-- DailyGiftChest: the DAILY GIFT chest in the lobby. Press E: a wheel spins (client DailyWheel), one
-- spin per UTC day, a streak raises the prize (+25% per day up to day 7). The prize is paid into the
-- player's own station when they start it (DailyGift.consumePending in Station).
-- Player attributes DailyReady / DailyStreak drive the sign above the chest (client LobbySocial).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mode = require(ReplicatedStorage.Shared.logic.Mode)
if Mode.get() ~= "Lobby" then
	return nil
end

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local DailyGift = require(script.Parent.Parent.rewards.DailyGift)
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
local SpinRemote = remote("DailySpin") -- server -> client: the result (or "already claimed")
local NotifyRemote = remote("Notify")

local rng = Random.new()
local lobby = Workspace:WaitForChild("Lobby")

-- the chest
local CHEST = Vector3.new(-30, 500, 12)
local model = Instance.new("Model")
model.Name = "DailyChest"

local function part(
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = true
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	if shape then
		p.Shape = shape
	end
	p.Parent = model
	return p
end

local GOLD = Color3.fromRGB(255, 205, 70)
local WOOD = Color3.fromRGB(120, 70, 40)
part(
	"Plinth",
	Vector3.new(9, 0.6, 9),
	CFrame.new(CHEST + Vector3.new(0, 0.3, 0)),
	Color3.fromRGB(30, 36, 48),
	Enum.Material.Metal
)
local ring = part(
	"Ring",
	Vector3.new(0.3, 9.4, 9.4),
	CFrame.new(CHEST + Vector3.new(0, 0.65, 0)) * CFrame.Angles(0, 0, math.rad(90)),
	GOLD,
	Enum.Material.Neon,
	Enum.PartType.Cylinder
)
ring.CanCollide = false
ring.Transparency = 0.25
part("Body", Vector3.new(5, 2.6, 3.2), CFrame.new(CHEST + Vector3.new(0, 1.9, 0)), WOOD, Enum.Material.Wood)
local lid =
	part("Lid", Vector3.new(5.2, 1.2, 3.4), CFrame.new(CHEST + Vector3.new(0, 3.8, 0)), WOOD, Enum.Material.Wood)
part("Band1", Vector3.new(0.5, 3.0, 3.5), CFrame.new(CHEST + Vector3.new(-1.6, 2.0, 0)), GOLD, Enum.Material.Metal)
part("Band2", Vector3.new(0.5, 3.0, 3.5), CFrame.new(CHEST + Vector3.new(1.6, 2.0, 0)), GOLD, Enum.Material.Metal)
local lock =
	part("Lock", Vector3.new(0.9, 1.1, 0.4), CFrame.new(CHEST + Vector3.new(0, 2.9, 1.7)), GOLD, Enum.Material.Neon)
lock.CanCollide = false
local glow = Instance.new("PointLight")
glow.Color = GOLD
glow.Range = 18
glow.Brightness = 2
glow.Parent = lock

-- the sign (text is set per player by the client)
local signAnchor =
	part("SignAnchor", Vector3.new(1, 1, 1), CFrame.new(CHEST + Vector3.new(0, 9, 0)), GOLD, Enum.Material.Neon)
signAnchor.Transparency = 1
signAnchor.CanCollide = false
local gui = Instance.new("BillboardGui")
gui.Name = "Sign"
gui.Adornee = signAnchor
gui.Size = UDim2.fromScale(11, 3.6)
gui.LightInfluence = 0
gui.Brightness = 2
gui.MaxDistance = 160
gui.Parent = signAnchor
local title = Instance.new("TextLabel")
title.Name = "Title"
title.Size = UDim2.fromScale(1, 0.55)
title.BackgroundTransparency = 1
title.Font = Enum.Font.FredokaOne
title.TextScaled = true
title.Text = "🎁 DAILY GIFT"
title.TextColor3 = GOLD
title.TextStrokeTransparency = 0
title.TextStrokeColor3 = Color3.fromRGB(60, 35, 0)
title.Parent = gui
local status = Instance.new("TextLabel")
status.Name = "Status"
status.Position = UDim2.fromScale(0, 0.58)
status.Size = UDim2.fromScale(1, 0.36)
status.BackgroundTransparency = 1
status.Font = Enum.Font.FredokaOne
status.TextScaled = true
status.Text = "PRESS E TO SPIN"
status.TextColor3 = Color3.new(1, 1, 1)
status.TextStrokeTransparency = 0.2
status.Parent = gui

local prompt = Instance.new("ProximityPrompt")
prompt.ActionText = "Spin the daily gift wheel"
prompt.ObjectText = "Daily gift"
prompt.KeyboardKeyCode = Enum.KeyCode.E
prompt.HoldDuration = 0
prompt.MaxActivationDistance = 12
prompt.RequiresLineOfSight = false
prompt.Parent = lid
model.PrimaryPart = model:FindFirstChild("Plinth") :: BasePart
model:ScaleTo(1.5) -- (about the plinth: the chest stays on the floor)
model.Parent = lobby

-- status per player
local function refresh(plr: Player)
	local ready, streak = DailyGift.status(plr.UserId)
	if plr.Parent then
		plr:SetAttribute("DailyStreak", streak)
		plr:SetAttribute("DailyReady", ready)
	end
end
Players.PlayerAdded:Connect(function(p)
	task.spawn(refresh, p)
end)
for _, p in Players:GetPlayers() do
	task.spawn(refresh, p)
end

local busy: { [Player]: boolean } = {}
prompt.Triggered:Connect(function(plr: Player)
	if busy[plr] then
		return
	end
	busy[plr] = true
	task.delay(1.5, function()
		busy[plr] = nil
	end)
	local r = DailyGift.claim(plr.UserId, rng)
	if r == nil then
		NotifyRemote:FireClient(plr, "The gift wheel is asleep right now. Try again in a minute!", "warn")
	elseif r.already then
		SpinRemote:FireClient(plr, { already = true, secs = DailyGift.secondsLeft() })
	else
		SpinRemote:FireClient(plr, r)
		-- the sign flips only after the wheel has stopped (client animation ~6 s)
		task.delay(7, function()
			if plr.Parent then
				plr:SetAttribute("DailyStreak", r.streak)
				plr:SetAttribute("DailyReady", false)
			end
		end)
	end
end)
Players.PlayerRemoving:Connect(function(p)
	busy[p] = nil
end)

return nil
