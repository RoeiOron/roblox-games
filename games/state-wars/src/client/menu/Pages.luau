--!strict
-- Opens the right page for each tab.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)

local Remotes = require(script.Parent.Parent.Remotes)
local Theme = require(script.Parent.Parent.ui.Theme)
local Screen = require(script.Parent.Parent.ui.Screen)
local Widgets = require(script.Parent.Parent.ui.Widgets)
local UI = require(script.Parent.Parent.ui.UI)
local MyProfile = require(script.Parent.MyProfile)
local MenuFrame = require(script.Parent.MenuFrame)
local Tabs = require(script.Parent.Tabs)
local UpgradesPage = require(script.Parent.UpgradesPage)

local Pages = {}

-- hero avatar (ReplicatedStorage.HeroModels.<id>) inside a round frame: head-and-shoulders portrait.
-- dim = not owned yet: a dark silhouette. Returns nil when the model isn't there (letter fallback).
function Pages.heroViewport(c: any, parent: Instance, dim: boolean?): Instance?
	if UI.Art.ready() and Config.Item(c.id) then
		local holder = UI.Art.item(parent, c.id, { locked = dim })
		holder.Name = "HeroPortrait"
		return holder
	end
	local models = ReplicatedStorage:FindFirstChild("HeroModels")
	local src = models and models:FindFirstChild(c.id)
	if not src then
		return nil
	end
	local group = Widgets.new(
		"CanvasGroup",
		{ Name = "HeroPortrait", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = parent }
	)
	Widgets.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = group })
	local vp = Widgets.new(
		"ViewportFrame",
		{
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Ambient = Color3.fromRGB(190, 190, 200),
			LightColor = Color3.fromRGB(255, 255, 255),
			LightDirection = Vector3.new(-0.4, -1, -0.6),
			Parent = group,
		}
	)
	if dim then
		vp.ImageColor3 = Color3.fromRGB(35, 38, 48)
	end
	local m = (src :: Model):Clone()
	m.Parent = vp
	local head = m:FindFirstChild("Head") :: BasePart?
	local cam = Widgets.new("Camera", { FieldOfView = 30, Parent = vp })
	vp.CurrentCamera = cam
	if head then
		local focus = head.Position - Vector3.new(0, 0.55, 0)
		cam.CFrame = CFrame.lookAt(focus + head.CFrame.LookVector * 9 + Vector3.new(0, 0.6, 0), focus)
	end
	return group
end

UI.heroViewport = Pages.heroViewport

-- context handed to the Squad / Shop modules (they build into pageBody)
UI.pageCtx = function(): any
	if not UI.ctx then
		UI.ctx = {
			profile = function()
				return MyProfile.profile
			end,
			pageBody = MenuFrame.pageBody,
			pageTitle = MenuFrame.pageTitle,
			uiRoot = Screen.uiRoot,
			R = Remotes,
			section = UpgradesPage.section,
			gridSection = UpgradesPage.gridSection,
			colorById = MyProfile.colorById,
			packArt = function(...)
				return UI.packArt(...)
			end,
			showTip = function(t: string)
				UI.showTip(t)
			end,
			setTab = function(id: string?)
				Tabs.setTab(id)
			end,
			renderPage = function()
				Tabs.renderPage()
			end,
			openSkins = function()
				UI.openSkins()
			end,
			playMode = function(m: string)
				MenuFrame.playMode(m)
			end,
			activeTab = function()
				return Tabs.activeTab
			end,
		}
	end
	return UI.ctx
end
local function renderSquadPage()
	UI.Squad.render(UI.pageCtx())
end

local function skinCard(parent: Instance, order: number, kind: string, item: any)
	local owned = (MyProfile.profile.Owned or {})[item.id] == true or item.price == 0
	local equipped = MyProfile.profile[kind] == item.id
	local card = Widgets.panel({ LayoutOrder = order, Parent = parent })
	if kind == "Color" then
		local sw = Widgets.new(
			"Frame",
			{
				Size = UDim2.fromOffset(46, 46),
				Position = UDim2.new(0.5, 0, 0, 10),
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundColor3 = item.c,
				Parent = card,
			}
		)
		Widgets.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = sw })
	end
	Widgets.label(
		{
			Text = (if kind == "Shape" then "Base: " elseif kind == "Trail" then "Units: " else "") .. item.id,
			Size = UDim2.new(0.9, 0, 0, 22),
			Position = UDim2.new(0.5, 0, 0, if kind == "Color" then 62 else 30),
			AnchorPoint = Vector2.new(0.5, 0),
			TextColor3 = Theme.DARK,
			Parent = card,
		},
		nil
	)
	local can = owned or MyProfile.profile.Coins >= item.price
	local b = Widgets.button(
		if equipped then "EQUIPPED" elseif owned then "EQUIP" else ("      " .. item.price),
		if equipped then Theme.GREY elseif can then Theme.GREEN else Theme.GREY,
		{
			Size = UDim2.new(0.86, 0, 0, 36),
			Position = UDim2.new(0.5, 0, 1, -8),
			AnchorPoint = Vector2.new(0.5, 1),
			Parent = card,
		}
	)
	if not owned then
		UI.Art.currency(b, "coin", 26, UDim2.new(0, 8, 0.5, 0), Vector2.new(0, 0.5))
	end -- real coin icon, not "$"
	b.Activated:Connect(function()
		if not equipped and can then
			Remotes.BuyCosmetic:FireServer(kind, item.id)
		end
	end)
end

local function renderShopPage()
	UI.Shop.render(UI.pageCtx())
end

-- skins (colour, base shape, troop trail): a popup from the paint brush on the squad screen
UI.openSkins = function()
	local pop = Widgets.new(
		"TextButton",
		{
			Text = "",
			AutoButtonColor = false,
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(20, 30, 40),
			BackgroundTransparency = 0.45,
			ZIndex = 50,
			Parent = Screen.uiRoot,
		}
	)
	pop.Activated:Connect(function()
		pop:Destroy()
	end)
	local box = Widgets.new(
		"TextButton",
		{
			Text = "",
			AutoButtonColor = false,
			Size = UDim2.new(0.92, 0, 0.8, 0),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Widgets.CENTER,
			BackgroundColor3 = Color3.fromRGB(226, 247, 239),
			ZIndex = 51,
			Parent = pop,
		}
	)
	Widgets.new("UICorner", { CornerRadius = UDim.new(0, 18), Parent = box })
	Widgets.new("UISizeConstraint", { MaxSize = Vector2.new(640, 700), Parent = box })
	Widgets.label(
		{
			Text = "SKINS",
			Size = UDim2.new(0.6, 0, 0, 34),
			Position = UDim2.new(0.5, 0, 0, 10),
			AnchorPoint = Vector2.new(0.5, 0),
			TextColor3 = Theme.DARK,
			ZIndex = 52,
			Parent = box,
		},
		nil
	)
	local sc = Widgets.new(
		"ScrollingFrame",
		{
			Size = UDim2.new(1, -16, 1, -56),
			Position = UDim2.new(0.5, 0, 0, 50),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 5,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ZIndex = 52,
			Parent = box,
		}
	)
	Widgets.new(
		"UIGridLayout",
		{
			CellSize = UDim2.fromOffset(130, 140),
			CellPadding = UDim2.fromOffset(10, 10),
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = sc,
		}
	)
	local function fill()
		for _, c in sc:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		for i, c in Config.Colors do
			skinCard(sc, i, "Color", c)
		end
		-- Base shapes and unit styles removed (bases show the squad base; units their own look)
		for _, d in sc:GetDescendants() do
			if d:IsA("GuiObject") then
				d.ZIndex = 53
			end
		end
	end
	fill()
	local conn
	conn = Remotes.Profile.OnClientEvent:Connect(function()
		if not pop.Parent then
			conn:Disconnect()
			return
		end
		task.defer(fill)
	end)
end

local function renderBattlePage()
	MenuFrame.pageTitle.Text = "BATTLE"
	local grid = UpgradesPage.gridSection(1, Vector2.new(320, 200))
	local modes = {
		{ "FFA", "FREE FOR ALL", "4 players, last one standing", Color3.fromRGB(245, 150, 40) },
		{ "TVT", "TEAMS 3v3", "Conquer the map with your team", Color3.fromRGB(225, 70, 70) },
	}
	for i, m in modes do
		local card = Widgets.panel({ LayoutOrder = i, Parent = grid })
		Widgets.label(
			{
				Text = m[2],
				Size = UDim2.new(0.9, 0, 0, 36),
				Position = UDim2.new(0.5, 0, 0, 20),
				AnchorPoint = Vector2.new(0.5, 0),
				TextColor3 = m[4],
				Parent = card,
			},
			nil
		)
		Widgets.label(
			{
				Text = m[3],
				Size = UDim2.new(0.9, 0, 0, 22),
				Position = UDim2.new(0.5, 0, 0, 66),
				AnchorPoint = Vector2.new(0.5, 0),
				TextColor3 = Theme.GREY,
				Parent = card,
			},
			nil
		)
		local b = Widgets.button(
			"PLAY",
			Theme.GREEN,
			{
				Size = UDim2.new(0.7, 0, 0, 56),
				Position = UDim2.new(0.5, 0, 1, -16),
				AnchorPoint = Vector2.new(0.5, 1),
				Parent = card,
			}
		)
		b.Activated:Connect(function()
			MenuFrame.playMode(m[1])
		end)
	end
end

Tabs.renderPage = function()
	-- re-rendering the same tab (e.g. the shop's free-pack timer) keeps the scroll position
	local keep = if UI.lastTab == Tabs.activeTab then MenuFrame.pageBody.CanvasPosition else nil
	UI.lastTab = Tabs.activeTab
	if keep then -- after the canvas has re-sized (big pages take a few frames), put the scroll back
		task.spawn(function()
			for _ = 1, 12 do
				task.wait()
				if MenuFrame.pageBody.AbsoluteCanvasSize.Y >= keep.Y + MenuFrame.pageBody.AbsoluteWindowSize.Y - 2 then
					MenuFrame.pageBody.CanvasPosition = keep
					break
				end
				MenuFrame.pageBody.CanvasPosition = keep
			end
		end)
	end
	UpgradesPage.clearPage()
	if Tabs.activeTab == "Upgrades" then
		UpgradesPage.renderUpgradesPage()
	elseif Tabs.activeTab == "Squad" then
		renderSquadPage()
	elseif Tabs.activeTab == "Shop" then
		renderShopPage()
	elseif Tabs.activeTab == "Battle" then
		renderBattlePage()
	elseif Tabs.activeTab == "Stats" then
		UI.Stats.render(UI.pageCtx())
	end
end

-- free pack timer refresh while the shop is open
task.spawn(function()
	while true do
		task.wait(1)
		-- only the countdown text changes each second; re-render (keeping the scroll) once when it turns FREE
		if Tabs.activeTab == "Shop" and MenuFrame.page.Visible then
			if UI.Shop.tick() then
				Tabs.renderPage()
			end
		end
	end
end)

return Pages
