--!strict
-- After opening a lucky drop: names spin, slow down and stop on what was won.
-- The server has already decided and granted it; this is only the show.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local ShopSettings = require(Shared.settings.Shop)
local Format = require(Shared.logic.Format)
local PancakeKinds = require(Shared.logic.PancakeKinds)
local PancakePrices = require(Shared.logic.PancakePrices)

local Client = script.Parent.Parent
local SoundEffects = require(Client.audio.SoundEffects)
local Screen = require(Client.ui.Screen)
local Theme = require(Client.ui.Theme)
local Widgets = require(Client.ui.Widgets)
local Windows = require(Client.ui.Windows)

local Remotes = ReplicatedStorage.Remotes
local DropResultRemote = Remotes.DropResult :: RemoteEvent

local DropReveal = {}

local SHOW_TIME = 3.5
local ICON = UDim2.fromOffset(110, 110)

local reveal: Frame
local titleLabel: TextLabel
local iconHolder: Frame
local nameLabel: TextLabel
local infoLabel: TextLabel
local whereLabel: TextLabel
local current = 0 -- a new drop stops the reveal of the one before

local function centeredText(name: string, y: number, height: number, size: number, color: Color3): TextLabel
	local l = Widgets.label(
		reveal,
		name,
		"",
		UDim2.new(1, -20, 0, height),
		UDim2.fromOffset(10, y),
		size,
		color,
		Enum.TextXAlignment.Center
	)
	l.ZIndex = 22
	return l
end

local function showPancake(kind: string, color: Color3)
	iconHolder:ClearAllChildren()
	Widgets.kindIcon(iconHolder, kind, 110, UDim2.new(), 23)
	nameLabel.Text = PancakeKinds.name(kind)
	nameLabel.TextColor3 = color
end

-- Returns false if another drop started meanwhile.
local function spin(items: { ShopSettings.DropItem }, id: number): boolean
	local wait, i = 0.05, 1
	while wait < 0.32 do
		showPancake(items[(i % #items) + 1].kind, Theme.BROWN)
		SoundEffects.play("pickup")
		task.wait(wait)
		if id ~= current then
			return false
		end
		wait *= 1.16
		i += 1
	end
	return true
end

local function land(kind: string, where: string)
	local rarity, rarityColor = PancakePrices.rarity(kind)
	showPancake(kind, rarityColor:Lerp(Theme.BROWN, 0.25))
	infoLabel.Text = ("%s · +$%s/s"):format(rarity, Format.short(PancakePrices.income(kind)))
	whereLabel.Text = if where == "head" then "Plate full - it's on your head, bank it!" else "✅ On your plate!"
	SoundEffects.play("discover")
	iconHolder.Size = UDim2.fromOffset(60, 60)
	TweenService:Create(iconHolder, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = ICON }):Play()
end

local function findProduct(key: string): ShopSettings.ProductDef?
	for _, product in ipairs(ShopSettings.DevProducts) do
		if product.key == key then
			return product
		end
	end
	return nil
end

local function play(productKey: string, kind: string, where: string)
	local product = findProduct(productKey)
	if not product or not product.drop then
		return
	end
	current += 1
	local id = current
	Windows.closeAll()
	titleLabel.Text = product.name
	titleLabel.TextColor3 = (product.color or Theme.BUTTER):Lerp(Color3.new(1, 1, 1), 0.35)
	infoLabel.Text = ""
	whereLabel.Text = ""
	reveal.Visible = true
	if not spin(product.drop, id) then
		return
	end
	land(kind, where)
	task.wait(SHOW_TIME)
	if id == current then
		reveal.Visible = false
	end
end

function DropReveal.init()
	reveal = Widgets.studPanel(
		Screen.gui,
		"DropReveal",
		UDim2.fromOffset(460, 330),
		UDim2.fromScale(0.5, 0.45),
		Vector2.new(0.5, 0.5)
	)
	reveal.Visible = false
	reveal.ZIndex = 20
	titleLabel = centeredText("Title", 8, 50, 38, Color3.new(1, 1, 1))
	Widgets.outline(titleLabel, 3)
	iconHolder = Instance.new("Frame")
	iconHolder.BackgroundTransparency = 1
	iconHolder.Size = ICON
	iconHolder.Position = UDim2.new(0.5, -55, 0, 64)
	iconHolder.ZIndex = 22
	iconHolder.Parent = reveal
	nameLabel = centeredText("Name", 182, 44, 34, Theme.BROWN)
	Widgets.outline(nameLabel, 2, Color3.fromRGB(255, 250, 240))
	infoLabel = centeredText("Sub", 228, 30, 22, Theme.SYRUP)
	whereLabel = centeredText("Where", 266, 30, 20, Theme.GOOD)
	reveal.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			reveal.Visible = false
		end
	end)
	DropResultRemote.OnClientEvent:Connect(play)
end

return DropReveal
