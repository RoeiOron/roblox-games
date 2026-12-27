--!strict
-- The offer cards in the left column.

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local buyInfo = ClientEvents.get("BuyInfo") -- ℹevery Robux button opens the info card first (BuyInfo)
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local openWindow = ClientEvents.get("OpenWindow")

local MenuParts = require(script.Parent.MenuParts)

local OfferCards = {}

-- LEFT COLUMN
OfferCards.column = Instance.new("Frame")
OfferCards.column.Name = "LeftColumn"
OfferCards.column.BackgroundTransparency = 1
OfferCards.column.Position = UDim2.fromOffset(12, 12) -- (y 64 before: the old top-left panel was above it)
OfferCards.column.Size = UDim2.fromOffset(260, 520)
OfferCards.column.Parent = MenuParts.gui
OfferCards.columnScale = Instance.new("UIScale")
OfferCards.columnScale.Parent = OfferCards.column
local function fit()
	-- big on PC, shrinks on phones
	OfferCards.columnScale.Scale = math.clamp(camera.ViewportSize.Y / 700, 0.6, 1.3)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()

-- Featured offers: spinning rays + bobbing icon + price on top
OfferCards.spinners = {} :: { Frame }
OfferCards.bobbers = {} :: { { obj: GuiObject, base: UDim2, phase: number } }

local function offerCard(x: number, raysColor: Color3): { [string]: any }
	local card = Instance.new("TextButton")
	card.Text = ""
	card.AutoButtonColor = false
	card.BackgroundTransparency = 1
	card.Size = UDim2.fromOffset(122, 140)
	card.Position = UDim2.fromOffset(x, 0)
	card.Parent = OfferCards.column
	MenuParts.bouncy(card)

	-- glow + rays (a holder that keeps rotating)
	local glow = Instance.new("Frame")
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.48)
	glow.Size = UDim2.fromOffset(104, 104)
	glow.BackgroundColor3 = raysColor
	glow.BackgroundTransparency = 0.35
	glow.Parent = card
	MenuParts.corner(glow, 52)
	local gg = Instance.new("UIGradient")
	gg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	gg.Parent = glow
	local rays = Instance.new("Frame")
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromScale(0.5, 0.48)
	rays.Size = UDim2.fromOffset(10, 10)
	rays.BackgroundTransparency = 1
	rays.Parent = card
	for k = 0, 3 do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromOffset(150, 14)
		ray.Rotation = k * 45
		ray.BackgroundColor3 = Color3.new(1, 1, 1)
		ray.BorderSizePixel = 0
		ray.Parent = rays
		local rg = Instance.new("UIGradient")
		rg.Color = ColorSequence.new(raysColor)
		rg.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		})
		rg.Parent = ray
	end
	table.insert(OfferCards.spinners, rays)

	local icon = MenuParts.label(card, "", UDim2.fromOffset(78, 78), UDim2.new(0.5, -39, 0, 26), 70, nil, 0)
	icon.ZIndex = 5
	table.insert(OfferCards.bobbers, { obj = icon, base = icon.Position, phase = x / 50 })
	local price =
		MenuParts.label(card, "", UDim2.new(1, 8, 0, 26), UDim2.fromOffset(-4, -2), 26, Color3.new(1, 1, 1), 3)
	local name =
		MenuParts.label(card, "", UDim2.new(1, 16, 0, 24), UDim2.new(0, -8, 1, -38), 24, Color3.new(1, 1, 1), 3)
	local nameGrad = Instance.new("UIGradient")
	nameGrad.Rotation = 90
	nameGrad.Parent = name
	local sub = MenuParts.label(
		card,
		"",
		UDim2.new(1, 16, 0, 20),
		UDim2.new(0, -8, 1, -14),
		20,
		Color3.fromRGB(255, 230, 90),
		2.5
	)
	return { card = card, icon = icon, price = price, name = name, nameGrad = nameGrad, sub = sub, glow = glow }
end

-- TOP-LEFT OFFERS: A + B = the two Robux pets you don't own yet, each turning slowly in 3D like a
-- show; C = the best pass you don't own yet (AFK Farm first). The Bag of Cash is only in the Shop now.
-- Cards that have nothing to show hide, and the rest close up from the left.
local offerA = offerCard(0, Color3.fromRGB(255, 90, 60))
local offerB = offerCard(142, Color3.fromRGB(255, 200, 40))
local offerC = offerCard(284, Color3.fromRGB(255, 120, 200))

OfferCards.FEATURED_PASSES = {
	{
		key = "AutoFarm",
		icon = "🤖",
		name = "AFK Farm",
		sub = "farms for you!",
		top = Color3.fromRGB(255, 160, 160),
		bottom = Color3.fromRGB(225, 50, 70),
	},
	{
		key = "RainbowTrail",
		icon = "🌈",
		name = "Rainbow Boots",
		sub = "x4 climb!",
		top = Color3.fromRGB(255, 120, 220),
		bottom = Color3.fromRGB(120, 200, 255),
	},
	{
		key = "X2Cash",
		icon = "💰",
		name = "x2 Cash",
		sub = "forever!",
		top = Color3.fromRGB(255, 240, 120),
		bottom = Color3.fromRGB(255, 160, 20),
	},
	{
		key = "FastClimb",
		icon = "⚡",
		name = "x2 Climb",
		sub = "2x faster",
		top = Color3.fromRGB(230, 170, 255),
		bottom = Color3.fromRGB(150, 70, 235),
	},
	{
		key = "SellAnywhere",
		icon = "💸",
		name = "Sell Anywhere",
		sub = "no walking!",
		top = Color3.fromRGB(150, 255, 200),
		bottom = Color3.fromRGB(30, 190, 120),
	},
}
local featuredKey: string? = nil
local petA: string? = nil
local petB: string? = nil

-- THE PET SHOW: the pet's own 3D model turns inside a ViewportFrame on the bobbing icon, with the same
-- rays.
local function makeShow(offer)
	local vp = Instance.new("ViewportFrame")
	vp.Name = "PetShow"
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromScale(1.4, 1.4)
	vp.Position = UDim2.fromScale(-0.2, -0.22)
	vp.ZIndex = 5
	vp.Ambient = Color3.fromRGB(190, 190, 190)
	vp.LightColor = Color3.new(1, 1, 1)
	vp.LightDirection = Vector3.new(-0.6, -1, -0.8)
	vp.Visible = false
	vp.Parent = offer.icon
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.Parent = vp
	vp.CurrentCamera = cam
	return { offer = offer, vp = vp, cam = cam, model = nil :: Model?, key = "none" :: string? }
end
local shows = { makeShow(offerA), makeShow(offerB) }
local function setShowcase(show, key: string?)
	if key == show.key then
		return
	end
	show.key = key
	if show.model then
		show.model:Destroy()
		show.model = nil
	end
	local models = game:GetService("ReplicatedStorage").SkyTree:FindFirstChild("HelperModels")
	local template = key and models and models:FindFirstChild(key)
	if template then
		show.model = template:Clone()
		show.model.Parent = show.vp
		local h = template:GetAttribute("Height") or 5
		show.cam.CFrame = CFrame.lookAt(Vector3.new(0, h * 0.55, h * 2.6), Vector3.new(0, h * 0.48, 0))
		show.offer.icon.Text = ""
		show.vp.Visible = true
	else
		show.vp.Visible = false -- no model: its emoji
		show.offer.icon.Text = key and Config.Helpers[key].Icon or "🐾"
	end
end
RunService.RenderStepped:Connect(function()
	local t = os.clock() * 0.8
	for i, show in shows do
		if show.model and show.vp.Visible then
			show.model:PivotTo(CFrame.Angles(0, t + (i - 1) * 1.6, 0)) -- turns slowly: it's a show
		end
	end
end)

-- a pass that isn't created on Creator Hub yet (Id 0) is only offered in Studio
local function offerable(key: string): boolean
	local pass = Config.GamePasses[key]
	return pass ~= nil and (pass.Id > 0 or RunService:IsStudio())
end

local function petOffer(offer, show, key: string?)
	if key then
		local h = Config.Helpers[key]
		offer.price.Text = "R$" .. Config.GamePasses[h.Pass].RobuxPrice
		offer.name.Text = ""
		offer.sub.Text = ""
	end
	setShowcase(show, key)
end

local offerTurn = 0 -- offer C rotates through the passes you don't own (every few seconds)
function OfferCards.refreshOffers()
	-- quiet start: no Robux cards until your first Evolve (Config.QuietStart)
	if Config.IsQuietStart(player) then
		offerA.card.Visible, offerB.card.Visible, offerC.card.Visible = false, false, false
		return
	end
	-- A + B: the Robux pets you don't own yet, strongest first (Config.RobuxPets order)
	local pets = {}
	for _, k in Config.RobuxPets do
		local h = Config.Helpers[k]
		if not MenuParts.hasPass(h.Pass) and offerable(h.Pass) then
			table.insert(pets, k)
		end
	end
	petA, petB = pets[1], pets[2]
	petOffer(offerA, shows[1], petA)
	if not petA then -- you own them all: A becomes your Pets shortcut
		offerA.price.Text = "Hatch!"
		offerA.name.Text = "Pets"
		offerA.nameGrad.Color = ColorSequence.new(Color3.fromRGB(255, 160, 220), Color3.fromRGB(235, 70, 160))
		offerA.sub.Text = "level them up!"
	end
	petOffer(offerB, shows[2], petB)
	offerA.card.Visible = true
	offerB.card.Visible = petB ~= nil
	-- C: the best pass you don't own yet
	featuredKey = nil
	local unowned = {}
	for _, f in OfferCards.FEATURED_PASSES do
		if not MenuParts.hasPass(f.key) and offerable(f.key) then
			table.insert(unowned, f)
		end
	end
	if #unowned > 0 then
		local f = unowned[offerTurn % #unowned + 1]
		featuredKey = f.key
		offerC.icon.Text = f.icon
		offerC.price.Text = "Only R$" .. Config.GamePasses[f.key].RobuxPrice
		offerC.name.Text = f.name
		offerC.nameGrad.Color = ColorSequence.new(f.top, f.bottom)
		offerC.sub.Text = f.sub
	end
	offerC.card.Visible = featuredKey ~= nil
	-- close up the gaps: the visible cards sit side by side from the left
	local x = 0
	for _, o in { offerA, offerB, offerC } do
		if o.card.Visible then
			o.card.Position = UDim2.fromOffset(x, 0)
			x += 142
		end
	end
end
offerA.card.Activated:Connect(function()
	if petA then
		buyInfo:Fire("Pass", Config.Helpers[petA].Pass) -- the Robux pet on show
	else
		openWindow:Fire("Pets")
	end
end)
offerB.card.Activated:Connect(function()
	if petB then
		buyInfo:Fire("Pass", Config.Helpers[petB].Pass)
	end
end)
offerC.card.Activated:Connect(function()
	if featuredKey then
		buyInfo:Fire("Pass", featuredKey)
	end
end)
task.spawn(function()
	while true do
		task.wait(8)
		offerTurn += 1
		OfferCards.refreshOffers()
	end
end)

return OfferCards
