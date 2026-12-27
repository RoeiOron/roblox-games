--!strict
--[[
	GearService — CLIMBING BOOTS (Boots stall on your plot + the Boots button).

	Each pair = a climb speed boost + boots on your feet + a trail behind you
	(everyone sees them: they are created on the SERVER inside your character).
	Rainbow Boots get the CollectionService tag "RainbowBoot" -> clients cycle their colors.
	  • Coin trails are a ladder (Config.Gear, bought in order). ClimbLevel = how many you own.
	  • The Rainbow Trail is a Robux gamepass (Config.GamePasses.RainbowTrail).
	  • Climb speed = your BEST trail (Config.ClimbSpeed). The trail you SHOW is your choice
	    (saved in DataService "Trail"), so showing an old favourite never makes you slower.

	SERVER-SIDE VALIDATION (remote "Gear" (action, trailName)):
	  • trailName must exist in Config.Gear, action must be Buy / Equip / Unequip
	  • Buy (coins): only the NEXT trail in the ladder, price checked + taken here
	  • Buy (Robux): only opens the Roblox purchase window; Roblox confirms the payment
	  • Equip: only trails you own
	  • rate limited
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local MonetizationService = require(script.Parent.Parent.shop.MonetizationService)

local GearService = {}

local lastRequest: { [Player]: number } = {}
local pendingEquip: { [Player]: string } = {} -- Robux trail the player just tried to buy
local notify: RemoteEvent?

-- position of each COIN trail in the ladder (1..MaxClimbLevel); Robux trails -> nil
local ladderIndex: { [string]: number } = {}
do
	local k = 0
	for _, g in Config.Gear do
		if Config.IsLadderGear(g) then
			k += 1
			ladderIndex[g.Name] = k
		end
	end
end

local function say(player: Player, text: string)
	if notify then
		notify:FireClient(player, text)
	end
end

function GearService.Owns(player: Player, name: string): boolean
	local gear = Config.GearByName(name)
	if not gear then
		return false
	end
	if gear.GamePass then
		return MonetizationService.HasPass(player, gear.GamePass)
	end
	if gear.Exclusive then -- e.g. Golden Boots from Playtime Rewards
		return DataService.ListHas(player, "Exclusives", name)
	end
	return ladderIndex[name] <= DataService.Get(player, "ClimbLevel")
end

-- Visuals
local RAINBOW = {
	Color3.fromRGB(255, 40, 40),
	Color3.fromRGB(255, 150, 30),
	Color3.fromRGB(255, 240, 40),
	Color3.fromRGB(60, 230, 70),
	Color3.fromRGB(40, 150, 255),
	Color3.fromRGB(170, 70, 255),
}

local function colorSequence(colors: { Color3 }): ColorSequence
	if #colors == 1 then
		return ColorSequence.new(colors[1])
	end
	local keys = {}
	for i, c in colors do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#colors - 1), c))
	end
	return ColorSequence.new(keys)
end

-- Particles around the feet, per trail "Spark" type
local SPARKS = {
	Leaf = {
		Color = Color3.fromRGB(110, 220, 80),
		Size = 0.35,
		Speed = 2,
		Rate = 8,
		Life = 1.2,
		Accel = Vector3.new(0, -3, 0),
	},
	Bubble = {
		Color = Color3.fromRGB(170, 230, 255),
		Size = 0.4,
		Speed = 2,
		Rate = 10,
		Life = 1.4,
		Accel = Vector3.new(0, 4, 0),
		Transp = 0.4,
	},
	Fire = {
		Texture = "rbxasset://textures/particles/fire_main.dds",
		Color = Color3.fromRGB(255, 130, 30),
		Size = 1,
		Speed = 3,
		Rate = 18,
		Life = 0.5,
		Accel = Vector3.new(0, 6, 0),
		Light = 1,
	},
	Snow = {
		Color = Color3.fromRGB(240, 250, 255),
		Size = 0.25,
		Speed = 2,
		Rate = 14,
		Life = 1.3,
		Accel = Vector3.new(0, -2, 0),
	},
	Bolt = {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = Color3.fromRGB(255, 240, 80),
		Size = 0.9,
		Speed = 9,
		Rate = 22,
		Life = 0.25,
		Light = 1,
	},
	Cloud = {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = Color3.fromRGB(255, 255, 255),
		Size = 1.4,
		Speed = 1,
		Rate = 6,
		Life = 1,
		Transp = 0.5,
	},
	Star = {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = Color3.fromRGB(255, 230, 120),
		Size = 0.6,
		Speed = 3,
		Rate = 12,
		Life = 0.8,
		Light = 1,
	},
}

local function clearTrail(character: Model)
	local root = character:FindFirstChild("HumanoidRootPart")
	local old = root and root:FindFirstChild("GearTrail")
	if old then
		old:Destroy()
	end
	local boots = character:FindFirstChild("GearBoots")
	if boots then
		boots:Destroy()
	end
end

-- A boot = a chunky block around the foot + a cuff + a dark sole, welded to the foot.
-- Works for R15 (LeftFoot/LeftLowerLeg) and R6 (Left Leg).
local function weld(part: BasePart, to: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = to
	w.Part1 = part
	w.Parent = part
end

local function bootPart(
	folder: Instance,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	to: BasePart,
	rainbow: boolean?,
	material: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Name = "Boot"
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = folder
	weld(p, to)
	if rainbow then
		CollectionService:AddTag(p, "RainbowBoot")
	end
	return p
end

local function buildBoots(character: Model, gear)
	local folder = Instance.new("Folder")
	folder.Name = "GearBoots"
	local main = gear.Rainbow and RAINBOW[1] or gear.Colors[1]
	local trim = gear.Rainbow and RAINBOW[5] or gear.Colors[#gear.Colors]
	local sole = Color3.fromRGB(35, 30, 30)
	for _, side in { "Left", "Right" } do
		local foot = character:FindFirstChild(side .. "Foot")
		local shin = character:FindFirstChild(side .. "LowerLeg")
		if foot and shin then -- R15
			local fs = foot.Size
			bootPart(
				folder,
				Vector3.new(fs.X + 0.18, fs.Y + 0.3, fs.Z + 0.22),
				foot.CFrame * CFrame.new(0, 0.1, -0.04),
				main,
				foot,
				gear.Rainbow
			)
			bootPart(
				folder,
				Vector3.new(fs.X + 0.22, 0.14, fs.Z + 0.26),
				foot.CFrame * CFrame.new(0, -fs.Y / 2 - 0.05, -0.04),
				sole,
				foot
			)
			local ss = shin.Size
			bootPart(
				folder,
				Vector3.new(ss.X + 0.16, ss.Y * 0.45, ss.Z + 0.16),
				shin.CFrame * CFrame.new(0, -ss.Y * 0.27, 0),
				main,
				shin,
				gear.Rainbow
			)
			bootPart(
				folder,
				Vector3.new(ss.X + 0.26, 0.2, ss.Z + 0.26),
				shin.CFrame * CFrame.new(0, -ss.Y * 0.05, 0),
				trim,
				shin,
				gear.Rainbow,
				Enum.Material.Neon
			)
		else
			local leg = character:FindFirstChild(side .. " Leg") -- R6
			if leg then
				local ls = leg.Size
				bootPart(
					folder,
					Vector3.new(ls.X + 0.15, 0.9, ls.Z + 0.25),
					leg.CFrame * CFrame.new(0, -ls.Y / 2 + 0.42, -0.05),
					main,
					leg,
					gear.Rainbow
				)
				bootPart(
					folder,
					Vector3.new(ls.X + 0.2, 0.14, ls.Z + 0.3),
					leg.CFrame * CFrame.new(0, -ls.Y / 2 - 0.02, -0.05),
					sole,
					leg
				)
				bootPart(
					folder,
					Vector3.new(ls.X + 0.25, 0.2, ls.Z + 0.3),
					leg.CFrame * CFrame.new(0, -ls.Y / 2 + 0.95, -0.05),
					trim,
					leg,
					gear.Rainbow,
					Enum.Material.Neon
				)
			end
		end
	end
	folder.Parent = character
end

-- Build the trail inside the character (server-side -> everyone sees it)
local function buildTrail(character: Model, gear)
	clearTrail(character)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not (root and gear) then
		return
	end
	buildBoots(character, gear)
	local folder = Instance.new("Folder")
	folder.Name = "GearTrail"

	-- two attachments one above the other (shin -> waist) = a thick ribbon behind you
	local bottom = Instance.new("Attachment")
	bottom.Name = "TrailBottom"
	bottom.Position = Vector3.new(0, -2.4, 0.4)
	bottom.Parent = root
	local top = Instance.new("Attachment")
	top.Name = "TrailTop"
	top.Position = Vector3.new(0, 0.2, 0.4)
	top.Parent = root
	-- attachments must be inside the part, so the folder only tracks them for cleanup
	local ref1 = Instance.new("ObjectValue")
	ref1.Value = bottom
	ref1.Parent = folder
	local ref2 = Instance.new("ObjectValue")
	ref2.Value = top
	ref2.Parent = folder
	folder.Destroying:Connect(function()
		bottom:Destroy()
		top:Destroy()
	end)

	local trail = Instance.new("Trail")
	trail.Attachment0 = bottom
	trail.Attachment1 = top
	trail.Lifetime = 0.7
	trail.MinLength = 0.05
	trail.FaceCamera = true
	trail.LightEmission = 0.6
	trail.LightInfluence = 0.2
	trail.Color = colorSequence(gear.Rainbow and RAINBOW or gear.Colors)
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.05),
		NumberSequenceKeypoint.new(0.7, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.WidthScale = NumberSequence.new(1, 0.35)
	trail.Parent = folder

	local s = gear.Spark and SPARKS[gear.Spark]
	if s then
		local e = Instance.new("ParticleEmitter")
		if s.Texture then
			e.Texture = s.Texture
		end
		e.Color = gear.Rainbow and colorSequence(RAINBOW) or ColorSequence.new(s.Color)
		e.Size = NumberSequence.new(s.Size, 0)
		e.Speed = NumberRange.new(s.Speed * 0.5, s.Speed)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Lifetime = NumberRange.new(s.Life * 0.6, s.Life)
		e.Rate = s.Rate
		e.Acceleration = s.Accel or Vector3.zero
		e.LightEmission = s.Light or 0
		e.Transparency = NumberSequence.new(s.Transp or 0, 1)
		e.Parent = bottom -- emits around the feet
	end
	folder.Parent = root
end

function GearService.Refresh(player: Player)
	local character = player.Character
	if not character then
		return
	end
	local name = DataService.Get(player, "Trail")
	local migrated = Config.MigrateGearName(name) -- "Leaf Trail" (old save) -> "Leaf Boots"
	if migrated ~= name then
		name = migrated
		DataService.Set(player, "Trail", name)
	end
	if name ~= "" and GearService.Owns(player, name) then
		buildTrail(character, (Config.GearByName(name)))
	else
		clearTrail(character)
	end
end

function GearService.OnCharacterAdded(player: Player)
	local character = player.Character
	if character then
		character:WaitForChild("HumanoidRootPart", 5)
		GearService.Refresh(player)
	end
end

local function equip(player: Player, name: string)
	DataService.Set(player, "Trail", name)
	GearService.Refresh(player)
end

-- Give an exclusive pair (Playtime Rewards). Returns false if already owned.
function GearService.GrantExclusive(player: Player, name: string): boolean
	local gear = Config.GearByName(name)
	if not (gear and gear.Exclusive) or DataService.ListHas(player, "Exclusives", name) then
		return false
	end
	DataService.ListAdd(player, "Exclusives", name)
	equip(player, name)
	return true
end

-- Requests
local function onRequest(player: Player, action: any, name: any)
	if typeof(action) ~= "string" then
		return
	end
	local now = os.clock()
	if lastRequest[player] and now - lastRequest[player] < 0.3 then
		return
	end
	lastRequest[player] = now

	if action == "Unequip" then
		equip(player, "")
		return
	end
	if typeof(name) ~= "string" then
		return
	end
	local gear = Config.GearByName(name)
	if not gear then
		return -- unknown trail: ignore
	end

	if action == "Equip" then
		if GearService.Owns(player, name) then
			equip(player, name)
		end
	elseif action == "Buy" then
		if GearService.Owns(player, name) then
			equip(player, name)
		elseif gear.GamePass then
			pendingEquip[player] = name
			MonetizationService.ShowInfo(player, "Pass", gear.GamePass) -- ℹinfo card first
		elseif gear.Exclusive then
			say(player, "🎁 " .. name .. " can't be bought: get them from Playtime Rewards!")
		else
			local k = ladderIndex[name]
			if k ~= DataService.Get(player, "ClimbLevel") + 1 then
				say(player, "🔒 Buy the boots before these first!")
				return
			end
			if DataService.Get(player, "Coins") < gear.Price then
				say(player, "💸 Not enough cash yet!")
				return
			end
			DataService.Add(player, "Coins", -gear.Price)
			DataService.Set(player, "ClimbLevel", k)
			equip(player, name)
			say(player, string.format("✨ %s! Climb speed x%s", name, tostring(gear.Climb)))
		end
	end
end

function GearService.Start(remotes: Folder)
	notify = remotes:WaitForChild("Notify") :: RemoteEvent
	local remote = Instance.new("RemoteEvent")
	remote.Name = "Gear"
	remote.Parent = remotes
	remote.OnServerEvent:Connect(onRequest)

	-- Robux trail bought (or found owned on join)
	for _, gear in Config.Gear do
		if gear.GamePass then
			MonetizationService.OnPassGranted(gear.GamePass, function(player)
				if pendingEquip[player] == gear.Name then
					pendingEquip[player] = nil
					equip(player, gear.Name) -- just bought it: wear it
					say(player, "🌈 " .. gear.Name .. " unlocked!")
				else
					GearService.Refresh(player) -- owned on join: show it if it's the saved one
				end
			end)
		end
	end

	Players.PlayerRemoving:Connect(function(p)
		lastRequest[p] = nil
		pendingEquip[p] = nil
	end)
end

return GearService
