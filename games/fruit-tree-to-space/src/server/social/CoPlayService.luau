--!strict
--[[
	CoPlayService — playing WITH friends pays off (Roblox's algorithm rewards co-play too).

	• FRIEND BOOST: +10% sell value per Roblox friend in this server (max +50%).
	  Player attribute "FriendBoost" = how many friends are here (server-set; FruitService
	  reads it when you sell; the client shows a chip).
	• LIKES: every plot has a "❤Like" prompt at its entrance. One like per player, per
	  tree, per day. Saved: TreeLikes (likes your tree got, all-time), LikesGiven + LikesDay
	  (whose trees you liked today). The count shows on the plot's owner sign.

	SERVER-SIDE VALIDATION: friendships come from Roblox (IsFriendsWith), likes are prompts
	(no remote), you can't like your own tree, daily de-dupe is saved.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local PlotService = require(script.Parent.Parent.plots.PlotService)

local CoPlayService = {}

local friends: { [number]: { [number]: boolean } } = {} -- friends[a][b] = true
local notify: RemoteEvent?
local lastLike: { [Player]: number } = {}

local function say(player: Player, text: string)
	if notify then
		notify:FireClient(player, text)
	end
end

local function recount(player: Player)
	local mine = friends[player.UserId] or {}
	local n = 0
	for _, other in Players:GetPlayers() do
		if other ~= player and mine[other.UserId] then
			n += 1
		end
	end
	player:SetAttribute("FriendBoost", n)
end

local function setFriends(a: Player, b: Player)
	friends[a.UserId] = friends[a.UserId] or {}
	friends[b.UserId] = friends[b.UserId] or {}
	friends[a.UserId][b.UserId] = true
	friends[b.UserId][a.UserId] = true
	recount(a)
	recount(b)
	say(
		a,
		string.format(
			"👥 Your friend %s is here: +%d%% cash!",
			b.DisplayName,
			math.floor(Config.FriendBoost.PerFriend * 100)
		)
	)
	say(
		b,
		string.format(
			"👥 Your friend %s is here: +%d%% cash!",
			a.DisplayName,
			math.floor(Config.FriendBoost.PerFriend * 100)
		)
	)
end

-- Likes
local function today(): number
	return Config.PlayDay(os.time())
end

function CoPlayService.RefreshSign(plot: Model)
	local owner = PlotService.GetOwner(plot)
	local sign = plot:FindFirstChild("SignAnchor")
	local label = sign and sign:FindFirstChild("OwnerSign") and sign.OwnerSign:FindFirstChild("Label")
	if label then
		-- = how many times the owner replanted (Replant 2.0)
		local replants = owner and DataService.Get(owner, "Replants") or 0
		label.Text = owner
				and string.format(
					"%s%s's Tree  ❤️ %d",
					replants > 0 and string.format("⭐%d ", replants) or "",
					owner.DisplayName,
					DataService.Get(owner, "TreeLikes")
				)
			or "Empty Plot"
	end
end

local function onLike(liker: Player, plot: Model)
	local owner = PlotService.GetOwner(plot)
	if not owner or owner == liker then
		return
	end
	local t = os.clock()
	if lastLike[liker] and t - lastLike[liker] < 1 then
		return
	end
	lastLike[liker] = t
	-- daily de-dupe (saved, so rejoining doesn't reset it)
	if DataService.Get(liker, "LikesDay") ~= today() then
		DataService.Set(liker, "LikesDay", today())
		DataService.Set(liker, "LikesGiven", "")
	end
	if DataService.ListHas(liker, "LikesGiven", tostring(owner.UserId)) then
		say(liker, "❤️ You already liked this tree today. Come back tomorrow!")
		return
	end
	DataService.ListAdd(liker, "LikesGiven", tostring(owner.UserId))
	DataService.Add(owner, "TreeLikes", 1)
	CoPlayService.RefreshSign(plot)
	say(liker, "❤️ You liked " .. owner.DisplayName .. "'s tree!")
	say(owner, "❤️ " .. liker.DisplayName .. " liked your tree!")
end

-- a "❤Like" prompt at every plot entrance (runtime plots, built by PlotService)
local function addLikePrompt(plot: Model)
	local center = PlotService.GetCenter(plot)
	local toMarket = (Vector3.new(0, center.Y, 0) - center).Unit
	local anchor = Instance.new("Part")
	anchor.Name = "LikeAnchor"
	anchor.Size = Vector3.new(2, 2, 2)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Position = center + toMarket * (Config.PlotSize / 2 - 4) + Vector3.new(0, Config.PadTop + 3, 0)
	anchor.Parent = plot
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "LikePrompt"
	prompt.ActionText = "❤️ Like this tree"
	prompt.ObjectText = "Show some love"
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor
	prompt.Triggered:Connect(function(player)
		onLike(player, plot)
	end)
end

-- Lifecycle
-- Call after the player got a plot
function CoPlayService.OnPlayerAdded(player: Player)
	player:SetAttribute("FriendBoost", 0)
	local plot = PlotService.GetPlot(player)
	if plot then
		CoPlayService.RefreshSign(plot)
	end
	for _, other in Players:GetPlayers() do
		if other ~= player then
			task.spawn(function()
				local ok, isFriend = pcall(player.IsFriendsWith, player, other.UserId)
				if ok and isFriend and player.Parent and other.Parent then
					setFriends(player, other)
				end
			end)
		end
	end
end

function CoPlayService.Start(remotes: Folder)
	notify = remotes:WaitForChild("Notify") :: RemoteEvent
	for _, plot in PlotService.GetPlots() do
		addLikePrompt(plot)
	end
	Players.PlayerRemoving:Connect(function(player)
		lastLike[player] = nil
		friends[player.UserId] = nil
		for _, list in friends do
			list[player.UserId] = nil
		end
		task.defer(function()
			for _, p in Players:GetPlayers() do
				recount(p)
			end
		end)
	end)
end

return CoPlayService
