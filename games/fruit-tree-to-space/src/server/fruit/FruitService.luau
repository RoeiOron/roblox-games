--!strict
--[[
	FruitService
	  • Ground fruit: fruit falls from the tree onto the pond every few seconds (passive)
	  • Tree fruit: fruit grows ON the trunk at random heights (climb to get it)
	      - higher = heavier (kg) = worth more, and more likely to be Golden / Rainbow
	      - it falls and breaks after a while if nobody picks it
	  • Selling happens at the market's Sell stall

	Values are computed here.
]]

local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local PlotService = require(script.Parent.Parent.plots.PlotService)
local DataService = require(script.Parent.Parent.data.DataService)
local FruitModels = require(script.Parent.FruitModels)
local ServerState = require(script.Parent.Parent.data.ServerState) -- weather + server luck
local AnnounceService = require(script.Parent.Parent.social.AnnounceService)
local MysteryService = require(script.Parent.MysteryService) -- rare "?" fruit near the top

local FruitService = {}

local rng = Random.new()

local function playerFromHit(hit: BasePart): Player?
	local model = hit:FindFirstAncestorOfClass("Model")
	return model and Players:GetPlayerFromCharacter(model) or nil
end

local function isOwnerNear(player: Player, plot: Model, pos: Vector3): boolean
	if PlotService.GetOwner(plot) ~= player then
		return false
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and (root.Position - pos).Magnitude < 14
end

local function collect(player: Player, value: number)
	DataService.Add(player, "FruitCount", 1)
	DataService.Add(player, "FruitValue", math.floor(value + 0.5))
end

-- "Press E to pick up": a ProximityPrompt on the fruit.
-- "Basket full" message (throttled so holding E doesn't spam it)
local lastFullMsg: { [Player]: number } = {}
local function basketFull(player: Player): boolean
	if DataService.Get(player, "FruitCount") < DataService.Get(player, "BagCapacity") then
		return false
	end
	local now = os.clock()
	if not lastFullMsg[player] or now - lastFullMsg[player] > 2 then
		lastFullMsg[player] = now
		local notify = ReplicatedStorage.SkyTree.Remotes:FindFirstChild("Notify")
		if notify then
			notify:FireClient(player, "🧺 Basket full! Sell your fruit at the Sell Stand.")
		end
	end
	return true
end
Players.PlayerRemoving:Connect(function(p)
	lastFullMsg[p] = nil
end)

-- fruit -> its pickup function. Used by the "PickupFruit" remote (Auto Climb picks the fruit
-- you tapped in the tracker). Same checks as pressing E: owner only, close enough, basket.
local pickups: { [Instance]: (Player) -> () } = {}

-- onPick (optional): a special fruit (Mystery Fruit) does its own thing instead of going
-- into the basket, so it doesn't need basket room.
local function addPickup(
	fruit: BasePart,
	plot: Model,
	value: number,
	isTaken: () -> boolean,
	setTaken: () -> (),
	onPick: ((Player) -> ())?
)
	local function tryPickup(player: Player)
		if isTaken() then
			return
		end
		if isOwnerNear(player, plot, fruit.Position) then
			if onPick then
				setTaken()
				-- a special fruit can sit inside its own Model (Mystery Fruit): remove the whole thing
				local holder = fruit.Parent
				if holder and holder:IsA("Model") and holder ~= plot then
					holder:Destroy()
				else
					fruit:Destroy()
				end
				onPick(player)
				return
			end
			if basketFull(player) then
				return -- SERVER-SIDE: basket capacity is checked here, not on the client
			end
			setTaken()
			collect(player, value)
			-- a really rare fruit? tell the whole server (and confetti for the finder)
			local m = Config.MutationByName(fruit:GetAttribute("Mutation") or "")
			if m and m.Multiplier >= Config.AnnounceMultiplier then
				AnnounceService.All(
					string.format("✨ %s picked a %s (x%d)!", player.DisplayName, fruit.Name, m.Multiplier),
					m.Color,
					player
				)
			end
			fruit:Destroy()
		end
	end
	pickups[fruit] = tryPickup
	fruit.Destroying:Connect(function()
		pickups[fruit] = nil
	end)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PickupPrompt"
	prompt.ActionText = "Pick up"
	prompt.ObjectText = string.format("%s · %.2f kg", fruit.Name, fruit:GetAttribute("Kg") or 0)
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = fruit
	prompt.Triggered:Connect(tryPickup)
end

-- Pick a mutation (or none). Higher fruit = better odds.
-- Weather mutations only during their Sky Weather event; Golden Hour / Rainbow Storm boost
-- the "Luck" ones; bought Server Luck multiplies every chance, and so does a LUCKY private
-- server for the tree's owner (they stack). During a GOLD RUSH every fruit is at least Golden.
local function rollMutation(heightFraction: number, owner: Player?)
	local weather = ServerState.Weather
	local luck = ServerState.LuckMultiplier() * (ServerState.LuckyFor(owner) and Config.LuckyServer.FruitLuckMult or 1)
	local picked = nil
	for _, m in Config.Mutations do
		if not m.Weather or (weather and weather.Name == m.Weather) then
			local chance = (m.Chance + m.ChancePerHeight * heightFraction) * luck
			if m.Luck and weather and weather.LuckMult then
				chance *= weather.LuckMult
			end
			if rng:NextNumber() < chance then
				picked = m
				break
			end
		end
	end
	if ServerState.GoldRush() then
		local gold = Config.MutationByName(Config.GoldRush.Mutation)
		if gold and (not picked or picked.Multiplier < gold.Multiplier) then
			picked = gold
		end
	end
	return picked
end

-- Fruit is worth more on a higher tree LEVEL too (Config.Economy.FruitPerLevel)
local function treeLevel(plot: Model): number
	local owner = PlotService.GetOwner(plot)
	return owner and DataService.Get(owner, "TreeLevel") or 1
end

local function makeFruitPart(tier: number, mutation, size: number): Part
	-- real fruit shapes (apple with a stem + leaf, star fruit, mini planet...)
	return FruitModels.Make(tier, Config.Trees[tier], mutation, size)
end

-- Ground fruit
local function spawnGroundFruit(plot: Model)
	local folder = plot.GroundFruit
	if #folder:GetChildren() >= Config.GroundFruit.MaxOnGround then
		return
	end
	local tier = plot:GetAttribute("TreeTier") or 0
	local radius = plot:GetAttribute("TrunkRadius")
	if tier < 1 or not radius then
		return -- no tree planted yet
	end
	local center = PlotService.GetCenter(plot)
	local angle = rng:NextNumber(0, math.pi * 2)
	local dist = rng:NextNumber(radius + 6, radius + 24) -- around the trunk, outside the roots
	local kg = Config.FruitWeight(0, rng)
	local gold = ServerState.GoldRush() and Config.MutationByName(Config.GoldRush.Mutation) or nil -- Gold Rush
	local value = Config.FruitBaseValue(tier, treeLevel(plot))
		* kg
		* Config.GroundFruit.ValueMultiplier
		* (gold and gold.Multiplier or 1)

	local fruit = makeFruitPart(tier, gold, 2.2)
	local spin = CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	FruitModels.MoveTo(
		fruit,
		CFrame.new(center.X + math.cos(angle) * dist, Config.PadTop + 18, center.Z + math.sin(angle) * dist)
			* spin
			* fruit.CFrame.Rotation
	)
	fruit:SetAttribute("Kg", kg)
	fruit.Parent = folder
	fruit:SetNetworkOwner(nil) -- the server simulates the fall

	local taken = false
	addPickup(fruit, plot, value, function()
		return taken
	end, function()
		taken = true
	end)
	Debris:AddItem(fruit, Config.GroundFruit.Lifetime)
end

-- Tree fruit
-- One fruit ON the trunk: h = studs above the trunk bottom, angle = where around it.
-- lifetime = seconds until it falls (a fruit re-made by a Gold Rush keeps what it had left).
local function placeTreeFruit(
	plot: Model,
	tier: number,
	h: number,
	kg: number,
	mutation,
	angle: number,
	lifetime: number
)
	local bottomY = plot:GetAttribute("TrunkBottomY")
	local radius = plot:GetAttribute("TrunkRadius")
	local value = Config.FruitBaseValue(tier, treeLevel(plot)) * kg * (mutation and mutation.Multiplier or 1)
	local center = PlotService.GetCenter(plot)

	local fruit = makeFruitPart(tier, mutation, 2.2 + kg * 0.6)
	fruit.Anchored = true
	fruit.CanCollide = false
	local pos = Vector3.new(
		center.X + math.cos(angle) * (radius + 2.2),
		bottomY + h,
		center.Z + math.sin(angle) * (radius + 2.2)
	)
	FruitModels.MoveTo(fruit, CFrame.new(pos) * CFrame.Angles(0, -angle, 0) * fruit.CFrame.Rotation)
	fruit:SetAttribute("Fruit", Config.Trees[tier].Fruit)
	fruit:SetAttribute("Mutation", mutation and mutation.Name or "")
	fruit:SetAttribute("Kg", kg)
	fruit:SetAttribute("Height", h)
	fruit:SetAttribute("Angle", angle)
	fruit:SetAttribute("Dies", workspace:GetServerTimeNow() + lifetime)
	fruit:SetAttribute("Value", math.floor(value + 0.5))
	fruit.Parent = plot.TreeFruit

	local taken = false
	addPickup(fruit, plot, value, function()
		return taken
	end, function()
		taken = true
	end)

	task.delay(lifetime, function()
		if fruit.Parent and not taken and not fruit:GetAttribute("Quaked") then -- (a quake already dropped it)
			taken = true
			fruit.Anchored = false
			fruit.CanCollide = true
			local p = fruit:FindFirstChild("PickupPrompt")
			if p then
				p:Destroy()
			end
			fruit.Parent = plot.GroundFruit
			Debris:AddItem(fruit, 3)
		end
	end)
	return fruit
end

local function spawnTreeFruit(plot: Model)
	local folder = plot.TreeFruit
	if #folder:GetChildren() >= Config.TreeFruit.MaxOnTree then
		return
	end
	local H = plot:GetAttribute("TreeHeight")
	local bottomY = plot:GetAttribute("TrunkBottomY")
	local radius = plot:GetAttribute("TrunkRadius")
	local tier = plot:GetAttribute("TreeTier") or 1
	if not (H and bottomY and radius) then
		return
	end

	-- ❓ MYSTERY FRUIT: rare, max 1 per tree, only in the top part of the tree
	if MysteryService.ShouldSpawn(plot, PlotService.GetOwner(plot)) then
		local mh = rng:NextNumber(H * (1 - Config.MysteryFruit.TopFraction), H - (plot:GetAttribute("TopClear") or 3))
		local c = PlotService.GetCenter(plot)
		local a = rng:NextNumber(0, math.pi * 2)
		local model, ball = MysteryService.MakeFruit()
		model:PivotTo(CFrame.new(c.X + math.cos(a) * (radius + 2.6), bottomY + mh, c.Z + math.sin(a) * (radius + 2.6)))
		model:SetAttribute("Mystery", true)
		model:SetAttribute("Fruit", "Mystery Fruit")
		model:SetAttribute("Mutation", "")
		model:SetAttribute("Kg", 0)
		model:SetAttribute("Height", mh)
		model:SetAttribute("Value", 0)
		model.Parent = folder
		local owner = PlotService.GetOwner(plot)
		if owner then
			model:AddPersistentPlayer(owner)
		end
		local taken = false
		addPickup(ball, plot, 0, function()
			return taken
		end, function()
			taken = true
		end, MysteryService.Open)
		local prompt = ball:FindFirstChild("PickupPrompt")
		if prompt then
			prompt.ActionText = "Open!"
			prompt.ObjectText = "❓ Mystery Fruit"
		end
		task.delay(Config.MysteryFruit.Lifetime, function()
			if model.Parent and not taken then
				taken = true
				MysteryService.FloatAway(model)
			end
		end)
		return
	end

	-- (TopClear: a finished tree's top canopy hangs this far down; keep fruit out of the leaves)
	local h = rng:NextNumber(H * Config.TreeFruit.MinHeightFraction, H - (plot:GetAttribute("TopClear") or 3))
	local frac = h / H
	local kg = Config.FruitWeight(frac, rng)
	local mutation = rollMutation(frac, PlotService.GetOwner(plot))
	placeTreeFruit(plot, tier, h, kg, mutation, rng:NextNumber(0, math.pi * 2), Config.TreeFruit.Lifetime)
end

-- GOLD RUSH just started (GoldRushService): the fruit already on the trees turns GOLDEN right
-- away. Same spot, weight and time left; fruit with a better mutation (x4+) stays as it is.
function FruitService.GoldRushConvert(): number
	local gold = Config.MutationByName(Config.GoldRush.Mutation)
	if not gold then
		return 0
	end
	local n = 0
	for _, plot in PlotService.GetPlots() do
		local tier = plot:GetAttribute("TreeTier") or 1
		local folder = plot:FindFirstChild("TreeFruit")
		if folder and PlotService.GetOwner(plot) and plot:GetAttribute("TrunkBottomY") then
			for _, f in folder:GetChildren() do
				local m = Config.MutationByName(f:GetAttribute("Mutation") or "")
				local h, kg, angle = f:GetAttribute("Height"), f:GetAttribute("Kg"), f:GetAttribute("Angle")
				if
					f:IsA("BasePart")
					and pickups[f]
					and h
					and kg
					and angle
					and (not m or m.Multiplier < gold.Multiplier)
				then
					local left = math.max(10, (f:GetAttribute("Dies") or 0) - workspace:GetServerTimeNow())
					f:Destroy()
					placeTreeFruit(plot, tier, h, kg, gold, angle, left)
					n += 1
				end
			end
		end
	end
	return n
end

-- EARTHQUAKE (Config.Earthquake): shake everyone's screen, then every fruit on every tree falls to the
-- ground around its trunk. Same value and same pickup; walking into it picks it up. Mystery Fruit
-- stays up. Returns how many fruit fell.
function FruitService.Quake(): number
	local Q = Config.Earthquake
	workspace:SetAttribute("QuakeAt", workspace:GetServerTimeNow())
	AnnounceService.All(
		"🌋 EARTHQUAKE! Every fruit is falling off the trees... grab it off the ground!",
		Color3.fromRGB(255, 170, 90)
	)
	task.wait(Q.ShakeSeconds * 0.5)
	local n = 0
	for _, plot in PlotService.GetPlots() do
		local folder, ground = plot:FindFirstChild("TreeFruit"), plot:FindFirstChild("GroundFruit")
		local radius = plot:GetAttribute("TrunkRadius")
		if folder and ground and radius and PlotService.GetOwner(plot) then
			local center = PlotService.GetCenter(plot)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			local skip = { folder, ground }
			for _, p in Players:GetPlayers() do
				if p.Character then
					table.insert(skip, p.Character)
				end
			end
			params.FilterDescendantsInstances = skip
			for _, f in folder:GetChildren() do
				if f:IsA("BasePart") and pickups[f] and not f:GetAttribute("Quaked") then
					f:SetAttribute("Quaked", true)
					local a = rng:NextNumber(0, math.pi * 2)
					local d = rng:NextNumber(radius + Q.SpreadMin, radius + Q.SpreadMax)
					local x, z = center.X + math.cos(a) * d, center.Z + math.sin(a) * d
					local hit =
						workspace:Raycast(Vector3.new(x, Config.PadTop + 60, z), Vector3.new(0, -200, 0), params)
					local y = (hit and hit.Position.Y or Config.PadTop) + f.Size.Y / 2 + 0.1
					local t = Q.FallSeconds * rng:NextNumber(0.8, 1.25)
					TweenService:Create(
						f,
						TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
						{ CFrame = CFrame.new(x, y, z) * f.CFrame.Rotation }
					):Play()
					f.CanTouch = true
					f.Parent = ground
					f.Touched:Connect(function(hitPart)
						local p = playerFromHit(hitPart)
						local pick = p and pickups[f]
						if pick then
							pick(p)
						end
					end)
					Debris:AddItem(f, t + Q.GroundSeconds)
					n += 1
				end
			end
		end
	end
	return n
end

-- TREE THIEF: a thief climbs your tree and takes a fruit into its basket. It's gone from the tree;
-- returns what it was (so a kill can spill it back), or nil if it was taken already.
function FruitService.Steal(fruit: Instance): { value: number, kg: number, mutation: string, tier: number }?
	if not (fruit:IsA("BasePart") and pickups[fruit] and fruit.Parent and fruit.Parent.Name == "TreeFruit") then
		return nil
	end
	local plot = fruit.Parent.Parent
	local info = {
		value = fruit:GetAttribute("Value") or 1,
		kg = fruit:GetAttribute("Kg") or 1,
		mutation = fruit:GetAttribute("Mutation") or "",
		tier = plot and plot:GetAttribute("TreeTier") or 1,
	}
	pickups[fruit] = nil
	fruit:Destroy()
	return info
end

-- the thief is down: its basket bursts and the fruit falls around `pos` (same values, the plot's owner
-- picks it up by walking into it or pressing E, like a quake drop)
function FruitService.Spill(plot: Model, items: { any }, pos: Vector3)
	local ground = plot:FindFirstChild("GroundFruit")
	if not ground then
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip: { Instance } = { ground }
	local tf = plot:FindFirstChild("TreeFruit")
	if tf then
		table.insert(skip, tf)
	end
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(skip, p.Character)
		end
	end
	local dummies = workspace:FindFirstChild("RagdollDummies")
	if dummies then
		table.insert(skip, dummies)
	end
	params.FilterDescendantsInstances = skip
	for _, it in items do
		local tier = math.clamp(it.tier or plot:GetAttribute("TreeTier") or 1, 1, #Config.Trees)
		local m = Config.MutationByName(it.mutation or "")
		local fruit = makeFruitPart(tier, m, 2.2 + (it.kg or 1) * 0.6)
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(3, 10)
		local x, z = pos.X + math.cos(a) * d, pos.Z + math.sin(a) * d
		local hit = workspace:Raycast(Vector3.new(x, pos.Y + 4, z), Vector3.new(0, -400, 0), params)
		local y = (hit and hit.Position.Y or Config.PadTop) + fruit.Size.Y / 2 + 0.1
		fruit.Anchored = true
		fruit.CanCollide = false
		FruitModels.MoveTo(fruit, CFrame.new(x, pos.Y + 2, z) * fruit.CFrame.Rotation)
		fruit:SetAttribute("Kg", it.kg or 1)
		fruit:SetAttribute("Mutation", it.mutation or "")
		fruit.Parent = ground
		local t = math.clamp((pos.Y + 2 - y) / 60, 0.35, 2.2)
		TweenService:Create(
			fruit,
			TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ CFrame = CFrame.new(x, y, z) * fruit.CFrame.Rotation }
		):Play()
		local taken = false
		addPickup(fruit, plot, it.value or 1, function()
			return taken
		end, function()
			taken = true
		end)
		fruit.CanTouch = true
		fruit.Touched:Connect(function(hitPart)
			local p = playerFromHit(hitPart)
			local pick = p and pickups[fruit]
			if pick then
				pick(p)
			end
		end)
		Debris:AddItem(fruit, 60)
	end
end

-- Called by TreeService when the tree changes
-- The tree grows from the TOP: only fruit on the crown (above the old fill line) moves up.
function FruitService.OnTreeGrew(plot: Model, delta: number, oldFillTopY: number?)
	for _, fruit in plot.TreeFruit:GetChildren() do
		local y = fruit:IsA("BasePart") and fruit.Position.Y or (fruit:IsA("Model") and fruit:GetPivot().Position.Y)
		if oldFillTopY and y and y > oldFillTopY then
			if fruit:IsA("Model") then
				fruit:PivotTo(fruit:GetPivot() + Vector3.new(0, delta, 0)) -- Mystery Fruit
			else
				fruit.CFrame += Vector3.new(0, delta, 0) -- CFrame moves the whole welded fruit
			end
			fruit:SetAttribute("Height", (fruit:GetAttribute("Height") or 0) + delta)
		end
	end
end

function FruitService.OnTreeEvolved(plot: Model)
	plot.TreeFruit:ClearAllChildren()
	plot.GroundFruit:ClearAllChildren()
end

-- Selling
function FruitService.SellAll(player: Player)
	local value = DataService.Get(player, "FruitValue")
	if value <= 0 then
		return
	end
	-- SERVER-SIDE: the x2 Cash gamepass is read from a server-set attribute, never the client
	if player:GetAttribute("Pass_X2Cash") then
		value *= 2
	end
	-- timed x2 Cash boost (drinks) stacks with the pass
	if (player:GetAttribute("BoostCashUntil") or 0) > workspace:GetServerTimeNow() then
		value *= 2
	end
	-- friend boost: +10% per friend in this server (attribute set by CoPlayService, server only)
	local friends = player:GetAttribute("FriendBoost") or 0
	if friends > 0 then
		value *= 1 + math.min(Config.FriendBoost.Max, Config.FriendBoost.PerFriend * friends)
	end
	-- REPLANT: +50% cash forever per Replant (saved data, server only)
	value *= Config.ReplantMultiplier(DataService.Get(player, "Replants"))
	value = math.floor(value + 0.5)
	DataService.Add(player, "Coins", value)
	DataService.Set(player, "FruitValue", 0)
	DataService.Set(player, "FruitCount", 0)
end

function FruitService.Start()
	local remote = Instance.new("RemoteEvent")
	remote.Name = "PickupFruit"
	remote.Parent = ReplicatedStorage.SkyTree.Remotes
	local last: { [Player]: number } = {}
	remote.OnServerEvent:Connect(function(player, fruit)
		if typeof(fruit) ~= "Instance" then
			return
		end
		local t = os.clock()
		if last[player] and t - last[player] < 0.2 then
			return
		end
		last[player] = t
		local f = pickups[fruit]
		if f then
			f(player) -- owner + distance + basket checks happen inside
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
	end)
	-- an earthquake every 12-20 min (not during sky weather)
	task.spawn(function()
		local Q = Config.Earthquake
		while true do
			task.wait(rng:NextInteger(Q.MinGap, Q.MaxGap))
			if #Players:GetPlayers() > 0 and not ServerState.Weather then
				local ok, err = pcall(FruitService.Quake)
				if not ok then
					warn("[FruitService] quake failed: " .. tostring(err))
				end
			end
		end
	end)
	-- Selling is PERSONAL: every plot has its own sell stand (Workspace.World.Plots.PlotN.SellStand).
	-- (The floors' markets keep a Sell stall too -> LayerService.) No sell stall in the middle.
	for _, pad in workspace.World.Plots:GetChildren() do
		local standPrompt = pad:FindFirstChild("SellPrompt", true)
		if standPrompt then
			standPrompt.Triggered:Connect(function(player)
				FruitService.SellAll(player)
			end)
		end
	end

	task.spawn(function()
		local groundTimer, treeTimer = {}, {}
		while true do
			task.wait(1)
			for i, plot in PlotService.GetPlots() do
				if PlotService.GetOwner(plot) then
					groundTimer[i] = (groundTimer[i] or 0) + 1
					treeTimer[i] = (treeTimer[i] or Config.TreeFruit.Interval - 3) + 1
					if groundTimer[i] >= Config.GroundFruit.Interval then
						groundTimer[i] = 0
						spawnGroundFruit(plot)
					end
					-- rain = faster; so is Fast Fruit from the Seed Shop (Replant 2.0)
					local owner = PlotService.GetOwner(plot)
					local fast = owner
							and Config.FastFruitMult(
								Config.PerkLevel(DataService.Get(owner, "ReplantPerks"), "FastFruit")
							)
						or 1
					if treeTimer[i] >= Config.TreeFruit.Interval / (ServerState.SpawnMultiplier() * fast) then
						treeTimer[i] = 0
						spawnTreeFruit(plot)
					end
				else
					groundTimer[i], treeTimer[i] = nil, nil
				end
			end
		end
	end)
end

return FruitService
