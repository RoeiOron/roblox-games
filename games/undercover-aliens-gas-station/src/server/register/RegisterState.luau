--!strict
-- What the register files share: the current sale and the cash drawer.

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Util = require(script.Parent.Parent.util.Util)
local Cashier = require(ReplicatedStorage.Shared.logic.Cashier)

type Item = { product: string, price: number, part: BasePart?, scanned: boolean }
export type Sale = {
	customer: any,
	items: { Item },
	total: number,
	phase: "Scanning" | "Handing" | "Swipe" | "Paying",
	method: "Cash" | "Card",
	paid: number, -- cash handed over (cents)
	current: number, -- change taken out of the drawer so far
	typed: string, -- card keypad digits
	held: BasePart?, -- the bill / card in the customer's hand, then the card on the counter
	lower: (() -> ())?, -- puts the customer's raised arm back down
	operator: Player?, -- who has the register app open (took the cash / swiped the card / pressed "Use register")
	touched: number, -- os.clock() a player last did something with this sale (the hired cashier waits for a gap)
}

local RegisterState: any = {}

RegisterState.sale = nil :: Sale?
RegisterState.onDone = nil :: ((customer: any, happy: boolean) -> ())?
RegisterState.rng = Random.new()
RegisterState.limited = Util.limiter(0.08)

RegisterState.pileCount = {} :: { [number]: number }
RegisterState.usePrompt = nil :: ProximityPrompt?

RegisterState.REACH = 14 -- studs from the register to work it

-- the change taken out so far as { {denom, count} } largest first (for the register app)
local function picks(): { { number } }
	local out = {}
	local pc = RegisterState.pileCount
	for _, d in Cashier.Denominations do
		if (pc[d] or 0) > 0 then
			table.insert(out, { d, pc[d] })
		end
	end
	return out
end

function RegisterState.view(): { [string]: any }
	local s = RegisterState.sale
	if not s then
		return { phase = "Idle" }
	end
	local items = {}
	local scannedTotal = 0
	for i, it in s.items do
		items[i] = { name = RegisterState.cfg.Products[it.product].name, price = it.price, scanned = it.scanned }
		if it.scanned then
			scannedTotal += it.price
		end
	end
	return {
		phase = s.phase,
		method = s.method,
		items = items,
		total = s.total,
		scannedTotal = scannedTotal,
		paid = s.paid,
		change = s.paid - s.total,
		current = s.current,
		typed = s.typed,
		operator = if s.operator then s.operator.UserId else 0,
		picks = picks(),
	}
end

function RegisterState.push()
	if RegisterState.usePrompt then
		RegisterState.usePrompt.Enabled = RegisterState.sale ~= nil and (RegisterState.sale :: Sale).phase == "Paying"
	end
	RegisterState.remote:FireAllClients(RegisterState.view())
end

function RegisterState.surfaceLabel(p: BasePart, text: string, color: Color3)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Top
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 100
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.TextScaled = true
	l.Font = Enum.Font.GothamBlack
	l.TextColor3 = color
	l.Text = text
	l.Parent = g
	g.Parent = p
end

function RegisterState.tweenModel(m: Model, target: CFrame, t: number)
	local from = m:GetPivot()
	local v = Instance.new("NumberValue")
	v.Changed:Connect(function(a)
		m:PivotTo(from:Lerp(target, a))
	end)
	local tw = TweenService:Create(v, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Value = 1 })
	tw.Completed:Connect(function()
		v:Destroy()
	end)
	tw:Play()
end

return RegisterState
