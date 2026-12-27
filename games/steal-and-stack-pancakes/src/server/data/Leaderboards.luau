--!strict
-- The two boards at spawn: most pancakes banked and best plate, across every server.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local Server = script.Parent.Parent
local PlayerData = require(Server.data.PlayerData)
local Profile = require(Server.data.Profile)

local REFRESH = 90 -- seconds; each refresh costs one write per player and one read per board
local ROWS = 10

type Board = { name: string, store: string, value: (Profile.Profile) -> number }
local BOARDS: { Board } = {
	{
		name = "TopBanked",
		store = "LB_Banked_v1",
		value = function(p)
			return math.floor(p.TotalBanked)
		end,
	},
	{
		name = "TopTower",
		store = "LB_Tower_v1",
		value = function(p)
			return math.floor(PlayerData.plateIncome(p))
		end,
	},
}

local Leaderboards = {}
local stores: { [string]: OrderedDataStore } = {}
local nameCache: { [number]: string } = {}

local function displayName(userId: number): string
	if nameCache[userId] then
		return nameCache[userId]
	end
	local online = Players:GetPlayerByUserId(userId)
	local name = online and online.DisplayName
	if not name then
		local ok, n = pcall(function()
			return Players:GetNameFromUserIdAsync(userId)
		end)
		name = if ok then n else "???"
	end
	nameCache[userId] = name :: string
	return name :: string
end

local function short(n: number): string
	if n >= 1e6 then
		return ("%.1fM"):format(n / 1e6)
	elseif n >= 1e4 then
		return ("%.1fK"):format(n / 1e3)
	end
	return tostring(n)
end

local function writeScores(board: Board, store: OrderedDataStore)
	for _, player in ipairs(Players:GetPlayers()) do
		local profile = PlayerData.getProfile(player)
		local score = if profile then board.value(profile) else 0
		if score > 0 then
			pcall(function()
				store:SetAsync(tostring(player.UserId), score)
			end)
		end
	end
end

local function showScores(board: Board, store: OrderedDataStore)
	local ok, pages = pcall(function()
		return store:GetSortedAsync(false, ROWS)
	end)
	local map = workspace:FindFirstChild("Map")
	local sign = map and map:FindFirstChild(board.name)
	local gui = sign and sign:FindFirstChildOfClass("SurfaceGui")
	if not ok or not gui then
		return
	end
	local top = pages:GetCurrentPage()
	for r = 1, ROWS do
		local row = gui:FindFirstChild("Row" .. r) :: TextLabel?
		local entry = top[r]
		if row and entry then
			row.Text = ("%d.  %s  —  %s"):format(r, displayName(tonumber(entry.key) or 0), short(entry.value))
		elseif row then
			row.Text = ("%d.  ---"):format(r)
		end
	end
end

function Leaderboards.init()
	for _, board in ipairs(BOARDS) do
		local ok, store = pcall(function()
			return DataStoreService:GetOrderedDataStore(board.store)
		end)
		if ok then
			stores[board.name] = store
		else
			warn("[Leaderboards] store unavailable:", store)
		end
	end
	task.spawn(function()
		task.wait(8)
		while true do
			for _, board in ipairs(BOARDS) do
				local store = stores[board.name]
				if store then
					pcall(writeScores, board, store)
					pcall(showScores, board, store)
				end
			end
			task.wait(REFRESH)
		end
	end)
end

return Leaderboards
