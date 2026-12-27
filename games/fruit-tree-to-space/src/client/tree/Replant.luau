--!strict
--[[
	the REPLANT window (the endgame). REPLANT 2.0, three tabs: Replant what you get (cash x1.5 on
	top of the last, climb, Seeds, a new tree look), what you keep and what starts over. The
	REPLANT button needs TWO taps (so a phone tap by accident can't wipe your run) and only ASKS
	(remote "Replant"). Seed Shop permanent perks bought with Seeds (Config.ReplantPerks): Sky
	Steps (with an ON / OFF switch), Head Start, Keep Boots, Pet Slot, Fast Fruit. Tree Looks
	every Replant unlocks a look for ALL your trees (Config.TreeLooks). Opens from the bottom bar's
	"Replant!" button at the max tree (OpenWindow "Replant") and from the "Seed Shop" chip in
	the left column (OpenWindow "SeedShop"; it shows once you have replanted). The server checks and
	does everything (ReplantService, remote "SeedShop").
]]

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit)
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local replantRemote = remotes:WaitForChild("Replant")
local shopRemote = remotes:WaitForChild("SeedShop")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local Z = UIKit.Z
local rgb = Color3.fromRGB
local INK = UIKit.INK

local function attr(name: string, default: any): any
	local v = player:GetAttribute(name)
	if v == nil then
		return default
	end
	return v
end

local function sfx(name: string)
	local e = ClientEvents.find("PlaySfx")
	if e then
		e:Fire(name)
	end
end

local openWindow = ClientEvents.get("OpenWindow")

local gui = Instance.new("ScreenGui")
gui.Name = "SkyTreeReplant"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20 -- like the other windows
gui.Parent = player:WaitForChild("PlayerGui")

local win = UIKit.window(gui, {
	name = "Replant",
	title = "🔄 REPLANT",
	theme = "banner",
	headerColor = rgb(255, 165, 30),
	w = 760,
	h = 600,
	tabs = {
		{ key = "Main", text = "🔄 Replant" },
		{ key = "Shop", text = "🌰 Seed Shop", color = rgb(110, 200, 90) },
		{ key = "Looks", text = "🎨 Tree Looks", color = rgb(190, 120, 255) },
	},
})

-- REPLANT tab
local page = win.page("Main")

UIKit.label(
	page,
	"Start again from a tiny Apple seed: MORE cash, FASTER climbing, Seeds + a new look!",
	UDim2.new(1, -8, 0, 30),
	UDim2.fromOffset(4, 2),
	25,
	Z.CardText
)

-- the multiplier: x1.5 -> x2.3
local multBox = UIKit.frame(page, rgb(255, 205, 40), UDim2.new(1, -16, 0, 74), UDim2.fromOffset(8, 36), Z.Card)
UIKit.corner(multBox, 16)
UIKit.stroke(multBox, INK, 3)
UIKit.gradient(multBox, Color3.new(1, 1, 1), rgb(220, 190, 120))
local multText = UIKit.label(multBox, "", UDim2.new(1, -16, 0, 46), UDim2.fromOffset(8, 4), 42, Z.CardText)
local countText =
	UIKit.label(multBox, "", UDim2.new(1, -16, 0, 20), UDim2.fromOffset(8, 50), 19, Z.CardText, rgb(255, 250, 230), 2)

-- what's new on THIS Replant: Seeds + maybe a new look
local rewardBox = UIKit.frame(page, rgb(120, 200, 90), UDim2.new(1, -16, 0, 40), UDim2.fromOffset(8, 116), Z.Card)
UIKit.corner(rewardBox, 12)
UIKit.stroke(rewardBox, INK, 3)
UIKit.gradient(rewardBox, Color3.new(1, 1, 1), rgb(190, 210, 190))
local rewardText = UIKit.label(rewardBox, "", UDim2.new(1, -16, 1, -8), UDim2.fromOffset(8, 4), 26, Z.CardText)

-- what you keep / what starts over
local function listCard(x: number, color: Color3, title: string, n: number): { TextLabel }
	local card = UIKit.frame(page, color, UDim2.new(0.5, -14, 0, 176), UDim2.new(x, x == 0 and 8 or 6, 0, 162), Z.Card)
	UIKit.corner(card, 14)
	UIKit.stroke(card, INK, 3)
	UIKit.gradient(card, Color3.new(1, 1, 1), rgb(200, 200, 200))
	UIKit.label(card, title, UDim2.new(1, -16, 0, 32), UDim2.fromOffset(8, 6), 28, Z.CardText)
	local lines = {}
	for i = 1, n do
		local l =
			UIKit.label(card, "", UDim2.new(1, -24, 0, 24), UDim2.fromOffset(14, 14 + i * 26), 20, Z.CardText, nil, 2)
		l.TextXAlignment = Enum.TextXAlignment.Left
		lines[i] = l
	end
	return lines
end
local keepLines = listCard(0, rgb(60, 185, 90), "✔ You keep", 5)
local resetLines = listCard(0.5, rgb(225, 85, 80), "🔄 Starts over", 5) -- (the font can't draw ↺)
keepLines[1].Text = "🐾 Pets + their levels"
keepLines[2].Text = "🧺 Basket, decor, styles, drinks"
keepLines[3].Text = "🌈 Robux + Golden boots"
keepLines[4].Text = "🌰 Seeds, perks + tree looks"
keepLines[5].Text = "🏔️ The floors you opened"
resetLines[2].Text = "🌳 Tree (back to Apple)"
resetLines[4].Text = "📦 Crate cash"
resetLines[5].Text = "🍎 Fruit in your basket"

-- buttons
local go, goText =
	UIKit.button(page, UIKit.GREEN, UDim2.new(0.5, -14, 0, 60), UDim2.new(0, 8, 0, 346), Z.Card, "REPLANT!", 34)
go.Name = "ReplantGo"
goText.ZIndex = Z.CardText
local notYet, notYetText =
	UIKit.button(page, UIKit.GREY, UDim2.new(0.5, -14, 0, 60), UDim2.new(0.5, 6, 0, 346), Z.Card, "Not yet", 30)
notYet.Name = "ReplantNotYet"
notYetText.ZIndex = Z.CardText

local function ready(): boolean
	return attr("TreeTier", 0) >= Config.MaxTier and attr("TreeLevel", 1) >= Config.MaxLevel
end

local armedUntil = 0 -- the first tap arms the button for 3 s, the second tap replants
local function refreshMain()
	local n = attr("Replants", 0)
	local perks = attr("ReplantPerks", "")
	local function climbPct(k: number): number
		return math.floor((Config.ReplantClimbMult(k) - 1) * 100 + 0.5)
	end
	multText.Text = string.format(
		"💰 Cash x%s → x%s   🧗 Climb +%d%% → +%d%%",
		Config.FormatMult(Config.ReplantMultiplier(n)),
		Config.FormatMult(Config.ReplantMultiplier(n + 1)),
		climbPct(n),
		climbPct(n + 1)
	)
	countText.Text = n == 0 and "Your first Replant!"
		or string.format("Replant #%d (you replanted %d time%s)", n + 1, n, n == 1 and "" or "s")
	local newLook = Config.NewestLook(n + 1)
	local look = Config.LookByKey(newLook)
	if newLook ~= Config.NewestLook(n) and look then
		rewardText.Text = string.format(
			"🌰 +%d Seeds for the Seed Shop   %s NEW: %s trees!",
			Config.Replant.SeedsPerReplant,
			look.Icon,
			look.Name
		)
	else
		rewardText.Text = string.format("🌰 +%d Seeds for the Seed Shop", Config.Replant.SeedsPerReplant)
	end
	local head = Config.PerkLevel(perks, "HeadStart")
	resetLines[1].Text = head > 0
			and string.format("💵 Cash (you start with $%s)", Config.Abbrev(Config.HeadStartCash(head)))
		or "💵 Cash"
	local keep = Config.KeepBootsCount(Config.PerkLevel(perks, "KeepBoots"))
	resetLines[3].Text = keep > 0 and string.format("👟 Coin boots (you keep %d)", keep) or "👟 Coin boots"
	if not ready() then
		go.BackgroundColor3 = UIKit.GREY
		goText.Text = "Grow to the max first"
	elseif os.clock() < armedUntil then
		go.BackgroundColor3 = rgb(255, 120, 40)
		goText.Text = "Tap again to REPLANT!"
	else
		go.BackgroundColor3 = UIKit.GREEN
		goText.Text = "REPLANT!"
	end
end

go.Activated:Connect(function()
	if not ready() then
		return
	end
	if os.clock() < armedUntil then
		armedUntil = 0
		replantRemote:FireServer() -- the server checks everything again
		win.frame.Visible = false
	else
		armedUntil = os.clock() + 3
		refreshMain()
		task.delay(3.05, refreshMain)
	end
end)
notYet.Activated:Connect(function()
	win.frame.Visible = false
end)

-- SEED SHOP tab
local shopPage = win.page("Shop")
local shopGrid = UIKit.grid(shopPage, 1)
local seedsText =
	UIKit.label(shopPage, "", UDim2.new(1, -8, 0, 40), UDim2.new(), 30, Z.CardText, rgb(255, 235, 150), 3.5)
seedsText.LayoutOrder = 0

local PERK_COLORS = {
	SkySteps = { rgb(110, 205, 255), rgb(40, 150, 245) },
	HeadStart = { rgb(120, 230, 120), rgb(40, 170, 70) },
	KeepBoots = { rgb(255, 195, 95), rgb(235, 120, 40) },
	PetSlot = { rgb(255, 150, 210), rgb(220, 80, 170) },
	FastFruit = { rgb(255, 125, 110), rgb(215, 55, 60) },
}

local perkCards = {}
for i, perk in Config.ReplantPerks do
	local colors = PERK_COLORS[perk.Key] or { rgb(110, 205, 255), rgb(40, 150, 245) }
	local c = UIKit.card(shopGrid, i, {
		color = colors[1],
		color2 = colors[2],
		icon = perk.Icon,
		title = perk.Name,
		desc = perk.Desc,
	})
	c.card.Name = perk.Key
	local tag = UIKit.tag(c.card, "", colors[2])
	c.tag = tag:FindFirstChildOfClass("TextLabel")
	c.button.Activated:Connect(function()
		local level = Config.PerkLevel(attr("ReplantPerks", ""), perk.Key)
		if perk.Key == "SkySteps" and (level >= 1 or attr("Pass_SkySteps", false) == true) then
			shopRemote:FireServer("SkySteps", attr("SkyStepsOff", 0) == 1) -- switch it on / off
		elseif level < #perk.Costs then
			if attr("Seeds", 0) >= perk.Costs[level + 1] then
				shopRemote:FireServer("Buy", perk.Key)
			else
				sfx("Nope")
				shopRemote:FireServer("Buy", perk.Key) -- the server says how many Seeds you need
			end
		end
	end)
	perkCards[perk.Key] = c
end

-- what a perk does at a level (short: it's 2 lines on the card)
local function perkText(perk, level: number): string
	if perk.Key == "HeadStart" then
		local tier = Config.HeadStartTier(level)
		return string.format(
			"Start each run with $%s (%s)",
			Config.Abbrev(Config.CostToReach(tier)),
			Config.Trees[tier].Name
		)
	elseif perk.Key == "KeepBoots" then
		return string.format("Keep your first %d coin boots", Config.KeepBootsCount(level))
	elseif perk.Key == "PetSlot" then
		return string.format("+%d pet%s working at once", level, level == 1 and "" or "s")
	elseif perk.Key == "FastFruit" then
		return string.format("Your fruit grows %d%% faster", math.floor((Config.FastFruitMult(level) - 1) * 100 + 0.5))
	end
	return perk.Desc
end

local function cheapestAffordable(): boolean
	local seeds, perks = attr("Seeds", 0), attr("ReplantPerks", "")
	for _, perk in Config.ReplantPerks do
		local level = Config.PerkLevel(perks, perk.Key)
		if
			level < #perk.Costs
			and seeds >= perk.Costs[level + 1]
			and not (perk.Key == "SkySteps" and attr("Pass_SkySteps", false) == true)
		then
			return true
		end
	end
	return false
end

local function refreshShop()
	local seeds, perks = attr("Seeds", 0), attr("ReplantPerks", "")
	seedsText.Text = string.format(
		"🌰 %d Seed%s   ·   +%d every Replant",
		seeds,
		seeds == 1 and "" or "s",
		Config.Replant.SeedsPerReplant
	)
	for _, perk in Config.ReplantPerks do
		local c = perkCards[perk.Key]
		local level = Config.PerkLevel(perks, perk.Key)
		local maxed = level >= #perk.Costs
		c.desc.Text = perkText(perk, maxed and level or level + 1)
		if #perk.Costs > 1 then
			c.tag.Text = string.format("Lv %d/%d", level, #perk.Costs)
		else
			c.tag.Text = (level >= 1 or attr("Pass_SkySteps", false) == true) and "OWNED" or "NEW!"
		end
		if perk.Key == "SkySteps" and (level >= 1 or attr("Pass_SkySteps", false) == true) then
			local on = attr("SkyStepsOff", 0) ~= 1
			c.button.BackgroundColor3 = on and UIKit.GREEN or UIKit.GREY
			c.text.Text = on and "ON" or "OFF"
		elseif maxed then
			c.button.BackgroundColor3 = UIKit.GREY
			c.text.Text = "MAX"
		else
			local cost = perk.Costs[level + 1]
			c.button.BackgroundColor3 = seeds >= cost and UIKit.GREEN or UIKit.GREY
			c.text.Text = "🌰 " .. cost
		end
	end
end

-- TREE LOOKS tab
local looksPage = win.page("Looks")
local looksGrid = UIKit.grid(looksPage, 1)
local looksText = UIKit.label(
	looksPage,
	"Every Replant unlocks a new look for ALL your trees!",
	UDim2.new(1, -8, 0, 40),
	UDim2.new(),
	28,
	Z.CardText,
	rgb(255, 235, 150),
	3.5
)
looksText.LayoutOrder = 0

local lookCards = {}
for i, look in Config.TreeLooks do
	local c = UIKit.card(looksGrid, i, {
		color = look.Color:Lerp(Color3.new(1, 1, 1), 0.25),
		color2 = look.Color:Lerp(Color3.new(0, 0, 0), 0.25),
		icon = look.Icon,
		title = look.Name,
		desc = "",
	})
	c.card.Name = look.Key
	c.button.Activated:Connect(function()
		if attr("Replants", 0) >= look.Replants then
			shopRemote:FireServer("Look", look.Key)
		else
			sfx("Nope")
		end
	end)
	lookCards[look.Key] = c
end

local function refreshLooks()
	local n = attr("Replants", 0)
	local current = Config.LookByKey(attr("TreeLook", ""))
	for _, look in Config.TreeLooks do
		local c = lookCards[look.Key]
		local unlocked = n >= look.Replants
		if look.Replants == 0 then
			c.desc.Text = "The tree as it grows"
		elseif unlocked then
			c.desc.Text = string.format("Unlocked with Replant #%d", look.Replants)
		else
			c.desc.Text = string.format("Replant %d time%s to unlock", look.Replants, look.Replants == 1 and "" or "s")
		end
		if current and current.Key == look.Key then
			c.button.BackgroundColor3 = UIKit.GREY
			c.text.Text = "USING"
		elseif unlocked then
			c.button.BackgroundColor3 = UIKit.GREEN
			c.text.Text = "USE"
		else
			c.button.BackgroundColor3 = UIKit.GREY
			c.text.Text = "🔒 " .. look.Replants
		end
	end
end

-- Seed Shop chip in the left column (once you've replanted)
local chip = Instance.new("TextButton")
chip.Name = "SeedShopChip"
chip.Text = ""
chip.AutoButtonColor = true
chip.Size = UDim2.fromOffset(176, 40)
chip.LayoutOrder = 5
chip.Visible = false
chip.BackgroundColor3 = rgb(110, 185, 70)
UIKit.corner(chip, 12)
UIKit.stroke(chip, INK, 3)
UIKit.gradient(chip, Color3.new(1, 1, 1), rgb(175, 175, 175))
local chipText = UIKit.label(chip, "", UDim2.new(1, -12, 1, -8), UDim2.fromOffset(6, 4), 22, 1, nil, 2.5)
chipText.ZIndex = chip.ZIndex + 1
local chipDot = Instance.new("TextLabel") -- red "!" when you can buy something
chipDot.Size = UDim2.fromOffset(24, 24)
chipDot.Position = UDim2.new(1, -14, 0, -10)
chipDot.BackgroundColor3 = rgb(235, 50, 50)
chipDot.Text = "!"
chipDot.TextColor3 = Color3.new(1, 1, 1)
chipDot.FontFace = Config.FONT
chipDot.TextScaled = true
chipDot.ZIndex = chip.ZIndex + 2
chipDot.Visible = false
chipDot.Parent = chip
UIKit.corner(chipDot, 12)
UIKit.stroke(chipDot, INK, 2)
chip.Activated:Connect(function()
	openWindow:Fire("SeedShop")
end)
task.spawn(function()
	local menu = player:WaitForChild("PlayerGui"):WaitForChild("SkyTreeMenu", 30)
	local list = menu and menu:WaitForChild("LeftColumn"):WaitForChild("HintChips", 30)
	if list then
		chip.Parent = list
	end
end)

local function refreshChip()
	local seeds = attr("Seeds", 0)
	chip.Visible = attr("Replants", 0) >= 1 or seeds > 0
	chipText.Text = string.format("🌰 Seed Shop · %d", seeds)
	chipDot.Visible = cheapestAffordable()
end

local function refreshAll()
	refreshMain()
	refreshShop()
	refreshLooks()
end

openWindow.Event:Connect(function(which: string)
	if which == "Replant" or which == "SeedShop" or which == "TreeLooks" then
		-- "TreeLooks" = the button in the Items window
		local tab = which == "Replant" and "Main" or (which == "TreeLooks" and "Looks" or "Shop")
		if win.frame.Visible and win.selected == tab then
			win.frame.Visible = false -- the same button closes it again
			return
		end
		armedUntil = 0
		refreshAll()
		win.select(tab)
		if not win.frame.Visible then
			UIKit.popIn(win, camera)
		end
	else
		win.frame.Visible = false -- another window opened
	end
end)
win.select("Main")

local lastPerks, lastLook = attr("ReplantPerks", ""), attr("TreeLook", "")
for _, a in { "Replants", "TreeTier", "TreeLevel", "Seeds", "ReplantPerks", "TreeLook", "SkyStepsOff", "Pass_SkySteps" } do
	player:GetAttributeChangedSignal(a):Connect(function()
		refreshChip()
		if a == "ReplantPerks" and win.frame.Visible and attr("ReplantPerks", "") ~= lastPerks then
			sfx("Buy")
		elseif a == "TreeLook" and win.frame.Visible and attr("TreeLook", "") ~= lastLook then
			sfx("Reward")
		end
		lastPerks, lastLook = attr("ReplantPerks", ""), attr("TreeLook", "")
		if win.frame.Visible then
			refreshAll()
		end
	end)
end
refreshChip()

return nil
