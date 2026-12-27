--!strict
--[[
	WorldTreeService — the giant tree in the middle of the map (Workspace.World.WorldTree).
	  • "Tallest Trees" board on its trunk: every player in this server, sorted by tree height.
	  • Milestone: when YOUR tree grows past the World Tree (Config.WorldTree.Height), you get a
	    big banner and everyone in the server is told -> a social "look at me" moment.
	(The seed altar at its roots is handled by PlantService.)

	Everything here is server-side; the board is a SurfaceGui in Workspace, so every client
	sees the same thing without any remote.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)

local WorldTreeService = {}

local notify: RemoteEvent?
local listFrame: Frame?

local function treeStuds(player: Player): number
	local tier = DataService.Get(player, "TreeTier")
	if tier < 1 then
		return 0
	end
	return Config.TreeHeight(tier, DataService.Get(player, "TreeLevel"))
end

local RANK_COLORS = { Color3.fromRGB(255, 215, 60), Color3.fromRGB(220, 225, 235), Color3.fromRGB(230, 150, 80) }

local function refreshBoard()
	if not listFrame then
		return
	end
	local rows = {}
	for _, p in Players:GetPlayers() do
		table.insert(rows, { player = p, studs = treeStuds(p), tier = DataService.Get(p, "TreeTier") })
	end
	table.sort(rows, function(a, b)
		return a.studs > b.studs
	end)

	for _, c in listFrame:GetChildren() do
		if c:IsA("TextLabel") then
			c:Destroy()
		end
	end
	local n = Config.WorldTree.BoardSize
	for i = 1, math.min(#rows, n) do
		local r = rows[i]
		local l = Instance.new("TextLabel")
		l.LayoutOrder = i
		l.Size = UDim2.new(1, 0, 1 / n - 0.012, 0)
		l.BackgroundTransparency = 1
		l.FontFace = Config.FONT
		l.TextScaled = true
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextColor3 = RANK_COLORS[i] or Color3.new(1, 1, 1)
		local crown = r.studs > Config.WorldTree.Height and " 👑" or ""
		if r.tier >= 1 then
			-- each viewer sees their own units: the client rewrites the text (tag "HeightText")
			local prefix = string.format("%d. %s — %s · ", i, r.player.DisplayName, Config.Trees[r.tier].Name)
			l.Text = prefix .. Config.FormatHeight(r.studs) .. crown
			l:SetAttribute("Prefix", prefix)
			l:SetAttribute("HeightStuds", r.studs)
			l:SetAttribute("Suffix", crown)
			CollectionService:AddTag(l, "HeightText")
		else
			l.Text = string.format("%d. %s — 🌱 no tree yet", i, r.player.DisplayName)
		end
		local s = Instance.new("UIStroke")
		s.Thickness = 2.5
		s.Color = Color3.fromRGB(25, 15, 8)
		s.Parent = l
		l.Parent = listFrame
	end
end

-- Call whenever a tree's height changes (ShopService: grow / evolve, PlantService: plant)
function WorldTreeService.OnHeightChanged(player: Player, beforeStuds: number, afterStuds: number)
	local H = Config.WorldTree.Height
	if notify and beforeStuds <= H and afterStuds > H then
		notify:FireClient(player, "👑 Your tree is now TALLER than the World Tree!")
		for _, other in Players:GetPlayers() do
			if other ~= player then
				notify:FireClient(other, "🌳 " .. player.DisplayName .. "'s tree outgrew the World Tree!")
			end
		end
	end
	task.defer(refreshBoard)
end

function WorldTreeService.Start(remotes: Folder)
	notify = remotes:WaitForChild("Notify") :: RemoteEvent
	local tree = workspace.World:FindFirstChild("WorldTree")
	local board = tree and tree:FindFirstChild("Board", true)
	local gui = board and board:FindFirstChild("BoardGui")
	listFrame = gui and gui:FindFirstChild("List") or nil
	if not listFrame then
		warn("[WorldTreeService] Tallest Trees board not found")
	end
	Players.PlayerAdded:Connect(function()
		task.delay(2, refreshBoard)
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(refreshBoard)
	end)
	-- cheap safety net (also catches dev commands / data loads)
	task.spawn(function()
		while true do
			refreshBoard()
			task.wait(10)
		end
	end)
end

return WorldTreeService
