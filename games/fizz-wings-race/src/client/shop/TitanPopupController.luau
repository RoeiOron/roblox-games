--!strict
-- Touching the Titan podium opens this card (instead of the bare Roblox purchase prompt): the Titan on
-- a spinning viewport, a stat bar per perk of Config.Passes.TitanBundle.Includes, a gold "OP!" row for
-- the permanent x3 Fizz bonus and a green BUY button (Store.PromptPass). Open is called by
-- ShopController's Titan display; Esc / X / a click outside closes it.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Store: any = require(script.Parent.Parent.state.Store)
local ShopSkin: any = require(script.Parent.ShopSkin)
local ShopUiConfig: any = require(ReplicatedStorage.Shared.settings.features.ShopUiConfig)

local TitanPopupController = { Priority = 97 }

local FONT = Font.new(Config.UiStyle.Font, Enum.FontWeight.Heavy)
local INK = Color3.fromRGB(20, 22, 48)
local KEY = "TitanBundle"

local gui: ScreenGui? = nil
local spinConn: RBXScriptConnection? = nil

-- Perk rows: label text and gradient colours per pass key
local PERKS: { [string]: { text: string, top: Color3, bottom: Color3 } } = {
	TwoXFizz = { text = "+100% FIZZ", top = Color3.fromRGB(255, 120, 120), bottom = Color3.fromRGB(200, 40, 50) },
	TwoXWins = { text = "+100% WINS", top = Color3.fromRGB(110, 200, 255), bottom = Color3.fromRGB(30, 110, 230) },
	FastAuto = {
		text = "FASTER AUTO-SHAKE",
		top = Color3.fromRGB(220, 130, 255),
		bottom = Color3.fromRGB(120, 60, 220),
	},
}

local function close()
	if spinConn then
		spinConn:Disconnect()
		spinConn = nil
	end
	if gui then
		gui:Destroy()
		gui = nil
	end
end

local function label(parent: Instance, text: string, size: number, color: Color3?): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.FontFace = FONT
	t.Text = text
	t.TextScaled = true
	t.TextColor3 = color or Color3.new(1, 1, 1)
	local sz = Instance.new("UITextSizeConstraint")
	sz.MaxTextSize = size
	sz.Parent = t
	local s = Instance.new("UIStroke")
	s.Color = INK
	s.Thickness = if size >= 28 then 3 else 2
	s.Parent = t
	t.Parent = parent
	return t
end

local function gradient(inst: Instance, top: Color3, bottom: Color3)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(top, bottom)
	g.Rotation = 90
	g.Parent = inst
end

local function bar(parent: Instance, y: number, h: number, text: string, top: Color3, bottom: Color3): Frame
	local f = Instance.new("Frame")
	f.Position = UDim2.new(0, 0, 0, y)
	f.Size = UDim2.new(1, 0, 0, h)
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BorderSizePixel = 0
	f.Parent = parent
	gradient(f, top, bottom)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = f
	local s = Instance.new("UIStroke")
	s.Color = Color3.new(1, 1, 1)
	s.Thickness = 3
	s.Parent = f
	local t = label(f, text, 30)
	t.Size = UDim2.new(1, -16, 1, -10)
	t.Position = UDim2.new(0, 8, 0, 5)
	return f
end

-- the statue in a ViewportFrame (a clone of the podium's WarriorMesh + pedestal)
local function statueView(parent: Instance)
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.new(1, 0, 1, 0)
	vp.LightColor = Color3.fromRGB(255, 255, 255)
	vp.Ambient = Color3.fromRGB(190, 195, 215)
	vp.Parent = parent
	local source: Instance? = nil
	for _, inst in ipairs(CollectionService:GetTagged(Config.Tags.TitanStatue)) do
		source = inst.Parent
		break
	end
	if not source then
		return
	end
	local model = Instance.new("Model")
	for _, name in ipairs({ "WarriorMesh", "PedestalMesh", "Pedestal" }) do
		local part = (source :: Instance):FindFirstChild(name)
		if part then
			local clone = part:Clone()
			clone.Parent = model
		end
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	model.Parent = vp
	local cf, size = model:GetBoundingBox()
	local cam = Instance.new("Camera")
	cam.FieldOfView = 40
	vp.CurrentCamera = cam
	cam.Parent = vp
	local radius = math.max(size.X, size.Z) * 0.5
	local dist = math.max(size.Y, radius * 2) * 1.45
	local angle = 0
	spinConn = RunService.RenderStepped:Connect(function(dt)
		angle += dt * 0.6
		local focus = cf.Position + Vector3.new(0, size.Y * 0.04, 0)
		local dir = Vector3.new(math.sin(angle), 0.18, math.cos(angle)).Unit
		cam.CFrame = CFrame.lookAt(focus + dir * dist, focus)
	end)
end

function TitanPopupController.Open()
	-- the Titan card is now OfferPopupController.Titan, in the shared menu frame
	if true then
		require(script.Parent.Parent.ui.OfferPopupController).Titan()
		return
	end
	if gui then
		return
	end
	local pass = Config.Passes[KEY]
	if not pass then
		return
	end
	local g = Instance.new("ScreenGui")
	g.Name = "TitanPopup"
	g.ResetOnSpawn = false
	g.IgnoreGuiInset = true
	g.DisplayOrder = 60
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = g

	-- dim + click outside to close
	local dim = Instance.new("TextButton")
	dim.Text = ""
	dim.AutoButtonColor = false
	dim.Size = UDim2.new(1, 0, 1, 0)
	dim.BackgroundColor3 = Color3.new(0, 0, 0)
	dim.BackgroundTransparency = 0.45
	dim.BorderSizePixel = 0
	dim.Parent = g
	dim.Activated:Connect(close)

	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.new(0.5, 0, 0.5, 0)
	card.Size = UDim2.new(0, 780, 0, 450)
	card.BackgroundColor3 = Color3.new(1, 1, 1)
	card.BorderSizePixel = 0
	card.Parent = g
	gradient(card, Color3.fromRGB(70, 150, 255), Color3.fromRGB(20, 60, 170))
	local cc = Instance.new("UICorner")
	cc.CornerRadius = UDim.new(0, 10)
	cc.Parent = card
	local cs = Instance.new("UIStroke")
	cs.Color = INK
	cs.Thickness = 6
	cs.Parent = card
	local scale = Instance.new("UIScale") -- fits the screen on a phone
	local view = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	scale.Scale = math.clamp(math.min(view.X * 0.92 / 780, view.Y * 0.9 / 450), 0.4, 1.2)
	scale.Parent = card

	-- title
	local title = label(card, "TITAN BUNDLE", 54, Color3.fromRGB(255, 214, 70))
	title.Position = UDim2.new(0.34, 0, 0, 14)
	title.Size = UDim2.new(0.5, 0, 0, 66)

	-- close
	local x = Instance.new("TextButton")
	x.Text = ""
	x.AnchorPoint = Vector2.new(1, 0)
	x.Position = UDim2.new(1, -16, 0, 16)
	x.Size = UDim2.new(0, 64, 0, 64)
	x.BackgroundColor3 = Color3.fromRGB(235, 45, 45)
	x.BorderSizePixel = 0
	x.Parent = card
	local xc = Instance.new("UICorner")
	xc.CornerRadius = UDim.new(0, 6)
	xc.Parent = x
	local xs = Instance.new("UIStroke")
	xs.Color = INK
	xs.Thickness = 4
	xs.Parent = x
	local xt = label(x, "X", 44)
	xt.Size = UDim2.new(1, 0, 1, -6)
	x.Activated:Connect(close)

	-- the Titan
	local left = Instance.new("Frame")
	left.BackgroundTransparency = 1
	left.Position = UDim2.new(0, 14, 0, 70)
	left.Size = UDim2.new(0.4, 0, 1, -84)
	left.Parent = card
	statueView(left)

	-- perks
	local right = Instance.new("Frame")
	right.BackgroundTransparency = 1
	right.Position = UDim2.new(0.44, 0, 0, 94)
	right.Size = UDim2.new(0.53, 0, 1, -110)
	right.Parent = card
	local y = 0
	for _, key in ipairs(pass.Includes) do
		local perk = PERKS[key]
		if perk then
			bar(right, y, 48, perk.text, perk.top, perk.bottom)
			y += 56
		end
	end
	-- gold OP row: the permanent x3 Fizz bonus
	local gold = Instance.new("Frame")
	gold.Position = UDim2.new(0, 0, 0, y)
	gold.Size = UDim2.new(1, 0, 0, 78)
	gold.BackgroundColor3 = Color3.new(1, 1, 1)
	gold.BorderSizePixel = 0
	gold.Parent = right
	gradient(gold, Color3.fromRGB(255, 226, 120), Color3.fromRGB(235, 160, 30))
	local gcn = Instance.new("UICorner")
	gcn.CornerRadius = UDim.new(0, 8)
	gcn.Parent = gold
	local gs = Instance.new("UIStroke")
	gs.Color = Color3.new(1, 1, 1)
	gs.Thickness = 3
	gs.Parent = gold
	local gt = label(gold, "PERMANENT\nx3 FIZZ BONUS", 34, Color3.fromRGB(255, 252, 235))
	gt.Position = UDim2.new(0, 10, 0, 4)
	gt.Size = UDim2.new(1, -20, 1, -8)
	local op = label(card, "OP!", 30, Color3.fromRGB(255, 90, 220))
	op.Rotation = -12
	op.Position = UDim2.new(0.44, -20, 0, 94 + y + 56)
	op.Size = UDim2.new(0, 60, 0, 34)
	op.ZIndex = 5
	y += 90

	-- BUY
	local buy = Instance.new("TextButton")
	buy.Text = ""
	buy.AnchorPoint = Vector2.new(0, 1)
	buy.Position = UDim2.new(0, 0, 1, 0)
	buy.Size = UDim2.new(1, 0, 0, 74)
	buy.BackgroundColor3 = Color3.new(1, 1, 1)
	buy.BorderSizePixel = 0
	buy.AutoButtonColor = true
	buy.Parent = right
	gradient(buy, Color3.fromRGB(80, 235, 90), Color3.fromRGB(20, 170, 50))
	local bcn = Instance.new("UICorner")
	bcn.CornerRadius = UDim.new(0, 8)
	bcn.Parent = buy
	local bs = Instance.new("UIStroke")
	bs.Color = INK
	bs.Thickness = 4
	bs.Parent = buy
	local owned = Store.Owns(KEY)
	if owned then
		local bt = label(buy, "OWNED", 46)
		bt.Size = UDim2.new(1, -20, 1, -12)
		bt.Position = UDim2.new(0, 10, 0, 6)
	else -- the Robux hexagon + the price (no "R$" text)
		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, 0, 1, 0)
		row.Parent = buy
		local list = Instance.new("UIListLayout")
		list.FillDirection = Enum.FillDirection.Horizontal
		list.HorizontalAlignment = Enum.HorizontalAlignment.Center
		list.VerticalAlignment = Enum.VerticalAlignment.Center
		list.Padding = UDim.new(0, 8)
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Parent = row
		local coin = ShopSkin.coin(ShopUiConfig.Ui)
		coin.LayoutOrder = 1
		coin.SizeConstraint = Enum.SizeConstraint.RelativeYY
		coin.Size = UDim2.fromScale(0.82, 0.82)
		coin.Parent = row
		local bt = label(row, Format.Comma(pass.Price), 46)
		bt.LayoutOrder = 2
		bt.Size = UDim2.new(0, 190, 0.82, 0)
		bt.TextXAlignment = Enum.TextXAlignment.Left
	end
	buy.Activated:Connect(function()
		if not Store.Owns(KEY) then
			Store.PromptPass(KEY)
		end
	end)
end

function TitanPopupController:Init() end

function TitanPopupController:Start() end

return TitanPopupController
