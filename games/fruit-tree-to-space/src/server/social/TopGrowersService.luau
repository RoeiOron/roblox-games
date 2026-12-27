--!strict
--[[
	TopGrowersService — the ALL-SERVERS "Top Growers" board on the World Tree.

	Score = Config.GrowerScore(tier, level, replants) (Replants x 50 + (tier - 1) x 5 + level), kept
	in an OrderedDataStore (Config.TopGrowers.Store), key = UserId. It only goes up with progress.
	• SAVE: every SaveEvery seconds for players whose score changed, and once more when they
	  leave (the score is read right away, the write happens in the background).
	• BOARD: a copy of the "Tallest Trees" board (WorldTree.Leaderboard) on the other side of the
	  trunk, facing the seed altar. Every RefreshEvery seconds it shows the top Size players of ALL
	  servers: "1. Name — Galaxy Tree Lv 5 · 2". Names are cached (one web call per player).
	If the DataStore is down the board just keeps its last rows (all calls are pcall'd).
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)

local TopGrowersService = {}

local T = Config.TopGrowers
local store: OrderedDataStore? = nil
local saved: { [number]: number } = {} -- UserId -> last score written
local names: { [number]: string } = {}
local listFrame: Frame? = nil
local RANK_COLORS = { Color3.fromRGB(255, 215, 60), Color3.fromRGB(220, 225, 235), Color3.fromRGB(230, 150, 80) }

local function scoreOf(player: Player): number
	return Config.GrowerScore(
		DataService.Get(player, "TreeTier") or 0,
		DataService.Get(player, "TreeLevel") or 1,
		DataService.Get(player, "Replants") or 0
	)
end

local function write(userId: number, score: number)
	if not store or score <= 0 or saved[userId] == score then
		return
	end
	if game:GetService("RunService"):IsStudio() and game:GetService("ServerStorage"):GetAttribute("TestSaveKey") then
		return -- STUDIO QA on a test save (DataService): don't put its score on the real board
	end
	local ok = pcall(function()
		(store :: OrderedDataStore):SetAsync(tostring(userId), math.floor(score))
	end)
	if ok then
		saved[userId] = score
	end
end

local function nameOf(userId: number): string
	if names[userId] then
		return names[userId]
	end
	local p = Players:GetPlayerByUserId(userId)
	if p then
		names[userId] = p.DisplayName
		return p.DisplayName
	end
	-- display names, like the in-server boards (username only as a fallback)
	local okInfo, infos = pcall(function()
		return game:GetService("UserService"):GetUserInfosByUserIdsAsync({ userId })
	end)
	if okInfo and infos and infos[1] and infos[1].DisplayName then
		names[userId] = infos[1].DisplayName
		return names[userId]
	end
	local ok, n = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	names[userId] = ok and n or ("Player " .. userId)
	return names[userId]
end

local function row(i: number, text: string, color: Color3)
	local l = Instance.new("TextLabel")
	l.LayoutOrder = i
	l.Size = UDim2.new(1, 0, 1 / T.Size - 0.012, 0)
	l.BackgroundTransparency = 1
	l.FontFace = Config.FONT
	l.TextScaled = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextColor3 = color
	l.Text = text
	local s = Instance.new("UIStroke")
	s.Thickness = 2.5
	s.Color = Color3.fromRGB(25, 15, 8)
	s.Parent = l
	l.Parent = listFrame
end

local function refreshBoard()
	if not store or not listFrame then
		return
	end
	local ok, pages = pcall(function()
		return (store :: OrderedDataStore):GetSortedAsync(false, T.Size)
	end)
	if not ok or not pages then
		return
	end
	local entries = pages:GetCurrentPage()
	local rows = {}
	for i, e in entries do
		local userId = tonumber(e.key)
		local score = tonumber(e.value) or 0
		if userId and score > 0 then
			local replants, tier, level = Config.GrowerFromScore(score)
			local tree = Config.Trees[math.clamp(tier, 1, Config.MaxTier)]
			table.insert(
				rows,
				string.format(
					"%d. %s — %s Lv %d%s",
					i,
					nameOf(userId),
					tree.Name,
					level,
					replants > 0 and (" · 🔄 " .. replants) or ""
				)
			)
		end
	end
	for _, c in listFrame:GetChildren() do
		if c:IsA("TextLabel") then
			c:Destroy()
		end
	end
	if #rows == 0 then
		row(1, "🌱 Be the first Top Grower!", Color3.new(1, 1, 1))
	end
	for i, text in rows do
		row(i, text, RANK_COLORS[i] or Color3.new(1, 1, 1))
	end
end

-- a copy of the Tallest Trees board, turned to the other side of the trunk (toward the seed altar)
local function buildBoard()
	local src = workspace.World:FindFirstChild("WorldTree") and workspace.World.WorldTree:FindFirstChild("Leaderboard")
	if not src then
		warn("[TopGrowers] WorldTree.Leaderboard not found: no board")
		return
	end
	local old = src.Parent:FindFirstChild("TopGrowersBoard")
	if old then
		old:Destroy()
	end
	local b = src:Clone()
	b.Name = "TopGrowersBoard"
	b:PivotTo(CFrame.Angles(0, math.pi, 0) * src:GetPivot())
	b.Parent = src.Parent
	local gui = b:FindFirstChild("BoardGui", true)
	local title = gui and gui:FindFirstChild("Title")
	if title and title:IsA("TextLabel") then
		title.Text = "🌍 Top Growers · all servers"
	end
	listFrame = gui and gui:FindFirstChild("List") or nil
	if listFrame then
		for _, c in listFrame:GetChildren() do
			if c:IsA("TextLabel") then
				c:Destroy()
			end
		end
		row(1, "⏳ Loading...", Color3.new(1, 1, 1))
	end
end

function TopGrowersService.Start()
	pcall(function()
		store = DataStoreService:GetOrderedDataStore(T.Store)
	end)
	buildBoard()
	-- the score on leaving: read now (the data is about to go), write in the background
	DataService.BeforeRelease(function(player)
		local userId, score = player.UserId, scoreOf(player)
		task.spawn(write, userId, score)
	end)
	task.spawn(function()
		task.wait(8)
		refreshBoard()
		local sinceRefresh = 0
		while true do
			task.wait(T.SaveEvery)
			for _, p in Players:GetPlayers() do
				local ok, score = pcall(scoreOf, p)
				if ok then
					write(p.UserId, score)
				end
			end
			sinceRefresh += T.SaveEvery
			if sinceRefresh >= T.RefreshEvery then
				sinceRefresh = 0
				refreshBoard()
			end
		end
	end)
end

-- Studio test hook: write my score + redraw the board now
function TopGrowersService.DevRefresh(player: Player): string
	write(player.UserId, scoreOf(player))
	refreshBoard()
	return "score " .. scoreOf(player)
end

return TopGrowersService
