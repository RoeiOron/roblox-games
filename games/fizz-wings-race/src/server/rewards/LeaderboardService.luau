--!strict
-- Global leaderboards: one OrderedDataStore per board in Config.Leaderboards.Boards.
--   Write    a player's stats (Board.Stat of the profile) are written when their data saves: every autosave interval and
--            right before the final save when they leave. Only changed, positive values are written (integers).
--   Refresh  every Config.Leaderboards.RefreshSeconds: the top Scan entries of every board are read; the top Top are drawn
--            on the physical boards (Workspace parts tagged "Leaderboard", attribute BoardType = board key; their SurfaceGui
--            has Row1..RowN with Rank, Avatar, PlayerName, Value). Names and avatar thumbnails are cached.
--   My rank  the position in the RankBoard scan -> session `fizzRank` (0 = not in the scan). HudController shows it on RankLine.
-- DataStores unavailable (Studio without API access) = no reads / writes, the boards keep showing "---".
--   LeaderboardService.Refresh()                          reads every board now and redraws
--   LeaderboardService.Render(boardKey, list)             draws list = { { userId, value } } (best first) on that board
--   LeaderboardService.IsEnabled() -> boolean

local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Formulas: any = require(ReplicatedStorage.Shared.logic.Formulas)
local DataService = require(script.Parent.Parent.data.DataService)
local StateService = require(script.Parent.Parent.data.StateService)

local LeaderboardService = { Priority = 14 }

local LB = Config.Leaderboards
local SAVE = Config.Save

type Entry = { userId: number, value: number }
type Shown = { name: string, value: number, avatar: string }

local stores: { [string]: OrderedDataStore } = {}
local lastWritten: { [Player]: { [string]: number } } = {}
local lastShown: { [string]: { Shown } } = {} -- what each board shows now (re-applied when a board part appears)
local names: { [number]: string } = {}
local avatars: { [number]: string } = {}
local activeWrites = 0
local enabled = false

-- Helpers
local function withRetries(label: string, fn: () -> any): (boolean, any)
	local delay = SAVE.RetryBaseDelay
	local lastError: any = nil
	for attempt = 1, SAVE.Retries do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastError = result
		if attempt < SAVE.Retries then
			task.wait(delay)
			delay *= 2
		end
	end
	warn(`[LeaderboardService] {label} failed: {lastError}`)
	return false, lastError
end

local function nameOf(userId: number): string
	local cached = names[userId]
	if cached then
		return cached
	end
	local online = Players:GetPlayerByUserId(userId)
	if online then
		names[userId] = online.Name
		return online.Name
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	if ok and type(name) == "string" then
		names[userId] = name
		return name
	end
	return LB.NameFallback -- not cached: tried again at the next refresh
end

local function avatarOf(userId: number): string
	local cached = avatars[userId]
	if cached then
		return cached
	end
	local ok, image = pcall(function()
		return (Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100))
	end)
	if ok and type(image) == "string" then
		avatars[userId] = image
		return image
	end
	return ""
end

-- Studio test players (UserId <= 0) and Config.AdminIds (admin-boosted stats) never appear on the public boards
local function excluded(userId: number): boolean
	return userId <= 0 or table.find(Config.AdminIds, userId) ~= nil
end

local function formatValue(boardKey: string, value: number): string
	if boardKey == "Distance" then
		return Format.Meters(value)
	end
	return Format.Number(value)
end

-- Drawing
local function applyToGui(gui: SurfaceGui, boardKey: string, shown: { Shown })
	for i = 1, LB.Top do
		local row = gui:FindFirstChild("Row" .. i)
		if row then
			local entry = shown[i]
			local nameLabel = row:FindFirstChild("PlayerName")
			local valueLabel = row:FindFirstChild("Value")
			local avatar = row:FindFirstChild("Avatar")
			if nameLabel and nameLabel:IsA("TextLabel") then
				nameLabel.Text = if entry then entry.name else Config.MapLabels.LeaderboardEmpty
			end
			if valueLabel and valueLabel:IsA("TextLabel") then
				valueLabel.Text = if entry then formatValue(boardKey, entry.value) else ""
			end
			if avatar and avatar:IsA("ImageLabel") then
				avatar.Image = if entry then entry.avatar else ""
			end
		end
	end
end

local function boardGuis(boardKey: string): { SurfaceGui }
	local found: { SurfaceGui } = {}
	for _, part in ipairs(CollectionService:GetTagged(Config.Tags.Leaderboard)) do
		if part:GetAttribute("BoardType") == boardKey then
			local gui = part:FindFirstChildWhichIsA("SurfaceGui")
			if gui then
				table.insert(found, gui)
			end
		end
	end
	return found
end

function LeaderboardService.Render(boardKey: string, list: { Entry })
	if not LB.Boards[boardKey] then
		return
	end
	local shown: { Shown } = {}
	for i = 1, math.min(LB.Top, #list) do
		local entry = list[i]
		table.insert(shown, { name = nameOf(entry.userId), value = entry.value, avatar = avatarOf(entry.userId) })
	end
	lastShown[boardKey] = shown
	for _, gui in ipairs(boardGuis(boardKey)) do
		applyToGui(gui, boardKey, shown)
	end
end

-- Write
local function writePlayer(player: Player, profile: any)
	if not enabled or excluded(player.UserId) then
		return
	end
	activeWrites += 1
	local written = lastWritten[player]
	if not written then
		written = {}
		lastWritten[player] = written
	end
	for _, key in ipairs(LB.Order) do
		local store = stores[key]
		local stat = tonumber(profile[LB.Boards[key].Stat]) or 0
		local value = math.floor(math.clamp(stat, 0, LB.MaxValue))
		if store and value > 0 and written[key] ~= value then
			local ok = withRetries(`SetAsync {key} {player.Name}`, function()
				store:SetAsync(tostring(player.UserId), value)
				return true
			end)
			if ok then
				written[key] = value
			end
		end
	end
	activeWrites -= 1
end

-- Read
local function fetch(boardKey: string): { Entry }?
	local store = stores[boardKey]
	if not store then
		return nil
	end
	local ok, pages = withRetries(`GetSortedAsync {boardKey}`, function()
		return store:GetSortedAsync(false, LB.Scan)
	end)
	if not ok then
		return nil
	end
	local list: { Entry } = {}
	for _, item in ipairs(pages:GetCurrentPage()) do
		local userId, value = tonumber(item.key), tonumber(item.value)
		if userId and not excluded(userId) and value then
			table.insert(list, { userId = userId, value = value })
		end
	end
	return list
end

local function updateRanks(list: { Entry })
	local rankOf: { [number]: number } = {}
	for i, entry in ipairs(list) do
		rankOf[entry.userId] = i
	end
	for _, player in ipairs(Players:GetPlayers()) do
		local rank = rankOf[player.UserId] or 0
		if StateService.GetSession(player, "fizzRank") ~= rank then
			StateService.SetSession(player, "fizzRank", rank)
		end
	end
end

function LeaderboardService.Refresh()
	if not enabled then
		return
	end
	for _, key in ipairs(LB.Order) do
		local list = fetch(key)
		if list then
			LeaderboardService.Render(key, list)
			if key == LB.RankBoard then
				updateRanks(list)
			end
		end
	end
end

function LeaderboardService.IsEnabled(): boolean
	return enabled
end

-- Lifecycle
function LeaderboardService:Init() end

function LeaderboardService:Start()
	-- a board part that appears later (MapBuilder rebuilt the map) gets what the others show
	CollectionService:GetInstanceAddedSignal(Config.Tags.Leaderboard):Connect(function(part)
		task.defer(function()
			local key = part:GetAttribute("BoardType")
			local gui = part:FindFirstChildWhichIsA("SurfaceGui")
			if type(key) == "string" and gui and lastShown[key] then
				applyToGui(gui, key, lastShown[key])
			end
		end)
	end)

	if DataService.IsSessionOnly() then
		warn("[LeaderboardService] DataStores are unavailable: leaderboards are off this session.")
		return
	end
	for _, key in ipairs(LB.Order) do
		local board = LB.Boards[key]
		local ok, store = pcall(function()
			return DataStoreService:GetOrderedDataStore(board.Store)
		end)
		if ok then
			stores[key] = store
		else
			warn(`[LeaderboardService] Board {key} unavailable: {store}`)
		end
	end
	enabled = next(stores) ~= nil

	-- the final write: right before a player's last save
	DataService.Removing:Connect(function(player, profile)
		writePlayer(player, profile)
		lastWritten[player] = nil
	end)

	-- autosave cadence
	task.spawn(function()
		while true do
			task.wait(SAVE.AutosaveSeconds)
			for _, player in ipairs(Players:GetPlayers()) do
				local profile = DataService.Get(player)
				if profile then
					task.spawn(writePlayer, player, profile)
				end
			end
		end
	end)

	-- reads
	task.spawn(function()
		while true do
			LeaderboardService.Refresh()
			task.wait(Formulas.Seconds(LB.RefreshSeconds))
		end
	end)

	-- a server shutdown must not cut the last writes short (DataService fires Removing right at the start)
	game:BindToClose(function()
		task.wait(1)
		local deadline = os.clock() + 20
		while activeWrites > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return LeaderboardService
