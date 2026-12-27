--!strict
--[[
	FunnelService — WHERE do players stop? (Creator Hub > Analytics > Funnels)

	Two funnels, both driven by the player's data attributes (no other script needs to call us):
	  1. ONBOARDING (Roblox's built-in onboarding funnel), the road to the first Evolve:
	     Joined -> Grew sapling -> First fruit -> First sell -> Tree Lv2 -> Lv3 -> Lv4 -> Lv5 -> First Evolve
	  2. "TreeProgress" (one-time funnel): one step per tree reached, Apple ... Galaxy, then First Replant.
	  3. "Lv2toLv3": Tree Lv2 -> Climbed tree -> Picked high fruit -> Sold again -> Can afford Lv3 ->
	  Tree Lv3. Only on the first tree (Apple, never replanted), only while you're at Lv2.

	Only players who START FRESH after this went live are tracked (data key FunnelV1 = 1, set when a
	brand-new save joins), so old players don't pollute the charts. Their steps keep counting in later
	sessions too. Roblox only keeps the FIRST time each step is logged, so re-logging is harmless.

	Roblox only records these from LIVE servers (not Studio); in Studio we just print the steps.
]]

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local PlotService = require(script.Parent.Parent.plots.PlotService)

local FunnelService = {}

local IS_STUDIO = RunService:IsStudio()

-- onboarding steps (order matters: Roblox treats a later step as "earlier ones done")
local ONBOARD = {
	"Joined", -- 1
	"Grew sapling", -- 2
	"First fruit", -- 3
	"First sell", -- 4
	"Tree Lv2", -- 5
	"Tree Lv3", -- 6
	"Tree Lv4", -- 7
	"Tree Lv5", -- 8
	"First Evolve", -- 9
}

local logged: { [Player]: { [string]: boolean } } = {}

local function onboard(player: Player, step: number)
	local done = logged[player]
	if not done or done["o" .. step] then
		return
	end
	done["o" .. step] = true
	if IS_STUDIO then
		print("[Funnel] onboarding", step, ONBOARD[step], player.Name)
		return
	end
	pcall(AnalyticsService.LogOnboardingFunnelStepEvent, AnalyticsService, player, step, ONBOARD[step])
end

local function progress(player: Player, step: number, name: string)
	local done = logged[player]
	if not done or done["p" .. step] then
		return
	end
	done["p" .. step] = true
	if IS_STUDIO then
		print("[Funnel] TreeProgress", step, name, player.Name)
		return
	end
	pcall(AnalyticsService.LogFunnelStepEvent, AnalyticsService, player, "TreeProgress", nil, step, name)
end

-- 3. Lv2 -> Lv3, step by step
local LV23 = { "Tree Lv2", "Climbed tree", "Picked high fruit", "Sold again", "Can afford Lv3", "Tree Lv3" }
local function lv23(player: Player, step: number)
	local done = logged[player]
	if not done or done["m" .. step] then
		return
	end
	done["m" .. step] = true
	if IS_STUDIO then
		print("[Funnel] Lv2toLv3", step, LV23[step], player.Name)
		return
	end
	pcall(AnalyticsService.LogFunnelStepEvent, AnalyticsService, player, "Lv2toLv3", nil, step, LV23[step])
end
local function atLv2(player: Player): boolean
	return (DataService.Get(player, "TreeTier") or 0) == 1
		and (DataService.Get(player, "TreeLevel") or 1) == 2
		and (DataService.Get(player, "Replants") or 0) == 0
end
-- up your own trunk (a jump never gets 14 studs up)
local function upHigh(player: Player): boolean
	local plot = PlotService.GetPlot(player)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not (plot and root) then
		return false
	end
	local c = PlotService.GetCenter(plot)
	local base = plot:GetAttribute("TrunkBottomY") or c.Y
	local flat = Vector3.new(root.Position.X - c.X, 0, root.Position.Z - c.Z).Magnitude
	return flat < (plot:GetAttribute("TrunkRadius") or 4) + 8 and root.Position.Y > base + 14
end

-- everything we can tell from the current data
local function check(player: Player)
	if not logged[player] or not player.Parent then
		return
	end
	local tier = DataService.Get(player, "TreeTier") or 0
	local level = DataService.Get(player, "TreeLevel") or 1
	local replants = DataService.Get(player, "Replants") or 0

	-- onboarding (only while it's still the first tree)
	if replants == 0 then
		if tier >= 1 then
			onboard(player, 2)
		end
		if tier >= 2 then
			for s = 3, 9 do
				onboard(player, s)
			end
		elseif tier == 1 then
			for lv = 2, math.min(level, 5) do
				onboard(player, 3 + lv)
			end -- Lv2 = step 5 ... Lv5 = step 8
			if level == 2 then
				lv23(player, 1)
			end
		end
	end

	-- one step per tree reached
	if tier >= 1 then
		for t = 1, math.min(tier, Config.MaxTier) do
			progress(player, t, Config.Trees[t].Name)
		end
	end
	if replants > 0 then
		progress(player, Config.MaxTier + 1, "First Replant")
	end
end

function FunnelService.OnPlayerAdded(player: Player)
	-- a brand-new save (no tree, never replanted) joins: track this player from now on
	local fresh = (DataService.Get(player, "TreeTier") or 0) == 0 and (DataService.Get(player, "Replants") or 0) == 0
	if fresh and DataService.Get(player, "FunnelV1") ~= 1 then
		DataService.Set(player, "FunnelV1", 1)
	end
	if DataService.Get(player, "FunnelV1") ~= 1 then
		return -- an older save: not tracked
	end
	logged[player] = {}
	onboard(player, 1)
	check(player)
	for _, attr in { "TreeTier", "TreeLevel", "Replants" } do
		player:GetAttributeChangedSignal(attr):Connect(function()
			check(player)
		end)
	end
	-- Lv2 -> Lv3: the Grow from Lv2 (only seen live, so an older Lv3+ save never counts)
	local lastLevel = DataService.Get(player, "TreeLevel") or 1
	player:GetAttributeChangedSignal("TreeLevel"):Connect(function()
		local lv = DataService.Get(player, "TreeLevel") or 1
		if
			lastLevel == 2
			and lv >= 3
			and (DataService.Get(player, "TreeTier") or 0) == 1
			and (DataService.Get(player, "Replants") or 0) == 0
		then
			lv23(player, 6)
		end
		lastLevel = lv
	end)
	player:GetAttributeChangedSignal("Coins"):Connect(function()
		if atLv2(player) and (DataService.Get(player, "Coins") or 0) >= Config.GrowCost(1, 2) then
			lv23(player, 5)
		end
	end)
	-- first fruit + first sell: the basket count goes up, then back to 0 when you sell
	local lastCount = DataService.Get(player, "FruitCount") or 0
	player:GetAttributeChangedSignal("FruitCount"):Connect(function()
		local n = DataService.Get(player, "FruitCount") or 0
		if (DataService.Get(player, "Replants") or 0) == 0 then
			if n > 0 then
				onboard(player, 3)
			end
			if n == 0 and lastCount > 0 then
				onboard(player, 4)
			end
		end
		if atLv2(player) then
			if n > lastCount and upHigh(player) then
				lv23(player, 3)
			end
			if n == 0 and lastCount > 0 then
				lv23(player, 4)
			end
		end
		lastCount = n
	end)
end

function FunnelService.Start()
	Players.PlayerRemoving:Connect(function(p)
		logged[p] = nil
	end)
	-- Lv2 -> Lv3 step 2: up your own trunk (checked once a second)
	task.spawn(function()
		while true do
			task.wait(1)
			for player, done in logged do
				if not done.m2 and done.m1 and player.Parent and atLv2(player) and upHigh(player) then
					lv23(player, 2)
				end
			end
		end
	end)
end

return FunnelService
