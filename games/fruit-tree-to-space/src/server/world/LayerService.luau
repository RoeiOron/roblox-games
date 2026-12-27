--!strict
--[[
	LayerService — the glass floors ("layers") stacked above the map.

	Workspace.World.Layers.<Sky|Space> each have: Glass tiles, a Plaza + Market
	(Sell / Replant work like on the ground, other stalls are new), and around every
	tree a landing Ring with a HoleCap and an elevator pad.

	  • HoleCap: when your tree does NOT reach a floor, the hole around it is covered
	    with glass so nobody falls through. When it does, the cap disappears and the
	    trunk goes through the floor (climb up and step off onto the ring).
	  • Elevator ("Travel" remote): go to any UNLOCKED floor, arriving next to your own tree. The
	  client (Elevator) shows the floor picker when you use an "ElevatorPrompt". SERVER-SIDE
	  VALIDATION: the floor number is checked against your saved Layer, you must be standing next to
	  an elevator pad, and travel is rate limited. Only YOUR elevator pads (on your plot / your
	  rings) work for you.
	  • Unlock: evolving into a layer's first tree (Cloud Tree, Moon Tree).
	  • A floor you haven't unlocked is CLOSED: the client won't climb into it (not even on a
	  friend's tall tree), and if you get there anyway you're sent back down to your highest floor
	  ("StopClimb" remote first, so the client lets go of the trunk).
	  • FLOORS VISITED: the first time you stand on a floor, it's added to your
	    FloorsVisited and its eggs unlock (Config.FloorVisited). Checked every second from your
	    character's height (and only for floors you've unlocked).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local PlotService = require(script.Parent.Parent.plots.PlotService)
local FruitService = require(script.Parent.Parent.fruit.FruitService)
local AnnounceService = require(script.Parent.Parent.social.AnnounceService)

local LayerService = {}

local notify: RemoteEvent
local lastTravel: { [Player]: number } = {}
local elevatorPads: { BasePart } = {} -- every part holding an "ElevatorPrompt" (filled in Start)
local ELEVATOR_REACH = 18 -- studs: how close you must stand to a pad to use it
local stopClimb: RemoteEvent? = nil -- server -> client: let go of the trunk (before we move you)
local lastSentDown: { [Player]: number } = {}

local function say(player: Player, text: string)
	if notify then
		notify:FireClient(player, text)
	end
end

local function floorFolder(layerIndex: number): Instance?
	local layers = workspace.World:FindFirstChild("Layers")
	return layers and layers:FindFirstChild(Config.Layers[layerIndex].Name)
end

-- Where you arrive on a floor: next to your own tree (Earth = your plot's spawn)
function LayerService.Destination(player: Player, layerIndex: number): CFrame?
	local plot = PlotService.GetPlot(player)
	if not plot then
		return nil
	end
	if layerIndex == 1 then
		return PlotService.SpawnCFrame(plot)
	end
	local center = PlotService.GetCenter(plot)
	local toMarket = (Vector3.new(0, center.Y, 0) - center).Unit
	local y = Config.Layers[layerIndex].FloorY
	local pos = Vector3.new(center.X, y + 5, center.Z) + toMarket * 38
	return CFrame.lookAt(pos, Vector3.new(center.X, pos.Y, center.Z))
end

local function travel(player: Player, layerIndex: any)
	if typeof(layerIndex) ~= "number" or layerIndex ~= math.floor(layerIndex) then
		return
	end
	if layerIndex < 1 or layerIndex > #Config.Layers then
		return
	end
	if layerIndex > DataService.Get(player, "Layer") then
		say(player, "🔒 Evolve your tree to unlock this floor!")
		return
	end
	local now = os.clock()
	if lastTravel[player] and now - lastTravel[player] < 1 then
		return
	end
	lastTravel[player] = now
	local cf = LayerService.Destination(player, layerIndex)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (cf and root) then
		return
	end
	-- the client can't teleport from anywhere: you must be at YOUR elevator (your plot / your ring)
	if not LayerService.IsNearElevator(root.Position, player) then
		say(player, "⬆️ Use the elevator at YOUR tree!")
		return
	end
	-- make sure the floor is loaded for this player before we put them there
	pcall(function()
		player:RequestStreamAroundAsync(cf.Position, 3)
	end)
	character:PivotTo(cf)
	root.AssemblyLinearVelocity = Vector3.zero
end

-- player given: only that player's OWN pads count (your place is yours)
function LayerService.IsNearElevator(position: Vector3, player: Player?): boolean
	for _, pad in elevatorPads do
		if
			pad.Parent
			and (pad.Position - position).Magnitude <= ELEVATOR_REACH
			and (not player or not PlotService.IsOthers(player, pad))
		then
			return true
		end
	end
	return false
end

-- standing on a floor you haven't unlocked (a friend's tall tree, a glitch, an exploit):
-- back down to your highest floor, next to your own tree
local function sendDown(player: Player, floor: number)
	local t = os.clock()
	if lastSentDown[player] and t - lastSentDown[player] < 3 then
		return
	end
	lastSentDown[player] = t
	local L = Config.Layers[floor]
	say(
		player,
		string.format("🔒 The %s floor is locked for you! It opens with tree #%d.", L.Name, L.UnlockTier or 0)
	)
	if stopClimb then
		stopClimb:FireClient(player)
	end
	local cf = LayerService.Destination(player, DataService.Get(player, "Layer"))
	task.delay(0.2, function()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if cf and root and Config.FloorAtY(root.Position.Y) > DataService.Get(player, "Layer") then
			pcall(function()
				player:RequestStreamAroundAsync(cf.Position, 3)
			end)
			character:PivotTo(cf)
			root.AssemblyLinearVelocity = Vector3.zero
		end
	end)
end

-- Open/close the glass cap over a plot's hole on every floor
function LayerService.UpdateCaps(plot: Model)
	local index = plot:GetAttribute("Index")
	local height = plot:GetAttribute("TreeHeight")
	local top = (plot:GetAttribute("TrunkBottomY") or 0) + (height or 0)
	for i = 2, #Config.Layers do
		local f = floorFolder(i)
		local rings = f and f:FindFirstChild("Rings")
		local ring = rings and rings:FindFirstChild("Plot" .. index)
		local cap = ring and ring:FindFirstChild("HoleCap")
		if cap then
			local open = height ~= nil and top > Config.Layers[i].FloorY + 1
			-- the cap stays solid glass even when your tree goes through: it's in the LayerFloor group
			-- (Main), so climbers on the trunk pass it and everyone else stands on it. Down = the
			-- elevator or a dive portal.
			cap.CanCollide = true
			cap.CanQuery = true
			cap.Transparency = 0.55
			cap:SetAttribute("Open", open)
		end
	end
end

-- you're standing on this floor: remember it (unlocks its eggs, Eggs)
function LayerService.MarkVisited(player: Player, floor: number)
	local f = Config.EggFloors[floor]
	if not f or floor <= 1 or not DataService.IsLoaded(player) then
		return
	end
	if not Config.FloorVisited(DataService.Get(player, "FloorsVisited"), floor) then
		DataService.ListAdd(player, "FloorsVisited", f.Name)
		say(player, string.format("🥚 New eggs! The %s Egg stall is in the market here.", f.Display))
	end
end

-- Call after TreeTier changed (evolve): unlocks a new floor if this tree is its first
function LayerService.OnTierChanged(player: Player, tier: number)
	local layer = Config.LayerOfTier(tier)
	if layer > DataService.Get(player, "Layer") then
		DataService.Set(player, "Layer", layer)
		say(player, Config.Layers[layer].Display .. " LAYER UNLOCKED! Use the elevator on your plot or climb up!")
		AnnounceService.All(
			string.format(
				"%s %s reached the %s layer!",
				Config.Layers[layer].Display,
				player.DisplayName,
				Config.Layers[layer].Name
			),
			Color3.fromRGB(150, 220, 255),
			player
		)
	end
end

function LayerService.Start(remotes: Folder)
	notify = remotes:WaitForChild("Notify")
	local remote = Instance.new("RemoteEvent")
	remote.Name = "Travel"
	remote.Parent = remotes
	remote.OnServerEvent:Connect(travel)
	stopClimb = Instance.new("RemoteEvent")
	stopClimb.Name = "StopClimb" -- server -> client only (the HUD lets go of the trunk)
	stopClimb.Parent = remotes

	-- remember every elevator pad (plots + floors; built by tools/BuildElevators)
	for _, d in workspace.World:GetDescendants() do
		if d:IsA("ProximityPrompt") and d.Name == "ElevatorPrompt" and d.Parent:IsA("BasePart") then
			table.insert(elevatorPads, d.Parent)
		end
	end

	-- the Sell stall works on every floor
	for i = 2, #Config.Layers do
		local f = floorFolder(i)
		local stall = f and f:FindFirstChild("Market") and f.Market:FindFirstChild("Stall_Sell")
		local prompt = stall and stall:FindFirstChild("StallPrompt", true)
		if prompt then
			prompt.Triggered:Connect(function(player)
				FruitService.SellAll(player)
			end)
		end
	end
	for _, plot in PlotService.GetPlots() do
		LayerService.UpdateCaps(plot)
	end
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		lastTravel[p] = nil
		lastSentDown[p] = nil
	end)
	-- floors visited + locked floors: where is everyone standing? (once a second)
	task.spawn(function()
		while true do
			task.wait(1)
			for _, p in game:GetService("Players"):GetPlayers() do
				local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if root and DataService.IsLoaded(p) then
					local f = Config.FloorAtY(root.Position.Y)
					local layer = DataService.Get(p, "Layer")
					if f > layer then
						sendDown(p, f) -- a floor you haven't unlocked: nothing up there is yours yet
					elseif f >= 2 then
						LayerService.MarkVisited(p, f)
					end
				end
			end
		end
	end)
end

return LayerService
