--!strict
-- The SHOP tab.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Config = require(ReplicatedStorage.Shared.settings)
local Art = require(script.Parent.Parent.ui.Art)

local ShopBasics = require(script.Parent.shop.ShopBasics)
local PackOdds = require(script.Parent.shop.PackOdds)

local Shop = {}

local function grid3(order: number, h: number): Frame
	local g = ShopBasics.ctx.gridSection(order, Vector2.new(190, h), 3)
	local gl = g:FindFirstChildOfClass("UIGridLayout")
	if gl then
		gl.CellPadding = UDim2.fromOffset(10, 14)
	end
	return g
end

local function currencySection(order: number, title: string, c1: Color3, c2: Color3, list: { any }, kind: string)
	ShopBasics.banner(order, title, c1, c2)
	local g = grid3(order + 1, 190)
	local p = ShopBasics.ctx.profile()
	for i, e in list do
		local t, pic, amount = ShopBasics.tile(g, i, e.tag)
		ShopBasics.pile(pic, kind, i)
		ShopBasics.amountLine(amount, kind, e.amount)
		if e.freeEvery then
			local at = (p.FreeAt or {})[e.id] or 0
			local b = ShopBasics.buyButton(t, "free", nil, at <= os.time(), function()
				ShopBasics.ctx.R.ShopBuy:FireServer(e.id)
			end)
			ShopBasics.freeTimer(b, at)
		elseif e.robux then
			ShopBasics.buyButton(t, "robux", e.robux, true, function()
				ShopBasics.promptRobux(e.product)
			end)
		else
			ShopBasics.buyButton(t, "gems", e.gems, (p.Gems or 0) >= e.gems, function()
				ShopBasics.ctx.R.ShopBuy:FireServer(e.id)
			end)
		end
	end
end

function Shop.render(c: any)
	ShopBasics.ctx = c
	table.clear(ShopBasics.timers)
	ShopBasics.ctx.pageTitle.Text = "SHOP"
	local p = ShopBasics.ctx.profile()
	local col = ShopBasics.ctx.colorById(p.Color)
	local order = 0
	local function nextOrder(): number
		order += 10
		return order
	end

	-- STARTER PACKS (one-time bundles)
	local bundles = {}
	for _, b in Config.Shop.Bundles do
		if not (p.Bought or {})[b.id] then
			bundles[#bundles + 1] = b
		end
	end
	if #bundles > 0 then
		ShopBasics.banner(nextOrder(), "STARTER PACKS", Color3.fromRGB(255, 138, 61), Color3.fromRGB(245, 166, 35))
		local g = ShopBasics.ctx.gridSection(nextOrder(), Vector2.new(280, 210), 2)
		for i, b in bundles do
			local t = ShopBasics.new("Frame", { LayoutOrder = i, BackgroundColor3 = ShopBasics.WHITE, Parent = g })
			ShopBasics.corner(t, 12)
			ShopBasics.new("UIStroke", { Thickness = 2, Color = b.color:Lerp(ShopBasics.WHITE, 0.5), Parent = t })
			ShopBasics.text(
				{
					Text = b.name,
					Size = UDim2.new(0.9, 0, 0, 24),
					Position = UDim2.new(0.5, 0, 0, 8),
					AnchorPoint = Vector2.new(0.5, 0),
					TextColor3 = b.color,
					Parent = t,
				},
				nil
			)
			local row = ShopBasics.new(
				"Frame",
				{
					Size = UDim2.new(1, -12, 0, 100),
					Position = UDim2.new(0.5, 0, 0, 38),
					AnchorPoint = Vector2.new(0.5, 0),
					BackgroundTransparency = 1,
					Parent = t,
				}
			)
			ShopBasics.new(
				"UIListLayout",
				{
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					Padding = UDim.new(0, 6),
					Parent = row,
				}
			)
			local function cellOf(k: number, draw: (Frame) -> (), cap: string, capCol: Color3?)
				local cf = ShopBasics.new(
					"Frame",
					{
						LayoutOrder = k,
						Size = UDim2.new(1 / 3, -4, 1, 0),
						BackgroundColor3 = Color3.fromRGB(240, 244, 248),
						Parent = row,
					}
				)
				ShopBasics.corner(cf, 8)
				local art =
					ShopBasics.new("Frame", { Size = UDim2.new(1, 0, 1, -30), BackgroundTransparency = 1, Parent = cf })
				draw(art)
				ShopBasics.text(
					{
						Text = cap,
						Size = UDim2.new(0.9, 0, 0, 24),
						Position = UDim2.new(0.5, 0, 1, -3),
						AnchorPoint = Vector2.new(0.5, 1),
						TextColor3 = capCol or Color3.fromRGB(245, 166, 35),
						Font = Enum.Font.GothamBlack,
						Parent = cf,
					},
					nil
				)
			end
			cellOf(1, function(a)
				ShopBasics.pile(a, "gem", 3)
			end, ShopBasics.short(b.gems))
			local packId, n = next(b.packs)
			cellOf(2, function(a)
				local pk = Config.Pack(packId)
				if pk then
					local art = ShopBasics.ctx.packArt(a, pk, 66)
					art.Position = UDim2.fromScale(0.5, 0.5)
					art.AnchorPoint = ShopBasics.CENTER
					PackOdds.oddsButton(a, pk)
				end
			end, "x" .. tostring(n))
			cellOf(3, function(a)
				ShopBasics.text(
					{
						Text = "+50%",
						Size = UDim2.fromScale(0.9, 0.42),
						Position = UDim2.fromScale(0.5, 0.36),
						AnchorPoint = ShopBasics.CENTER,
						TextColor3 = ShopBasics.GREEN,
						Parent = a,
					},
					Color3.fromRGB(30, 110, 40)
				)
				Art.currency(a, "coin", 26, UDim2.fromScale(0.5, 0.8))
			end, "COINS", ShopBasics.GREEN)
			local allowed = Players.LocalPlayer:GetAttribute("NoPaidRandom") == false -- bundles contain packs
			local bb = ShopBasics.buyButton(t, "robux", b.robux, allowed, function()
				ShopBasics.promptRobux(b.product)
			end)
			if not allowed then
				local lbl = bb:FindFirstChild("Label") :: TextLabel?
				if lbl then
					lbl.Text = "NOT AVAILABLE"
				end
			end
		end
	end

	-- MYTHIC GENERALS
	ShopBasics.banner(nextOrder(), "LIMITED GENERALS", Color3.fromRGB(255, 59, 107), Color3.fromRGB(176, 76, 232))
	local mg = ShopBasics.ctx.gridSection(nextOrder(), Vector2.new(220, 250), 2)
	for i, m in Config.Shop.Mythics do
		local it = Config.Item(m.id)
		local have = (p.Heroes or {})[m.id] ~= nil
		local t = ShopBasics.new("Frame", { LayoutOrder = i, BackgroundColor3 = ShopBasics.WHITE, Parent = mg })
		ShopBasics.corner(t, 14)
		local st = ShopBasics.new("UIStroke", { Thickness = 4, Color = ShopBasics.WHITE, Parent = t })
		ShopBasics.new(
			"UIGradient",
			{
				Rotation = 45,
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 59, 107)),
					ColorSequenceKeypoint.new(0.35, Color3.fromRGB(255, 210, 63)),
					ColorSequenceKeypoint.new(0.7, Color3.fromRGB(61, 214, 255)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(176, 76, 232)),
				}),
				Parent = st,
			}
		)
		local pic = ShopBasics.new(
			"Frame",
			{
				Size = UDim2.new(1, -10, 1, -110),
				Position = UDim2.new(0.5, 0, 0, 6),
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundTransparency = 1,
				Parent = t,
			}
		)
		Art.item(pic, m.id, { tint = col })
		ShopBasics.text(
			{
				Text = it.name,
				Size = UDim2.new(0.92, 0, 0, 22),
				Position = UDim2.new(0.5, 0, 1, -98),
				AnchorPoint = Vector2.new(0.5, 0),
				TextColor3 = ShopBasics.DARK,
				Parent = t,
			},
			nil
		)
		ShopBasics.text(
			{
				Text = it.ability .. (if have then "  ·  OWNED: +5 CARDS" else ""),
				Size = UDim2.new(0.92, 0, 0, 16),
				Position = UDim2.new(0.5, 0, 1, -74),
				AnchorPoint = Vector2.new(0.5, 0),
				TextColor3 = Config.Rarity.Limited,
				Font = Enum.Font.GothamBold,
				Parent = t,
			},
			nil
		)
		ShopBasics.buyButton(t, "robux", m.robux, true, function()
			ShopBasics.promptRobux(m.product)
		end)
	end

	-- SQUAD PACKS
	ShopBasics.banner(nextOrder(), "SQUAD PACKS", Color3.fromRGB(79, 143, 240), Color3.fromRGB(245, 166, 35))
	local pg = grid3(nextOrder(), 210)
	for i, pk in Config.Packs do
		local t, pic = ShopBasics.tile(pg, i)
		local art = ShopBasics.ctx.packArt(pic, pk, 110)
		art.Position = UDim2.fromScale(0.5, 0.5)
		art.AnchorPoint = ShopBasics.CENTER
		PackOdds.oddsButton(t, pk)
		local tap = ShopBasics.new(
			"TextButton",
			{ Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = pic }
		)
		tap.Activated:Connect(function()
			PackOdds.showOdds(pk)
		end)
		local info = ShopBasics.new(
			"Frame",
			{
				Size = UDim2.new(1, -8, 0, 28),
				Position = UDim2.new(0.5, 0, 1, -50),
				AnchorPoint = Vector2.new(0.5, 1),
				BackgroundTransparency = 1,
				Parent = t,
			}
		)
		ShopBasics.text(
			{
				Text = pk.cards .. " CARDS",
				Size = UDim2.fromScale(1, 0.8),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = ShopBasics.CENTER,
				TextColor3 = ShopBasics.MUTED,
				Parent = info,
			},
			nil
		)
		if pk.freeEvery then
			local at = p.FreePackAt or 0
			local b = ShopBasics.buyButton(t, "free", nil, at <= os.time(), function()
				ShopBasics.ctx.R.OpenPack:FireServer(pk.id)
			end)
			b.Name = "TutFreePack" -- the first-time guide points here
			ShopBasics.freeTimer(b, at)
		elseif Players.LocalPlayer:GetAttribute("NoPaidRandom") ~= false then -- paid random items not allowed here
			local b = ShopBasics.buyButton(t, "free", nil, false, function() end)
			local lbl = b:FindFirstChild("Label") :: TextLabel?
			if lbl then
				lbl.Text = "NOT AVAILABLE"
			end
		else
			ShopBasics.buyButton(t, "gems", pk.gems, (p.Gems or 0) >= pk.gems, function()
				ShopBasics.ctx.R.OpenPack:FireServer(pk.id)
			end)
		end
	end

	-- DAILY OFFERS (cards of one item, new ones every day)
	local day = os.time() // 86400
	ShopBasics.banner(
		nextOrder(),
		"DAILY OFFERS",
		Color3.fromRGB(70, 200, 90),
		Color3.fromRGB(142, 224, 90),
		(day + 1) * 86400
	)
	local og = grid3(nextOrder(), 230)
	local offers = Config.DailyOffers(Players.LocalPlayer.UserId, day)
	for i, o in Config.Shop.Offers do
		local id = offers[i]
		local it = Config.Item(id)
		local bought = p.OfferDay == day and (p.OffersBought or {})[tostring(i)] == true
		local have = (p.Heroes or {})[id] ~= nil
		local t, pic, amount = ShopBasics.tile(og, i, if have then nil else "NEW")
		local cardF = ShopBasics.new(
			"Frame",
			{
				Size = UDim2.fromScale(0.78, 1),
				Position = UDim2.fromScale(0.5, 0),
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundColor3 = Color3.fromRGB(238, 242, 246),
				Parent = pic,
			}
		)
		ShopBasics.corner(cardF, 10)
		ShopBasics.new("UIStroke", { Thickness = 3, Color = Config.Rarity[it.rarity], Parent = cardF })
		local art =
			ShopBasics.new("Frame", { Size = UDim2.new(1, 0, 1, -20), BackgroundTransparency = 1, Parent = cardF })
		Art.item(art, id, { tint = col })
		ShopBasics.text(
			{
				Text = it.name,
				Size = UDim2.new(0.92, 0, 0, 16),
				Position = UDim2.new(0.5, 0, 1, -2),
				AnchorPoint = Vector2.new(0.5, 1),
				TextColor3 = Config.Rarity[it.rarity],
				Parent = cardF,
			},
			nil
		)
		ShopBasics.amountLine(amount, "card", o.cards)
		if bought then
			ShopBasics.buyButton(t, "free", nil, false, function() end)
			local lbl = (t:FindFirstChildOfClass("TextButton") :: any):FindFirstChild("Label")
			if lbl then
				lbl.Text = "SOLD OUT"
			end
		else
			ShopBasics.buyButton(t, "gems", o.gems, (p.Gems or 0) >= o.gems, function()
				ShopBasics.ctx.R.BuyOffer:FireServer(i)
			end)
		end
	end

	-- PROFILE PICS: animals (gems; two Robux exclusives). Bought pics are put on straight away.
	ShopBasics.banner(nextOrder(), "PROFILE PICS", Color3.fromRGB(232, 69, 106), Color3.fromRGB(255, 166, 61))
	local ag = grid3(nextOrder(), 200)
	for i, a in Config.Pics.Animals do
		local have = (p.Pics or {})[a.id] == true
		local t, pic, amount = ShopBasics.tile(ag, i, if a.robux then "EXCLUSIVE" else nil)
		local ring = ShopBasics.new(
			"Frame",
			{
				Size = UDim2.fromScale(0.92, 0.92),
				SizeConstraint = Enum.SizeConstraint.RelativeYY,
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = ShopBasics.CENTER,
				BackgroundColor3 = ShopBasics.WHITE,
				Parent = pic,
			}
		)
		ShopBasics.corner(ring, 999)
		ShopBasics.new(
			"UIStroke",
			{
				Thickness = 3,
				Color = if a.robux then Color3.fromRGB(255, 210, 63) else Color3.fromRGB(183, 230, 216),
				Parent = ring,
			}
		)
		Art.pic(ring, a.id, nil)
		ShopBasics.text(
			{
				Text = a.name,
				Size = UDim2.fromScale(1, 0.7),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = ShopBasics.CENTER,
				TextColor3 = ShopBasics.DARK,
				Parent = amount,
			},
			nil
		)
		if have then
			local b = ShopBasics.buyButton(t, "free", nil, false, function() end)
			local lbl = b:FindFirstChild("Label") :: TextLabel?
			if lbl then
				lbl.Text = if p.Pic == a.id then "USING" else "OWNED"
			end
		elseif a.robux then
			ShopBasics.buyButton(t, "robux", a.robux, true, function()
				ShopBasics.promptRobux(a.product)
			end)
		else
			ShopBasics.buyButton(t, "gems", a.gems, (p.Gems or 0) >= a.gems, function()
				ShopBasics.ctx.R.BuyPic:FireServer(a.id)
			end)
		end
	end

	currencySection(
		nextOrder(),
		"GEMS",
		Color3.fromRGB(18, 122, 160),
		Color3.fromRGB(40, 200, 240),
		Config.Shop.Gems,
		"gem"
	)
	order += 10
	currencySection(
		nextOrder(),
		"COINS",
		Color3.fromRGB(245, 140, 30),
		Color3.fromRGB(255, 201, 40),
		Config.Shop.Coins,
		"coin"
	)
	order += 10
	currencySection(
		nextOrder(),
		"SUPPLIES",
		Color3.fromRGB(94, 32, 150),
		Color3.fromRGB(176, 76, 232),
		Config.Shop.Tokens,
		"token"
	)
	order += 10
	Shop.tick()
end

-- called every second while the shop is open: countdowns; re-render when one runs out
function Shop.tick(): boolean
	local now = os.time()
	local expired = false
	for _, t in ShopBasics.timers do
		local left = t[2] - now
		if left <= 0 then
			if t[4] then
				expired = true
			end
		elseif t[1].Parent then
			t[1].Text = t[3] .. ShopBasics.fmtTime(left)
		end
	end
	return expired
end

Shop.showOdds = PackOdds.showOdds

return Shop
