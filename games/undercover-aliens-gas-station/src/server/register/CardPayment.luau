--!strict
-- Paying by card, and the money or card a customer holds out.

local TweenService = game:GetService("TweenService")
local Util = require(script.Parent.Parent.util.Util)

local RegisterState = require(script.Parent.RegisterState)
type Item = { product: string, price: number, part: BasePart?, scanned: boolean }
type Sale = RegisterState.Sale

local CashPiles = require(script.Parent.CashPiles)
local CashierArm = require(script.Parent.CashierArm)

local CardPayment = {}

local function cardPart(): Part
	local card = Util.part(
		{ Name = "Card", Size = Vector3.new(0.85, 0.04, 0.55), Color = Color3.fromRGB(40, 90, 200), CanCollide = false },
		nil
	)
	RegisterState.surfaceLabel(card, "💳", Color3.new(1, 1, 1))
	return card
end

-- card taken: it lies by the reader until someone swipes it
function CardPayment.cardToReader(s: Sale)
	local reader = (RegisterState.counter :: any).CashRegister.CardReader :: Model
	local spot = reader:FindFirstChild("CardSpot") :: BasePart
	local card = cardPart()
	card.CFrame = spot.CFrame
	card.Parent = RegisterState.counter
	s.held = card
	s.phase = "Swipe"
end

function CardPayment.swipe(plr: Player)
	local s = RegisterState.sale
	if
		not s
		or s.phase ~= "Swipe"
		or RegisterState.limited(plr)
		or not Util.near(plr, RegisterState.regPart.Position, RegisterState.REACH)
	then
		return
	end
	local reader = (RegisterState.counter :: any).CashRegister.CardReader :: Model
	local slot = reader:FindFirstChild("SwipeSlot") :: BasePart
	local card = s.held
	s.phase = "Paying"
	s.touched = os.clock()
	s.operator = plr -- the register app opens for whoever swiped
	if card then
		-- through the slot, then gone back to the customer
		card.CFrame = slot.CFrame * CFrame.new(0, 0.3, -0.5) * CFrame.Angles(0, 0, math.rad(90))
		local tw = TweenService:Create(
			card,
			TweenInfo.new(0.35, Enum.EasingStyle.Linear),
			{ CFrame = slot.CFrame * CFrame.new(0, 0.3, 0.5) * CFrame.Angles(0, 0, math.rad(90)) }
		)
		tw.Completed:Connect(function()
			card:Destroy()
		end)
		tw:Play()
		s.held = nil
	end
	local beep = slot:FindFirstChild("Beep") :: Sound?
	if beep then
		beep:Play()
	end
	RegisterState.push()
end

function CardPayment.holdOut(s: Sale)
	local model = s.customer and s.customer.model :: Model?
	if not model then
		return
	end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hand = model:FindFirstChild("LeftHand") :: BasePart?
	if root then
		-- face the counter (it runs along Z; the cashier side is +X)
		local p = root.Position
		root.CFrame = CFrame.lookAt(p, p + Vector3.new(1, 0, 0))
	end
	s.lower = CashierArm.raiseArm(model)
	if not hand then
		return
	end
	task.wait(0.2) -- let the arm swing up before welding
	local held: Part
	if s.method == "Cash" then
		held = Util.part(
			{
				Name = "HeldCash",
				Size = Vector3.new(1.25, 0.05, 0.65),
				Color = Color3.fromRGB(150, 196, 120),
				CanCollide = false,
			},
			nil
		)
		RegisterState.surfaceLabel(held, (RegisterState.cfg.fmt(s.paid):gsub("%.00$", "")), Color3.fromRGB(30, 70, 30))
	else
		held = cardPart()
	end
	held.Anchored = false
	held.Massless = true
	-- held up like showing it to you: standing almost upright past the fingers, its printed face (Top) turned to
	-- the cashier's side (+X) and tipped back a little, so it reads at a glance instead of lying flat
	local pos = hand.Position + Vector3.new(0.35, 0.55, 0)
	local face = Vector3.new(1, 0.35, 0).Unit -- the printed side looks at the cashier, a bit upward
	held.CFrame = CFrame.fromMatrix(pos, Vector3.new(0, 0, -1), face)
	-- and a floating tag so nobody misses it
	local tag = Util.billboard(held, "Offer", UDim2.fromScale(3.2, 1), Vector3.new(0, 1.1, 0), 40)
	tag.Text = if s.method == "Cash"
		then "💵 " .. (RegisterState.cfg.fmt(s.paid):gsub("%.00$", "")) .. " — take it"
		else "💳 Card — take it"
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = hand, held
	w.Parent = held
	local cd = Instance.new("ClickDetector")
	cd.MaxActivationDistance = RegisterState.REACH
	cd.Parent = held
	held.Parent = model
	s.held = held
	cd.MouseClick:Connect(function(plr)
		if
			RegisterState.sale ~= s
			or s.phase ~= "Handing"
			or not Util.near(plr, RegisterState.regPart.Position, RegisterState.REACH)
		then
			return
		end
		CashierArm.armDown(s) -- destroys the held bill / card and lowers the arm
		s.touched = os.clock()
		if s.method == "Cash" then
			s.phase = "Paying"
			s.operator = plr -- the register app opens for whoever took the cash
			CashPiles.drawer(true)
		else
			CardPayment.cardToReader(s)
		end
		RegisterState.push()
	end)
end

return CardPayment
