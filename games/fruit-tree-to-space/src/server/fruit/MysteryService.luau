--!strict
--[[
	MysteryService (server) — MYSTERY FRUIT: a rare glowing "?" fruit near the TOP of your tree.
	  • FruitService asks ShouldSpawn(plot, owner) for every new tree fruit. If yes, it places
	    MakeFruit() in the top 20% of the tree and calls Open(player) when it's picked.
	  • Open(): rolls Config.MysteryFruit.Rewards HERE (server only), gives the reward, and tells
	    the client to play the crack-open reveal ("Mystery" remote with a small result table).
	It's FREE (you get it by climbing): never sold for Robux or coins. The odds are public anyway.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local HelperService = require(script.Parent.Parent.pets.HelperService)
local ItemService = require(script.Parent.Parent.gear.ItemService)
local AnnounceService = require(script.Parent.Parent.social.AnnounceService)
local ServerState = require(script.Parent.Parent.data.ServerState) -- lucky private server

local MysteryService = {}

local rng = Random.new()
local remote: RemoteEvent? = nil
local forced: { [Player]: boolean } = {} -- Studio test: next tree fruit is a Mystery Fruit
local lastSpawn: { [Player]: number } = {} -- cooldown between two Mystery Fruits

function MysteryService.DevForce(player: Player)
	forced[player] = true
end

local function hasMystery(plot: Model): boolean
	for _, f in plot.TreeFruit:GetChildren() do
		if f:GetAttribute("Mystery") then
			return true
		end
	end
	return false
end

-- max one per tree; your very first one comes much faster (it's the hook for new players)
function MysteryService.ShouldSpawn(plot: Model, owner: Player?): boolean
	if not owner or hasMystery(plot) then
		return false
	end
	if forced[owner] then
		forced[owner] = nil
		lastSpawn[owner] = os.clock()
		return true
	end
	local cfg = Config.MysteryFruit
	local first = (DataService.Get(owner, "MysteryOpened") or 0) == 0
	if not first and lastSpawn[owner] and os.clock() - lastSpawn[owner] < cfg.Cooldown then
		return false
	end
	-- a lucky private server doubles the chance (after the cooldown; the first one is fast anyway)
	local chance = first and cfg.FirstChance
		or cfg.Chance * (ServerState.LuckyFor(owner) and Config.LuckyServer.MysteryMult or 1)
	if rng:NextNumber() < chance then
		lastSpawn[owner] = os.clock()
		return true
	end
	return false
end

-- the fruit: a glowing purple ball with a golden "?" that always faces you, a light and sparkles.
-- It's wrapped in a Model that STREAMS TO ITS OWNER ALWAYS (PersistentPerPlayer): trees get
-- 2000+ studs tall, and you should see it in your fruit list even from the ground.
function MysteryService.MakeFruit(): (Model, Part)
	local p = Instance.new("Part")
	p.Name = "Mystery Fruit"
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.one * 3.2
	p.Material = Enum.Material.Neon
	p.Color = Color3.fromRGB(170, 80, 255)
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(200, 120, 255)
	light.Range = 16
	light.Brightness = 2
	light.Parent = p
	local bb = Instance.new("BillboardGui")
	bb.Name = "Mark"
	bb.Size = UDim2.fromScale(4.2, 4.2)
	bb.LightInfluence = 0
	bb.MaxDistance = 300
	bb.StudsOffset = Vector3.new(0, 0, 2.2) -- in front of the ball (toward the camera), not inside it
	bb.Parent = p
	local q = Instance.new("TextLabel")
	q.BackgroundTransparency = 1
	q.Size = UDim2.fromScale(1, 1)
	q.FontFace = Config.FONT
	q.TextScaled = true
	q.Text = "?"
	q.TextColor3 = Color3.fromRGB(255, 225, 60)
	q.Parent = bb
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromRGB(40, 10, 60)
	st.Thickness = 4
	st.Parent = q
	local sp = Instance.new("ParticleEmitter")
	sp.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sp.Color = ColorSequence.new(Color3.fromRGB(255, 230, 90), Color3.fromRGB(210, 130, 255))
	sp.LightEmission = 1
	sp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	sp.Lifetime = NumberRange.new(0.8, 1.4)
	sp.Rate = 7
	sp.Speed = NumberRange.new(1.5, 3)
	sp.SpreadAngle = Vector2.new(180, 180)
	sp.Parent = p
	local m = Instance.new("Model")
	m.Name = "Mystery Fruit"
	m.ModelStreamingMode = Enum.ModelStreamingMode.PersistentPerPlayer
	p.Name = "Ball"
	p.Parent = m
	m.PrimaryPart = p
	return m, p
end

-- not picked in time: it floats up and fades away
function MysteryService.FloatAway(m: Model)
	m:SetAttribute("Mystery", nil) -- gone: a new one may grow
	local p = m.PrimaryPart
	if not p then
		m:Destroy()
		return
	end
	local bb = p:FindFirstChild("Mark")
	if bb then
		bb:Destroy()
	end
	local prompt = p:FindFirstChild("PickupPrompt")
	if prompt then
		prompt:Destroy()
	end
	TweenService:Create(p, TweenInfo.new(2.5), { Position = p.Position + Vector3.new(0, 25, 0), Transparency = 1 })
		:Play()
	task.delay(2.6, function()
		m:Destroy()
	end)
end

local function roll(): { [string]: any }
	local list = Config.MysteryFruit.Rewards
	local total = 0
	for _, r in list do
		total += r.Pct
	end
	local x = rng:NextNumber() * total
	for _, r in list do
		x -= r.Pct
		if x < 0 then
			return r
		end
	end
	return list[1]
end

local function rollDrink(): string
	local w = Config.MysteryFruit.Drinks
	local total = 0
	for _, key in Config.ItemOrder do
		total += w[key] or 0
	end
	local x = rng:NextNumber() * total
	for _, key in Config.ItemOrder do
		x -= w[key] or 0
		if x < 0 then
			return key
		end
	end
	return "CashShake"
end

-- the egg a free hatch comes from: Egg 2 of the highest floor you've been to
local function bestEgg(player: Player): string
	return Config.FreeEggFor(DataService.Get(player, "FloorsVisited"))
end

local function giveCash(player: Player, mult: number): number
	local amount = Config.PlaytimeCash(mult, DataService.Get(player, "TreeTier"), DataService.Get(player, "TreeLevel"))
	DataService.Add(player, "Coins", amount)
	return amount
end

-- crack it open: roll, give, and send the client what to show.
-- devKind (Studio tests only): force a reward kind ("Pet", "Egg", "Drink", "Jackpot", "Cash")
function MysteryService.Open(player: Player, devKind: string?)
	DataService.Add(player, "MysteryOpened", 1)
	local r = roll()
	if devKind and game:GetService("RunService"):IsStudio() then
		for _, x in Config.MysteryFruit.Rewards do
			if x.Kind == devKind then
				r = x
			end -- the last one of that kind (rarest pet)
		end
	end
	local result
	if r.Kind == "Drink" then
		local key = rollDrink()
		if ItemService.Give(player, key, 1) then
			local item = Config.Items[key]
			result = {
				kind = "Drink",
				icon = item.Icon,
				title = item.Name .. "!",
				sub = "Saved in your Items bag",
				color = item.Color,
			}
		else -- bag is full of that drink: cash instead
			r = Config.MysteryFruit.Rewards[1]
		end
	end
	if r.Kind == "Cash" or r.Kind == "Jackpot" then
		local amount = giveCash(player, r.Mult)
		local jackpot = r.Kind == "Jackpot"
		result = {
			kind = r.Kind,
			icon = r.Icon,
			title = "+$" .. Config.Abbrev(amount),
			sub = jackpot and "JACKPOT!" or "Cash pile!",
			color = jackpot and Color3.fromRGB(255, 200, 40) or Color3.fromRGB(90, 220, 90),
		}
		if jackpot then
			task.delay(3, function()
				AnnounceService.All(
					"💰 " .. player.DisplayName .. " hit a JACKPOT in a Mystery Fruit!",
					Color3.fromRGB(255, 200, 40),
					player
				)
			end)
		end
	elseif r.Kind == "Egg" then
		local egg = bestEgg(player)
		local key = HelperService.RollEgg(egg, player) -- (lucky odds in a lucky server)
		if key and HelperService.Grant(player, key, "Mystery Fruit") then
			local h = Config.Helpers[key]
			result = {
				kind = "Pet",
				pet = key,
				rarity = h.Rarity,
				title = h.Name .. "!",
				sub = "Free " .. Config.Eggs[egg].Name .. " hatch!",
			}
		end
	elseif r.Kind == "Pet" then
		if HelperService.Grant(player, r.Pet, "Mystery Fruit") then
			local h = Config.Helpers[r.Pet]
			result = {
				kind = "Pet",
				pet = r.Pet,
				rarity = h.Rarity,
				exclusive = true,
				title = h.Name .. "!",
				sub = "EXCLUSIVE · only from Mystery Fruit",
			}
		end
	end
	if result and remote then
		remote:FireClient(player, result)
	end
end

function MysteryService.Start(remotes: Folder)
	remote = Instance.new("RemoteEvent")
	remote.Name = "Mystery" -- server -> client: play the reveal (result table)
	remote.Parent = remotes
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		forced[p], lastSpawn[p] = nil, nil
	end)
end

return MysteryService
