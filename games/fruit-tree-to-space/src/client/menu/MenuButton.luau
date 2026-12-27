--!strict
-- The Menu button and the strip it opens.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)

local MenuParts = require(script.Parent.MenuParts)
local OfferCards = require(script.Parent.OfferCards)

local MenuButton = {}

-- MENU: one button that drops DOWN a short column of tiles:  Gifts · Shop · Items · Pets
-- Boots and Arts are NOT in the menu on purpose: you buy those at the stalls on your plot.
-- (Eggs / Rebirth come back when those features exist.) No frames or black outlines: just
-- the button art floating on the screen.
-- While the strip is closed, the Menu button still shows the next-gift timer and a red "!"
-- when something inside is ready, so nothing gets missed.
MenuButton.MENU_Y = 160
MenuButton.TILE = 78

function MenuButton.redBadge(parent: GuiObject): Frame
	local badge = Instance.new("Frame")
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.Position = UDim2.new(1, -4, 0, 4)
	badge.Size = UDim2.fromOffset(28, 28)
	badge.BackgroundColor3 = Color3.fromRGB(235, 40, 40)
	badge.ZIndex = 9 -- above the tile's icon + name (5-8)
	badge.Visible = false
	badge.Parent = parent
	MenuParts.corner(badge, 14)
	MenuParts.border(badge, Color3.new(1, 1, 1), 2.5)
	MenuParts.label(badge, "!", UDim2.fromScale(1, 1), UDim2.new(), 24, nil, 0).ZIndex = 10
	return badge
end

-- TILE PICTURES (Config.MenuIcons): the whole tile is one uploaded picture (LEGO studs + icon +
-- name in the game font). The built-in tile stays until the picture has loaded, then it's
-- removed. If the picture never loads (e.g. still in moderation) the built-in tile just stays.
function MenuButton.tileArt(button: GuiButton, key: string)
	local id = Config.MenuIcons and Config.MenuIcons[key]
	if not id or id == "" then
		return
	end
	local fallback = {} -- everything built so far (badges/timers added later are kept)
	for _, c in button:GetChildren() do
		if not (c:IsA("UIScale") or c:IsA("UICorner")) then
			table.insert(fallback, c)
		end
	end
	-- the picture loads while (almost) invisible. 0.99, not 1: Roblox doesn't even download a
	-- fully transparent image. (And only an ImageLabel really loads it: PreloadAsync on a bare
	-- id string reports Failure.)
	local art = Instance.new("ImageLabel")
	art.Name = "TileArt"
	art.BackgroundTransparency = 1
	art.ImageTransparency = 0.99
	art.Size = UDim2.fromScale(1, 1)
	art.ScaleType = Enum.ScaleType.Fit
	art.Image = id
	art.ZIndex = 8 -- under the red "!" and the timer (9-10)
	art.Parent = button
	-- tiles inside the closed Menu strip are hidden, and hidden images aren't downloaded:
	-- a 1-pixel copy on the screen downloads it now, so it's ready when the strip opens
	local pre = art:Clone()
	pre.Name = "Preload"
	pre.Size = UDim2.fromOffset(1, 1)
	pre.Position = UDim2.fromOffset(-10, -10)
	pre.Parent = MenuParts.gui
	task.spawn(function()
		local t0 = os.clock()
		-- IsLoaded doesn't always fire a change event, so poll it (slower after 30 s;
		-- it keeps waiting in case the picture is still in moderation)
		while not (art.IsLoaded or pre.IsLoaded) and button.Parent do
			task.wait(os.clock() - t0 < 30 and 0.2 or 2)
		end
		pre:Destroy()
		if not button.Parent then
			return
		end
		for _, c in fallback do
			c:Destroy()
		end
		button.BackgroundTransparency = 1
		art.ImageTransparency = 0
	end)
end

local menuBtn = MenuParts.chunkyButton(
	OfferCards.column,
	Color3.fromRGB(255, 170, 40),
	UDim2.fromOffset(88, 88),
	UDim2.fromOffset(4, MenuButton.MENU_Y)
)
menuBtn.Name = "MenuButton"
menuBtn:FindFirstChildOfClass("UIStroke"):Destroy() -- no black outline
MenuParts.studs(menuBtn, 88, 88, 4)
for k = 0, 2 do -- "hamburger" icon: 3 white bars
	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.new(0.5, 0, 0, 17 + k * 12)
	bar.Size = UDim2.fromOffset(44, 7)
	bar.BackgroundColor3 = Color3.new(1, 1, 1)
	bar.ZIndex = 5
	bar.Parent = menuBtn
	MenuParts.corner(bar, 4)
	MenuParts.border(bar, MenuParts.INK, 2)
end
MenuParts.label(menuBtn, "Menu", UDim2.new(1, 8, 0, 26), UDim2.new(0, -4, 1, -28), 24, nil, 3).ZIndex = 6
MenuButton.tileArt(menuBtn, "Menu")
MenuButton.menuBadge = MenuButton.redBadge(menuBtn)

-- the dropdown: a 2x2 box of tiles right under the Menu button (no background).
MenuButton.strip = Instance.new("Frame")
MenuButton.strip.Name = "MenuStrip"
MenuButton.strip.Position = UDim2.fromOffset(4, MenuButton.MENU_Y + 100)
MenuButton.strip.Size = UDim2.fromOffset(MenuButton.TILE * 2 + 8, 0)
MenuButton.strip.AutomaticSize = Enum.AutomaticSize.Y
MenuButton.strip.BackgroundTransparency = 1
MenuButton.strip.Visible = false
MenuButton.strip.Parent = OfferCards.column
local stripScale = Instance.new("UIScale")
stripScale.Parent = MenuButton.strip
local stripList = Instance.new("UIGridLayout")
stripList.CellSize = UDim2.fromOffset(MenuButton.TILE, MenuButton.TILE)
stripList.CellPadding = UDim2.fromOffset(8, 8)
stripList.FillDirection = Enum.FillDirection.Horizontal
stripList.FillDirectionMaxCells = 2
stripList.HorizontalAlignment = Enum.HorizontalAlignment.Left
stripList.SortOrder = Enum.SortOrder.LayoutOrder
stripList.Parent = MenuButton.strip

function MenuButton.setStrip(open: boolean)
	if open == MenuButton.strip.Visible then
		return
	end
	MenuButton.strip.Visible = open
	if open then
		stripScale.Scale = 0.7
		TweenService
			:Create(stripScale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
			:Play()
	end
end
menuBtn.Activated:Connect(function()
	MenuButton.setStrip(not MenuButton.strip.Visible)
end)

return MenuButton
