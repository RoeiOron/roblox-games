--!strict
-- The spawn point, the welcome board and the two leaderboards.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local InterfaceSettings = require(Shared.settings.Interface)

local Server = script.Parent.Parent
local Parts = require(Server.world.Parts)

local SpawnBuilder = {}
local rgb = Color3.fromRGB
local part = Parts.part

local function boardGui(board: BasePart): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = board
	return gui
end

local function buildSpawnPoint()
	local spawnPoint = workspace:FindFirstChild("SpawnLocation") :: SpawnLocation?
	if not spawnPoint then
		spawnPoint = Instance.new("SpawnLocation")
	end
	local s = spawnPoint :: SpawnLocation
	s.Name = "SpawnLocation"
	s.Anchored = true
	s.Size = Vector3.new(14, 1, 14)
	s.Position = Vector3.new(0, 0.5, 0)
	s.Color = rgb(252, 218, 100)
	s.Material = Enum.Material.SmoothPlastic
	s.Neutral = true
	s.Duration = 0
	s.TopSurface = Enum.SurfaceType.Smooth
	for _, d in ipairs(s:GetChildren()) do
		if d:IsA("Decal") then
			d:Destroy()
		end
	end
	s.Parent = workspace
end

local function buildWelcomeBoard(root: Folder)
	local board = part({
		Name = "Board",
		Size = Vector3.new(16, 6, 0.6),
		CFrame = CFrame.new(0, 7, -14),
		Color = rgb(60, 40, 30),
		Material = Enum.Material.Wood,
		Parent = root,
	})
	local gui = boardGui(board)
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, -40, 1, -20)
	t.Position = UDim2.fromOffset(20, 10)
	t.BackgroundTransparency = 1
	t.Font = InterfaceSettings.FONT_WORLD
	t.TextScaled = true
	t.TextWrapped = true
	t.TextColor3 = rgb(255, 240, 210)
	t.TextStrokeColor3 = rgb(30, 15, 5)
	t.TextStrokeTransparency = 0.4
	t.Text =
		"STEAL & STACK PANCAKES\n🥞 Stack pancakes on the griddles → bank for coins\n🛒 Buy rare pancakes on the red belt\n🍽 Put them on YOUR plate = money every second\n🥘 Slap rivals · 🥷 touch a pancake on their plate to steal · 🔒 lock yours"
	t.Parent = gui
	for side = -1, 1, 2 do
		part({
			Name = "Post",
			Size = Vector3.new(0.8, 8, 0.8),
			Position = Vector3.new(side * 8.6, 4, -14.9),
			Color = rgb(60, 40, 30),
			Material = Enum.Material.Wood,
			Parent = root,
		})
	end
end

local LEADERBOARDS = {
	{ name = "TopBanked", title = "🏆 MOST BANKED", x = -20, turn = 20 },
	{ name = "TopTower", title = "🥞 BEST PLATE (/s)", x = 20, turn = -20 },
}

-- Empty rows; the Leaderboards system fills them.
local function buildLeaderboards(root: Folder)
	for _, def in ipairs(LEADERBOARDS) do
		local board = part({
			Name = def.name,
			Size = Vector3.new(11, 9, 0.6),
			CFrame = CFrame.new(def.x, 5.5, -14) * CFrame.Angles(0, math.rad(def.turn), 0),
			Color = rgb(60, 40, 30),
			Material = Enum.Material.Wood,
			Parent = root,
		})
		local gui = boardGui(board)
		local title = Instance.new("TextLabel")
		title.Name = "Title"
		title.Size = UDim2.new(1, -16, 0, 56)
		title.Position = UDim2.fromOffset(8, 0)
		title.BackgroundTransparency = 1
		title.Font = InterfaceSettings.FONT_WORLD
		title.TextScaled = true
		title.TextColor3 = rgb(255, 205, 70)
		title.Text = def.title
		title.Parent = gui
		for r = 1, 10 do
			local row = Instance.new("TextLabel")
			row.Name = "Row" .. r
			row.Size = UDim2.new(1, -20, 0, 28)
			row.Position = UDim2.fromOffset(10, 56 + (r - 1) * 29)
			row.BackgroundTransparency = 1
			row.Font = InterfaceSettings.FONT_WORLD
			row.TextSize = 22
			row.TextXAlignment = Enum.TextXAlignment.Left
			row.TextColor3 = rgb(255, 240, 210)
			row.Text = ("%d.  ---"):format(r)
			row.Parent = gui
		end
		part({
			Name = "Post",
			Size = Vector3.new(0.8, 10, 0.8),
			CFrame = board.CFrame * CFrame.new(0, -0.5, -0.7),
			Color = rgb(60, 40, 30),
			Material = Enum.Material.Wood,
			Parent = root,
		})
	end
end

function SpawnBuilder.build(root: Folder)
	buildSpawnPoint()
	buildWelcomeBoard(root)
	buildLeaderboards(root)
end

return SpawnBuilder
