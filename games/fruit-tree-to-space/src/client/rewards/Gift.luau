--!strict
--[[
	Gift — GIFTS to other players in this server. Two ways in, one window
	  1) WHO gets it: the button on a pet card (My Pets, PetsAndEggs) or a drink card (Items,
	     Menu) fires PlayerScripts.GiftPick:Fire(kind, key) (kind "Pet" | "Item") -> a list of
	     everyone else in the server (face + name).
	  2) WHAT to give: stand next to another player -> a "Gift" prompt on them (key G / tap) ->
	     a list of your pets (not Robux pets) and drinks.
	Every Give button needs two taps (Give -> ✔ Sure?), one copy per gift.
	Server: GiftService (remote "Gift") checks everything and tells both players.
]]

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local SkyTree = ReplicatedStorage:WaitForChild("SkyTree")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit)
local remotes = SkyTree:WaitForChild("Remotes")
local giftRemote = remotes:WaitForChild("Gift", 60)

local pick = ClientEvents.get("GiftPick")

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local Z = UIKit.Z
local camera = workspace.CurrentCamera
local PROMPT_RANGE = 10 -- studs: how close you stand to someone for the Gift prompt

local gui = Instance.new("ScreenGui")
gui.Name = "SkyTreeGift"
gui.ResetOnSpawn = false
gui.DisplayOrder = 35 -- over My Pets (12) / Items (20), under the info card (40)
gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local dim = Instance.new("TextButton") -- dark screen behind the window; tap = close
dim.Name = "Dim"
dim.Text = ""
dim.AutoButtonColor = false
dim.BackgroundColor3 = Color3.new(0, 0, 0)
dim.BackgroundTransparency = 0.45
dim.BorderSizePixel = 0
dim.Size = UDim2.fromScale(1, 1)
dim.ZIndex = 1
dim.Visible = false
dim.Parent = gui

local win = UIKit.window(
	gui,
	{
		name = "GiftPicker",
		title = "🎁 Give a Gift",
		theme = "banner",
		w = 560,
		h = 470,
		headerColor = rgb(90, 210, 120),
	}
)
local frame, panel = win.frame, win.panel
local PW = win.panelSize.X
frame:GetPropertyChangedSignal("Visible"):Connect(function()
	dim.Visible = frame.Visible
end)
dim.Activated:Connect(function()
	frame.Visible = false
end)

local what = UIKit.label(
	panel,
	"",
	UDim2.fromOffset(PW - 24, 40),
	UDim2.fromOffset(12, 10),
	30,
	Z.CardText,
	rgb(255, 240, 150),
	3
)
local list = Instance.new("ScrollingFrame")
list.Name = "List"
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Position = UDim2.fromOffset(10, 58)
list.Size = UDim2.new(1, -20, 1, -68)
list.ScrollBarThickness = 8
list.ScrollBarImageColor3 = rgb(255, 230, 120)
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.ZIndex = Z.Page
list.Parent = panel
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 8)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list
local pad = Instance.new("UIPadding")
pad.PaddingTop = UDim.new(0, 4)
pad.PaddingLeft = UDim.new(0, 4)
pad.PaddingRight = UDim.new(0, 12)
pad.Parent = list
local empty = UIKit.label(panel, "", UDim2.fromOffset(PW - 40, 90), UDim2.fromOffset(20, 140), 26, Z.CardText, nil, 3)
empty.TextWrapped = true

-- what the window shows: { mode = "players", kind, key } (who gets it) or { mode = "items", target } (what to give)
local current = nil

local function itemName(kind: string, key: string): (string, string)
	if kind == "Pet" then
		local h = Config.Helpers[key]
		return h and h.Icon or "🐾", h and h.Name or key
	end
	local it = Config.Items[key]
	return it and it.Icon or "🥤", it and it.Name or key
end

local function counts(s: string?): { [string]: number }
	local t = {}
	for k, n in string.gmatch(s or "", "([%w_]+):(%d+)") do
		t[k] = tonumber(n)
	end
	return t
end

-- your giftable things: pets (not Robux pets) strongest rarity first, then drinks
local function giftables(): { { kind: string, key: string, n: number } }
	local out = {}
	local pets = {}
	for k, n in counts(player:GetAttribute("Helpers")) do
		local h = Config.Helpers[k]
		if h and h.Source ~= "Robux" and n > 0 then
			table.insert(pets, { kind = "Pet", key = k, n = n })
		end
	end
	local function order(k: string): number
		local h = Config.Helpers[k]
		local r = h and Config.Rarities[h.Rarity]
		return (r and r.Order or 0) * 2 + (h and h.Golden and 1 or 0)
	end
	table.sort(pets, function(a, b)
		local oa, ob = order(a.key), order(b.key)
		if oa ~= ob then
			return oa > ob
		end
		return a.key < b.key
	end)
	for _, p in pets do
		table.insert(out, p)
	end
	local bag = counts(player:GetAttribute("Items"))
	for _, k in Config.ItemOrder do
		if (bag[k] or 0) > 0 then
			table.insert(out, { kind = "Item", key = k, n = bag[k] })
		end
	end
	return out
end

-- one row: [picture] name / sub ......... [Give] (two taps)
local function row(order: number, color: Color3, pictureFn: (Frame) -> (), title: string, sub: string, onGive: () -> ())
	local r = UIKit.frame(list, color, UDim2.new(1, 0, 0, 72), nil, Z.Card)
	r.LayoutOrder = order
	UIKit.corner(r, 14)
	UIKit.skinCard(r, color)
	local pic = UIKit.frame(r, rgb(230, 240, 255), UDim2.fromOffset(56, 56), UDim2.fromOffset(8, 8), Z.CardFront)
	UIKit.corner(pic, 28)
	UIKit.stroke(pic, UIKit.INK, 2.5)
	pictureFn(pic)
	local n = UIKit.label(r, title, UDim2.new(1, -250, 0, 34), UDim2.fromOffset(74, 6), 28, Z.CardText, nil, 3)
	n.TextXAlignment = Enum.TextXAlignment.Left
	local u =
		UIKit.label(r, sub, UDim2.new(1, -250, 0, 22), UDim2.fromOffset(74, 42), 18, Z.CardText, rgb(255, 250, 220), 2)
	u.TextXAlignment = Enum.TextXAlignment.Left
	local b, t =
		UIKit.button(r, UIKit.GREEN, UDim2.fromOffset(150, 52), UDim2.new(1, -160, 0, 10), Z.CardFront, "🎁 Give", 26)
	b.Name = "Give"
	local armed = false
	b.Activated:Connect(function()
		if not giftRemote then
			return
		end
		if not armed then -- first tap: ask once more
			armed = true
			t.Text = "✔ Sure?"
			b.BackgroundColor3 = rgb(255, 160, 40)
			task.delay(3, function()
				if armed and b.Parent then
					armed = false
					t.Text = "🎁 Give"
					b.BackgroundColor3 = UIKit.GREEN
				end
			end)
			return
		end
		armed = false
		onGive()
	end)
	return r
end

local rebuild -- (defined below)

local function rebuildPlayers()
	local icon, name = itemName(current.kind, current.key)
	what.Text = string.format("Give 1 %s %s to:", icon, name)
	local others = {}
	for _, p in Players:GetPlayers() do
		if p ~= player then
			table.insert(others, p)
		end
	end
	table.sort(others, function(a, b)
		return a.DisplayName:lower() < b.DisplayName:lower()
	end)
	empty.Text = "Nobody else is in this server yet.\nInvite a friend to give them gifts!"
	empty.Visible = #others == 0
	for i, p in others do
		row(
			i,
			rgb(95, 175, 255),
			function(pic)
				local face = Instance.new("ImageLabel")
				face.BackgroundTransparency = 1
				face.Size = UDim2.fromScale(1, 1)
				face.Image = "rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=150&h=150"
				face.ZIndex = Z.CardText
				face.Parent = pic
				UIKit.corner(face, 28)
			end,
			p.DisplayName,
			"@" .. p.Name,
			function()
				giftRemote:FireServer(current.kind, p.UserId, current.key) -- the server checks everything
				frame.Visible = false
			end
		)
	end
end

local function rebuildItems()
	local target: Player = current.target
	what.Text = "🎁 Give " .. target.DisplayName .. " a gift:"
	local things = giftables()
	empty.Text = "Nothing to give yet!\nPets (not Robux pets) and drinks can be gifted."
	empty.Visible = #things == 0
	for i, g in things do
		local icon, name = itemName(g.kind, g.key)
		local color = rgb(95, 175, 255)
		local sub = "Drink · you have " .. g.n
		if g.kind == "Pet" then
			local h = Config.Helpers[g.key]
			local r = h and Config.Rarities[h.Rarity]
			color = r and r.Color or color
			sub = (h and h.Rarity or "Pet") .. " pet · you have " .. g.n
		end
		row(
			i,
			color,
			function(pic)
				local l =
					UIKit.label(pic, icon, UDim2.new(1, -8, 1, -8), UDim2.fromOffset(4, 4), 40, Z.CardText, nil, 0)
				l.TextScaled = true
			end,
			name,
			sub,
			function()
				giftRemote:FireServer(g.kind, target.UserId, g.key) -- the server checks everything
				task.delay(0.6, function() -- new counts (the window stays open to give more)
					if frame.Visible and current and current.mode == "items" then
						rebuild()
					end
				end)
			end
		)
	end
end

rebuild = function()
	for _, c in list:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	if not current then
		return
	end
	if current.mode == "players" then
		rebuildPlayers()
	else
		rebuildItems()
	end
end

-- 1) WHO gets it (from a pet / drink card)
pick.Event:Connect(function(kind: string, key: string)
	if (kind ~= "Pet" and kind ~= "Item") or typeof(key) ~= "string" then
		return
	end
	current = { mode = "players", kind = kind, key = key }
	rebuild()
	UIKit.popIn(win, camera)
end)
Players.PlayerAdded:Connect(function()
	if frame.Visible and current and current.mode == "players" then
		rebuild()
	end
end)
Players.PlayerRemoving:Connect(function(p)
	if not frame.Visible or not current then
		return
	end
	if current.mode == "items" and current.target == p then
		frame.Visible = false -- they left
	elseif current.mode == "players" then
		task.defer(rebuild)
	end
end)

-- 2) WHAT to give: a Gift prompt on every other player (only on this screen), close up
local prompts: { [Player]: ProximityPrompt } = {}
local function hasGiftables(): boolean
	return #giftables() > 0
end
local function refreshPrompts()
	local on = hasGiftables()
	for _, pr in prompts do
		pr.Enabled = on
	end
end

local function addPrompt(p: Player, char: Model)
	local root = char:WaitForChild("HumanoidRootPart", 10)
	if not root or p.Parent == nil then
		return
	end
	local old = root:FindFirstChild("GiftPrompt")
	if old then
		old:Destroy()
	end
	local pr = Instance.new("ProximityPrompt")
	pr.Name = "GiftPrompt"
	pr.ActionText = "🎁 Gift"
	pr.ObjectText = p.DisplayName
	pr.KeyboardKeyCode = Enum.KeyCode.G -- (E belongs to the stalls, trees and pads)
	pr.GamepadKeyCode = Enum.KeyCode.ButtonY
	pr.HoldDuration = 0
	pr.MaxActivationDistance = PROMPT_RANGE
	pr.RequiresLineOfSight = false
	pr.UIOffset = Vector2.new(0, 40)
	pr.Enabled = hasGiftables()
	pr.Parent = root
	prompts[p] = pr
	pr.Triggered:Connect(function()
		if p.Parent == nil then
			return
		end
		current = { mode = "items", target = p }
		rebuild()
		UIKit.popIn(win, camera)
	end)
end

local function track(p: Player)
	if p == player then
		return
	end
	p.CharacterAdded:Connect(function(char)
		addPrompt(p, char)
	end)
	if p.Character then
		task.spawn(addPrompt, p, p.Character)
	end
end
for _, p in Players:GetPlayers() do
	track(p)
end
Players.PlayerAdded:Connect(track)
Players.PlayerRemoving:Connect(function(p)
	local pr = prompts[p]
	if pr then
		pr:Destroy()
	end
	prompts[p] = nil
end)
for _, a in { "Helpers", "Items" } do
	player:GetAttributeChangedSignal(a):Connect(function()
		refreshPrompts()
		if frame.Visible and current and current.mode == "items" then
			rebuild()
		end
	end)
end

-- STUDIO TEST HOOK (solo tests have nobody to stand next to): player attribute "GiftTestOpen" = true
-- opens the "what to give" list as if you had used the Gift prompt (target = yourself; the
-- server refuses gifts to yourself)
if game:GetService("RunService"):IsStudio() then
	player:GetAttributeChangedSignal("GiftTestOpen"):Connect(function()
		if not player:GetAttribute("GiftTestOpen") then
			return
		end
		player:SetAttribute("GiftTestOpen", nil)
		current = { mode = "items", target = player }
		rebuild()
		UIKit.popIn(win, camera)
	end)
end

return nil
