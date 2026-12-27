--!strict
-- The backpack window, with tabs for bottles, wings and pets.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Events: any = require(ReplicatedStorage.Shared.settings.features.Events)
local FrameManager = require(script.Parent.Parent.ui.FrameManager)
local ShopSkin = require(script.Parent.Parent.shop.ShopSkin)
local StateController = require(script.Parent.Parent.state.StateController)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local BottlesState = require(script.Parent.BottlesState)
type Row = BottlesState.Row

type Pieces = { label: Instance }

local BottlesRefresh = require(script.Parent.BottlesRefresh)
local BottleRows = require(script.Parent.BottleRows)

require(script.Parent.BuyBottles)

local BottlesController: any = { Priority = 40 }

local function build(window: Frame, hud: Instance)
	BottlesState.windowFrame = window
	local content = window:WaitForChild("Content") :: Frame
	local titleBar = window:WaitForChild("TitleBar")
	local root = hud:WaitForChild("Root")
	local buttonTemplate = root:WaitForChild("Right"):WaitForChild("PassAd")
	local counters = root:WaitForChild("Left"):WaitForChild("Counters")
	local labelTemplate = counters:WaitForChild("RebirthCount")
	local winsTemplate = counters:WaitForChild("WinsCount")

	local title = titleBar:FindFirstChild("Title")
	if title and title:IsA("TextLabel") then
		title.Text = BottlesState.B.Title
	end

	-- tab buttons (clones of the HUD's blue button): small tabs centred under the window top, each with its own colour (GearRows.Tabs)
	local count = #BottlesState.TABS
	local tabLook = BottlesState.LOOK.Tabs
	local width = math.min(tabLook.Width, (0.97 - tabLook.Gap * (count - 1)) / count)
	local tabButtons: { [string]: GuiButton } = {}
	for i, def in ipairs(BottlesState.TABS) do
		local button = buttonTemplate:Clone() :: GuiButton
		button.Name = "Tab_" .. def.Key
		button.AnchorPoint = Vector2.zero
		local left = 0.5 - (width * count + tabLook.Gap * (count - 1)) / 2
		button.Position = UDim2.new(left + (i - 1) * (width + tabLook.Gap), 0, 0, 0)
		button.Size = UDim2.new(width, 0, 0, BottlesState.B.TabHeight)
		button.LayoutOrder = 0
		button.Visible = true
		button.Parent = content
		local label = button:WaitForChild("Label") :: TextLabel
		label.Visible = true
		label.Text = def.Text
		local key: string = def.Key
		UiKit.Press(button, function()
			BottlesRefresh.selectTab(key)
		end)
		tabButtons[key] = button
	end

	local headerTop = BottlesState.B.TabHeight + 6
	BottlesState.header = winsTemplate:Clone() :: TextLabel
	BottlesState.header.Name = "Header"
	BottlesState.header.LayoutOrder = 0
	BottlesState.header.Position = UDim2.fromOffset(0, headerTop)
	BottlesState.header.Size = UDim2.new(1, 0, 0, BottlesState.B.HeaderHeight)
	BottlesState.header.TextXAlignment = Enum.TextXAlignment.Center
	BottlesState.header.Parent = content

	local listTop = headerTop + BottlesState.B.HeaderHeight + 6
	local pieces: Pieces = { label = labelTemplate }

	local bottleList = BottleRows.makeList(content, listTop, "List_Bottles")
	local bottleRows: { Row } = {}
	for index, bottle in ipairs(Config.Bottles) do
		local info = UiKit.Fill(
			BottlesState.FizzPads.Ui.BottleInfo,
			{ mult = BottlesState.trimNumber(BottlesState.PadFormulas.BottleFizzMult(index)) }
		) -- no fuel: it comes from the Fizz level
		local name = bottle.Name .. (if bottle.Event then "  " .. Events.Get(bottle.Event).Currency.Icon else "")
		local robuxKey = if bottle.Event or bottle.Price <= 0 then nil else "GearBottle" .. index
		table.insert(
			bottleRows,
			BottleRows.makeRow(
				bottleList,
				pieces,
				BottlesState.TAB_BOTTLES,
				index,
				"Bottle_" .. bottle.Id,
				name,
				info,
				BottlesState.LOOK.Art.Bottles,
				BottleRows.contains(BottlesState.LOOK.New.Bottles, index),
				robuxKey,
				"BottleIconModels",
				bottle.Id
			)
		)
	end
	BottlesState.tabs[BottlesState.TAB_BOTTLES] =
		{ button = tabButtons[BottlesState.TAB_BOTTLES], list = bottleList, rows = bottleRows }

	local wingList = BottleRows.makeList(content, listTop, "List_Wings")
	local wingRows: { Row } = {}
	for index, wing in ipairs(BottlesState.WINGS) do
		local info = UiKit.Fill(
			BottlesState.FizzPads.Ui.WingsInfo,
			{
				glide = BottlesState.trimNumber(wing.GlideRatio),
				mult = BottlesState.trimNumber(BottlesState.PadFormulas.WingsWinsMult(index)),
			}
		)
		local name = wing.Name .. (if wing.Event then "  " .. Events.Get(wing.Event).Currency.Icon else "")
		local robuxKey = if wing.RobuxOnly
			then "GearWings" .. index
			elseif wing.Event or wing.Price <= 0 then nil
			else "GearWings" .. index
		local row = BottleRows.makeRow(
			wingList,
			pieces,
			BottlesState.TAB_WINGS,
			index,
			"Wing_" .. wing.Id,
			name,
			info,
			BottlesState.LOOK.Art.Wings,
			BottleRows.contains(BottlesState.LOOK.New.Wings, index),
			robuxKey,
			"WingIconModels",
			wing.Id
		)
		if wing.Limited and BottlesState.LOOK.Limited then -- the R$249 Vampire wings: red LIMITED! tag, dark blood-red row, first in the list
			local tag = ShopSkin.tag(
				row.frame,
				BottlesState.SKIN,
				BottlesState.LOOK.Limited.Text,
				BottlesState.LOOK.Limited.Color
			)
			tag.Position = UDim2.fromOffset(-10, -12)
			local g = row.frame:FindFirstChildOfClass("UIGradient")
			if g then
				g.Color = ColorSequence.new(BottlesState.LOOK.Limited.Palette[1], BottlesState.LOOK.Limited.Palette[2])
			end
			row.frame.LayoutOrder = 0
		end
		table.insert(wingRows, row)
	end
	BottlesState.tabs[BottlesState.TAB_WINGS] =
		{ button = tabButtons[BottlesState.TAB_WINGS], list = wingList, rows = wingRows }

	-- the Pets tab: an empty page here, PetsController mounts its panel into it
	local petsPage = Instance.new("Frame")
	petsPage.Name = "Page_Pets"
	petsPage.BackgroundTransparency = 1
	petsPage.BorderSizePixel = 0
	petsPage.Position = UDim2.fromOffset(0, headerTop)
	petsPage.Size = UDim2.new(1, 0, 1, -headerTop)
	petsPage.Visible = false
	petsPage.Parent = content
	BottlesState.tabs[BottlesState.TAB_PETS] =
		{ button = tabButtons[BottlesState.TAB_PETS], list = petsPage, rows = {} }
	BottlesController.PetsPage = petsPage
end

-- API for the other controllers
-- callback(true) when the tab is showing and the window is open, callback(false) when it is left or the window closes
function BottlesController.OnTab(key: string, callback: (boolean) -> ())
	BottlesState.tabListeners[key] = BottlesState.tabListeners[key] or {}
	table.insert(BottlesState.tabListeners[key], callback)
end

-- opens the Backpack on a tab (the old "Pets" button / "open Pets" hints land here)
function BottlesController.OpenTab(key: string)
	if BottlesState.tabs[key] then
		BottlesRefresh.selectTab(key)
	end
	FrameManager.Open("Bottles")
end

function BottlesController:Init()
	local folder = ReplicatedStorage:WaitForChild("Remotes")
	for _, name in ipairs({ "BuyBottle", "EquipBottle", "BuyWings", "EquipWings" }) do
		BottlesState.remotes[name] = folder:WaitForChild(name) :: RemoteEvent
	end
end

function BottlesController:Start()
	local hud = BottlesState.localPlayer:WaitForChild("PlayerGui"):WaitForChild("MainHUD")
	local window = hud:WaitForChild("Root"):WaitForChild("Window_Bottles") :: Frame
	build(window, hud)
	BottlesRefresh.selectTab(BottlesState.TAB_BOTTLES)
	StateController.Changed:Connect(function(changed)
		if not BottlesState.windowFrame.Visible then
			return -- refreshed again when the window opens
		end
		if
			changed.wins
			or changed.fizz
			or changed.rebirths
			or changed.bottles
			or changed.equippedBottle
			or changed.flight
		then
			BottlesRefresh.refresh()
		end
	end)
	BottlesState.windowFrame:GetPropertyChangedSignal("Visible"):Connect(function()
		if BottlesState.windowFrame.Visible then
			BottlesRefresh.refresh()
		end
		BottlesState.notifyTab(BottlesState.currentTab, BottlesState.windowFrame.Visible)
	end)
	-- the 3D bottle / wing icons turn slowly (gentle swing, so the front stays readable) while the backpack is open
	game:GetService("RunService").RenderStepped:Connect(function()
		if not BottlesState.windowFrame.Visible then
			return
		end
		local angle = math.sin(os.clock() * 0.9) * 0.55
		local turn = CFrame.Angles(0, angle, 0)
		for _, s in ipairs(BottleRows.spinning) do
			s.cam.CFrame = CFrame.lookAt(s.focus + turn:VectorToWorldSpace(s.dir) * s.dist, s.focus)
		end
	end)
end

return BottlesController
