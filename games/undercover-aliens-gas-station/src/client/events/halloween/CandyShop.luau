--!strict
-- CandyShop: the Halloween shop. A "SHOP" button under the candy counter opens a panel with the Prank Taser skins (bought
-- with candy) and the limited Freeze Ray (400 R$). Server side: server/events/halloween/CandyShop.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local C = require(ReplicatedStorage.Shared.halloween.HalloweenConfig) :: any
if not C.on() then
	return nil
end
local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Halloween"):WaitForChild("CandyShop") :: RemoteEvent

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- (names / costs mirror Server.TaserModel.SKINS)
local SKINS = {
	{ id = "classic", name = "Classic", cost = 0, color = rgb(255, 205, 40), glow = rgb(110, 220, 255) },
	{ id = "candycorn", name = "Candy Corn", cost = 25, color = rgb(255, 140, 30), glow = rgb(255, 230, 90) },
	{ id = "pumpkin", name = "Pumpkin", cost = 40, color = rgb(240, 110, 20), glow = rgb(255, 160, 50) },
	{ id = "ghost", name = "Ghost", cost = 60, color = rgb(240, 242, 250), glow = rgb(170, 255, 210) },
	{ id = "vampire", name = "Vampire", cost = 90, color = rgb(30, 24, 34), glow = rgb(255, 50, 70) },
	{ id = "gold", name = "Golden", cost = 150, color = rgb(235, 190, 60), glow = rgb(255, 235, 120) },
}

local gui = Instance.new("ScreenGui")
gui.Name = "HalloweenShop"
gui.ResetOnSpawn = false
gui.DisplayOrder = 12
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local function corner(o: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end

local open = Instance.new("TextButton")
open.Name = "OpenShop"
open.AnchorPoint = Vector2.new(0, 0)
open.Position = UDim2.new(0, 8, 0.64, 44)
open.Size = UDim2.fromOffset(104, 36)
open.BackgroundColor3 = rgb(60, 30, 90)
open.TextColor3 = rgb(255, 170, 60)
open.Font = Enum.Font.GothamBlack
open.TextSize = 20
open.Text = "🛍 SHOP"
open.Parent = gui
corner(open, 18)
local os_ = Instance.new("UIStroke")
os_.Color = rgb(255, 120, 20)
os_.Thickness = 2
os_.Parent = open

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(560, 520)
panel.BackgroundColor3 = rgb(26, 18, 38)
panel.Visible = false
panel.Parent = gui
corner(panel, 16)
local ps = Instance.new("UIStroke")
ps.Color = rgb(255, 130, 30)
ps.Thickness = 3
ps.Parent = panel
-- shift lock: a Modal button frees the mouse while the shop is open
local modal = Instance.new("TextButton")
modal.Size = UDim2.fromOffset(0, 0)
modal.BackgroundTransparency = 1
modal.Text = ""
modal.Selectable = false
modal.Parent = panel

local function label(
	text: string,
	pos: UDim2,
	size: UDim2,
	ts: number,
	color: Color3,
	parent: Instance,
	align: Enum.TextXAlignment?
): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position, l.Size = pos, size
	l.Text = text
	l.TextSize = ts
	l.TextColor3 = color
	l.Font = Enum.Font.GothamBold
	l.TextWrapped = true
	l.TextXAlignment = align or Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end

label("🎃 HALLOWEEN SHOP", UDim2.fromOffset(18, 10), UDim2.fromOffset(360, 36), 28, rgb(255, 170, 60), panel)
local candyLbl = label(
	"",
	UDim2.fromOffset(380, 14),
	UDim2.fromOffset(160, 30),
	22,
	rgb(255, 200, 90),
	panel,
	Enum.TextXAlignment.Right
)
local close = Instance.new("TextButton")
close.Position = UDim2.new(1, -44, 0, -14)
close.Size = UDim2.fromOffset(36, 36)
close.BackgroundColor3 = rgb(150, 50, 50)
close.TextColor3 = Color3.new(1, 1, 1)
close.Font = Enum.Font.GothamBlack
close.TextSize = 20
close.Text = "X"
close.Parent = panel
corner(close, 18)

label(
	"⚡ PRANK TASER SKINS (candy)",
	UDim2.fromOffset(18, 54),
	UDim2.fromOffset(500, 26),
	20,
	rgb(160, 220, 255),
	panel
)
local rows: { [string]: { btn: TextButton, def: any } } = {}
for i, s in SKINS do
	local col, row = (i - 1) % 3, (i - 1) // 3
	local card = Instance.new("Frame")
	card.Position = UDim2.fromOffset(18 + col * 174, 86 + row * 118)
	card.Size = UDim2.fromOffset(166, 110)
	card.BackgroundColor3 = rgb(40, 28, 58)
	card.Parent = panel
	corner(card, 10)
	local sw = Instance.new("Frame")
	sw.Position = UDim2.fromOffset(12, 10)
	sw.Size = UDim2.fromOffset(60, 22)
	sw.BackgroundColor3 = s.color
	sw.Parent = card
	corner(sw, 6)
	local tip = Instance.new("Frame")
	tip.Position = UDim2.fromOffset(78, 14)
	tip.Size = UDim2.fromOffset(16, 14)
	tip.BackgroundColor3 = s.glow
	tip.Parent = card
	corner(tip, 7)
	label(s.name, UDim2.fromOffset(12, 38), UDim2.fromOffset(142, 24), 18, Color3.new(1, 1, 1), card)
	local b = Instance.new("TextButton")
	b.Position = UDim2.fromOffset(10, 68)
	b.Size = UDim2.fromOffset(146, 32)
	b.Font = Enum.Font.GothamBlack
	b.TextSize = 16
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Parent = card
	corner(b, 8)
	b.Activated:Connect(function()
		remote:FireServer({ op = "skin", id = s.id })
	end)
	rows[s.id] = { btn = b, def = s }
end

-- the Freeze Ray card
local fz = Instance.new("Frame")
fz.Position = UDim2.fromOffset(18, 330)
fz.Size = UDim2.fromOffset(524, 150)
fz.BackgroundColor3 = rgb(18, 40, 62)
fz.Parent = panel
corner(fz, 12)
local fs = Instance.new("UIStroke")
fs.Color = rgb(110, 235, 255)
fs.Thickness = 2
fs.Parent = fz
label(
	"❄ FREEZE RAY  ·  LIMITED EDITION",
	UDim2.fromOffset(14, 8),
	UDim2.fromOffset(496, 28),
	22,
	rgb(150, 240, 255),
	fz
)
label(
	"Freeze a friend in a block of ice for 5 seconds, then it shatters! Aim and click. 45 second cooldown. Yours forever once bought.",
	UDim2.fromOffset(14, 38),
	UDim2.fromOffset(496, 52),
	16,
	rgb(220, 240, 250),
	fz
)
local fzBtn = Instance.new("TextButton")
fzBtn.Position = UDim2.fromOffset(14, 100)
fzBtn.Size = UDim2.fromOffset(496, 40)
fzBtn.Font = Enum.Font.GothamBlack
fzBtn.TextSize = 20
fzBtn.TextColor3 = Color3.new(1, 1, 1)
fzBtn.Parent = fz
corner(fzBtn, 10)
fzBtn.Activated:Connect(function()
	if player:GetAttribute("OwnsFreezeRay") ~= true then
		remote:FireServer({ op = "freeze" })
	end
end)

local msg = label(
	"",
	UDim2.fromOffset(18, 486),
	UDim2.fromOffset(524, 28),
	16,
	rgb(255, 220, 150),
	panel,
	Enum.TextXAlignment.Center
)

local function refresh()
	candyLbl.Text = string.format("🍬 %d", (player:GetAttribute("Candy") :: number?) or 0)
	local owned = (player:GetAttribute("TaserSkins") :: string?) or ""
	local worn = (player:GetAttribute("TaserSkin") :: string?) or "classic"
	for id, r in rows do
		local has = id == "classic" or string.find("," .. owned .. ",", "," .. id .. ",", 1, true) ~= nil
		if worn == id then
			r.btn.Text, r.btn.BackgroundColor3 = "✔ EQUIPPED", rgb(50, 130, 70)
		elseif has then
			r.btn.Text, r.btn.BackgroundColor3 = "EQUIP", rgb(60, 110, 190)
		else
			r.btn.Text, r.btn.BackgroundColor3 = string.format("🍬 %d", r.def.cost), rgb(190, 100, 20)
		end
	end
	if player:GetAttribute("OwnsFreezeRay") == true then
		fzBtn.Text, fzBtn.BackgroundColor3 = "✔ OWNED (it's in your hotbar)", rgb(50, 130, 70)
	else
		fzBtn.Text, fzBtn.BackgroundColor3 = "BUY FOR 400 R$", rgb(40, 130, 200)
	end
end
for _, a in { "Candy", "TaserSkins", "TaserSkin", "OwnsFreezeRay" } do
	player:GetAttributeChangedSignal(a):Connect(refresh)
end
refresh()

remote.OnClientEvent:Connect(function(m: any)
	if type(m) == "table" and type(m.msg) == "string" then
		msg.Text = m.msg
	end
end)

local function toggle(on: boolean)
	panel.Visible = on
	modal.Modal = on
	msg.Text = ""
	if on then
		refresh()
	end
end
open.Activated:Connect(function()
	toggle(not panel.Visible)
end)
close.Activated:Connect(function()
	toggle(false)
end)

return nil
