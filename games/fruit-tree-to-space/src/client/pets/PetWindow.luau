--!strict
-- The window the pet pages sit in.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit) -- shared window look
local player = Players.LocalPlayer

local PetCards = require(script.Parent.PetCards)

local PetWindow: any = {}

-- Window
PetWindow.gui = Instance.new("ScreenGui")
PetWindow.gui.Name = "SkyTreeEggs"
PetWindow.gui.ResetOnSpawn = false
PetWindow.gui.DisplayOrder = 12
PetWindow.gui.Enabled = false
PetWindow.gui.Parent = player:WaitForChild("PlayerGui")

PetWindow.W, PetWindow.H = 900, 600
local win = Instance.new("Frame")
win.AnchorPoint = Vector2.new(0.5, 0.5)
win.Position = UDim2.fromScale(0.5, 0.53)
win.Size = UDim2.fromOffset(PetWindow.W, PetWindow.H)
win.Parent = PetWindow.gui
PetCards.corner(win, 18)
PetCards.stroke(win, PetCards.INK, 5)
UIKit.skin(win, { top = 136 }) -- blue glossy frame + LEGO-stud panel behind the pages
PetWindow.winScale = Instance.new("UIScale")
PetWindow.winScale.Parent = win

PetWindow.header = Instance.new("Frame")
PetWindow.header.Size = UDim2.new(1, 0, 0, 70)
PetWindow.header.BackgroundColor3 = Color3.new(1, 1, 1)
PetWindow.header.Parent = win
PetCards.corner(PetWindow.header, 18)
PetCards.gradient(PetWindow.header, PetCards.rgb(255, 80, 210), PetCards.rgb(170, 40, 230))
PetCards.stroke(PetWindow.header, PetCards.INK, 4)
PetCards.studs(PetWindow.header)
PetWindow.title =
	PetCards.label(PetWindow.header, "🥚 Egg Stall", UDim2.new(0, 300, 0, 50), UDim2.fromOffset(18, 10), 44)
PetWindow.title.TextXAlignment = Enum.TextXAlignment.Left
local close = PetCards.button(
	PetWindow.header,
	"X",
	PetCards.rgb(225, 50, 50),
	UDim2.fromOffset(52, 52),
	UDim2.new(1, -64, 0, 9),
	32
)
close.Activated:Connect(function()
	PetWindow.gui.Enabled = false
end)

-- tabs: one per egg + My Helpers
PetWindow.tabBar = Instance.new("Frame")
PetWindow.tabBar.BackgroundTransparency = 1
PetWindow.tabBar.Position = UDim2.fromOffset(16, 80)
PetWindow.tabBar.Size = UDim2.new(1, -32, 0, 52)
PetWindow.tabBar.Parent = win
local tl = Instance.new("UIListLayout")
tl.FillDirection = Enum.FillDirection.Horizontal
tl.Padding = UDim.new(0, 10)
tl.SortOrder = Enum.SortOrder.LayoutOrder
tl.Parent = PetWindow.tabBar

PetWindow.body = Instance.new("Frame")
PetWindow.body.BackgroundTransparency = 1 -- the stud panel shows through
PetWindow.body.Position = UDim2.fromOffset(16, 140)
PetWindow.body.Size = UDim2.new(1, -32, 1, -156)
PetWindow.body.Parent = win
PetCards.corner(PetWindow.body, 14)
PetWindow.bodyStroke = PetCards.stroke(PetWindow.body, PetCards.rgb(255, 120, 230), 2)

-- which page is open: an egg key (always the NORMAL key: gold mode shows its golden version),
-- "Helpers" (My Pets) or "Index"
PetWindow.selected = Config.EggOrder[1]
PetWindow.tabs = {}
PetWindow.slotTabs = {} -- the 3 egg tabs (Egg 1 / 2 / 3 of the floor you're looking at)
PetWindow.floorButtons = {} -- in the header: look at another floor's eggs
PetWindow.stallFloor = nil :: number? -- the floor of the Egg stall you're at (nil = opened from the menu)
PetWindow.viewFloor = 1 -- the floor whose eggs the egg tabs show
PetWindow.goldMode = false -- golden eggs (only during the Golden Egg event, only your stall's floor)
PetWindow.indexGolden = false -- Index page: the normal pets or the golden ones
-- (defined with the tabs below)

function PetWindow.floorVisited(f: number): boolean
	return Config.FloorVisited(PetCards.attr("FloorsVisited"), f)
end
-- big powers read better without decimals: x2.6, x10, x40
function PetWindow.powerText(p: number): string
	return p >= 10 and tostring(math.floor(p + 0.5)) or string.format("%.1f", p)
end

return PetWindow
