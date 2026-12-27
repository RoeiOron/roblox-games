--!strict
-- The bought upgrade that runs the register for you.

local RegisterState = require(script.Parent.RegisterState)
local CashPiles = require(script.Parent.CashPiles)
local CashierArm = require(script.Parent.CashierArm)
local CardPayment = require(script.Parent.CardPayment)
local Checkout = require(script.Parent.Checkout)

local AutoCashier: any = {}

-- Hired cashier (Robux game pass, see Cashier service in Station): when it's on and nobody has touched the
-- sale for Config.AutoCashierWait seconds, it works the register itself, one step every Config.AutoCashierStep
-- seconds, always with the exact change. A player who steps in takes over (their clicks reset the wait).
AutoCashier.autoOn = function()
	return false
end
AutoCashier.autoAcc = 0
function AutoCashier.autoStep()
	local s = RegisterState.sale
	if not s or not AutoCashier.autoOn() then
		return
	end
	if os.clock() - s.touched < RegisterState.cfg.AutoCashierWait then
		return
	end
	if s.phase == "Scanning" then
		for _, it in s.items do
			if not it.scanned and it.part then
				Checkout.doScan(s, it)
				return
			end
		end
	elseif s.phase == "Handing" then
		if not s.held then
			return -- the customer is still raising their arm
		end
		CashierArm.armDown(s)
		if s.method == "Cash" then
			s.phase = "Paying"
			CashPiles.drawer(true)
		else
			CardPayment.cardToReader(s)
		end
		RegisterState.push()
	elseif s.phase == "Swipe" then
		if s.held then
			s.held:Destroy()
			s.held = nil
		end
		s.phase = "Paying"
		RegisterState.push()
	elseif s.phase == "Paying" then
		-- (a player who walked off mid-change: the cashier sorts it out with the exact change)
		RegisterState.state:earn(s.total, "sales")
		RegisterState.notify(nil, "🧑‍💼 Cashier: +" .. RegisterState.cfg.fmt(s.total) .. " sale", "cash")
		Checkout.finish(true)
	end
end

return AutoCashier
