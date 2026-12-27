--!strict
-- The two upgrade trees.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings) :: any
local UI = require(script.Parent.Parent.UI)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ComputerRemote = Remotes:WaitForChild("Computer") :: RemoteEvent

-- window chrome
type Win = { frame: Frame, body: Frame, pill: TextLabel, info: Frame }

-- info panel helper (right side of a window)
type Info = { title: TextLabel, desc: TextLabel, price: TextLabel, action: TextButton }
type Node = {
	id: string,
	lvl: number,
	soon: boolean,
	tile: Frame,
	glyph: TextLabel,
	price: TextLabel,
	dot: Frame,
	stroke: UIStroke,
	check: TextLabel,
}
type UpWin = { win: Win, info: Info, nodes: { Node }, selected: Node?, isAP: boolean, light: Color3 }

local Desktop = require(script.Parent.Desktop)
local StationNow = require(script.Parent.StationNow)
local Windows = require(script.Parent.Windows)

local UpgradeApps = {}

-- UPGRADE (store, cash) and ALIEN (Alien Points)
-- A node tree: sections with titles, one square node per upgrade level, the price under each node,
-- lines from each node to the one it needs. Owned nodes are filled in, locked ones greyed out, and a
-- green dot marks what you can afford right now. Tap a node for its details on the right. The tree
-- scrolls when it is taller than the window.
local ROMAN = { "I", "II", "III", "IV", "V" }
UpgradeApps.upWins = {} :: { [string]: UpWin }

-- section layouts (in canvas pixels): origin, column / row spacing, optional root node (+ its row),
-- optional row labels
local SECTIONS = {
	-- store upgrades
	Products = { title = "Products & Shelving", x = 30, y = 46, cw = 96, rh = 96, root = "🏪", rootRow = 3 },
	Expansion = {
		title = "Store Expansion",
		x = 700,
		y = 46,
		cw = 80,
		rh = 130,
		sub = { [1] = "Pump Expansion", [2] = "Storage Expansion" },
	},
	Services = { title = "Services", x = 700, y = 470, cw = 80, rh = 130, sub = { [1] = "Pump Payment Terminal" } },
	Decorations = { title = "Decorations", x = 30, y = 866, cw = 96, rh = 96 },
	-- alien skill tree
	Research = { title = "Research", x = 30, y = 46, cw = 100, rh = 100 },
	Influence = { title = "Influence", x = 470, y = 46, cw = 100, rh = 100 },
	Gadgets = { title = "Gadgets", x = 470, y = 410, cw = 100, rh = 100 },
	Automation = { title = "Automation", x = 470, y = 560, cw = 100, rh = 100 },
	Body = { title = "Body Mods", x = 30, y = 640, cw = 100, rh = 100 },
	Ship = { title = "Ship Repair", x = 30, y = 270, cw = 100, rh = 100 },
}
local SOON_GREY = Color3.fromRGB(122, 122, 118)
local NODE = 66

local function nodePos(sec: any, col: number, row: number): Vector2
	return Vector2.new(sec.x + col * sec.cw, sec.y + row * sec.rh)
end

local function line(parent: Instance, a: Vector2, b: Vector2, color: Color3)
	local mid, d = (a + b) / 2, b - a
	UI.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(mid.X, mid.Y),
		Size = UDim2.fromOffset(d.Magnitude, 5),
		Rotation = math.deg(math.atan2(d.Y, d.X)),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = 12,
	}, parent)
end

local function levelOf(id: string): number
	return (StationNow.snap.upgrades or {})[id] or 0
end
local function reqMet(u: any): boolean
	if not u.requires then
		return true
	end
	local r = Config.Upgrades[u.requires]
	return r ~= nil and levelOf(u.requires) >= #r.costs
end

function UpgradeApps.drawUp(uw: UpWin)
	local isAP = uw.isAP
	uw.win.pill.Text = if isAP then tostring(StationNow.snap.ap or 0) else Config.fmt(StationNow.snap.cash or 0)
	local have = if isAP then (StationNow.snap.ap or 0) else (StationNow.snap.cash or 0)
	for _, n in uw.nodes do
		local u = Config.Upgrades[n.id]
		local l = levelOf(n.id)
		local owned = l >= n.lvl
		local next = not n.soon
			and l == n.lvl - 1
			and reqMet(u)
			and not (n.id == "Shelf" and n.lvl >= 2 and levelOf("Expansion") == 0)
		local cost = u.costs[n.lvl]
		n.tile.BackgroundColor3 = if owned
			then uw.light
			elseif n.soon then SOON_GREY
			elseif next then Desktop.WHITE
			else Color3.fromRGB(150, 150, 146)
		n.glyph.TextTransparency = if owned or next then 0 else 0.55
		n.check.Visible = owned
		n.price.Text = if isAP then tostring(cost) else (Config.fmt(cost):gsub("%.00$", ""))
		n.price.TextTransparency = if owned then 0.4 else 0
		n.dot.Visible = next and have >= cost
		n.stroke.Color = if uw.selected == n then Color3.fromRGB(255, 220, 60) else Color3.fromRGB(40, 40, 40)
		n.stroke.Thickness = if uw.selected == n then 5 else 2
	end
	local n = uw.selected
	if n then
		local u = Config.Upgrades[n.id]
		local l = levelOf(n.id)
		uw.info.title.Text = u.name .. (if #u.costs > 1 then " " .. ROMAN[n.lvl] else "")
		local lines = { u.desc }
		local unlocks = if type(u.unlocks) == "table" then u.unlocks[n.lvl] else u.unlocks
		if unlocks then
			table.insert(lines, "\n<b>Unlocks</b>\n" .. unlocks)
		end
		if u.requires and not reqMet(u) then
			table.insert(
				lines,
				"\n<font color='#ffd0d0'><b>Needs:</b> " .. Config.Upgrades[u.requires].name .. "</font>"
			)
		end
		uw.info.desc.Text = table.concat(lines, "\n")
		local cost = u.costs[n.lvl]
		uw.info.price.Text = if isAP then cost .. " 👽" else Config.fmt(cost)
		if l >= n.lvl then
			uw.info.action.Text = "Owned"
			uw.info.action.TextTransparency = 0.5
		elseif n.soon then
			uw.info.action.Text = "Coming soon"
			uw.info.action.TextTransparency = 0.5
		else
			uw.info.action.Text = "Buy"
			uw.info.action.TextTransparency = if l == n.lvl - 1 and reqMet(u) and have >= cost then 0 else 0.5
		end
	else
		uw.info.title.Text = if isAP then "Alien Skill Tree" else "Store Upgrades"
		uw.info.desc.Text = "Tap an upgrade to see what it does. A green dot means you can afford it."
		uw.info.price.Text = ""
		uw.info.action.Text = "Buy"
		uw.info.action.TextTransparency = 0.5
	end
end

local function makeUpgradeWindow(
	name: string,
	title: string,
	glyph: string,
	color: Color3,
	dark: Color3,
	tab: string,
	isAP: boolean
)
	local w = Windows.makeWindow(name, title, glyph, color, dark, isAP)
	local info = Windows.infoPanel(w, "Buy", Color3.fromRGB(70, 180, 60))
	local light = color:Lerp(Desktop.WHITE, 0.55)
	local uw: UpWin = { win = w, info = info, nodes = {}, selected = nil, isAP = isAP, light = light }
	UpgradeApps.upWins[name] = uw
	w.pill.Parent.ZIndex = 20 -- keep the currency pill above the tree canvas
	w.body.Position = UDim2.fromOffset(0, 64)
	w.body.Size = UDim2.new(1, -320, 1, -64)
	local area = UI.make(
		"Frame",
		{
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = color:Lerp(Desktop.WHITE, 0.72),
			BorderSizePixel = 0,
			ZIndex = 11,
		},
		w.body
	)
	local canvas = UI.make(
		"ScrollingFrame",
		{
			Position = UDim2.fromOffset(0, 70),
			Size = UDim2.new(1, 0, 1, -70),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			CanvasSize = UDim2.new(),
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ScrollBarThickness = 10,
			ScrollBarImageColor3 = dark,
			ZIndex = 11,
		},
		area
	)
	local bottom = 0 -- lowest node edge, for the canvas height
	local lineColor = dark:Lerp(Color3.new(0, 0, 0), 0.2)

	-- node centres, filled as nodes are made; lines are drawn after so they sit under the tiles
	local centres: { [string]: Vector2 } = {}
	local links: { { Vector2 | string } } = {}
	local seen: { [string]: boolean } = {}

	local list = {}
	for _, u in Config.Upgrades do
		if u.tab == tab and not u.hidden then -- hidden = not in this version's short tree (Config: Pacing)
			table.insert(list, u)
		end
	end
	table.sort(list, function(a, b)
		return a.order < b.order
	end)
	for _, u in list do
		local sec = SECTIONS[u.section]
		if not seen[u.section] then
			seen[u.section] = true
			Desktop.text(
				{
					Position = UDim2.fromOffset(sec.x - 10, sec.y - 44),
					Size = UDim2.fromOffset(360, 30),
					Text = sec.title,
					TextSize = 24,
					FontFace = Desktop.HEAVY,
					TextColor3 = dark,
					TextXAlignment = Enum.TextXAlignment.Left,
					ZIndex = 12,
				},
				canvas
			)
			for row, sub in sec.sub or {} do
				local p = nodePos(sec, 0, row)
				Desktop.text(
					{
						Position = UDim2.fromOffset(p.X - 10, p.Y - 34),
						Size = UDim2.fromOffset(300, 26),
						Text = sub,
						TextSize = 20,
						FontFace = Desktop.BOLD,
						TextColor3 = dark,
						TextXAlignment = Enum.TextXAlignment.Left,
						ZIndex = 12,
					},
					canvas
				)
			end
			if sec.root then
				local p = nodePos(sec, 0, sec.rootRow or 2)
				local r = UI.make(
					"Frame",
					{
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromOffset(p.X + NODE / 2, p.Y + NODE / 2),
						Size = UDim2.fromOffset(NODE, NODE),
						BackgroundColor3 = light,
						ZIndex = 14,
					},
					canvas
				)
				UI.corner(r, 0.18)
				UI.make("UIStroke", { Thickness = 2, Color = Color3.fromRGB(40, 40, 40) }, r)
				Desktop.text({ Size = UDim2.fromScale(1, 1), Text = sec.root, TextSize = 36, ZIndex = 15 }, r)
				centres["root:" .. u.section] = p + Vector2.new(NODE / 2, NODE / 2)
			end
		end
		for k = 1, #u.costs do
			local p = nodePos(sec, u.col + k - 1, u.row)
			local c = p + Vector2.new(NODE / 2, NODE / 2)
			bottom = math.max(bottom, p.Y + NODE + 40)
			local soon = Config.isSoon(u, k)
			centres[u.id .. ":" .. k] = c
			if k > 1 then
				table.insert(links, { u.id .. ":" .. (k - 1), u.id .. ":" .. k })
			elseif u.requires then
				table.insert(links, { u.requires .. ":" .. #Config.Upgrades[u.requires].costs, u.id .. ":1" })
			elseif sec.root then
				table.insert(links, { "root:" .. u.section, u.id .. ":1" })
			end
			local b = Desktop.button(
				{
					Position = UDim2.fromOffset(p.X, p.Y),
					Size = UDim2.fromOffset(NODE, NODE + 26),
					BackgroundTransparency = 1,
					Text = "",
					ZIndex = 13,
				},
				canvas
			)
			local tile = UI.make(
				"Frame",
				{ Size = UDim2.fromOffset(NODE, NODE), BackgroundColor3 = Desktop.WHITE, ZIndex = 14 },
				b
			)
			UI.corner(tile, 0.18)
			local stroke = UI.make(
				"UIStroke",
				{ Thickness = 2, Color = Color3.fromRGB(40, 40, 40), ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
				tile
			)
			local g = Desktop.text({ Size = UDim2.fromScale(1, 1), Text = u.icon, TextSize = 34, ZIndex = 15 }, tile)
			if #u.costs > 1 then
				Desktop.text(
					{
						AnchorPoint = Vector2.new(1, 0),
						Position = UDim2.new(1, 6, 0, -8),
						Size = UDim2.fromOffset(34, 20),
						BackgroundTransparency = 0,
						BackgroundColor3 = dark,
						Text = ROMAN[k],
						TextSize = 14,
						FontFace = Desktop.HEAVY,
						ZIndex = 16,
					},
					tile
				)
			end
			local dot = UI.make(
				"Frame",
				{
					Position = UDim2.fromOffset(-6, -6),
					Size = UDim2.fromOffset(16, 16),
					BackgroundColor3 = Color3.fromRGB(60, 210, 70),
					Visible = false,
					ZIndex = 16,
				},
				tile
			)
			UI.corner(dot, 1)
			UI.make("UIStroke", { Thickness = 2, Color = Desktop.WHITE }, dot)
			local check = Desktop.text(
				{
					AnchorPoint = Vector2.new(1, 1),
					Position = UDim2.new(1, 4, 1, 4),
					Size = UDim2.fromOffset(24, 24),
					BackgroundTransparency = 0,
					BackgroundColor3 = Color3.fromRGB(60, 170, 70),
					Text = "✓",
					TextSize = 18,
					FontFace = Desktop.HEAVY,
					Visible = false,
					ZIndex = 16,
				},
				tile
			)
			UI.corner(check, 1)
			-- the price sits on a patch of the background so a link line running down the column doesn't cross it
			local price = Desktop.text(
				{
					AnchorPoint = Vector2.new(0.5, 0),
					Position = UDim2.fromOffset(NODE / 2, NODE + 2),
					Size = UDim2.fromOffset(0, 22),
					AutomaticSize = Enum.AutomaticSize.X,
					BackgroundTransparency = 0,
					BackgroundColor3 = area.BackgroundColor3,
					Text = "",
					TextSize = 18,
					FontFace = Desktop.HEAVY,
					TextColor3 = Desktop.INK,
					ZIndex = 14,
				},
				b
			)
			UI.make("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) }, price)
			if soon then
				local tag = Desktop.text(
					{
						AnchorPoint = Vector2.new(0.5, 1),
						Position = UDim2.new(0.5, 0, 1, 2),
						Size = UDim2.new(1, 4, 0, 18),
						BackgroundTransparency = 0,
						BackgroundColor3 = Color3.fromRGB(40, 40, 44),
						Text = "SOON",
						TextSize = 13,
						FontFace = Desktop.HEAVY,
						ZIndex = 16,
					},
					tile
				)
				UI.corner(tag, 0.3)
			end
			local node: Node = {
				id = u.id,
				lvl = k,
				soon = soon,
				tile = tile,
				glyph = g,
				price = price,
				dot = dot,
				stroke = stroke,
				check = check,
			}
			table.insert(uw.nodes, node)
			b.Activated:Connect(function()
				uw.selected = node
				UpgradeApps.drawUp(uw)
			end)
		end
	end
	for _, l in links do
		local a, b = centres[l[1] :: string], centres[l[2] :: string]
		if a and b then
			line(canvas, a, b, lineColor)
		end
	end
	canvas.CanvasSize = UDim2.fromOffset(0, bottom)
	info.action.Activated:Connect(function()
		local n = uw.selected
		if n and not n.soon and levelOf(n.id) == n.lvl - 1 then
			ComputerRemote:FireServer({ op = "upgrade", id = n.id })
		end
	end)
end

makeUpgradeWindow(
	"Upgrade",
	"Upgrade",
	"🏪",
	Color3.fromRGB(230, 140, 30),
	Color3.fromRGB(150, 90, 30),
	"Station",
	false
)
makeUpgradeWindow("Alien", "Alien", "👽", Color3.fromRGB(60, 160, 90), Color3.fromRGB(34, 90, 52), "Alien", true)

return UpgradeApps
