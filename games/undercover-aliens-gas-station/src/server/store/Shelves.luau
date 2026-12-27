--!strict
-- What stands on each shelf spot, price tags, and taking or putting back a product.

local ServerStorage = game:GetService("ServerStorage")
local Util = require(script.Parent.Parent.util.Util)
local ProductArt = require(script.Parent.ProductArt)

local StoreState = require(script.Parent.StoreState)

local Shelves: any = {}

-- Shelves

function Shelves.tierPart(m: Model, t: number): BasePart
	return m:FindFirstChild("Tier" .. t) :: BasePart
end

function Shelves.refreshShelf(i: number)
	local m = StoreState.shelfModels[i]
	if not m then
		return
	end
	-- a shelf that isn't bought yet doesn't exist in the world (no ghost, no lock sign)
	local open = StoreState.state:shelfOpen(i)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "CustomerSpot" and d.Parent == m then
			local own = d:GetAttribute("OpenTransparency") -- a part's own look while open (the fridge glass)
			d.Transparency = if open
				then (if typeof(own) == "number" then own elseif d.Name == "Glass" then 0.6 else 0)
				else 1
			d.CanCollide = open and d.Name ~= "Glass"
			d.CanQuery = open
		elseif d:IsA("SurfaceGui") then
			d.Enabled = open
		end
	end
	-- the fridge cabinet (door frames, handles, LED strips, its light): keeps its own looks, only shown
	-- once bought
	local cooler = m:FindFirstChild("Cooler")
	if cooler then
		for _, d in cooler:GetDescendants() do
			if d:IsA("BasePart") then
				local own = d:GetAttribute("OpenTransparency")
				d.Transparency = if open then (if typeof(own) == "number" then own else 0) else 1
			elseif d:IsA("Light") then
				d.Enabled = open
			end
		end
	end
	local lock = m:FindFirstChild("LockGui", true) :: BillboardGui?
	if lock then
		lock.Enabled = false
	end
	local prompt = m:FindFirstChild("StockPrompt", true) :: ProximityPrompt?
	if prompt then
		prompt.Enabled = open
	end
	local pp = m:FindFirstChild("PricePrompt", true) :: ProximityPrompt?
	if pp then
		pp.Enabled = open
		-- the price button shows the prices of what's on this shelf
		local names, seen = {}, {}
		for j = 1, StoreState.cfg.ShelfSections do
			local sl = StoreState.state.shelves[(i - 1) * StoreState.cfg.ShelfSections + j]
			if sl and sl.product and not seen[sl.product] and StoreState.cfg.Products[sl.product] then
				seen[sl.product] = true
				table.insert(
					names,
					StoreState.cfg.Products[sl.product].name
						.. " "
						.. StoreState.cfg.fmt(StoreState.state:priceOf(sl.product))
				)
			end
		end
		pp.ObjectText = if #names > 0 then table.concat(names, " · ") else (if i == 5 then "Fridge" else "Shelf")
		pp.ActionText = if #names == 1 then "Change price" else "Change prices"
	end
	local spots = m:FindFirstChild("Spots")
	if spots then
		for _, d in spots:GetDescendants() do
			if d:IsA("BasePart") and d.Name:match("^PriceTag") then
				d.Transparency = if open then 0 else 1
			elseif d:IsA("SurfaceGui") then
				d.Enabled = open
			elseif d:IsA("ClickDetector") then
				d.MaxActivationDistance = if open
					then (if d.Parent and d.Parent.Name:match("^PriceTag") then 14 else 12)
					else 0
			end
		end
	end

	-- items: 3 spots per layer, each its own product, 2 across x 3 deep, with a yellow price tag on the
	-- shelf edge under every spot
	local items = m:FindFirstChild("Items")
	if items then
		items:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Items"
	local tag = m:FindFirstChild("PriceTag")
	if tag then
		Util.setSurfaceText(tag, "")
	end
	local SEC = StoreState.cfg.ShelfSections
	local perTier = SEC // StoreState.cfg.ShelfTiers
	for j = 1, SEC do
		local k = (i - 1) * SEC + j
		local slot = StoreState.state.shelves[k]
		local tier = (j - 1) // perTier + 1
		local col = (j - 1) % perTier
		local tp = Shelves.tierPart(m, math.min(tier, StoreState.cfg.ShelfTiers))
		local secW = tp.Size.X / perTier
		local depth = tp.Size.Z
		local cx = -tp.Size.X / 2 + secW * (col + 0.5)
		local front = (m:GetAttribute("FrontSign") :: number?) or -1 -- which local Z side the customers stand on
		local spotLabel = StoreState.secTags[k]
		if slot.product and slot.units > 0 then
			local prod = StoreState.cfg.Products[slot.product]
			local ps: Vector3 = prod.size
			-- fill front to back, left to right: 2 across x 3 deep
			local dx = math.min(secW / 2, ps.X * 1.15)
			local dz = math.min((depth - 0.2) / 3, ps.Z * 1.15)
			for u = 1, slot.units do
				local across = (u - 1) % 2
				local deep = (u - 1) // 2
				local x = cx + (across - 0.5) * dx
				local z = front * (depth / 2 - 0.15 - dz * (deep + 0.5))
				ProductArt.unit(
					prod.id,
					tp.CFrame
						* CFrame.new(x, tp.Size.Y / 2 + ps.Y / 2, z)
						* CFrame.Angles(0, if front > 0 then 0 else math.pi, 0)
				).Parent =
					folder
			end
			if spotLabel then
				spotLabel.Text = StoreState.cfg.fmt(StoreState.state:priceOf(prod.id))
			end
		elseif spotLabel then
			spotLabel.Text = if open then "$ —" else ""
		end
	end
	folder.Parent = m
end

function Shelves.refreshAll()
	for i in StoreState.shelfModels do
		Shelves.refreshShelf(i)
	end
	-- until the Store Expansion is bought: a plain wall closes the side room and its windows are shuttered
	local building = (StoreState.station :: any).Building
	local expanded = StoreState.state:level("Expansion") > 0
	local barrier = building:FindFirstChild("WingBarrier")
	if barrier then
		local parts = if barrier:IsA("BasePart") then { barrier } else barrier:GetDescendants()
		for _, p in parts do
			if p:IsA("BasePart") then
				p.Transparency = if expanded then 1 else 0
				p.CanCollide = not expanded and p.Name ~= "Wainscot"
				p.CanQuery = not expanded
			elseif p:IsA("SurfaceGui") then
				p.Enabled = not expanded
			end
		end
	end
	for _, w in building:GetChildren() do
		if w.Name:match("^WingWindow") then
			for _, p in w:GetDescendants() do
				local cf = if p:IsA("BasePart") then p:GetAttribute(if expanded then "OpenCF" else "ClosedCF") else nil
				if typeof(cf) == "CFrame" then
					(p :: BasePart).CFrame = cf
				end
			end
		end
	end
	Shelves.refreshUpgradables()
end

-- upgrade props (Decorations levels, the greeter): anything under Station.Upgradables with
-- attributes Upgrade (+ Level, default 1) only exists in the world while that upgrade is owned
Shelves.hiddenProps = nil :: Folder?
function Shelves.refreshUpgradables()
	local shown = StoreState.station:FindFirstChild("Upgradables")
	if not shown then
		return
	end
	if not Shelves.hiddenProps then
		local f = ServerStorage:FindFirstChild("HiddenUpgradables") or Instance.new("Folder")
		f.Name = "HiddenUpgradables"
		f.Parent = ServerStorage
		Shelves.hiddenProps = f :: Folder
	end
	local hidden = Shelves.hiddenProps :: Folder
	local all = shown:GetChildren()
	for _, m in hidden:GetChildren() do
		table.insert(all, m)
	end
	for _, m in all do
		local id = m:GetAttribute("Upgrade")
		if type(id) == "string" then
			local need = m:GetAttribute("Level")
			local owned = StoreState.state:level(id) >= (if type(need) == "number" then need else 1)
			local was = m.Parent
			m.Parent = if owned then shown else hidden
			if owned and was ~= shown then
				-- e.g. the Decorations radio: start its music when it arrives
				for _, d in m:GetDescendants() do
					if d:IsA("Sound") and d:GetAttribute("AutoPlay") then
						d:Play()
					end
				end
			end
		end
	end
end

-- in-game time for wall clocks: 8 AM at opening, 8 PM at closing, 7:30 before opening
function Shelves.clockHM(): (number, number)
	if StoreState.state.phase ~= "Day" then
		return 7, 30
	end
	local frac = 1
		- math.clamp((StoreState.state.phaseEndsAt - workspace:GetServerTimeNow()) / StoreState.cfg.DayLength, 0, 1)
	local h = StoreState.cfg.OpenHour + frac * (StoreState.cfg.CloseHour - StoreState.cfg.OpenHour)
	return math.floor(h), math.floor((h % 1) * 60)
end

-- a random open shelf spot (slot) that has stock (nil = everything is empty)
function Shelves.pickShelf(rng: Random): number?
	local options = {}
	for k, sl in StoreState.state.shelves do
		if
			StoreState.state:slotOpen(k)
			and StoreState.shelfModels[StoreState.state:slotShelf(k)]
			and sl.product
			and sl.units > 0
		then
			table.insert(options, k)
		end
	end
	if #options == 0 then
		return nil
	end
	return options[rng:NextInteger(1, #options)]
end

function Shelves.takeFrom(k: number): string?
	local p = StoreState.state:take(k)
	if p then
		Shelves.refreshShelf(StoreState.state:slotShelf(k))
	end
	return p
end

-- one unit back onto a shelf (a customer who left without paying): a spot with that product first, then an
-- empty open one that takes it; false if there's no room
function Shelves.putBack(product: string): boolean
	for pass = 1, 2 do
		for k, sl in StoreState.state.shelves do
			if
				StoreState.state:slotOpen(k)
				and StoreState.shelfModels[StoreState.state:slotShelf(k)]
				and (if pass == 1 then sl.product == product else sl.product == nil)
			then
				if StoreState.state:stock(k, product, 1) > 0 then
					Shelves.refreshShelf(StoreState.state:slotShelf(k))
					return true
				end
			end
		end
	end
	return false
end

-- where the next unit from a box goes on shelf i: a spot of that product with room, else an empty spot
function Shelves.autoSlot(i: number, product: string): number?
	local SEC = StoreState.cfg.ShelfSections
	for pass = 1, 2 do
		for j = 1, SEC do
			local k = (i - 1) * SEC + j
			local sl = StoreState.state.shelves[k]
			if pass == 1 and sl.product == product and sl.units < StoreState.cfg.SectionCapacity then
				return k
			elseif pass == 2 and (sl.product == nil or sl.units == 0) then
				return k
			end
		end
	end
	return nil
end

function Shelves.shelfSpot(k: number): Vector3
	local m = StoreState.shelfModels[StoreState.state:slotShelf(k)]
	local spot = m and m:FindFirstChild("CustomerSpot") :: BasePart?
	return if spot then spot.Position else Vector3.new()
end

return Shelves
