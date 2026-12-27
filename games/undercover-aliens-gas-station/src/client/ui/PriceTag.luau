--!strict
-- PriceTag: set a product's price. Click a yellow price tag on a shelf (server: Store) or use a shelf's
-- "Set prices" prompt (R) and this panel opens: market price, your price, quick buttons (market, +10%,
-- +20%, +30%, -10%) or type one in, and how humans will take it (bargain / fine / pricey / too
-- expensive). The price is per product.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.settings) :: any
local Mode = require(ReplicatedStorage.Shared.logic.Mode)
local UI = require(script.Parent.UI)
if Mode.get() ~= "Game" then
	return nil
end

local player = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local PriceRemote = Remotes:WaitForChild("Price") :: RemoteEvent
local StateRemote = Remotes:WaitForChild("State") :: RemoteEvent

local snap: { [string]: any } = { prices = {}, upgrades = {} }
StateRemote.OnClientEvent:Connect(function(s)
	snap = s
end)

local gui = UI.make(
	"ScreenGui",
	{ Name = "PriceUI", ResetOnSpawn = false, DisplayOrder = 6, IgnoreGuiInset = true },
	player:WaitForChild("PlayerGui")
)
local root = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
UI.make("UIAspectRatioConstraint", { AspectRatio = 16 / 9 }, root)
local panel = UI.make(
	"Frame",
	{
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.34, 0.52),
		BackgroundColor3 = UI.PANEL,
		Visible = false,
	},
	root
)
UI.corner(panel, 0.05)
UI.make("UIStroke", { Thickness = 3, Color = UI.YELLOW }, panel)

local function txt(props: { [string]: any }): TextLabel
	local l = UI.make(
		"TextLabel",
		{ BackgroundTransparency = 1, FontFace = UI.FACE, TextColor3 = UI.WHITE, TextScaled = true },
		panel
	)
	for k, v in props do
		(l :: any)[k] = v
	end
	return l
end
-- shift lock: a Modal button frees the mouse while the panel is open (no need to leave shift lock to click prices)
local modalBtn = UI.make(
	"TextButton",
	{ Size = UDim2.fromScale(0, 0), BackgroundTransparency = 1, Text = "", Modal = false, Selectable = false },
	panel
)
panel:GetPropertyChangedSignal("Visible"):Connect(function()
	modalBtn.Modal = panel.Visible
end)
local title = txt({ Position = UDim2.fromScale(0.05, 0.04), Size = UDim2.fromScale(0.9, 0.11), Text = "" })
local market = txt({
	Position = UDim2.fromScale(0.05, 0.16),
	Size = UDim2.fromScale(0.9, 0.07),
	TextColor3 = Color3.fromRGB(200, 200, 205),
	Text = "",
})
local box = UI.make(
	"TextBox",
	{
		Position = UDim2.fromScale(0.2, 0.26),
		Size = UDim2.fromScale(0.6, 0.13),
		BackgroundColor3 = UI.YELLOW,
		TextColor3 = UI.INK,
		FontFace = UI.FACE,
		TextScaled = true,
		ClearTextOnFocus = false,
		Text = "",
	},
	panel
)
UI.corner(box, 0.15)
local verdict = txt({ Position = UDim2.fromScale(0.05, 0.41), Size = UDim2.fromScale(0.9, 0.08), Text = "" })

local current: string? = nil
local function cents(): number?
	local n = tonumber((box.Text:gsub("[^%d%.]", "")))
	if not n then
		return nil
	end
	return math.floor(n * 100 + 0.5)
end
local function judge()
	local id = current
	local c = cents()
	if not id or not c then
		verdict.Text = ""
		return
	end
	local p = Config.Products[id]
	local r = c / p.price
	local hypno = (snap.upgrades and snap.upgrades.Hypno or 0) :: number
	local tol = Config.PriceTolerance + Config.HypnoPriceBonus * hypno
	if r <= 0.95 then
		verdict.Text, verdict.TextColor3 = "😃 Bargain — humans love it", UI.GREEN
	elseif r <= tol then
		verdict.Text, verdict.TextColor3 = "🙂 Fair — they'll buy it", UI.GREEN
	elseif r <= tol + Config.PriceExpensiveBand then
		verdict.Text, verdict.TextColor3 = "💸 Pricey — only some will buy", UI.ORANGE
	else
		verdict.Text, verdict.TextColor3 = "😤 Too expensive — nobody buys", UI.RED
	end
end
box:GetPropertyChangedSignal("Text"):Connect(judge)

local function setBox(c: number)
	box.Text = string.format("%.2f", c / 100)
end
local function button(text: string, x: number, y: number, w: number, color: Color3, fn: () -> ())
	local b = UI.make(
		"TextButton",
		{
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromScale(w, 0.1),
			BackgroundColor3 = color,
			TextColor3 = UI.WHITE,
			FontFace = UI.FACE,
			TextScaled = true,
			Text = text,
		},
		panel
	)
	UI.corner(b, 0.2)
	b.Activated:Connect(fn)
end
local function mult(m: number)
	return function()
		if current then
			setBox(Config.Products[current].price * m)
		end
	end
end
button("Market", 0.05, 0.52, 0.28, UI.BLUE, mult(1))
button("+10%", 0.36, 0.52, 0.28, UI.BLUE, mult(1.1))
button("+20%", 0.67, 0.52, 0.28, UI.BLUE, mult(1.2))
button("-10%", 0.05, 0.65, 0.28, UI.BLUE, mult(0.9))
button("+30%", 0.36, 0.65, 0.28, UI.BLUE, mult(1.3))
button("+50%", 0.67, 0.65, 0.28, UI.BLUE, mult(1.5))
button("Set price", 0.05, 0.82, 0.55, Color3.fromRGB(60, 150, 70), function()
	local c = cents()
	if current and c and c > 0 then
		PriceRemote:FireServer({ op = "set", product = current, cents = c })
	end
	panel.Visible = false
end)
button("Close", 0.65, 0.82, 0.3, Color3.fromRGB(110, 60, 60), function()
	panel.Visible = false
end)

-- several products (opened from a shelf's "Set prices"): arrows switch between them
local list: { string } = {}
local idx = 1
local function show(id: string)
	local p = Config.Products[id]
	if not p then
		return
	end
	current = id
	title.Text = "🏷 " .. p.name .. (if #list > 1 then string.format("  (%d/%d)", idx, #list) else "")
	market.Text = "Market price " .. Config.fmt(p.price)
	setBox((snap.prices and snap.prices[id]) or p.price)
	judge()
end
local function arrow(text: string, x: number, step: number): TextButton
	local b = UI.make(
		"TextButton",
		{
			Position = UDim2.fromScale(x, 0.26),
			Size = UDim2.fromScale(0.12, 0.13),
			BackgroundColor3 = UI.BLUE,
			TextColor3 = UI.WHITE,
			FontFace = UI.FACE,
			TextScaled = true,
			Text = text,
			Visible = false,
		},
		panel
	)
	UI.corner(b, 0.2)
	b.Activated:Connect(function()
		if #list > 1 then
			-- save what's typed for this one first, so switching doesn't lose it
			local c = cents()
			if
				current
				and c
				and c > 0
				and c ~= ((snap.prices and snap.prices[current]) or Config.Products[current].price)
			then
				PriceRemote:FireServer({ op = "set", product = current, cents = c })
				snap.prices = snap.prices or {}
				snap.prices[current] = c
			end
			idx = (idx - 1 + step) % #list + 1
			show(list[idx])
		end
	end)
	return b
end
local prevB = arrow("◀", 0.04, -1)
local nextB = arrow("▶", 0.84, 1)

PriceRemote.OnClientEvent:Connect(function(msg)
	if type(msg) ~= "table" or msg.op ~= "open" or not Config.Products[msg.product] then
		return
	end
	list = {}
	if type(msg.products) == "table" then
		for _, id in msg.products do
			if type(id) == "string" and Config.Products[id] then
				table.insert(list, id)
			end
		end
	end
	if #list == 0 then
		list = { msg.product }
	end
	idx = table.find(list, msg.product) or 1
	prevB.Visible = #list > 1
	nextB.Visible = #list > 1
	show(list[idx])
	panel.Visible = true
end)

return nil
