--!strict
-- Bottom tab bar: which tabs are open, which have something new.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Shared.settings)

local Theme = require(script.Parent.Parent.ui.Theme)
local Widgets = require(script.Parent.Parent.ui.Widgets)
local UI = require(script.Parent.Parent.ui.UI)
local MyProfile = require(script.Parent.MyProfile)
local MenuFrame = require(script.Parent.MenuFrame)
local Lobby = require(script.Parent.Lobby)

local Tabs: any = {}

-- bottom hotbar: SHOP | SQUAD | BATTLE | UPGRADES | CARDS. Icons only; the open tab turns white with
-- its icon raised and its name under it. A red "!" marks a tab with something ready. Locked tabs are
-- just faded; tapping one shows a tip (no lock icons).
local TABS = {
	{ id = "Shop", text = "SHOP", icon = "🛒" },
	{ id = "Squad", text = "SQUAD", icon = "👥" },
	{ id = "Home", text = "BATTLE", icon = "⚔️" },
	{ id = "Upgrades", text = "UPGRADES", icon = "⬆️" },
	{ id = "Stats", text = "STATS", icon = "📊" },
}
local NAV_TINT = Color3.fromRGB(200, 240, 227)
local nav = Widgets.new(
	"Frame",
	{
		Size = UDim2.new(1, 0, 0, Theme.NAV_H),
		Position = UDim2.fromScale(0, 1),
		AnchorPoint = Vector2.new(0, 1),
		BackgroundColor3 = NAV_TINT,
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = MenuFrame.menu,
	}
) -- above pages/home so raised icons are never cut
Widgets.new(
	"Frame",
	{ Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = Lobby.NAV_LINE, BorderSizePixel = 0, ZIndex = 1, Parent = nav }
)
local navRow =
	Widgets.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2, Parent = nav }) -- tabs (and their raised icons) draw over the top line
Widgets.new(
	"UIListLayout",
	{
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = navRow,
	}
)
local tip = Widgets.label(
	{
		Visible = false,
		Text = "",
		Size = UDim2.fromOffset(360, 34),
		Position = UDim2.new(0.5, 0, 1, -(Theme.NAV_H + 22)),
		AnchorPoint = Vector2.new(0.5, 1),
		ZIndex = 30,
		Parent = MenuFrame.menu,
	},
	Theme.DARK
)
local tabBtns: { [string]: any } = {}
local tabSeen: { [string]: boolean } = {} -- SHOP / SQUAD / UPGRADES wiggle on the home screen until opened (reset after each level)
Tabs.activeTab = nil
Tabs.renderPage = function() end
local NAV_UNLOCK: { [string]: number } = {
	Shop = Config.Unlocks.Shop,
	Squad = Config.Unlocks.Squad,
	Home = 1,
	Upgrades = Config.Unlocks.Upgrades,
	Stats = Config.Unlocks.Stats,
}

local function isUnlocked(id: string): boolean
	return (MyProfile.profile.Level or 1) >= (NAV_UNLOCK[id] or Config.Unlocks[id] or 1)
end

local tipToken = 0
local function showTip(text: string)
	tipToken += 1
	local my = tipToken
	tip.Text = text
	tip.Visible = true
	task.delay(2, function()
		if tipToken == my then
			tip.Visible = false
		end
	end)
end
UI.showTip = showTip
local function lockedTip(id: string)
	local lv = NAV_UNLOCK[id] or Config.Unlocks[id] or 1
	showTip(if lv >= 9999 then "COMING SOON" else "COMING SOON - LEVEL " .. lv)
end

function Tabs.setTab(id: string?)
	if id == "Home" then
		id = nil
	end
	Tabs.activeTab = id
	UI.showPills(id)
	if id ~= "Squad" then
		UI.Squad.close()
	end
	MenuFrame.page.Visible = id ~= nil
	Lobby.home.Visible = id == nil
	for tid, t in tabBtns do
		local sel = (tid == "Home" and id == nil) or tid == id
		t.btn.BackgroundColor3 = if sel then Theme.WHITE else NAV_TINT
		t.txt.Visible = sel
		t.icon.Size = if sel then UDim2.fromOffset(66, 66) else UDim2.fromOffset(48, 48)
		t.icon.Position = if sel then UDim2.new(0.5, 0, 0.5, -24) else UDim2.fromScale(0.5, 0.5)
	end
	if id then
		tabSeen[id] = true
		Tabs.renderPage()
	end
end

for i, t in TABS do
	local b = Widgets.new(
		"TextButton",
		{
			Text = "",
			AutoButtonColor = false,
			LayoutOrder = i,
			Size = UDim2.new(0.2, 0, 1, 0),
			BackgroundColor3 = NAV_TINT,
			BorderSizePixel = 0,
			Parent = navRow,
		}
	)
	if i < #TABS then
		Widgets.new(
			"Frame",
			{
				Size = UDim2.new(0, 2, 1, -16),
				Position = UDim2.new(1, -1, 0, 8),
				BackgroundColor3 = Lobby.NAV_LINE,
				BorderSizePixel = 0,
				Parent = b,
			}
		)
	end
	local icon = Widgets.new(
		"TextLabel",
		{
			Text = t.icon,
			BackgroundTransparency = 1,
			TextScaled = true,
			Font = Enum.Font.BuilderSansBold,
			Size = UDim2.fromOffset(48, 48),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Widgets.CENTER,
			ZIndex = 3,
			Parent = b,
		}
	)
	local txt = Widgets.label(
		{
			Text = t.text,
			Visible = false,
			Size = UDim2.new(0.9, 0, 0, 24),
			Position = UDim2.new(0.5, 0, 1, -6),
			AnchorPoint = Vector2.new(0.5, 1),
			TextColor3 = Lobby.NAV_TXT,
			Parent = b,
		},
		nil
	)
	local badge = Widgets.new(
		"Frame",
		{
			Visible = false,
			Size = UDim2.fromOffset(26, 26),
			Position = UDim2.new(0.5, 30, 0, 4),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = Color3.fromRGB(232, 52, 52),
			ZIndex = 5,
			Parent = b,
		}
	)
	Widgets.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = badge })
	Widgets.new("UIStroke", { Thickness = 2, Color = Theme.WHITE, Parent = badge })
	Widgets.label(
		{
			Text = "!",
			Size = UDim2.fromScale(0.8, 0.8),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Widgets.CENTER,
			ZIndex = 6,
			Parent = badge,
		},
		Color3.fromRGB(150, 20, 20)
	)
	tabBtns[t.id] = { btn = b, icon = icon, txt = txt, badge = badge }
	UI.tabBtns = tabBtns -- the tutorial points at tabs
	b.Activated:Connect(function()
		if not isUnlocked(t.id) then
			lockedTip(t.id)
		elseif t.id == "Home" or Tabs.activeTab == t.id then
			Tabs.setTab(nil)
		else
			Tabs.setTab(t.id)
		end
	end)
end

Lobby.soonBtn.Activated:Connect(function()
	showTip("COMING SOON")
end)
Lobby.pvpBtn.Activated:Connect(function()
	if isUnlocked("Battle") then
		Tabs.setTab("Battle")
	else
		lockedTip("Battle")
	end
end)

function Tabs.refreshNav()
	nav.Visible = (MyProfile.profile.Level or 1) >= 2 -- clean first screen
	local coins = MyProfile.profile.Coins or 0
	for id, t in tabBtns do
		local open = isUnlocked(id)
		t.icon.TextTransparency = if open then 0 else 0.6
		local ready = false
		if open and id == "Upgrades" then
			for _, u in Config.Upgrades do
				local l = (MyProfile.profile.Upgrades or {})[u.id] or 0
				if l < u.maxLevel and coins >= Config.UpgradeCost(l) then
					ready = true
				end
			end
		elseif open and id == "Shop" then
			ready = (MyProfile.profile.FreePackAt or 0) <= os.time()
			for _, k in { "GemsFree", "CoinsFree", "TokensFree" } do
				if ((MyProfile.profile.FreeAt or {})[k] or 0) <= os.time() then
					ready = true
				end
			end
		elseif open and id == "Squad" then
			for hid, h in MyProfile.profile.Heroes or {} do
				local needC, needT = Config.HeroUpgradeCost(h.lvl)
				if
					Config.Item(hid)
					and h.lvl < Config.HeroMaxLevel
					and h.cards >= needC
					and (MyProfile.profile.Tokens or 0) >= needT
				then
					ready = true
				end
			end
		end
		t.badge.Visible = ready
	end
	local pvpOpen = isUnlocked("Battle")
	Lobby.pvpBtn.BackgroundColor3 = if pvpOpen then Lobby.SIDE_ON else Lobby.SIDE_OFF
	Lobby.pvpIc.TextTransparency = if pvpOpen then 0 else 0.35
	-- the band only holds CHOOSE YOUR COLOR now (upgrades live in the UPGRADES tab)
	Lobby.band.Visible = MyProfile.profile.ColorChosen == false
	Lobby.btnRow.Position = UDim2.new(0.5, 0, 1, -(Theme.NAV_H + (if Lobby.band.Visible then Lobby.BAND_H else 0) + 22))
	if Tabs.activeTab and not isUnlocked(Tabs.activeTab) then
		Tabs.setTab(nil)
	end
	Tabs.setTab(Tabs.activeTab)
end

-- SHOP and SQUAD tabs wiggle back and forth on the home screen to invite a visit
MenuFrame.menu:GetPropertyChangedSignal("Visible"):Connect(function()
	if MenuFrame.menu.Visible then
		table.clear(tabSeen)
	end
end)
local wiggleT = 0
RunService.RenderStepped:Connect(function(dt: number)
	wiggleT += dt
	local ph = wiggleT % 2.4
	local rot = if ph < 0.7 then 14 * math.sin(ph * math.pi * 2 / 0.35) * (1 - ph / 0.7) else 0
	for _, id in { "Shop", "Squad", "Upgrades" } do
		local t = tabBtns[id]
		if t then
			local on = MenuFrame.menu.Visible
				and Lobby.home.Visible
				and nav.Visible
				and isUnlocked(id)
				and not tabSeen[id]
			t.icon.Rotation = if on then rot else 0
		end
	end
end)

return Tabs
