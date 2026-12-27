--!strict
--[[
	ℹTHE "WHAT DO I GET?" CARD. Every Robux button in the game opens this card FIRST: the item's
	picture, what you get (cash packs show YOUR live amount), forever / one-time / timed, and a big
	BUY button. Only BUY opens Roblox's purchase window (the server still checks everything,
	MonetizationService).
	  • Client: PlayerScripts.BuyInfo (BindableEvent):Fire(kind, key)
	      kind "Pass"    = a Config.GamePasses key
	           "Product" = a Config.ProductInfo key, or "PlaytimeSkip"
	           "Style"   = a Robux plot look (Config.BaseStyles Name)
	  • Server: Remotes.BuyInfo (RemoteEvent) the same (Basket button at max, Rainbow Boots in the Boots shop)
]]

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local event = ClientEvents.get("BuyInfo")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit)
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local buyPass = remotes:WaitForChild("BuyPass")
local buyProduct = remotes:WaitForChild("BuyProduct")
local styleRemote = remotes:WaitForChild("BaseStyle")

local camera = workspace.CurrentCamera
local rgb = Color3.fromRGB
local R = UIKit.ROBUX
local Z = UIKit.Z
local WHITE = Color3.new(1, 1, 1)

-- helpers
local function attr(name: string): any
	return player:GetAttribute(name)
end
local function hasPass(key: string): boolean
	return attr("Pass_" .. key) == true
end
local function now(): number
	return workspace:GetServerTimeNow()
end
local function clock(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end
local function money(n: number): string
	return "$" .. Config.Abbrev(n)
end
local function num(p: number): string
	return (p % 1 == 0) and tostring(math.floor(p)) or string.format("%.1f", p)
end
local function ownsSkySteps(): boolean
	return Config.PerkLevel(attr("ReplantPerks") or "", "SkySteps") >= 1 or hasPass("SkySteps")
end
local function styleOwned(name: string): boolean
	for entry in string.gmatch(attr("OwnedStyles") or "", "[^,]+") do
		if entry == name then
			return true
		end
	end
	return false
end
local function styleByName(name: string)
	for _, s in Config.BaseStyles do
		if s.Name == name then
			return s
		end
	end
	return nil
end
local function stepStyleByPass(key: string)
	for _, st in Config.SkyStepStyles do
		if st.Pass == key then
			return st
		end
	end
	return nil
end
local function petByPass(key: string): string?
	for _, k in Config.RobuxPets do
		if Config.Helpers[k] and Config.Helpers[k].Pass == key then
			return k
		end
	end
	return nil
end
local function giftsLeft(): number
	local claimed = "," .. (attr("PlaytimeClaimed") or "") .. ","
	local n = 0
	for i in Config.Playtime.Rewards do
		if not claimed:find("," .. i .. ",", 1, true) then
			n += 1
		end
	end
	return n
end
-- the best coin boots that Rainbow Boots beat ("Faster than Lightning Boots ($1.2B)!")
local function bootsBeaten(climb: number)
	local best = nil
	for _, g in Config.Gear do
		if g.Price and g.Climb and g.Climb <= climb and (not best or g.Climb > best.Climb) then
			best = g
		end
	end
	return best
end
-- Rainbow chance on a fruit, low -> high on the tree (same numbers as the Shop + the odds table)
local function rainbowRange(mult: number): (number, number)
	local function at(h: number): number
		for _, o in Config.MutationOdds(h, nil, mult) do
			if o.Name == "Rainbow" then
				return o.Pct
			end
		end
		return 0
	end
	return at(Config.TreeFruit.MinHeightFraction), at(1)
end
local function goldenMult(): number
	for _, m in Config.Mutations do
		if m.Name == Config.GoldRush.Mutation then
			return m.Multiplier or 3
		end
	end
	return 3
end

-- WHAT EACH ITEM SAYS
--   returns { title, icon, image?, pet?, color, chip, chipColor, head, lines, price, state, stateText?,
--             action?, odds? }   state: buy / owned / bigger / soon / na / done / needSteps
local FOREVER, ONCE = "♾️ YOURS FOREVER", "⚡ ONE-TIME"
local GREEN_CHIP, ORANGE_CHIP, TEAL_CHIP = rgb(40, 185, 90), rgb(240, 135, 30), rgb(30, 150, 175)
local STYLE_LOOK = {
	Candy = { "🍬", rgb(255, 110, 190) },
	Lava = { "🌋", rgb(230, 70, 30) },
	Galaxy = { "🌌", rgb(110, 60, 210) },
}

local show -- (kind, key) defined below

local function build(kind: string, key: string)
	local i = {
		title = "",
		icon = "⭐",
		color = rgb(40, 150, 245),
		chip = FOREVER,
		chipColor = GREEN_CHIP,
		head = "",
		lines = {},
		price = 0,
		state = "buy",
	}
	if kind == "Pass" then
		local pass = Config.GamePasses[key]
		if not pass then
			return nil
		end
		i.title = pass.Display
		i.price = pass.RobuxPrice
		if pass.Id > 0 then
			i.image = "rbxthumb://type=GamePass&id=" .. pass.Id .. "&w=150&h=150"
		end
		i.action = function()
			buyPass:FireServer(key)
		end
		if hasPass(key) then
			i.state = "owned"
		elseif pass.Id == 0 and not RunService:IsStudio() then
			i.state = "soon"
		end
		local pet = petByPass(key)
		local st = stepStyleByPass(key)
		if key == "X2Cash" then
			i.icon, i.color, i.head = "💰", rgb(255, 160, 20), "x2 CASH FOREVER"
			i.lines = {
				"Every fruit you sell pays DOUBLE.",
				"Every sale, every time, every server.",
				"Buy once, keep it forever.",
			}
		elseif key == "FastClimb" then
			i.icon, i.color, i.head = "⚡", rgb(150, 80, 235), "CLIMB 2x FASTER"
			i.lines = {
				"Climb up your tree 2x faster.",
				"More trips up = more fruit = more cash.",
				"You can switch it off in Settings.",
			}
		elseif key == "RainbowTrail" then
			local g = Config.GearByName("Rainbow Boots")
			local climb = g and g.Climb or 4
			local beat = bootsBeaten(climb)
			i.icon, i.color, i.head = "🌈", rgb(200, 60, 200), "CLIMB x" .. num(climb) .. " + RAINBOW"
			i.lines = {
				"Rainbow Boots: climb x" .. num(climb) .. " right away.",
				beat and string.format("Faster than %s (%s)!", beat.Name, money(beat.Price))
					or "Skip the boot shop grind!",
				"A rainbow trail follows you. Forever.",
			}
		elseif key == "SellAnywhere" then
			i.icon, i.color, i.head = "💸", rgb(30, 170, 110), "SELL FROM ANYWHERE"
			i.lines = {
				"Sell your basket right where you are.",
				"No walking back down to the stand.",
				"Climb, fill, sell, repeat. Way faster!",
			}
		elseif key == "HelperSlots" then
			local base = Config.HelperSlots
			i.icon, i.color, i.head = "🐾", rgb(40, 150, 245), "+2 PET SLOTS"
			i.lines = {
				string.format("Equip %d pets at once instead of %d.", base + 2, base),
				"Every pet earns cash into your crate.",
				"More pets out = more cash, forever.",
			}
		elseif key == "AutoFarm" then
			i.icon, i.color, i.head = "🤖", rgb(215, 40, 60), "FARMS FOR YOU (AFK)"
			i.lines =
				{ "Climbs, picks and sells all by itself.", "Earn cash while you chill.", "Sell Anywhere is included!" }
		elseif Config.GearToolByKey(key) then -- Speed Coil / Jump Coil / Grapple Hook
			local t = Config.GearToolByKey(key)
			local slot = table.find(Config.GearTools, t) or 1
			i.tool, i.icon, i.color = key, t.Icon, t.Color:Lerp(Color3.new(0, 0, 0), 0.25)
			if t.WalkSpeed then
				i.head = string.format(
					"RUN %d%% FASTER",
					math.floor((t.WalkSpeed / (Config.BaseWalkSpeed or 16) - 1) * 100 + 0.5)
				)
				i.lines = {
					"Hold it and zoom around the map!",
					"Get anywhere in no time!",
					string.format("Tap its slot (or press %d) to hold it.", slot),
				}
			elseif t.JumpHeight then
				i.head = "JUMP "
					.. num(t.JumpHeight / game:GetService("StarterPlayer").CharacterJumpHeight)
					.. "x HIGHER"
				i.lines = {
					"Hold it and jump way up high!",
					"Even higher jumps off your Sky Steps!",
					string.format("Tap its slot (or press %d) to hold it.", slot),
				}
			else
				i.head = "FLY ON A ROPE"
				i.lines = {
					"Tap a spot: the rope pulls you there!",
					"Zip up cliffs, roofs and ledges.",
					"It can't grab trees (climb those!).",
				}
			end
		elseif Config.BasketStyleByPass(key) then -- Robux basket styles
			local bs = Config.BasketStyleByPass(key)
			i.basket, i.icon, i.color = bs.Key, bs.Icon, rgb(235, 130, 30)
			i.head = string.upper(bs.Name) .. " BASKET"
			i.lines =
				{ bs.Desc .. "!", "Same basket size, a way cooler look.", "Everyone sees it on your back. Forever." }
		elseif pet then
			local h = Config.Helpers[pet]
			i.pet, i.icon, i.color = pet, h.Icon, rgb(230, 60, 120)
			i.head = "💰 x" .. num(Config.HelperPower(pet, 1)) .. " CASH POWER"
			i.lines = {
				"Full power right away, no leveling!",
				"No egg, no luck: it's 100% yours.",
				"Earns cash into your crate. Forever.",
			}
		elseif pass.Capacity then
			local cap = attr("BagCapacity") or 0
			i.icon, i.color, i.head = "🧺", rgb(235, 130, 30), "CARRY " .. pass.Capacity .. " FRUIT"
			i.lines = {
				cap < pass.Capacity and string.format("Your basket: %d → %d fruit.", cap, pass.Capacity)
					or string.format("Your basket already holds %d.", cap),
				"Fewer trips down = more cash per climb.",
				"Bigger basket, forever.",
			}
			if i.state == "buy" and cap >= pass.Capacity then
				i.state = "bigger"
			end
		elseif key == "SkySteps" then
			i.icon, i.color, i.head = "🧱", rgb(40, 150, 245), "WALK ON AIR"
			i.lines = {
				"Jump, then press Jump again in the air:",
				"a block pops up under your feet!",
				"Keep pressing to climb the sky like stairs.",
			}
			if ownsSkySteps() then
				i.state = "owned"
			end
		elseif key == "SuperSteps" or st then
			local S = Config.SkySteps
			if st then
				i.icon, i.color, i.head = st.Icon, st.Color:Lerp(Color3.new(0, 0, 0), 0.15), string.upper(st.Name)
				i.lines = {
					st.Desc .. ".",
					"Your Sky Steps blocks get this look.",
					"Needs Sky Steps. Switch styles any time.",
				}
			else
				i.icon, i.color, i.head = "⚡", rgb(130, 70, 235), "BIGGER + BOUNCIER"
				i.lines = {
					"Bigger Sky Steps blocks.",
					string.format("They stay %s s and bounce you higher.", num(S.Super.Life)),
					"Needs Sky Steps.",
				}
			end
			if i.state == "buy" and not ownsSkySteps() then
				i.state = "needSteps"
				i.action = function()
					show("Pass", "SkySteps")
				end
			end
		else
			i.lines = { "Yours forever." }
		end
	elseif kind == "Product" then
		i.chip, i.chipColor = ONCE, ORANGE_CHIP
		i.action = function()
			buyProduct:FireServer(key)
		end
		if key == "PlaytimeSkip" then
			local left = giftsLeft()
			i.title, i.icon, i.color, i.head = "Skip All Gifts", "🎁", rgb(170, 70, 235), "ALL GIFTS NOW"
			i.price = Config.Playtime.SkipRobuxPrice
			if Config.Playtime.SkipImage then
				i.image = "rbxassetid://" .. Config.Playtime.SkipImage
			end
			i.lines = {
				"Get every playtime gift that's left, right now.",
				left > 0 and string.format("%d gift%s left: no more waiting!", left, left == 1 and "" or "s")
					or "You already have them all!",
				"Skips the timers on all of them.",
			}
			if left == 0 then
				i.state = "done"
			end
		else
			local p = Config.ProductInfo[key]
			if not p then
				return nil
			end
			i.title, i.icon, i.price = p.Display, p.Icon or "⭐", p.RobuxPrice
			if p.Image then
				i.image = "rbxassetid://" .. p.Image
			end
			if p.Multiplier then -- cash packs: YOUR amount (the server gives the same formula)
				local amount = Config.CashPackAmount(key, attr("TreeTier") or 1, attr("TreeLevel") or 1)
				i.color, i.head = rgb(225, 55, 50), "+" .. money(amount) .. " CASH"
				local cost = Config.NextUpgradeCost(attr("TreeTier") or 1, attr("TreeLevel") or 1)
				if p.Ahead then -- Vault = a whole tree evolution (Config.CashPackAmount)
					i.lines = {
						"Pays for a WHOLE tree evolution!",
						string.format("= your next %d tree upgrades, at once.", p.Ahead),
						"Lands in your cash right away.",
					}
				else
					i.lines = {
						cost >= 5000 and string.format("= %sx your next tree upgrade!", num(p.Multiplier))
							or (
								p.Multiplier >= 5 and "Pays for lots of tree upgrades!"
								or "Pays for your next tree upgrade!"
							),
						"The amount grows with your tree.",
						"Lands in your cash right away.",
					}
				end
			elseif key == "ServerLuck" then
				local L = Config.ServerLuck
				local base = (workspace:GetAttribute("LuckyServer") == true and attr("RandomItemsRestricted") == false)
						and Config.LuckyServer.FruitLuckMult
					or 1
				local a, b = rainbowRange(base)
				local c, d = rainbowRange(base * L.Multiplier)
				local left = (workspace:GetAttribute("ServerLuckUntil") or 0) - now()
				i.color, i.chip, i.chipColor =
					rgb(30, 165, 90), string.format("⏱️ %d MIN · EVERYONE", L.Minutes), TEAL_CHIP
				i.head = string.format("x%d LUCK · %d MIN", L.Multiplier, L.Minutes)
				i.lines = {
					string.format("x%d luck for EVERYONE in this server.", L.Multiplier),
					string.format("Rainbow fruit: %.1f-%.0f%% → %.1f-%.0f%%", a, b, c, d),
					left > 0 and string.format("ON now: %s left. Buy = +%d min!", clock(left), L.Minutes)
						or string.format("Lasts %d min. Buy again = +%d min.", L.Minutes, L.Minutes),
				}
				i.odds = true
				if attr("RandomItemsRestricted") ~= false then -- paid random items policy
					i.state, i.stateText, i.odds = "na", "NOT IN YOUR COUNTRY", false
					i.lines = { "Server Luck is not available in your country.", "", "" }
				end
			elseif key == "GoldRush" then
				local G = Config.GoldRush
				local left = (workspace:GetAttribute("GoldRushUntil") or 0) - now()
				i.color, i.chip, i.chipColor =
					rgb(225, 150, 20), string.format("⏱️ %d MIN · EVERYONE", G.Minutes), TEAL_CHIP
				i.head = string.format("GOLDEN FRUIT · %d MIN", G.Minutes)
				i.lines = {
					string.format("Every fruit grows GOLDEN (x%s cash).", num(goldenMult())),
					"For EVERYONE in this server!",
					left > 0 and string.format("ON now: %s left. Buy = +%d min!", clock(left), G.Minutes)
						or string.format("Buy again = +%d min.", G.Minutes),
				}
			end
		end
	elseif kind == "Style" then
		local s = styleByName(key)
		if not (s and s.GamePassId) then
			return nil
		end
		local look = STYLE_LOOK[s.Name] or { "🎨", rgb(40, 150, 245) }
		i.title, i.icon, i.color, i.price = s.Name .. " Plot", look[1], look[2], s.RobuxPrice
		i.image = "rbxthumb://type=GamePass&id=" .. s.GamePassId .. "&w=150&h=150"
		i.head = string.upper(s.Name) .. " PLOT LOOK"
		i.lines = {
			"Your whole plot gets the " .. s.Name .. " look.",
			"Everyone in the server sees it.",
			"Switch looks any time in Styles.",
		}
		i.action = function()
			styleRemote:FireServer("Buy", key)
		end
		if styleOwned(s.Name) then
			i.state = "owned"
		end
	else
		return nil
	end
	return i
end

-- THE CARD (one window, filled per item)
local gui = Instance.new("ScreenGui")
gui.Name = "SkyTreeBuyInfo"
gui.ResetOnSpawn = false
gui.DisplayOrder = 40 -- above the Shop / windows (20) and Sky Steps (30)
gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local dim = Instance.new("TextButton") -- dark screen behind the card; tap = close
dim.Name = "Dim"
dim.Text = ""
dim.AutoButtonColor = false
dim.BackgroundColor3 = Color3.new(0, 0, 0)
dim.BackgroundTransparency = 0.45
dim.BorderSizePixel = 0
dim.Size = UDim2.fromScale(1, 1)
dim.ZIndex = 1
dim.Visible = false
dim.Parent = gui

local W, H = 640, 470
local win =
	UIKit.window(gui, { name = "BuyInfo", title = "", theme = "banner", w = W, h = H, headerColor = rgb(255, 170, 40) })
local frame, panel = win.frame, win.panel
local header = frame:FindFirstChild("Header")
local PW, PH = win.panelSize.X, win.panelSize.Y
frame:GetPropertyChangedSignal("Visible"):Connect(function()
	dim.Visible = frame.Visible
end)
dim.Activated:Connect(function()
	frame.Visible = false
end)

-- left: the picture (+ the pet itself, turning) and the forever / one-time chip
local pic = UIKit.frame(panel, WHITE, UDim2.fromOffset(200, 200), UDim2.fromOffset(16, 16), Z.Card)
pic.Name = "Picture"
pic.ClipsDescendants = true
UIKit.corner(pic, 16)
UIKit.stroke(pic, UIKit.INK, 3)
local picGrad = UIKit.gradient(pic, WHITE, WHITE)
UIKit.sunburst(pic, 200, UDim2.fromScale(0.5, 0.5), rgb(255, 250, 200), Z.Rays)
local emoji = UIKit.label(pic, "", UDim2.fromOffset(130, 130), UDim2.fromOffset(35, 35), 110, Z.CardFront, nil, 0)
local img = Instance.new("ImageLabel")
img.Name = "Image"
img.BackgroundTransparency = 1
img.Size = UDim2.fromOffset(176, 176)
img.Position = UDim2.fromOffset(12, 12)
img.ScaleType = Enum.ScaleType.Fit
img.ZIndex = Z.CardText
img.Parent = pic
UIKit.corner(img, 14)
local vp = Instance.new("ViewportFrame")
vp.Name = "Pet"
vp.BackgroundTransparency = 1
vp.Size = UDim2.fromScale(1, 1)
vp.ZIndex = Z.CardText
vp.Ambient = rgb(190, 190, 190)
vp.LightColor = WHITE
vp.LightDirection = Vector3.new(-0.6, -1, -0.8)
vp.Visible = false
vp.Parent = pic
local vpCam = Instance.new("Camera")
vpCam.FieldOfView = 30
vpCam.Parent = vp
vp.CurrentCamera = vpCam
local petModel: Model? = nil

local chip = UIKit.frame(panel, GREEN_CHIP, UDim2.fromOffset(200, 42), UDim2.fromOffset(16, 228), Z.Card)
UIKit.corner(chip, 12)
UIKit.stroke(chip, UIKit.INK, 3)
local chipText = UIKit.label(chip, "", UDim2.new(1, -12, 1, -10), UDim2.fromOffset(6, 5), 22, Z.CardText, nil, 2)

local details = UIKit.button(
	panel,
	rgb(30, 120, 75),
	UDim2.fromOffset(200, 56),
	UDim2.fromOffset(16, PH - 16 - 56),
	Z.CardFront,
	"📊 See all odds",
	22
)
details.Name = "OddsDetails"
details.Visible = false

-- right: the big headline, 3 lines of what you get, the BUY button
local X0 = 232
local RW = PW - X0 - 16
local head =
	UIKit.label(panel, "", UDim2.fromOffset(RW, 58), UDim2.fromOffset(X0, 14), 42, Z.CardText, rgb(255, 235, 110), 4)
head.TextXAlignment = Enum.TextXAlignment.Left
local lineLabels = {}
for n = 1, 3 do
	local l = UIKit.label(
		panel,
		"",
		UDim2.fromOffset(RW, 54),
		UDim2.fromOffset(X0, 80 + (n - 1) * 60),
		25,
		Z.CardText,
		WHITE,
		2.5
	)
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextWrapped = true
	lineLabels[n] = l
end
local buy, buyText =
	UIKit.button(panel, UIKit.GREEN, UDim2.fromOffset(RW, 72), UDim2.fromOffset(X0, PH - 16 - 72), Z.CardFront, "", 38)
buy.Name = "Buy"

local current = nil -- { kind, key }
local info = nil -- the last build()

local function setPicture(i)
	if petModel then
		petModel:Destroy()
		petModel = nil
	end
	vp.Visible = false
	img.Visible = false
	img.Image = ""
	emoji.Text = i.icon
	emoji.Visible = true
	if i.pet then
		local models = ReplicatedStorage.SkyTree:FindFirstChild("HelperModels")
		local template = models and models:FindFirstChild(i.pet)
		if template then
			local m = template:Clone()
			m.Parent = vp
			local h = template:GetAttribute("Height") or 5
			vpCam.CFrame = CFrame.lookAt(Vector3.new(0, h * 0.55, h * 2.9), Vector3.new(0, h * 0.48, 0))
			petModel = m
			vp.Visible = true
			emoji.Visible = false
			return
		end
	end
	if i.basket then -- the basket style itself, turning (ReplicatedStorage.SkyTree.BasketLook)
		local ok, BasketLook = pcall(require, ReplicatedStorage.SkyTree:FindFirstChild("BasketLook"))
		if ok and BasketLook then
			local m, r = BasketLook.Preview(i.basket, math.max(16, attr("BagCapacity") or 16), 6)
			m.Parent = vp
			vpCam.CFrame = CFrame.lookAt(Vector3.new(0, r * 0.95, r * 2.7), Vector3.new(0, r * 0.05, 0))
			petModel = m
			vp.Visible = true
			emoji.Visible = false
			return
		end
	end
	if i.tool then -- the gear tool itself, turning
		local models = ReplicatedStorage.SkyTree:FindFirstChild("GearToolModels")
		local template = models and models:FindFirstChild(i.tool)
		if template then
			local m = template:Clone()
			local cf, size = m:GetBoundingBox()
			m.WorldPivot = CFrame.new(cf.Position)
			m:PivotTo(CFrame.new())
			m.Parent = vp
			local r = math.max(size.X, size.Y, size.Z)
			vpCam.CFrame = CFrame.lookAt(Vector3.new(0, r * 0.4, r * 2.9), Vector3.new())
			petModel = m
			vp.Visible = true
			emoji.Visible = false
			return
		end
	end
	if i.image then
		img.Image = i.image
		img.Visible = true
		emoji.Visible = not img.IsLoaded -- the emoji shows until the picture has loaded (or if it never does)
	end
end
img:GetPropertyChangedSignal("IsLoaded"):Connect(function()
	if img.Visible and img.IsLoaded then
		emoji.Visible = false
	end
end)

local BUTTON = {
	owned = "✔ OWNED",
	bigger = "✔ YOURS IS BIGGER",
	soon = "COMING SOON",
	done = "✔ ALL CLAIMED",
}
local function apply(i)
	info = i
	win.title.Text = i.title
	if header then
		header.BackgroundColor3 = i.color
	end
	picGrad.Color = ColorSequence.new(i.color:Lerp(WHITE, 0.45), i.color)
	chip.BackgroundColor3 = i.chipColor
	chipText.Text = i.chip
	head.Text = i.head
	for n, l in lineLabels do
		l.Text = i.lines[n] or ""
	end
	details.Visible = i.odds == true
	if i.state == "buy" then
		buy.BackgroundColor3 = UIKit.GREEN
		buyText.Text = "BUY  " .. R .. " " .. tostring(i.price)
	elseif i.state == "needSteps" then
		buy.BackgroundColor3 = rgb(60, 150, 255)
		buyText.Text = "🧱 GET SKY STEPS FIRST"
	else
		buy.BackgroundColor3 = UIKit.GREY
		buyText.Text = i.stateText or BUTTON[i.state] or "—"
	end
end

local token = 0
show = function(kind: string, key: string)
	if typeof(kind) ~= "string" or typeof(key) ~= "string" then
		return
	end
	local i = build(kind, key)
	if not i then
		return
	end
	current = { kind = kind, key = key }
	setPicture(i)
	apply(i)
	if not frame.Visible then
		UIKit.popIn(win, camera)
	end
	-- live numbers while it's open (timers, cash amount, bought -> OWNED)
	token += 1
	local my = token
	task.spawn(function()
		while frame.Visible and token == my do
			task.wait(0.5)
			if frame.Visible and token == my and current then
				local again = build(current.kind, current.key)
				if again then
					apply(again)
				end
			end
		end
	end)
end

buy.Activated:Connect(function()
	local i = info
	if not (i and i.action) then
		return
	end
	if i.state == "buy" then
		frame.Visible = false -- Roblox's purchase window comes up now
		i.action()
	elseif i.state == "needSteps" then
		i.action()
	end
end)
details.Activated:Connect(function()
	frame.Visible = false -- the odds table is a normal window (under this card)
	local ev = ClientEvents.find("ShowOdds")
	if ev then
		ev:Fire("ServerLuck")
	end
end)

-- the pet turns slowly, like in the Shop
RunService.RenderStepped:Connect(function()
	if petModel and frame.Visible then
		petModel:PivotTo(CFrame.Angles(0, os.clock() * 0.8, 0))
	end
end)

event.Event:Connect(show)
task.spawn(function()
	local r = remotes:WaitForChild("BuyInfo", 60)
	if r then
		r.OnClientEvent:Connect(show)
	end
end)

return nil
