--!strict
-- The weapon window.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local SkyTree = ReplicatedStorage:WaitForChild("SkyTree")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit)
local remotes = SkyTree:WaitForChild("Remotes")
local weaponsRemote = remotes:WaitForChild("Weapons", 60) :: RemoteEvent
local player = Players.LocalPlayer

local WeaponView = require(script.Parent.WeaponView)

local WeaponShop = {}

-- the booth window
local win = Instance.new("Frame")
win.Name = "WeaponsWindow"
win.AnchorPoint = Vector2.new(0.5, 0.5)
win.Position = UDim2.fromScale(0.5, 0.52)
win.Size = UDim2.fromOffset(640, 430)
win.BackgroundColor3 = WeaponView.rgb(40, 32, 60)
win.Visible = false
win.Parent = WeaponView.gui
UIKit.corner(win, 18)
UIKit.stroke(win, WeaponView.INK, 4)
UIKit.gradient(win, WeaponView.rgb(255, 255, 255), WeaponView.rgb(185, 185, 200))
WeaponView.fitScale(win, 640, 430)
UIKit.label(
	win,
	"🗡️ WEAPONS",
	UDim2.new(1, -120, 0, 46),
	UDim2.fromOffset(20, 8),
	38,
	3,
	WeaponView.rgb(255, 220, 80),
	3
).TextXAlignment =
	Enum.TextXAlignment.Left
local close =
	UIKit.button(win, WeaponView.rgb(230, 70, 70), UDim2.fromOffset(46, 46), UDim2.new(1, -58, 0, 10), 3, "X", 30)
close.Activated:Connect(function()
	win.Visible = false
end)
WeaponShop.UNIFIED = WeaponView.RC.UnifiedBar == true
local hint = UIKit.label(
	win,
	WeaponShop.UNIFIED and "Your weapons go in your hotbar. Every one knocks dummies, bugs and players!"
		or "Your weapon goes in slot 4. Every one knocks dummies, bugs and players!",
	UDim2.new(1, -40, 0, 22),
	UDim2.new(0, 20, 1, -30),
	17,
	3,
	WeaponView.rgb(230, 230, 240),
	2
)
local _ = hint

local grid = Instance.new("Frame")
grid.BackgroundTransparency = 1
grid.Position = UDim2.fromOffset(16, 62)
grid.Size = UDim2.new(1, -32, 1, -100)
grid.Parent = win
local layout = Instance.new("UIGridLayout")
layout.CellSize = UDim2.new(1 / 3, -10, 0.5, -10)
layout.CellPadding = UDim2.fromOffset(12, 12)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = grid

local cards = {}
local function owned(key: string): boolean
	for k in string.gmatch(player:GetAttribute("WeaponsOwned") or "Bat", "[^,]+") do
		if k == key then
			return true
		end
	end
	return key == "Bat"
end
local function priceText(w): string
	if w.Free then
		return "FREE"
	elseif w.Pass then
		local p = Config.GamePasses[w.Pass]
		if p and p.Id == 0 and not RunService:IsStudio() then
			return "SOON"
		end
		return "R$ " .. tostring(p and p.RobuxPrice or "?")
	end
	return "💰 " .. (Config.Abbrev and Config.Abbrev(w.Coins or 0) or tostring(w.Coins))
end
local function heldTool(): string?
	local char = player.Character
	local t = char and char:FindFirstChildOfClass("Tool")
	return t and t.Name or nil
end
function WeaponShop.refreshCards()
	local sel = player:GetAttribute("Weapon") or "Bat"
	local held = heldTool()
	for key, c in cards do
		local w = WeaponView.W[key]
		if WeaponShop.UNIFIED and owned(key) then
			-- everything you own is in your bar: the button just puts it in your hand
			c.btn.BackgroundColor3 = held == key and WeaponView.rgb(255, 210, 60) or WeaponView.rgb(70, 200, 90)
			c.btnText.Text = held == key and "✔ IN HAND" or "✋ HOLD IT"
		elseif sel == key then
			c.btn.BackgroundColor3 = WeaponView.rgb(255, 210, 60)
			c.btnText.Text = "✔ IN SLOT 4"
		elseif owned(key) then
			c.btn.BackgroundColor3 = WeaponView.rgb(70, 200, 90)
			c.btnText.Text = "EQUIP"
		else
			c.btn.BackgroundColor3 = w.Pass and WeaponView.rgb(80, 170, 255) or WeaponView.rgb(255, 170, 60)
			c.btnText.Text = priceText(w)
		end
	end
end
for i, key in WeaponView.W.Order do
	local w = WeaponView.W[key]
	local card = Instance.new("Frame")
	card.LayoutOrder = i
	card.BackgroundColor3 = WeaponView.rgb(70, 60, 100)
	card.Parent = grid
	UIKit.corner(card, 14)
	UIKit.stroke(card, WeaponView.INK, 3)
	UIKit.label(card, w.Icon, UDim2.new(1, 0, 0, 52), UDim2.fromOffset(0, 4), 46, 3, nil, 0)
	UIKit.label(
		card,
		w.Display,
		UDim2.new(1, -10, 0, 26),
		UDim2.fromOffset(5, 54),
		22,
		3,
		WeaponView.rgb(255, 255, 255),
		2
	)
	local info = UIKit.label(
		card,
		w.Info or "",
		UDim2.new(1, -14, 0, 34),
		UDim2.fromOffset(7, 80),
		14,
		3,
		WeaponView.rgb(215, 215, 235),
		1.5
	)
	info.TextWrapped = true
	local btn, btnText =
		UIKit.button(card, WeaponView.rgb(70, 200, 90), UDim2.new(1, -20, 0, 34), UDim2.new(0, 10, 1, -42), 3, "", 20)
	cards[key] = { btn = btn, btnText = btnText }
	btn.Activated:Connect(function()
		if owned(key) and WeaponShop.UNIFIED then
			-- the bar holds the Bat + ONE weapon: this one is it now
			if key ~= "Bat" then
				weaponsRemote:FireServer("Equip", key)
				player:SetAttribute("Weapon", key)
			end
			local _, hum = WeaponView.charParts()
			local bp = player:FindFirstChildOfClass("Backpack")
			local t = bp and bp:FindFirstChild(key)
			if hum and hum.Health > 0 and t and t:IsA("Tool") then
				hum:EquipTool(t)
			end
			task.delay(0.1, WeaponShop.refreshCards)
		elseif owned(key) then
			weaponsRemote:FireServer("Equip", key)
		else
			weaponsRemote:FireServer("Buy", key)
		end
	end)
end
for _, a in { "Weapon", "WeaponsOwned" } do
	player:GetAttributeChangedSignal(a):Connect(WeaponShop.refreshCards)
end
WeaponShop.refreshCards()

local function openBooth()
	WeaponShop.refreshCards()
	win.Visible = true
	local sc = win:FindFirstChildOfClass("UIScale")
	if sc then
		local target = sc.Scale
		sc.Scale = target * 0.6
		TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = target }):Play()
	end
end

-- the booth prompt (any prompt named OpenWeapons: the booth streams in late) + close when you walk away
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt)
	if prompt.Name == "OpenWeapons" then
		openBooth()
	end
end)
task.spawn(function()
	while true do
		task.wait(0.5)
		if win.Visible then
			WeaponShop.refreshCards() -- ("✔ IN HAND" follows the tool you hold)
			-- the nearest one counts
			local _, _, root = WeaponView.charParts()
			local best = math.huge
			for _, b in workspace:GetChildren() do
				local c = b.Name:sub(1, 12) == "WeaponsBooth" and b:FindFirstChild("Counter") :: BasePart?
				if c and root then
					best = math.min(best, (root.Position - c.Position).Magnitude)
				end
			end
			if root and best > 30 then
				win.Visible = false
			end
		end
	end
end)

return WeaponShop
