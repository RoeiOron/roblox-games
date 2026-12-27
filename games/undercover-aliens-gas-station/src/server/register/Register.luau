--!strict
-- One sale at the register: customers put products down, the player scans and takes the money.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Util = require(script.Parent.Parent.util.Util)
local Cashier = require(ReplicatedStorage.Shared.logic.Cashier)

local RegisterState = require(script.Parent.RegisterState)
type Item = { product: string, price: number, part: BasePart?, scanned: boolean }
type Sale = RegisterState.Sale

local CashPiles = require(script.Parent.CashPiles)
local CardPayment = require(script.Parent.CardPayment)
local Checkout = require(script.Parent.Checkout)
local AutoCashier = require(script.Parent.AutoCashier)

require(script.Parent.CashierArm)

local Register = {}

-- Customers calls this when someone reaches the front with a basket
function Register.begin(customer: any, basket: { string })
	if RegisterState.sale then
		return false
	end
	-- items line up along the ItemDrop marker's RightVector
	local drop = (RegisterState.counter :: any).ItemDrop.CFrame :: CFrame
	local items: { Item } = {}
	local total = 0
	local s: Sale = {
		customer = customer,
		items = items,
		total = 0,
		phase = "Scanning",
		-- the first guided customer always pays by card: the first checkout has no change to count
		method = if customer.payCard
			then "Card"
			elseif RegisterState.rng:NextNumber() < RegisterState.cfg.CashChance then "Cash"
			else "Card",
		paid = 0,
		current = 0,
		typed = "",
		touched = os.clock(),
	}
	for k, product in basket do
		local prod = RegisterState.cfg.Products[product]
		local part = Util.part({
			Name = "CounterItem",
			Size = prod.size,
			Color = prod.color,
			CanCollide = false,
			CFrame = drop * CFrame.new((k - 1) * 0.95, prod.size.Y / 2, 0),
		}, RegisterState.counter)
		local price = RegisterState.state:priceOf(product)
		local it: Item = { product = product, price = price, part = part, scanned = false }
		table.insert(items, it)
		total += price
		local cd = Instance.new("ClickDetector")
		cd.MaxActivationDistance = RegisterState.REACH
		cd.Parent = part
		cd.MouseClick:Connect(function(plr)
			Checkout.scan(plr, it)
		end)
	end
	s.total = total
	RegisterState.sale = s
	RegisterState.push()
	return true
end

-- the customer gave up waiting
function Register.abandon(customer: any)
	local s = RegisterState.sale
	if s and s.customer == customer then
		RegisterState.sale = nil
		Checkout.cleanup(s)
		RegisterState.push()
	end
end

-- the guided first day: where to look at the register and what to do right now (Tutorial's arrow)
function Register.guide(): (Vector3?, string?)
	local s = RegisterState.sale
	if not s then
		return RegisterState.regPart.Position, "Wait behind the counter — a customer brings their items here"
	end
	if s.phase == "Scanning" then
		for _, it in s.items do
			if not it.scanned and it.part then
				return it.part.Position, "Scan: click each item on the counter"
			end
		end
	elseif s.phase == "Handing" then
		local held = s.held
		local at = if held then held.Position else RegisterState.regPart.Position
		return at,
			if s.method == "Cash"
				then "Take the cash: click the money the customer holds out"
				else "Take the card: click the card the customer holds out"
	elseif s.phase == "Swipe" then
		local reader = (RegisterState.counter :: any).CashRegister.CardReader :: Model
		return reader:GetPivot().Position, "Swipe: click the card reader"
	elseif s.phase == "Paying" then
		if s.method == "Cash" then
			return RegisterState.regPart.Position,
				string.format(
					"Give back %s change: tap the bills & coins, then OK",
					RegisterState.cfg.fmt(s.paid - s.total)
				)
		end
		return RegisterState.regPart.Position,
			string.format("Type the total %s on the keypad, then OK", RegisterState.cfg.fmt(s.total))
	end
	return RegisterState.regPart.Position, "Serve the customer here"
end

function Register.setAutoCashier(fn: () -> boolean)
	AutoCashier.autoOn = fn
end

function Register.tick(dt: number)
	AutoCashier.autoAcc += dt
	if AutoCashier.autoAcc >= RegisterState.cfg.AutoCashierStep then
		AutoCashier.autoAcc = 0
		AutoCashier.autoStep()
	end
end

function Register.busyWith(customer: any): boolean
	return RegisterState.sale ~= nil and (RegisterState.sale :: Sale).customer == customer
end

function Register.init(
	c: any,
	st: any,
	n: (Player?, string, string?) -> (),
	sus: (number) -> (),
	done: (any, boolean) -> ()
)
	RegisterState.cfg, RegisterState.state, RegisterState.notify, RegisterState.onSuspicion, RegisterState.onDone =
		c, st, n, sus, done
	RegisterState.counter = (workspace:WaitForChild("Station") :: any).Counter
	RegisterState.regPart = (RegisterState.counter :: any).Register :: BasePart
	RegisterState.remote = Util.remote("Register")
	RegisterState.piles = Instance.new("Folder")
	RegisterState.piles.Name = "ChangePiles"
	RegisterState.piles.Parent = RegisterState.counter
	local reg = (RegisterState.counter :: any).CashRegister
	-- the drawer's open / closed spots were saved as world positions; the register has been moved since, so
	-- rebuild them from where the (closed) tray actually is now, keeping the same slide-out relative to it
	do
		local tray = reg:FindFirstChild("DrawerTray") :: Model?
		local c0 = tray and tray:GetAttribute("ClosedCF")
		local o0 = tray and tray:GetAttribute("OpenCF")
		if tray and typeof(c0) == "CFrame" and typeof(o0) == "CFrame" then
			local closed = tray:GetPivot()
			tray:SetAttribute("ClosedCF", closed)
			tray:SetAttribute("OpenCF", closed * (c0 :: CFrame):ToObjectSpace(o0 :: CFrame))
		end
	end

	-- take one bill / coin out of the drawer -> it goes on the change pile (drawer clicks and the app's buttons)
	local function takeChange(plr: Player, denom: number)
		local s = RegisterState.sale
		if
			not s
			or s.phase ~= "Paying"
			or s.method ~= "Cash"
			or RegisterState.limited(plr)
			or not Util.near(plr, RegisterState.regPart.Position, RegisterState.REACH)
		then
			return
		end
		-- you can't hand back more than the customer gave you
		if s.current + denom > s.paid then
			RegisterState.notify(plr, "That's more than they paid you", "warn")
			return
		end
		s.touched = os.clock()
		s.current += denom
		CashPiles.addToPile(denom)
		RegisterState.push()
	end
	for _, slot in reg.DrawerTray:GetChildren() do
		local denom = slot:GetAttribute("Denom")
		local cd = slot:FindFirstChildOfClass("ClickDetector")
		if type(denom) == "number" and cd then
			cd.MouseClick:Connect(function(plr)
				takeChange(plr, denom)
			end)
		end
	end

	-- "Use register": (re)opens the register app while a payment is waiting (someone closed it, or walked off)
	local up = Util.prompt(RegisterState.regPart, "Use register", "Register", 0)
	up.Name = "UsePrompt"
	up.Enabled = false
	RegisterState.usePrompt = up
	up.Triggered:Connect(function(plr)
		local s = RegisterState.sale
		if not s or s.phase ~= "Paying" then
			return
		end
		local op = s.operator
		if op and op ~= plr and op.Parent and Util.near(op, RegisterState.regPart.Position, RegisterState.REACH) then
			RegisterState.notify(plr, op.DisplayName .. " is using the register", "warn")
			return
		end
		s.operator = plr
		RegisterState.push()
	end)

	-- the card reader: click it (or the card) to swipe
	for _, d in reg.CardReader:GetDescendants() do
		if d:IsA("ClickDetector") then
			d.MouseClick:Connect(CardPayment.swipe)
		end
	end

	-- monitor buttons (sent by the client's screen)
	RegisterState.remote.OnServerEvent:Connect(function(plr, req)
		if type(req) ~= "table" then
			return
		end
		if req.op == "hello" then
			RegisterState.remote:FireClient(plr, RegisterState.view())
			return
		end
		local s = RegisterState.sale
		if req.op == "close" then
			-- the app was closed: free the register for anyone ("Use register" reopens it)
			if s and s.operator == plr then
				s.operator = nil
				RegisterState.push()
			end
			return
		end
		if req.op == "take" then
			local d = tonumber(req.denom)
			if d and table.find(Cashier.Denominations, d) then
				takeChange(plr, d)
			end
			return
		end
		if
			not s
			or s.phase ~= "Paying"
			or RegisterState.limited(plr)
			or not Util.near(plr, RegisterState.regPart.Position, RegisterState.REACH)
		then
			return
		end
		s.touched = os.clock()
		local op = req.op
		if op == "back" then
			if s.method == "Cash" then
				s.current = 0
				CashPiles.clearPiles()
			else
				s.typed = s.typed:sub(1, -2)
			end
			RegisterState.push()
		elseif op == "key" and s.method == "Card" and type(req.key) == "string" and req.key:match("^%d$") then
			if #s.typed < 6 then
				s.typed ..= req.key
			end
			RegisterState.push()
		elseif op == "ok" then
			if s.method == "Cash" then
				local change = s.paid - s.total
				local given = math.min(s.current, s.paid)
				-- a short-changed customer counts their change and takes the rest back: you only ever keep the total
				RegisterState.state:earn(math.min(s.paid - given, s.total), "sales")
				if given == change then
					RegisterState.notify(plr, "+" .. RegisterState.cfg.fmt(s.total) .. " sale", "cash")
					Checkout.finish(true)
				elseif given > change then
					-- still a served customer (counts for quests); you just keep less
					local kept = math.max(0, s.paid - given)
					RegisterState.notify(plr, "+" .. RegisterState.cfg.fmt(kept) .. " sale", "cash")
					RegisterState.notify(
						plr,
						"Too much change! You gave away " .. RegisterState.cfg.fmt(given - change) .. " extra",
						"warn"
					)
					Checkout.finish(true)
				else
					RegisterState.notify(
						nil,
						"☹ Customer was short-changed — they took their money back and left angry",
						"warn"
					)
					RegisterState.state:addRep(RegisterState.cfg.Rep.wrongChange)
					RegisterState.onSuspicion(RegisterState.cfg.Incident.wrongChange)
					Checkout.finish(false)
				end
			else
				if (tonumber(s.typed) or -1) == s.total then
					RegisterState.state:earn(s.total, "sales")
					RegisterState.notify(plr, "+" .. RegisterState.cfg.fmt(s.total) .. " sale", "cash")
					Checkout.finish(true)
				else
					RegisterState.notify(plr, "DECLINED — type exactly the total", "warn")
					s.typed = ""
					RegisterState.push()
				end
			end
		end
	end)
	RegisterState.push()
end

return Register
