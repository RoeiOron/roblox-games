--!strict
-- Scanning products and finishing a sale.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Util = require(script.Parent.Parent.util.Util)
local Cashier = require(ReplicatedStorage.Shared.logic.Cashier)

local RegisterState = require(script.Parent.RegisterState)
type Item = { product: string, price: number, part: BasePart?, scanned: boolean }
type Sale = RegisterState.Sale

local CashPiles = require(script.Parent.CashPiles)
local CashierArm = require(script.Parent.CashierArm)
local CardPayment = require(script.Parent.CardPayment)

local Checkout = {}

-- sale lifecycle
function Checkout.cleanup(s: Sale)
	for _, it in s.items do
		if it.part then
			it.part:Destroy()
		end
	end
	CashierArm.armDown(s)
	CashPiles.clearPiles()
	if s.method == "Cash" and s.phase == "Paying" then
		CashPiles.drawer(false)
	end
end

function Checkout.finish(happy: boolean)
	local s = RegisterState.sale
	RegisterState.sale = nil
	if s then
		-- suspicious products (Spy Plushies) raise the meter as they leave the store
		local sus = 0
		for _, it in s.items do
			sus += RegisterState.cfg.Products[it.product].suspicion or 0
		end
		if sus > 0 then
			RegisterState.onSuspicion(sus)
		end
		Checkout.cleanup(s)
		if RegisterState.onDone then
			RegisterState.onDone(s.customer, happy)
		end
	end
	RegisterState.push()
end

-- one product clicked: it drops into the blue basket and is scanned
function Checkout.doScan(s: Sale, it: Item)
	it.scanned = true
	local part = it.part :: BasePart
	local cd = part:FindFirstChildOfClass("ClickDetector")
	if cd then
		cd:Destroy()
	end
	local drop = (RegisterState.counter :: any).ScanBasket.BasketDrop :: BasePart
	local n = 0
	for _, x in s.items do
		if x.scanned then
			n += 1
		end
	end
	local target = drop.CFrame
		* CFrame.new(RegisterState.rng:NextNumber(-0.3, 0.3), (n - 1) * 0.3, RegisterState.rng:NextNumber(-0.5, 0.5))
		* CFrame.Angles(0, RegisterState.rng:NextNumber(0, math.pi), math.rad(RegisterState.rng:NextNumber(-20, 20)))
	local mid = CFrame.new(part.Position:Lerp(target.Position, 0.5) + Vector3.new(0, 1.2, 0)) * part.CFrame.Rotation
	local t1 = TweenService:Create(
		part,
		TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ CFrame = mid }
	)
	t1.Completed:Connect(function()
		if part.Parent then
			TweenService
				:Create(part, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = target })
				:Play()
		end
		local beep = drop:FindFirstChild("Beep") :: Sound?
		if beep then
			beep:Play()
		end
	end)
	t1:Play()
	local all = true
	for _, x in s.items do
		if not x.scanned then
			all = false
		end
	end
	if all then
		s.phase = "Handing"
		if s.method == "Cash" then
			s.paid = Cashier.tender(s.total, RegisterState.rng:NextNumber())
		end
		task.delay(0.5, function()
			if RegisterState.sale == s and s.phase == "Handing" then
				CardPayment.holdOut(s)
			end
		end)
	end
	RegisterState.push()
end

function Checkout.scan(plr: Player, it: Item)
	local s = RegisterState.sale
	if not s or s.phase ~= "Scanning" or it.scanned or not it.part then
		return
	end
	if not Util.near(plr, RegisterState.regPart.Position, RegisterState.REACH) then
		return
	end
	s.touched = os.clock()
	Checkout.doScan(s, it)
end

return Checkout
