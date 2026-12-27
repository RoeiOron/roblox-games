--!strict
-- The store as the rest of the game sees it: starts the shelves, the deliveries and the dumpster.

local Util = require(script.Parent.Parent.util.Util)
local Carry = require(script.Parent.Parent.crew.Carry)
local ProductArt = require(script.Parent.ProductArt)
local Anim = require(script.Parent.Parent.util.Anim)

local StoreState = require(script.Parent.StoreState)
local Shelves = require(script.Parent.Shelves)
local DeliveryTruck = require(script.Parent.DeliveryTruck)
local Dumpster = require(script.Parent.Dumpster)

local Store = {}

-- Init

function Store.init(c: any, s: any, n: (Player?, string, string?) -> ())
	StoreState.cfg, StoreState.state, StoreState.notify = c, s, n
	StoreState.station = workspace:WaitForChild("Station") :: Folder
	StoreState.liveFolder = Instance.new("Folder")
	StoreState.liveFolder.Name = "LiveStore"
	StoreState.liveFolder.Parent = StoreState.station
	-- typed prices: clicking a shelf's yellow tag opens the price screen (client/PriceTag); the price is per product
	StoreState.priceRemote = Util.remote("Price")
	local limitedPrice = Util.limiter(0.25)
	StoreState.priceRemote.OnServerEvent:Connect(function(plr, req)
		if type(req) ~= "table" or req.op ~= "set" or limitedPrice(plr) then
			return
		end
		local cents = tonumber(req.cents)
		if type(req.product) == "string" and cents and StoreState.state:setPrice(req.product, cents) then
			StoreState.notify(
				nil,
				string.format(
					"🏷 %s set %s to %s",
					plr.DisplayName,
					StoreState.cfg.Products[req.product].name,
					StoreState.cfg.fmt(StoreState.state:priceOf(req.product))
				),
				"info"
			)
			Shelves.refreshAll()
		end
	end)
	-- a box or jerry can dropped by someone who left / respawned goes back to the delivery spot
	Carry.onLost(function(h)
		DeliveryTruck.spawnCrate({ kind = h.kind, product = h.product, units = h.units, fuel = h.fuel })
	end)
	Carry.onStockDropped(function(h, at)
		DeliveryTruck.spawnCrate({ kind = h.kind, product = h.product, units = h.units, fuel = h.fuel }, nil, at)
	end)
	Carry.setNotify(StoreState.notify)

	for _, m in (StoreState.station :: any).Shelves:GetChildren() do
		local i = m:GetAttribute("ShelfIndex")
		if typeof(i) == "number" and m:IsA("Model") then
			StoreState.shelfModels[i] = m
			local base = m:FindFirstChild("Base") :: BasePart
			local lock = Util.billboard(base, "LockGui", UDim2.fromScale(7, 1.6), Vector3.new(0, 7.5, 0), 50)
			lock.Text = if i == 5
				then "🔒 Fridge — buy in the Alien Screen"
				else "🔒 Extra Shelf — buy in the Alien Screen"
			-- which side of the shelf the customers stand on (local Z of the CustomerSpot)
			local cs = m:FindFirstChild("CustomerSpot") :: BasePart?
			local t1 = Shelves.tierPart(m, 1)
			if cs and t1 then
				m:SetAttribute("FrontSign", if t1.CFrame:PointToObjectSpace(cs.Position).Z >= 0 then 1 else -1)
			end
			local front = (m:GetAttribute("FrontSign") :: number?) or -1

			-- put one unit from the box you hold into spot k (or tell why not)
			local function placeOne(plr: Player, k: number?)
				local h = Carry.get(plr)
				if not h or h.kind ~= "Box" then
					StoreState.notify(plr, "Bring a product box from the delivery truck", "warn")
					return
				end
				local slot = k or Shelves.autoSlot(i, h.product :: string)
				if not slot then
					StoreState.notify(
						plr,
						"No room on this shelf for "
							.. StoreState.cfg.Products[h.product :: string].name
							.. " — drop the box (G) and stock it later",
						"warn"
					)
					return
				end
				local moved, why = StoreState.state:stock(slot, h.product, 1)
				if moved == 0 then
					StoreState.notify(plr, why or "Can't stock that here", "warn")
					return
				end
				h.units = (h.units :: number) - moved
				if (h.units :: number) <= 0 then
					Carry.set(plr, { kind = "EmptyBox" })
				else
					Carry.refresh(plr)
				end
				-- the product hops out of the box onto its spot, then the shelf shows it
				local char = plr.Character
				local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
				local zone = m:FindFirstChild("Spots")
					and m.Spots:FindFirstChild("Spot" .. (slot - (i - 1) * StoreState.cfg.ShelfSections)) :: BasePart?
				if root and zone then
					local unit = ProductArt.unit(h.product :: string, root.CFrame * CFrame.new(0, 0.5, -1.55))
					Anim.ghost(unit)
					unit.Parent = StoreState.liveFolder
					local from = unit:GetPivot()
					local to = CFrame.new(zone.Position - Vector3.new(0, 0.2, 0)) * zone.CFrame.Rotation
					task.spawn(function()
						Anim.move(unit, from, to, 0.28, 0.9)
						unit:Destroy()
						Anim.sound(zone.Position, StoreState.cfg.Sfx.Place, 0.35, 1.2, StoreState.liveFolder)
						Shelves.refreshShelf(i)
					end)
				else
					Shelves.refreshShelf(i)
				end
			end

			-- one product per press: tap again for the next one (picks a fitting spot)
			local p = Util.prompt(base, "Place 1", if i == 5 then "Fridge" else "Shelf", 0)
			p.Name = "StockPrompt"
			p:SetAttribute("Needs", "Box") -- only offered with a box in hand, so E is free for Set prices otherwise
			p.Triggered:Connect(function(plr)
				placeOne(plr, nil)
			end)

			-- "Set prices" on the shelf itself (easier than tapping a small tag on a phone): opens the price panel
			-- for the products on this shelf, with arrows to switch between them
			local pp = Util.prompt(base, "Set prices", if i == 5 then "Fridge" else "Shelf", 0)
			pp.Name = "PricePrompt"
			pp:SetAttribute("HideWhen", "Box") -- E: with a box in hand E stocks the shelf instead (client PromptFocus)
			pp.GamepadKeyCode = Enum.KeyCode.ButtonX
			pp.UIOffset = Vector2.new(0, 72)
			pp.Triggered:Connect(function(plr)
				local list, seen = {}, {}
				for j = 1, StoreState.cfg.ShelfSections do
					local sl = StoreState.state.shelves[(i - 1) * StoreState.cfg.ShelfSections + j]
					if sl and sl.product and not seen[sl.product] then
						seen[sl.product] = true
						table.insert(list, sl.product)
					end
				end
				if #list == 0 then
					StoreState.notify(plr, "Stock this shelf first, then set prices", "info")
					return
				end
				StoreState.priceRemote:FireClient(plr, { op = "open", product = list[1], products = list })
			end)

			-- every spot: click / tap it to put a product exactly there; a yellow price tag on the shelf edge
			-- (click the tag to set that product's price)
			local SEC = StoreState.cfg.ShelfSections
			local perTier = SEC // StoreState.cfg.ShelfTiers
			local spots = Instance.new("Folder")
			spots.Name = "Spots"
			spots.Parent = m
			for j = 1, SEC do
				local k = (i - 1) * SEC + j
				local tier = (j - 1) // perTier + 1
				local col = (j - 1) % perTier
				local tp = Shelves.tierPart(m, math.min(tier, StoreState.cfg.ShelfTiers))
				if tp then
					local secW = tp.Size.X / perTier
					local cx = -tp.Size.X / 2 + secW * (col + 0.5)
					local zone = Util.part(
						{
							Name = "Spot" .. j,
							Size = Vector3.new(secW - 0.1, 1.6, tp.Size.Z),
							Transparency = 1,
							CanCollide = false,
							CFrame = tp.CFrame * CFrame.new(cx, tp.Size.Y / 2 + 0.8, 0),
						},
						spots
					)
					zone.CanQuery = true
					local cd = Instance.new("ClickDetector")
					cd.MaxActivationDistance = 12
					cd.Parent = zone
					cd.MouseClick:Connect(function(plr)
						local h = Carry.get(plr)
						if h and h.kind == "Box" then
							placeOne(plr, k)
						end
					end)
					-- the price tag: yellow label with a barcode strip, on the front edge under the spot
					-- hangs from the shelf's top edge, in front of the lip, so the products standing on the shelf
					-- never cover it (top of the tag = top of the board; it pokes out 0.1 in front)
					local TAG = Vector3.new(0.9, 0.5, 0.04)
					local tagPart = Util.part(
						{
							Name = "PriceTag" .. j,
							Size = TAG,
							Color = Color3.fromRGB(255, 255, 255),
							CanCollide = false,
							CFrame = tp.CFrame
								* CFrame.new(cx, tp.Size.Y / 2 - TAG.Y / 2, front * (tp.Size.Z / 2 + 0.1))
								* CFrame.Angles(0, if front > 0 then 0 else math.pi, 0),
						},
						spots
					)
					tagPart.CanQuery = true
					local g = Instance.new("SurfaceGui")
					g.Face = Enum.NormalId.Back
					g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
					g.PixelsPerStud = 120
					local bar = Instance.new("TextLabel")
					bar.BackgroundColor3 = Color3.fromRGB(250, 214, 40)
					bar.BorderSizePixel = 0
					bar.Size = UDim2.fromScale(1, 0.32)
					bar.TextScaled = true
					bar.Font = Enum.Font.Code
					bar.TextColor3 = Color3.fromRGB(20, 20, 20)
					bar.Text = "|||| ||| || ||||"
					bar.Parent = g
					local price = Instance.new("TextLabel")
					price.BackgroundTransparency = 1
					price.Size = UDim2.fromScale(0.96, 0.66)
					price.Position = UDim2.fromScale(0.02, 0.33)
					price.TextScaled = true
					price.Font = Enum.Font.GothamBlack
					price.TextColor3 = Color3.fromRGB(20, 20, 20)
					price.Text = ""
					price.Parent = g
					g.Parent = tagPart
					StoreState.secTags[k] = price
					local tcd = Instance.new("ClickDetector")
					tcd.MaxActivationDistance = 14
					tcd.Parent = tagPart
					tcd.MouseClick:Connect(function(plr)
						local sl = StoreState.state.shelves[k]
						if not sl.product then
							StoreState.notify(plr, "Stock this spot first, then set its price here", "info")
							return
						end
						StoreState.priceRemote:FireClient(plr, { op = "open", product = sl.product })
					end)
				end
			end
		end
	end

	-- dumpster takes anything you're holding except the pump nozzle
	local dumpster = (StoreState.station :: any).Props.Dumpster
	Util.prompt(dumpster, "Throw away", "Dumpster", 0.2).Triggered:Connect(function(plr)
		local h = Carry.get(plr)
		if not h then
			StoreState.notify(plr, "Nothing to throw away", "warn")
			return
		end
		if h.kind == "Nozzle" then
			StoreState.notify(plr, "Hang the nozzle back on its pump", "warn")
			return
		end
		if h.kind == "Mop" then
			StoreState.notify(plr, "Hang the sponge boot back on the restroom wall", "warn")
			return
		end
		if h.kind == "Camera" then
			StoreState.notify(plr, "The camera stays with you — put it away with G", "warn")
			return
		end
		if h.kind == "Box" or h.kind == "Can" then
			StoreState.notify(plr, "Binned it — that stock is wasted", "warn")
		end
		Dumpster.toss(plr, dumpster)
		Carry.set(plr, nil)
		if h.kind == "EmptyBox" or h.kind == "Trash" then
			Util.tidy(plr)
		end
	end)

	Shelves.refreshAll()

	-- wall clocks show the in-game time: GUI hands named ClockHour / ClockMinute (rotated)
	-- (a clock bought with Decorations may still be parked in HiddenUpgradables)
	local clocks: { GuiObject } = {}
	local places: { Instance } = { StoreState.station }
	if Shelves.hiddenProps then
		table.insert(places, Shelves.hiddenProps)
	end
	for _, place in places do
		for _, d in place:GetDescendants() do
			if d:IsA("GuiObject") and (d.Name == "ClockHour" or d.Name == "ClockMinute") then
				table.insert(clocks, d)
			end
		end
	end
	task.spawn(function()
		while true do
			local h, m = Shelves.clockHM()
			for _, hand in clocks do
				hand.Rotation = if hand.Name == "ClockHour" then (h % 12) * 30 + m * 0.5 else m * 6
			end
			task.wait(2)
		end
	end)
end

Store.refreshShelf = Shelves.refreshShelf
Store.refreshAll = Shelves.refreshAll
Store.refreshUpgradables = Shelves.refreshUpgradables
Store.clockHM = Shelves.clockHM
Store.pickShelf = Shelves.pickShelf
Store.takeFrom = Shelves.takeFrom
Store.putBack = Shelves.putBack
Store.shelfSpot = Shelves.shelfSpot
Store.pendingItems = DeliveryTruck.pendingItems
Store.restore = DeliveryTruck.restore
Store.deliver = DeliveryTruck.deliver

return Store
