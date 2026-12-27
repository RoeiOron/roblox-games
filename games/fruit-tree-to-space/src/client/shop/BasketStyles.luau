--!strict
--[[
	BasketStyles — BASKET STYLES cards in the Shop's "Baskets" tab.
	  • 9 cards under the basket size passes: the basket itself in 3D (BasketLook.Preview, turning
	    slowly while you look), name, what it looks like, and one button:
	      ✔ Wearing  /  Wear (you own it)  /  3 (Seeds style)  /  R$ 35 (info card first)
	  • The title shows your Seeds ("Replant to get Seeds").
	  • OpenWindow "BasketStyles" (Upgrade Gear basket card, hints) opens the Shop on this tab
	    (Menu) and we scroll down to the styles.
	Server: BasketStyleService (remote "BasketStyle": "Equip" / "Buy"). The look on your back:
	BackBasket.
]]

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local SkyTree = ReplicatedStorage:WaitForChild("SkyTree")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit)
local BasketLook = require(ReplicatedStorage.SkyTree.Shared.visuals.BasketLook)
local remotes = SkyTree:WaitForChild("Remotes")
local styleRemote = remotes:WaitForChild("BasketStyle", 60)

local function bindable(name: string): BindableEvent
	local e = ClientEvents.find(name)
	if not e then
		e = Instance.new("BindableEvent")
		e.Name = name
		e.Parent = ClientEvents.folder
	end
	return e :: BindableEvent
end
local buyInfo = bindable("BuyInfo") -- ℹRobux items open the info card first (BuyInfo)
local openWindow = bindable("OpenWindow")

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local LOOK = { -- card colors (top, bottom)
	Classic = { rgb(255, 185, 90), rgb(235, 120, 30) },
	Wicker = { rgb(245, 215, 150), rgb(200, 145, 65) },
	Crate = { rgb(195, 145, 100), rgb(125, 82, 45) },
	Picnic = { rgb(255, 125, 125), rgb(210, 45, 55) },
	Golden = { rgb(255, 225, 90), rgb(225, 160, 20) },
	Rainbow = { rgb(255, 150, 220), rgb(130, 100, 255) },
	Galaxy = { rgb(125, 95, 235), rgb(45, 25, 120) },
	Candy = { rgb(255, 185, 225), rgb(235, 90, 160) },
	Lava = { rgb(255, 145, 60), rgb(170, 40, 20) },
}

-- the Shop's Baskets page (made by Menu)
local shopFrame = player:WaitForChild("PlayerGui"):WaitForChild("SkyTreePopups"):WaitForChild("Shop")
local page = shopFrame:WaitForChild("Panel"):WaitForChild("BasketsPage")

local title =
	UIKit.label(page, "🎨 Basket Styles", UDim2.new(1, -8, 0, 40), UDim2.new(), 34, UIKit.Z.CardText, nil, 3.5)
title.Name = "BasketStylesTitle"
title.LayoutOrder = 9
local sub = UIKit.label(page, "", UDim2.new(1, -8, 0, 26), UDim2.new(), 22, UIKit.Z.CardText, rgb(255, 240, 170), 2.5)
sub.LayoutOrder = 10
local grid = UIKit.grid(page, 10)

local function attr(name: string): any
	return player:GetAttribute(name)
end
local function owns(st): boolean
	if st.Pass then
		return attr("Pass_" .. st.Pass) == true
	elseif st.Seeds then
		return ("," .. (attr("BasketStylesOwned") or "") .. ","):find("," .. st.Key .. ",", 1, true) ~= nil
	end
	return true
end
local function wearing(): string
	return BasketLook.Valid(attr("BasketStyle"))
end

local cards = {}
local spinning: { Model } = {}
for i, st in Config.BasketStyles do
	local look = LOOK[st.Key] or LOOK.Classic
	local c = UIKit.card(grid, i, { icon = "", title = st.Name, desc = st.Desc, color = look[1], color2 = look[2] })
	c.card.Name = "BasketStyle_" .. st.Key
	if st.Key == "Classic" then
		UIKit.tag(c.card, "FREE", rgb(60, 190, 80))
	elseif st.Seeds then
		UIKit.tag(c.card, "🌰 SEEDS", rgb(150, 100, 50))
	end
	-- the basket itself, in 3D
	local vp = Instance.new("ViewportFrame")
	vp.Name = "Basket"
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.fromOffset(150, 92)
	vp.Position = UDim2.new(0.5, -75, 0, 4)
	vp.ZIndex = c.icon.ZIndex
	vp.Ambient = rgb(185, 185, 185)
	vp.LightColor = Color3.new(1, 1, 1)
	vp.LightDirection = Vector3.new(-0.6, -1, -0.8)
	vp.Parent = c.card
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.Parent = vp
	vp.CurrentCamera = cam
	local m, r = BasketLook.Preview(st.Key, 16, 5)
	m.Parent = vp
	cam.CFrame = CFrame.lookAt(Vector3.new(0, r * 0.9, r * 2.6), Vector3.new(0, r * 0.08, 0))
	table.insert(spinning, m)
	c.button.Activated:Connect(function()
		if not styleRemote then
			return
		end
		if owns(st) then
			if wearing() ~= st.Key then
				styleRemote:FireServer("Equip", st.Key)
			end
		elseif st.Pass then
			buyInfo:Fire("Pass", st.Pass)
		else
			styleRemote:FireServer("Buy", st.Key)
		end
	end)
	cards[st.Key] = { st = st, c = c }
end

local function refresh()
	local seeds = attr("Seeds") or 0
	sub.Text = string.format("🌰 You have %d Seeds  ·  Replant your tree to get more", seeds)
	local on = wearing()
	for key, e in cards do
		local st, c = e.st, e.c
		c.button.BackgroundTransparency = 0
		if key == on then
			c.text.Text = "✔ Wearing"
			c.button.BackgroundColor3 = UIKit.GREY
		elseif owns(st) then
			c.text.Text = "Wear"
			c.button.BackgroundColor3 = rgb(255, 160, 40)
		elseif st.Pass then
			local pass = Config.GamePasses[st.Pass]
			if pass and (pass.Id > 0 or RunService:IsStudio()) then
				c.text.Text = UIKit.ROBUX .. " " .. tostring(pass.RobuxPrice)
				c.button.BackgroundColor3 = UIKit.GREEN
			else
				c.text.Text = "—" -- not created on Creator Hub yet
				c.button.BackgroundColor3 = UIKit.GREY
			end
		else
			c.text.Text = "🌰 " .. tostring(st.Seeds)
			c.button.BackgroundColor3 = UIKit.GREEN
			c.button.BackgroundTransparency = seeds >= st.Seeds and 0 or 0.45
		end
	end
end
refresh()
for _, a in { "Seeds", "BasketStyle", "BasketStylesOwned" } do
	player:GetAttributeChangedSignal(a):Connect(refresh)
end
for _, st in Config.BasketStyles do
	if st.Pass then
		player:GetAttributeChangedSignal("Pass_" .. st.Pass):Connect(refresh)
	end
end

-- turn the baskets slowly while the Baskets tab is on screen
RunService.RenderStepped:Connect(function()
	if shopFrame.Visible and page.Visible then
		local cf = CFrame.Angles(0, math.sin(os.clock() * 0.9) * 0.7, 0)
		for _, m in spinning do
			m:PivotTo(cf)
		end
	end
end)

-- OpenWindow "BasketStyles": Menu opens the Shop on this tab; we scroll to the styles
openWindow.Event:Connect(function(which: string)
	if which ~= "BasketStyles" then
		return
	end
	refresh()
	task.delay(0.1, function()
		local sc = shopFrame:FindFirstChildOfClass("UIScale")
		local k = sc and sc.Scale > 0 and sc.Scale or 1 -- (the window pops in with a UIScale)
		local y = (title.AbsolutePosition.Y - page.AbsolutePosition.Y) / k + page.CanvasPosition.Y
		page.CanvasPosition = Vector2.new(0, math.max(0, y - 4))
	end)
end)

return nil
