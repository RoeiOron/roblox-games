--!strict
-- Choosing and buying eggs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local helpersRemote = remotes:WaitForChild("Helpers")
local fmt = Config.Abbrev

local PetCards = require(script.Parent.PetCards)
local PetPictures = require(script.Parent.PetPictures)
local PetWindow = require(script.Parent.PetWindow)
local GoldenEggEvent = require(script.Parent.GoldenEggEvent)

local EggPage = {}

-- EGG page: the egg's pets as cards (2 rows), their chances, and HATCH
EggPage.eggPage = Instance.new("Frame")
EggPage.eggPage.BackgroundTransparency = 1
EggPage.eggPage.Size = UDim2.fromScale(1, 1)
EggPage.eggPage.Parent = PetWindow.body

local infoL = PetCards.label(
	EggPage.eggPage,
	"",
	UDim2.new(0.62, 0, 0, 26),
	UDim2.fromOffset(14, 8),
	22,
	PetCards.rgb(255, 230, 140)
)
infoL.TextXAlignment = Enum.TextXAlignment.Left
local noteL = PetCards.label(
	EggPage.eggPage,
	"",
	UDim2.new(0.38, -20, 0, 22),
	UDim2.new(0.62, 0, 0, 10),
	16,
	PetCards.rgb(200, 215, 240)
)
noteL.TextXAlignment = Enum.TextXAlignment.Right

local grid = Instance.new("Frame")
grid.BackgroundTransparency = 1
grid.Position = UDim2.fromOffset(12, 40)
grid.Size = UDim2.new(1, -24, 1, -124)
grid.Parent = EggPage.eggPage
local gl = Instance.new("UIGridLayout")
gl.CellSize = UDim2.new(1 / 5, -10, 0.5, -5) -- 2 rows: 4 or 5 cards each (an egg has 7, 8 or 10 pets)
gl.CellPadding = UDim2.fromOffset(10, 10)
gl.SortOrder = Enum.SortOrder.LayoutOrder
gl.HorizontalAlignment = Enum.HorizontalAlignment.Center
gl.VerticalAlignment = Enum.VerticalAlignment.Center
gl.Parent = grid

-- bottom row:  [restock]  [-][ 3 ][+][MAX]  [ HATCH x3 $... ]  [12 left]
local hatchBtn, hatchText = PetCards.button(
	EggPage.eggPage,
	"HATCH",
	PetCards.rgb(70, 215, 60),
	UDim2.fromOffset(296, 58),
	UDim2.new(0.5, 4, 1, -71),
	30
)
hatchBtn.Name = "Hatch"
local stockL = PetCards.label(
	EggPage.eggPage,
	"",
	UDim2.fromOffset(116, 24),
	UDim2.new(0.5, 310, 1, -54),
	20,
	PetCards.rgb(190, 230, 255)
)
stockL.TextXAlignment = Enum.TextXAlignment.Left
local restockL = PetCards.label(
	EggPage.eggPage,
	"",
	UDim2.fromOffset(160, 24),
	UDim2.new(0, 14, 1, -54),
	20,
	PetCards.rgb(255, 230, 140)
)
restockL.TextXAlignment = Enum.TextXAlignment.Left

-- MULTI-HATCH amount: type a number, or use - / + / MAX. It's clamped to the stock left, what
-- you can afford and Config.EggShop.MaxPerHatch (the server checks all of that again).
local amount = 1
local maxAmount = 1 -- set by refreshEggPage()
local minusBtn = PetCards.button(
	EggPage.eggPage,
	"-",
	PetCards.rgb(255, 120, 90),
	UDim2.fromOffset(44, 50),
	UDim2.new(0.5, -250, 1, -67),
	32
)
minusBtn.Name = "Minus"
local amountBox = Instance.new("TextBox")
amountBox.Name = "Amount"
amountBox.Size = UDim2.fromOffset(72, 50)
amountBox.Position = UDim2.new(0.5, -200, 1, -67)
amountBox.BackgroundColor3 = Color3.new(1, 1, 1)
amountBox.FontFace = Config.FONT
amountBox.TextScaled = true
amountBox.TextColor3 = PetCards.INK
amountBox.Text = "1"
amountBox.PlaceholderText = "#"
amountBox.ClearTextOnFocus = true
amountBox.ZIndex = 4
amountBox.Parent = EggPage.eggPage
PetCards.corner(amountBox, 12)
PetCards.stroke(amountBox, PetCards.INK, 3)
do
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = 32
	c.Parent = amountBox
end
local plusBtn = PetCards.button(
	EggPage.eggPage,
	"+",
	PetCards.rgb(80, 200, 90),
	UDim2.fromOffset(44, 50),
	UDim2.new(0.5, -122, 1, -67),
	32
)
plusBtn.Name = "Plus"
local maxBtn = PetCards.button(
	EggPage.eggPage,
	"MAX",
	PetCards.rgb(255, 170, 30),
	UDim2.fromOffset(66, 50),
	UDim2.new(0.5, -72, 1, -67),
	24
)
maxBtn.Name = "Max"

local restrictedCover = Instance.new("Frame")
restrictedCover.Size = UDim2.fromScale(1, 1)
restrictedCover.BackgroundColor3 = PetCards.rgb(20, 22, 35)
restrictedCover.BackgroundTransparency = 0.08
restrictedCover.ZIndex = 20
restrictedCover.Visible = false
restrictedCover.Parent = EggPage.eggPage
PetCards.corner(restrictedCover, 14)
PetCards.label(
	restrictedCover,
	"🥚 Eggs aren't available in your country.",
	UDim2.new(1, -40, 0, 50),
	UDim2.new(0, 20, 0.5, -25),
	30
).ZIndex =
	21

-- a LUCKY private server: the egg's lucky odds (each egg's rarest pets x2). The server rolls with
-- exactly these (Config.LuckyEggOdds); not where paid random items are restricted (there eggs can't be
-- bought at all).
local function luckyHere(): boolean
	return workspace:GetAttribute("LuckyServer") == true and PetCards.attr("RandomItemsRestricted") == false
end
function EggPage.eggOdds(egg): { [string]: number }
	return luckyHere() and egg.LuckyOdds or egg.Odds
end

function EggPage.buildEggCards()
	for _, c in grid:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local key = GoldenEggEvent.shownEgg()
	local egg = key and Config.Eggs[key]
	if not egg then
		return
	end
	local found = PetCards.foundSet()
	-- a floor you've never been to: its pets are "???" silhouettes (curiosity!)
	local locked = not PetWindow.floorVisited(egg.Floor)
	local cols = #egg.Helpers <= 8 and 4 or 5
	gl.CellSize = UDim2.new(1 / cols, -10, 0.5, -5)
	for i, hk in egg.Helpers do
		local h = Config.Helpers[hk]
		local secret = h.Rarity == "Secret"
		local hidden = not found[hk] and (secret or locked)
		local card = Instance.new("Frame")
		card.LayoutOrder = i
		card.BackgroundColor3 = Color3.new(1, 1, 1)
		card.Parent = grid
		PetCards.corner(card, 12)
		PetCards.stroke(
			card,
			h.Golden and Config.GoldenPet.Color or (secret and PetCards.rgb(255, 255, 255) or PetCards.INK),
			h.Golden and 4 or 3
		)
		PetCards.rarityGradient(card, h.Rarity)
		PetCards.studs(card)
		-- the pet gets most of the card (phones show these cards small); the % sits on top of it
		-- a SECRET you've never found stays a silhouette (name + % still shown: Roblox rules)
		PetPictures.petViewport(card, hk, UDim2.new(1, -8, 1, -46), UDim2.fromOffset(4, 4), nil, hidden)
		local pct = PetCards.label(
			card,
			string.format("%s%%", tostring(EggPage.eggOdds(egg)[hk])),
			UDim2.new(1, -8, 0, 26),
			UDim2.fromOffset(4, 2),
			24
		)
		pct.TextXAlignment = Enum.TextXAlignment.Left
		pct.ZIndex = 7
		PetCards.label(
			card,
			(locked and not found[hk]) and "???" or h.Name,
			UDim2.new(1, -8, 0, 22),
			UDim2.new(0, 4, 1, -44),
			19
		)
		PetCards.label(
			card,
			string.format(
				"%s · 💰 x%s · Lv%d",
				secret and "SECRET" or h.Rarity,
				PetWindow.powerText(Config.HelperPower(hk, 1)),
				Config.HelperMaxLevel(hk)
			),
			UDim2.new(1, -8, 0, 18),
			UDim2.new(0, 4, 1, -22),
			15,
			PetCards.rgb(255, 245, 160)
		)
	end
	PetWindow.bodyStroke.Color = egg.Color
end

local function cycle(): number
	return math.floor(workspace:GetServerTimeNow() / Config.EggShop.RestockSeconds)
end
local function boughtNow(): { [string]: number }
	local t = {}
	if PetCards.attr("EggCycle") == cycle() then
		for key, n in string.gmatch(PetCards.attr("EggBought") or "", "([%w_]+):(%d+)") do
			t[key] = tonumber(n)
		end
	end
	return t
end

local canHatch = false
function EggPage.refreshEggPage()
	local key = GoldenEggEvent.shownEgg()
	if not key then
		return
	end -- on My Pets / Index
	local egg = Config.Eggs[key]
	local fl = Config.EggFloors[egg.Floor]
	local golden = egg.Golden == true
	local now = workspace:GetServerTimeNow()
	local left = Config.EggShop.RestockSeconds - (now % Config.EggShop.RestockSeconds)
	restockL.Text = golden and ("✨ Ends in " .. PetCards.clock(GoldenEggEvent.goldenLeft()))
		or (Config.EggShop.Unlimited and "" or ("🔄 Restock " .. PetCards.clock(left))) -- no restock timer
	restrictedCover.Visible = PetCards.attr("EggsRestricted") == true
	-- golden eggs: Config.GoldenEgg.Stock golden hatches per player per event (not the 5-min restock)
	local stock = golden and { [key] = Config.GoldenEgg.Stock } or Config.EggStock(cycle())
	local bought = golden and { [key] = GoldenEggEvent.goldenBoughtNow() }
		or (Config.EggShop.Unlimited and {} or boughtNow())
	local coins = PetCards.attr("Coins") or 0
	local price = Config.EggPrice(key)
	local remaining = (stock[key] or 0) - (bought[key] or 0)
	local locked = not PetWindow.floorVisited(egg.Floor)
	-- another floor's egg: sold at that floor's stall (old mode only; AnyStall = every stall sells it)
	local elsewhere = not Config.EggShop.AnyStall and egg.Floor ~= PetWindow.stallFloor
	if locked then
		infoL.Text = string.format("🔒 %s eggs · go up to the %s floor to unlock them!", fl.Display, fl.Name)
		noteL.Text = "Who's inside? Visit the floor to find out!"
	elseif golden then
		infoL.Text =
			string.format("✨ %s · every pet hatches GOLDEN (x%d power)!", egg.Name, Config.GoldenPet.PowerMult)
		noteL.Text = string.format("%d golden hatches per player · same chances", Config.GoldenEgg.Stock)
	else
		infoL.Text = string.format("%s %s · %s pets x%d power", egg.Icon, egg.Name, fl.Display, fl.Power)
		noteL.Text = egg.Slot == 3 and "🌟 The Legendary + Secret are ONLY in this egg!"
			or (egg.Slot == 2 and "Has the Epic pet!" or "Common, Uncommon + Rare pets")
	end
	-- lucky server: say so (the cards show the lucky %)
	noteL.TextColor3 = PetCards.rgb(200, 215, 240)
	if luckyHere() and not locked then
		noteL.Text = "🍀 LUCKY SERVER: the rarest pets x2!"
		noteL.TextColor3 = PetCards.rgb(140, 255, 150)
	end
	canHatch = false
	local grey = PetCards.rgb(85, 85, 100)
	if locked then
		hatchText.Text = "🔒 " .. fl.Display .. " floor"
		stockL.Text = "Not visited yet"
		hatchBtn.BackgroundColor3 = grey
	elseif elsewhere then
		hatchText.Text = string.format("%s Buy at the %s stall", fl.Icon, fl.Name)
		stockL.Text = "Take the elevator!"
		hatchBtn.BackgroundColor3 = grey
	elseif golden and GoldenEggEvent.goldenLeft() <= 0 then
		hatchText.Text = "✨ GONE!"
		stockL.Text = "Watch for the next one"
		hatchBtn.BackgroundColor3 = grey
	elseif (stock[key] or 0) == 0 then
		hatchText.Text = "NOT IN STOCK"
		stockL.Text = "Try the next restock!"
		hatchBtn.BackgroundColor3 = grey
	elseif remaining <= 0 then
		hatchText.Text = golden and "✨ ALL YOURS!" or "SOLD OUT"
		stockL.Text = golden and "Next Golden Egg soon" or "New eggs at the restock"
		hatchBtn.BackgroundColor3 = grey
	else
		maxAmount = math.max(1, math.min(remaining, Config.EggShop.MaxPerHatch, math.floor(coins / price)))
		if amount > maxAmount and not amountBox:IsFocused() then
			amount = maxAmount -- e.g. after buying, less stock is left
			amountBox.Text = tostring(amount)
		end
		hatchText.Text = amount > 1 and string.format("🥚 HATCH x%d  $%s", amount, fmt(price * amount))
			or ("🥚 HATCH  $" .. fmt(price))
		stockL.Text = (Config.EggShop.Unlimited and not golden) and "" or (remaining .. " left")
		hatchBtn.BackgroundColor3 = coins >= price * amount
				and (golden and Config.GoldenEgg.Color or PetCards.rgb(70, 215, 60))
			or PetCards.rgb(70, 130, 80)
		canHatch = true
	end
	for _, b in { minusBtn, amountBox, plusBtn, maxBtn } do
		b.Visible = canHatch -- nothing to choose when it's locked / sold out / sold elsewhere
	end
end

workspace:GetAttributeChangedSignal("LuckyServer"):Connect(function()
	EggPage.buildEggCards()
	EggPage.refreshEggPage()
end)

local function setAmount(n: number?)
	amount = math.clamp(math.floor(n or 1), 1, math.max(1, maxAmount))
	amountBox.Text = tostring(amount)
	EggPage.refreshEggPage()
end
minusBtn.Activated:Connect(function()
	setAmount(amount - 1)
end)
plusBtn.Activated:Connect(function()
	setAmount(amount + 1)
end)
maxBtn.Activated:Connect(function()
	setAmount(maxAmount)
end)
amountBox:GetPropertyChangedSignal("Text"):Connect(function()
	local digits = string.sub((amountBox.Text:gsub("%D", "")), 1, 3) -- numbers only
	if digits ~= amountBox.Text then
		amountBox.Text = digits
	end
end)
amountBox.FocusLost:Connect(function()
	setAmount(tonumber(amountBox.Text) or amount)
end)

hatchBtn.Activated:Connect(function()
	local key = GoldenEggEvent.shownEgg()
	if canHatch and key then
		-- the server checks the floor, stock, price, policy (and clamps the amount again)
		if amount > 1 then
			helpersRemote:FireServer("BuyMany", key, amount)
		else
			helpersRemote:FireServer("Buy", key)
		end
	end
end)

return EggPage
