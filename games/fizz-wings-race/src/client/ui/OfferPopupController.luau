--!strict
-- One offer card in the SAME frame as every other menu: it clones the already dressed Window_Rebirth
-- (header strip with studs, overlapping 3D header icon, X, see-through dark body, PanelScale) and
-- fills its Content
--   left  = the thing itself turning in a ViewportFrame on a darker tile,
--   right = perk rows, then the blue Robux price button (Skin.priceButton + Skin.setPrice) or OWNED.
--   OfferPopupController.Titan Config.Passes.TitanBundle (Store.PromptPass)
--   OfferPopupController.ExclusivePet Config.Products.ColaCatPet (Store.PromptProduct), opened by
--   touching the lobby's exclusive-pet podium
--                                         (Workspace.Map.LobbyHeroes.ExclusivePet, built by tools/LobbyHeroes).
-- X / Esc / a click on the dim backdrop closes it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")

local Config: any = require(ReplicatedStorage.Shared.settings)
local Format: any = require(ReplicatedStorage.Shared.logic.Format)
local ShopUiConfig: any = require(ReplicatedStorage.Shared.settings.features.ShopUiConfig)
local ShopSkin: any = require(script.Parent.Parent.shop.ShopSkin)
local Store: any = require(script.Parent.Parent.state.Store)

local OfferPopupController = { Priority = 98 }

local UI = ShopUiConfig.Ui
local localPlayer = Players.LocalPlayer

type Perk = { text: string, colors: { Color3 } }
type Offer = {
	title: string,
	theme: string,
	art: any,
	emoji: string,
	perks: { Perk },
	highlight: string?,
	price: number,
	owned: () -> boolean,
	buy: () -> (),
	model: () -> Model?,
}

local window: Frame? = nil
local dim: TextButton? = nil
local spin: RBXScriptConnection? = nil

local function close()
	if spin then
		spin:Disconnect()
		spin = nil
	end
	if window then
		window:Destroy()
		window = nil
	end
	if dim then
		dim:Destroy()
		dim = nil
	end
end

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local function pill(
	parent: Instance,
	order: number,
	height: number,
	text: string,
	colors: { Color3 },
	textSize: number
): Frame
	local f = Instance.new("Frame")
	f.Name = "Perk"
	f.LayoutOrder = order
	f.Size = UDim2.new(1, 0, 0, height)
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BorderSizePixel = 0
	f.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, UI.ButtonCorner + 2)
	c.Parent = f
	local s = Instance.new("UIStroke")
	s.Color = UI.Ink
	s.Thickness = 3
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = f
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(colors[1], colors[2])
	g.Rotation = 90
	g.Parent = f
	local t = ShopSkin.text(f, UI, text, nil, textSize)
	t.Size = UDim2.new(1, -16, 1, -8)
	t.Position = UDim2.fromOffset(8, 4)
	return f
end

local function viewport(parent: Instance, source: Model?)
	local vf = Instance.new("ViewportFrame")
	vf.Name = "View"
	vf.BackgroundTransparency = 1
	vf.Size = UDim2.fromScale(1, 1)
	vf.Ambient = rgb(200, 200, 210)
	vf.LightColor = Color3.new(1, 1, 1)
	vf.LightDirection = Vector3.new(-0.5, -1, -0.7)
	vf.Parent = parent
	if not source then
		return
	end
	local model = source
	model.Parent = vf
	local cf, size = model:GetBoundingBox()
	local cam = Instance.new("Camera")
	cam.FieldOfView = 32
	cam.Parent = vf
	vf.CurrentCamera = cam
	local dist = math.max(size.Y, size.X, size.Z) * 0.62 / math.tan(math.rad(16))
	local focus = cf.Position
	local angle = 0
	spin = RunService.RenderStepped:Connect(function(dt)
		angle += dt * 0.7
		local dir = Vector3.new(math.sin(angle), 0.2, -math.cos(angle)).Unit
		cam.CFrame = CFrame.lookAt(focus + dir * dist, focus)
	end)
end

local function open(offer: Offer)
	close()
	local hud = localPlayer:WaitForChild("PlayerGui"):WaitForChild("MainHUD")
	local root = hud:WaitForChild("Root")
	local template = root:FindFirstChild("Window_Rebirth")
	if not (template and template:IsA("Frame")) then
		return
	end

	local d = Instance.new("TextButton")
	d.Name = "OfferDim"
	d.Text = ""
	d.AutoButtonColor = false
	d.Size = UDim2.fromScale(1, 1)
	d.BackgroundColor3 = Color3.new(0, 0, 0)
	d.BackgroundTransparency = 0.5
	d.BorderSizePixel = 0
	d.ZIndex = 40
	d.Parent = root
	d.Activated:Connect(close)
	dim = d

	local w = template:Clone()
	w.Name = "Window_Offer"
	w.Size = UDim2.fromOffset(640, 400)
	w.Visible = true
	w.ZIndex = 41
	-- the clone's UISizeConstraint was made for the Rebirth card: drop it so the wider card keeps its size
	local sizeCap = w:FindFirstChildOfClass("UISizeConstraint")
	if sizeCap then
		sizeCap:Destroy()
	end

	-- header colour + title + icon
	local theme = UI.Themes[offer.theme] or UI.Themes.Yellow
	local bar = w:FindFirstChild("TitleBar") :: Frame
	local bg = bar:FindFirstChildOfClass("UIGradient")
	if bg then
		bg.Color = ColorSequence.new(theme.HeaderTop, theme.HeaderBottom)
	end
	local fill = bar:FindFirstChild("HeaderFill")
	local fg = fill and fill:FindFirstChildOfClass("UIGradient")
	if fg then
		fg.Color = ColorSequence.new(theme.HeaderBottom, theme.HeaderBottom)
	end
	local title = bar:FindFirstChild("Title") :: TextLabel
	title.Text = offer.title
	local oldIcon = bar:FindFirstChild("HeaderIcon")
	if oldIcon then
		oldIcon:Destroy()
	end
	local icon = ShopSkin.art(bar, UI, offer.art, offer.emoji, 64)
	icon.Name = "HeaderIcon"
	icon.Size = UDim2.fromOffset(UI.HeaderIconSize, UI.HeaderIconSize)
	icon.Position = UDim2.fromOffset(6, -22)
	icon.Rotation = -8
	icon.ZIndex = 3
	local x = bar:FindFirstChild("Close")
	if x and x:IsA("GuiButton") then
		x.Activated:Connect(close)
	end

	-- content
	local content = w:FindFirstChild("Content") :: Frame
	content:ClearAllChildren()

	local tile = Instance.new("Frame")
	tile.Name = "Tile"
	tile.Size = UDim2.new(0.42, -6, 1, -4)
	tile.BackgroundColor3 = theme.HeaderBottom:Lerp(Color3.new(0, 0, 0), 0.45)
	tile.BackgroundTransparency = 0.15
	tile.BorderSizePixel = 0
	tile.Parent = content
	local tc = Instance.new("UICorner")
	tc.CornerRadius = UDim.new(0, UI.Corner)
	tc.Parent = tile
	local ts = Instance.new("UIStroke")
	ts.Color = UI.Ink
	ts.Thickness = 3
	ts.Parent = tile
	local tg = Instance.new("UIGradient")
	tg.Color = ColorSequence.new(
		theme.HeaderTop:Lerp(Color3.new(0, 0, 0), 0.2),
		theme.HeaderBottom:Lerp(Color3.new(0, 0, 0), 0.55)
	)
	tg.Rotation = 90
	tg.Parent = tile
	tile.BackgroundColor3 = Color3.new(1, 1, 1)
	ShopSkin.rays(tile, UI, 0.5, 0.5, 220)
	viewport(tile, offer.model())

	local side = Instance.new("Frame")
	side.Name = "Side"
	side.BackgroundTransparency = 1
	side.Position = UDim2.new(0.42, 8, 0, 0)
	side.Size = UDim2.new(0.58, -8, 1, -4)
	side.Parent = content
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = side
	for i, perk in ipairs(offer.perks) do
		pill(side, i, 50, perk.text, perk.colors, 28)
	end
	if offer.highlight then
		local gold = pill(side, #offer.perks + 1, 66, offer.highlight, { rgb(255, 228, 110), rgb(240, 160, 30) }, 30)
		ShopSkin.tag(gold, UI, "OP!", rgb(255, 90, 220))
	end

	-- price: the blue Robux button (same as the shop), OWNED when you have it
	local buyRow = Instance.new("Frame")
	buyRow.Name = "BuyRow"
	buyRow.BackgroundTransparency = 1
	buyRow.AnchorPoint = Vector2.new(0, 1)
	buyRow.Position = UDim2.new(0, 0, 1, 0)
	buyRow.Size = UDim2.new(1, 0, 0, 66)
	buyRow.Parent = side
	list.Parent = nil -- the buy button sits at the bottom, outside the list flow
	local stack = Instance.new("Frame")
	stack.Name = "Perks"
	stack.BackgroundTransparency = 1
	stack.Size = UDim2.new(1, 0, 1, -76)
	stack.Parent = side
	for _, child in ipairs(side:GetChildren()) do
		if child.Name == "Perk" then
			child.Parent = stack
		end
	end
	list.Parent = stack
	local button, label = ShopSkin.priceButton(buyRow, UI, function()
		if not offer.owned() then
			offer.buy()
		end
	end)
	button.Size = UDim2.fromScale(1, 1)
	for _, child in ipairs(button:GetChildren()) do
		if child:IsA("Frame") and child.Name ~= "Label" then
			child.Name = "Robux" -- Skin.setPrice looks the coin up by this name
		end
	end
	if offer.owned() then
		ShopSkin.setPrice(button, label, "OWNED")
		local g = button:FindFirstChildOfClass("UIGradient")
		if g then
			g.Color = ColorSequence.new(UI.OwnedColors[1], UI.OwnedColors[2])
		end
	else
		ShopSkin.setPrice(button, label, "R$" .. Format.Comma(offer.price))
	end

	for _, dd in ipairs(w:GetDescendants()) do
		if dd:IsA("GuiObject") then
			dd.ZIndex = math.max(dd.ZIndex, 1) + 41
		end
	end
	w.Parent = root
	window = w
end

-- the two offers
local PERK_LOOK: { [string]: Perk } = {
	TwoXFizz = { text = "2x FIZZ", colors = { rgb(255, 120, 120), rgb(205, 40, 50) } },
	TwoXWins = { text = "2x WINS", colors = { rgb(110, 200, 255), rgb(30, 110, 230) } },
	FastAuto = { text = "2x FASTER AUTO-SHAKE", colors = { rgb(220, 130, 255), rgb(120, 60, 220) } },
}

local function titanModel(): Model?
	local source: Instance? = nil
	for _, inst in ipairs(CollectionService:GetTagged(Config.Tags.TitanStatue)) do
		source = inst.Parent
		break
	end
	if not source then
		return nil
	end
	local model = Instance.new("Model")
	for _, name in ipairs({ "WarriorMesh", "PedestalMesh", "Pedestal" }) do
		local part = (source :: Instance):FindFirstChild(name)
		if part then
			part:Clone().Parent = model
		end
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	return model
end

function OfferPopupController.Titan()
	local pass = Config.Passes.TitanBundle
	if not pass then
		return
	end
	Store.SetEntry("TitanPodium")
	Store.Report("OfferShown", "Titan")
	local perks = {}
	for _, key in ipairs(pass.Includes or {}) do
		if PERK_LOOK[key] and key ~= "TwoXFizz" then -- the gold PERMANENT 3x FIZZ row says it: no separate 2x Fizz row
			table.insert(perks, PERK_LOOK[key])
		end
	end
	open({
		title = "TITAN BUNDLE",
		theme = "Yellow",
		art = { Kind = "crown", Color = rgb(255, 205, 50) },
		emoji = "👑",
		perks = perks,
		highlight = "PERMANENT 3x FIZZ",
		price = pass.Price,
		owned = function()
			return Store.Owns("TitanBundle")
		end,
		buy = function()
			Store.PromptPass("TitanBundle")
		end,
		model = titanModel,
	})
end

function OfferPopupController.ExclusivePet()
	local product = Config.Products.ColaCatPet
	local pet = product and Config.Pets[product.Pet]
	if not (product and pet) then
		return
	end
	Store.SetEntry("ExclusivePetPodium")
	Store.Report("OfferShown", "ExclusivePet")
	open({
		title = "EXCLUSIVE PET",
		theme = "Purple",
		art = { Kind = "paw", Color = rgb(255, 130, 224) },
		emoji = "🐾",
		perks = {
			{ text = string.upper(pet.Name), colors = { rgb(255, 130, 200), rgb(205, 50, 140) } },
			{ text = Format.Times(1 + (pet.Bonus or 0)) .. " FIZZ", colors = { rgb(255, 120, 120), rgb(205, 40, 50) } },
			{ text = "ONLY IN THE SHOP", colors = { rgb(176, 120, 255), rgb(120, 70, 220) } },
		},
		highlight = nil,
		price = product.Price,
		owned = function()
			return false
		end,
		buy = function()
			Store.PromptProduct("ColaCatPet")
		end,
		model = function(): Model?
			local models = ReplicatedStorage:FindFirstChild("PetModels")
			local t = models and models:FindFirstChild(product.Pet)
			if t and t:IsA("Model") then
				local m = t:Clone()
				m:PivotTo(CFrame.new())
				return m
			end
			return nil
		end,
	})
end

-- walking up to the lobby's exclusive-pet podium opens its card once (like the Titan podium); it can open again after you walk away.
-- (A distance check, not Touched: most podium parts have CanTouch off.)
local function bindPodium(podium: Instance)
	local cf, size = (podium :: Model):GetBoundingBox()
	local center = Vector3.new(cf.Position.X, 0, cf.Position.Z)
	local near = math.max(size.X, size.Z) / 2 + 3
	local armed = true
	RunService.Heartbeat:Connect(function()
		local character = localPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not (root and root:IsA("BasePart")) then
			return
		end
		local p = root.Position
		local d = (Vector3.new(p.X, 0, p.Z) - center).Magnitude
		if d <= near and armed and not (window and window.Parent) then
			armed = false
			OfferPopupController.ExclusivePet()
		elseif d > near + 10 then
			armed = true
		end
	end)
end

function OfferPopupController:Init() end

function OfferPopupController:Start()
	UserInputService.InputBegan:Connect(function(input, processed)
		if input.KeyCode == Enum.KeyCode.Escape and window then
			close()
		end
	end)
	task.spawn(function()
		local map = workspace:WaitForChild("Map", 30)
		local heroes = map and map:WaitForChild("LobbyHeroes", 30)
		local podium = heroes and heroes:WaitForChild("ExclusivePet", 30)
		if podium then
			bindPodium(podium)
		end
	end)
end

return OfferPopupController
