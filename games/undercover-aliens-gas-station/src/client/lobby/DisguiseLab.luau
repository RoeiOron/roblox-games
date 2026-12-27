--!strict
-- DisguiseLab: the lobby's Disguise Lab — a dark panel on the left (CHARACTER / APPAREL tabs; Face Mask,
-- Head Size slider, Skin Color, Headglow Color; Shirt, Pants, Hat) while the camera swings round to
-- your alien on the right. Every change is sent to the server (remote "DisguiseLab"), which saves it and
-- re-dresses you, so you see it live. Masks are presets only (the old paint screen below is never
-- shown: Roblox limits free drawing to 16+). Opens from the lab mirror's prompt or the DisguiseLab
-- button on the right edge.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Lobby" then
	return nil -- looks are made in the lobby only
end

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Looks = require(ReplicatedStorage.Shared.Looks)
local UI = require(script.Parent.Parent.ui.UI)
local Remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Customize") :: RemoteEvent
local ShopRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("LookShop") :: RemoteEvent
local Config = require(ReplicatedStorage.Shared.settings) :: any
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
local camera = Workspace.CurrentCamera
local BOLD = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)
local HEAVY = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
local WHITE = Color3.new(1, 1, 1)
local GREEN = Color3.fromRGB(90, 255, 110)
local DIM = Color3.fromRGB(150, 170, 150)

-- current look (server is the authority; we keep a copy to edit and preview)
local look: Looks.Look = Looks.default()
local saved: Looks.Look = Looks.default() -- the last look the server accepted (locked previews never leave the client)

-- what this player has unlocked (server sets the LookOwned / LookCredits attributes)
local function owned(): Looks.Owned?
	local raw = player:GetAttribute("LookOwned")
	if type(raw) ~= "string" then
		return nil
	end
	local ok, t = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	return if ok then Looks.sanitizeOwned(t) else nil
end
local function locked(kind: string, idx: number): boolean
	return not Looks.owns(owned(), kind, idx)
end
local function wearingLocked(): boolean
	return locked("mask", look.mask) or locked("skin", look.skin)
end

local gui = UI.screen("Customize", 15)
local root = UI.make(
	"Frame",
	{
		Size = UDim2.fromOffset(1600, 900),
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		BackgroundTransparency = 1,
		Visible = false,
	},
	gui
)
local scale = UI.make("UIScale", {}, root)
local function rescale()
	local v = camera.ViewportSize
	scale.Scale = math.clamp(math.min(v.X / 1600, v.Y / 900), 0.4, 1.3)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
rescale()

local function text(props: { [string]: any }, parent: Instance): TextLabel
	local l = UI.make(
		"TextLabel",
		{
			BackgroundTransparency = 1,
			FontFace = BOLD,
			TextColor3 = WHITE,
			TextSize = 26,
			TextXAlignment = Enum.TextXAlignment.Left,
		},
		parent
	)
	for k, v in props do
		(l :: any)[k] = v
	end
	return l
end
local function button(props: { [string]: any }, parent: Instance): TextButton
	local b = UI.make(
		"TextButton",
		{
			AutoButtonColor = true,
			FontFace = BOLD,
			TextColor3 = WHITE,
			TextSize = 26,
			BorderSizePixel = 0,
			BackgroundTransparency = 1,
		},
		parent
	)
	for k, v in props do
		(b :: any)[k] = v
	end
	return b
end

-- panel
local panel = UI.make(
	"Frame",
	{
		Position = UDim2.fromOffset(40, 60),
		Size = UDim2.fromOffset(640, 780),
		BackgroundColor3 = Color3.fromRGB(8, 14, 10),
		BackgroundTransparency = 0.2,
	},
	root
)
UI.corner(panel, 0.02)
UI.make("UIStroke", { Thickness = 2, Color = GREEN, Transparency = 0.5 }, panel)
text(
	{
		Position = UDim2.fromOffset(30, 18),
		Size = UDim2.fromOffset(500, 70),
		Text = "CUSTOMIZE",
		TextSize = 60,
		FontFace = HEAVY,
	},
	panel
)

local tabs: { [string]: TextButton } = {}
local pages: { [string]: Frame } = {}
for i, name in { "CHARACTER", "APPAREL" } do
	local b = button(
		{
			Position = UDim2.fromOffset(30 + (i - 1) * 200, 96),
			Size = UDim2.fromOffset(190, 40),
			Text = name,
			TextSize = 22,
			TextXAlignment = Enum.TextXAlignment.Left,
		},
		panel
	)
	tabs[name] = b
	local page = UI.make(
		"Frame",
		{
			Position = UDim2.fromOffset(30, 150),
			Size = UDim2.new(1, -60, 1, -240),
			BackgroundTransparency = 1,
			Visible = i == 1,
		},
		panel
	)
	pages[name] = page
	b.Activated:Connect(function()
		for n, p in pages do
			p.Visible = n == name
			tabs[n].TextColor3 = if n == name then GREEN else DIM
		end
	end)
	b.TextColor3 = if i == 1 then GREEN else DIM
end

local sendQueued = false
local function send()
	if sendQueued then
		return
	end
	sendQueued = true
	task.delay(0.15, function()
		sendQueued = false
		-- locked picks are only tried on (preview): the server shows them but never saves or wears them
		Remote:FireServer({ look = look, preview = wearingLocked() or nil })
	end)
end

type Row = { refresh: () -> () }
local rows: { Row } = {}
local function refreshAll()
	for _, r in rows do
		r.refresh()
	end
end

local function section(page: Frame, y: number, title: string)
	text(
		{
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.fromOffset(400, 34),
			Text = title,
			TextSize = 30,
			FontFace = HEAVY,
			TextColor3 = GREEN,
		},
		page
	)
end

-- a "label   [swatch] ‹ value ›" row cycling through a list
local function picker(
	page: Frame,
	y: number,
	label: string,
	count: () -> number,
	get: () -> number,
	set: (number) -> (),
	name: (number) -> string,
	swatch: ((number) -> Color3?)?,
	shopKind: string?
)
	text({ Position = UDim2.fromOffset(20, y), Size = UDim2.fromOffset(230, 44), Text = label, TextSize = 24 }, page)
	local sw: Frame? = nil
	if swatch then
		local f = UI.make(
			"Frame",
			{ Position = UDim2.fromOffset(250, y + 8), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = WHITE },
			page
		)
		UI.corner(f, 0.2)
		UI.make("UIStroke", { Thickness = 2, Color = WHITE, Transparency = 0.4 }, f)
		sw = f
	end
	local left = button(
		{
			Position = UDim2.fromOffset(290, y),
			Size = UDim2.fromOffset(44, 44),
			Text = "‹",
			TextSize = 40,
			TextXAlignment = Enum.TextXAlignment.Center,
		},
		page
	)
	local value = text(
		{
			Position = UDim2.fromOffset(334, y),
			Size = UDim2.fromOffset(200, 44),
			Text = "",
			TextSize = 24,
			TextXAlignment = Enum.TextXAlignment.Center,
		},
		page
	)
	local right = button(
		{
			Position = UDim2.fromOffset(534, y),
			Size = UDim2.fromOffset(44, 44),
			Text = "›",
			TextSize = 40,
			TextXAlignment = Enum.TextXAlignment.Center,
		},
		page
	)
	-- paid items: the value turns into a "… · Buy 35 R$" button (unlocking also puts it on)
	local buy: TextButton? = nil
	if shopKind then
		local b = button(
			{
				Position = UDim2.fromOffset(334, y),
				Size = UDim2.fromOffset(200, 44),
				Text = "",
				TextSize = 18,
				BackgroundTransparency = 0,
				BackgroundColor3 = Color3.fromRGB(40, 110, 60),
				TextXAlignment = Enum.TextXAlignment.Center,
				TextWrapped = true,
				Visible = false,
			},
			page
		)
		UI.corner(b, 0.2)
		b.Activated:Connect(function()
			ShopRemote:FireServer(shopKind, get())
		end)
		buy = b
	end
	local function refresh()
		value.Text = name(get())
		local isLocked = shopKind ~= nil and locked(shopKind, get())
		value.Visible = not isLocked
		if buy then
			buy.Visible = isLocked
			local credits = player:GetAttribute("LookCredits")
			local candy = player:GetAttribute("Candy")
			local gate = if shopKind == "mask"
				then Looks.gateText(get(), if type(candy) == "number" then candy else 0)
				else nil
			buy.Text = if gate
				then "🔒 " .. name(get()) .. "\n" .. gate
				elseif type(credits) == "number" and credits > 0 then "🔒 " .. name(get()) .. "\nUnlock (credit)"
				else "🔒 " .. name(get()) .. "\nBuy " .. tostring(Config.LookItemPrice) .. " R$"
		end
		if sw and swatch then
			local c = swatch(get())
			sw.Visible = c ~= nil
			if c then
				sw.BackgroundColor3 = c
			end
		end
	end
	local function step(d: number)
		local n = count()
		set((get() - 1 + d) % n + 1)
		refreshAll()
		send()
	end
	left.Activated:Connect(function()
		step(-1)
	end)
	right.Activated:Connect(function()
		step(1)
	end)
	table.insert(rows, { refresh = refresh })
end

-- Head Size slider
local function slider(page: Frame, y: number, label: string)
	text({ Position = UDim2.fromOffset(20, y), Size = UDim2.fromOffset(230, 44), Text = label, TextSize = 24 }, page)
	local value =
		text({ Position = UDim2.fromOffset(250, y), Size = UDim2.fromOffset(70, 44), Text = "", TextSize = 22 }, page)
	local track = UI.make(
		"Frame",
		{
			Position = UDim2.fromOffset(330, y + 19),
			Size = UDim2.fromOffset(240, 6),
			BackgroundColor3 = Color3.fromRGB(90, 100, 90),
			BorderSizePixel = 0,
		},
		page
	)
	local fill =
		UI.make("Frame", { Size = UDim2.fromScale(0.5, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, track)
	local knob = UI.make(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(26, 26),
			BackgroundColor3 = WHITE,
		},
		track
	)
	UI.corner(knob, 1)
	local hit = button({ Position = UDim2.fromOffset(320, y), Size = UDim2.fromOffset(260, 44), Text = "" }, page)
	local function refresh()
		local a = (look.head - Looks.HeadMin) / (Looks.HeadMax - Looks.HeadMin)
		fill.Size = UDim2.fromScale(a, 1)
		knob.Position = UDim2.fromScale(a, 0.5)
		value.Text = string.format("%.2f", look.head)
	end
	local dragging = false
	local function setFrom(x: number)
		local a = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		look.head = math.floor((Looks.HeadMin + a * (Looks.HeadMax - Looks.HeadMin)) * 100 + 0.5) / 100
		refresh()
		send()
	end
	hit.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = true
			setFrom(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if
			dragging
			and (
				input.UserInputType == Enum.UserInputType.MouseMovement
				or input.UserInputType == Enum.UserInputType.Touch
			)
		then
			setFrom(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = false
		end
	end)
	table.insert(rows, { refresh = refresh })
end

local paintOpen: () -> () -- defined below

local char = pages.CHARACTER
section(char, 0, "Face")
picker(char, 46, "Face Mask", function()
	return #Looks.Masks
end, function()
	return look.mask
end, function(v)
	-- a mask is a must: "No Mask" (1) is skipped — stepping onto it wraps to the other end
	if v == 1 then
		v = if look.mask == 2 then #Looks.Masks else 2
	end
	look.mask = v
end, function(v)
	return Looks.Masks[v].name
end, nil, "mask")
local paintBtn = button(
	{
		Position = UDim2.fromOffset(334, 96),
		Size = UDim2.fromOffset(200, 38),
		Text = "🖌 Paint my mask",
		TextSize = 20,
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.fromRGB(40, 110, 60),
		TextXAlignment = Enum.TextXAlignment.Center,
	},
	char
)
UI.corner(paintBtn, 0.2)
table.insert(rows, {
	refresh = function()
		paintBtn.Visible = Looks.Masks[look.mask].paint == true
	end,
})
slider(char, 146, "Head Size")
section(char, 220, "Body")
picker(char, 266, "Skin Color", function()
	return #Looks.Skins
end, function()
	return look.skin
end, function(v)
	look.skin = v
end, function(v)
	return Looks.Skins[v].name
end, function(v)
	local slot = player:GetAttribute("CrewSlot")
	local c = Looks.skinOf({ skin = v } :: any, if type(slot) == "number" then slot else 1)
	return c
end, "skin")
picker(char, 322, "Headglow Color", function()
	return #Looks.Glows
end, function()
	return look.glow
end, function(v)
	look.glow = v
end, function(v)
	return Looks.Glows[v].name
end, function(v)
	return Looks.Glows[v].color
end)
text(
	{
		Position = UDim2.fromOffset(20, 384),
		Size = UDim2.fromOffset(560, 60),
		Text = "Crew Color: your crew slot picks it (lime, blue, purple, grey), so every alien in a crew looks different.",
		TextSize = 18,
		TextWrapped = true,
		TextColor3 = DIM,
	},
	char
)

local app = pages.APPAREL
section(app, 0, "Clothes")
picker(app, 46, "Shirt", function()
	return #Looks.Shirts
end, function()
	return look.shirt
end, function(v)
	look.shirt = v
end, function(v)
	return Looks.Shirts[v].name
end, function(v)
	return Looks.Shirts[v].color
end)
picker(app, 102, "Pants", function()
	return #Looks.Shorts
end, function()
	return look.shorts
end, function(v)
	look.shorts = v
end, function(v)
	return Looks.Shorts[v].name
end, function(v)
	return Looks.Shorts[v].color
end)
picker(app, 158, "Hat", function()
	return #Looks.Hats
end, function()
	return look.hat
end, function(v)
	look.hat = v
end, function(v)
	return Looks.Hats[v].name
end)

local done = button(
	{
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 30, 1, -24),
		Size = UDim2.fromOffset(180, 56),
		Text = "Done",
		TextSize = 28,
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.fromRGB(40, 110, 60),
		TextXAlignment = Enum.TextXAlignment.Center,
	},
	panel
)
UI.corner(done, 0.2)

-- paint screen
local N = Looks.PaintSize
local paintPanel = UI.make(
	"Frame",
	{
		Position = UDim2.fromOffset(700, 60),
		Size = UDim2.fromOffset(560, 780),
		BackgroundColor3 = Color3.fromRGB(8, 14, 10),
		BackgroundTransparency = 0.15,
		Visible = false,
	},
	root
)
UI.corner(paintPanel, 0.02)
UI.make("UIStroke", { Thickness = 2, Color = GREEN, Transparency = 0.5 }, paintPanel)
text(
	{
		Position = UDim2.fromOffset(30, 14),
		Size = UDim2.fromOffset(500, 50),
		Text = "PAINT YOUR MASK",
		TextSize = 34,
		FontFace = HEAVY,
	},
	paintPanel
)
local paper = UI.make(
	"Frame",
	{
		Position = UDim2.fromOffset(40, 76),
		Size = UDim2.fromOffset(480, 480),
		BackgroundColor3 = Color3.fromRGB(240, 232, 214),
		BorderSizePixel = 0,
	},
	paintPanel
)
local cells: { Frame } = {}
for i = 1, N * N do
	cells[i] = UI.make(
		"Frame",
		{
			Size = UDim2.fromScale(1 / N, 1 / N),
			Position = UDim2.fromScale(((i - 1) % N) / N, ((i - 1) // N) / N),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
		},
		paper
	)
end
local ink, brush = 1, 1
local pixels: { number } = {}
local function drawCells()
	for i = 1, N * N do
		local v = pixels[i]
		cells[i].BackgroundTransparency = if v > 0 then 0 else 1
		if v > 0 then
			cells[i].BackgroundColor3 = Looks.PaintColors[v]
		end
	end
end
local inkButtons: { Frame } = {}
for k = 0, #Looks.PaintColors do
	local b = button(
		{
			Position = UDim2.fromOffset(40 + k * 60, 574),
			Size = UDim2.fromOffset(50, 50),
			Text = if k == 0 then "⌫" else "",
			TextSize = 26,
			BackgroundTransparency = 0,
			BackgroundColor3 = if k == 0 then Color3.fromRGB(240, 232, 214) else Looks.PaintColors[k],
			TextColor3 = Color3.fromRGB(30, 30, 30),
			TextXAlignment = Enum.TextXAlignment.Center,
		},
		paintPanel
	)
	UI.corner(b, 0.2)
	local st = UI.make("UIStroke", { Thickness = 3, Color = WHITE, Transparency = if k == ink then 0 else 1 }, b)
	inkButtons[k + 1] = st
	b.Activated:Connect(function()
		ink = k
		for j, s2 in inkButtons do
			(s2 :: any).Transparency = if j - 1 == ink then 0 else 1
		end
	end)
end
local brushBtn = button(
	{
		Position = UDim2.fromOffset(40, 640),
		Size = UDim2.fromOffset(150, 46),
		Text = "Brush: 1",
		TextSize = 22,
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.fromRGB(50, 60, 54),
		TextXAlignment = Enum.TextXAlignment.Center,
	},
	paintPanel
)
UI.corner(brushBtn, 0.2)
brushBtn.Activated:Connect(function()
	brush = if brush == 1 then 2 else 1
	brushBtn.Text = "Brush: " .. brush
end)
local clearBtn = button(
	{
		Position = UDim2.fromOffset(200, 640),
		Size = UDim2.fromOffset(150, 46),
		Text = "Clear",
		TextSize = 22,
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.fromRGB(120, 50, 50),
		TextXAlignment = Enum.TextXAlignment.Center,
	},
	paintPanel
)
UI.corner(clearBtn, 0.2)
clearBtn.Activated:Connect(function()
	for i = 1, N * N do
		pixels[i] = 0
	end
	drawCells()
end)
local saveBtn = button(
	{
		Position = UDim2.fromOffset(40, 704),
		Size = UDim2.fromOffset(310, 52),
		Text = "Save mask",
		TextSize = 26,
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.fromRGB(40, 110, 60),
		TextXAlignment = Enum.TextXAlignment.Center,
	},
	paintPanel
)
UI.corner(saveBtn, 0.2)
local cancelBtn = button(
	{
		Position = UDim2.fromOffset(370, 704),
		Size = UDim2.fromOffset(150, 52),
		Text = "Cancel",
		TextSize = 24,
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.fromRGB(50, 60, 54),
		TextXAlignment = Enum.TextXAlignment.Center,
	},
	paintPanel
)
UI.corner(cancelBtn, 0.2)

local painting = false
local function paintAt(pos: Vector2)
	local rel = (pos - paper.AbsolutePosition) / paper.AbsoluteSize
	if rel.X < 0 or rel.Y < 0 or rel.X >= 1 or rel.Y >= 1 then
		return
	end
	local cx, cy = math.floor(rel.X * N), math.floor(rel.Y * N)
	for dx = 0, brush - 1 do
		for dy = 0, brush - 1 do
			local x, y = cx + dx, cy + dy
			if x < N and y < N then
				local i = y * N + x + 1
				pixels[i] = ink
				local c = cells[i]
				c.BackgroundTransparency = if ink > 0 then 0 else 1
				if ink > 0 then
					c.BackgroundColor3 = Looks.PaintColors[ink]
				end
			end
		end
	end
end
paper.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		painting = true
		paintAt(Vector2.new(input.Position.X, input.Position.Y))
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if
		painting
		and paintPanel.Visible
		and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch)
	then
		paintAt(Vector2.new(input.Position.X, input.Position.Y))
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		painting = false
	end
end)

paintOpen = function()
	for i = 1, N * N do
		pixels[i] = tonumber(look.paint:sub(i, i)) or 0
	end
	drawCells()
	paintPanel.Visible = true
end
paintBtn.Activated:Connect(paintOpen)
cancelBtn.Activated:Connect(function()
	paintPanel.Visible = false
end)
saveBtn.Activated:Connect(function()
	local t = table.create(N * N)
	for i = 1, N * N do
		t[i] = tostring(pixels[i])
	end
	look.paint = table.concat(t)
	paintPanel.Visible = false
	send()
end)

-- open / close + camera
local isOpen = false
local savedWalk, savedJump = 16, 50
local function frameCamera()
	local c = player.Character
	local rootPart = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not rootPart then
		return
	end
	local f = rootPart.CFrame
	local eye = f.Position + f.LookVector * 10 + Vector3.new(0, 2.2, 0)
	local look2 = (f.Position + Vector3.new(0, 1.6, 0) - eye).Unit
	local right = look2:Cross(Vector3.yAxis).Unit
	-- aim left of the alien so it stands in the right half of the screen, clear of the panel
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(eye, f.Position + Vector3.new(0, 1.6, 0) - right * 3.2)
end

local function open()
	if isOpen then
		return
	end
	isOpen = true
	look = Looks.sanitize(look)
	refreshAll()
	root.Visible = true
	local hud = player.PlayerGui:FindFirstChild("LobbyHUD") :: ScreenGui?
	if hud then
		hud.Enabled = false -- the party buttons would sit on top of the panel
	end
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		savedWalk, savedJump = hum.WalkSpeed, hum.JumpPower
		hum.WalkSpeed, hum.JumpPower = 0, 0
	end
	frameCamera()
end
local function close()
	if not isOpen then
		return
	end
	isOpen = false
	if wearingLocked() then
		look = Looks.sanitize(saved)
		Remote:FireServer({ revert = true }) -- take the try-on off
	end
	root.Visible = false
	paintPanel.Visible = false
	local hud = player.PlayerGui:FindFirstChild("LobbyHUD") :: ScreenGui?
	if hud then
		hud.Enabled = true
	end
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed, hum.JumpPower = savedWalk, savedJump
	end
	camera.CameraType = Enum.CameraType.Custom
	if hum then
		camera.CameraSubject = hum
	end
end
done.Activated:Connect(close)

-- the server tells us our saved look when it loads (and echoes edits)
Remote.OnClientEvent:Connect(function(msg: any)
	if type(msg) == "table" and type(msg.look) == "table" then
		saved = Looks.sanitize(msg.look)
		if not isOpen then
			look = Looks.sanitize(saved)
		end
	end
end)
local function ownedChanged()
	-- a fresh unlock: the server already put it on; send the rest of the edit so nothing is lost
	refreshAll()
	if isOpen and not wearingLocked() then
		send()
	end
end
player:GetAttributeChangedSignal("LookOwned"):Connect(ownedChanged)
player:GetAttributeChangedSignal("LookCredits"):Connect(refreshAll)
player:GetAttributeChangedSignal("Candy"):Connect(refreshAll)
ShopRemote.OnClientEvent:Connect(function(msg: any)
	if type(msg) == "table" and type(msg.msg) == "string" then
		game:GetService("StarterGui")
			:SetCore("SendNotification", { Title = "Disguise Lab", Text = msg.msg, Duration = 4 })
	end
end)

-- the lab mirror's prompt (made on this client only)
task.spawn(function()
	local lobby = Workspace:WaitForChild("Lobby", 30)
	local anchor = lobby and lobby:WaitForChild("MirrorAnchor", 30) :: BasePart?
	if not anchor then
		return
	end
	local p = Instance.new("ProximityPrompt")
	p.ActionText = "Customize your alien"
	p.ObjectText = "Disguise Lab"
	p.HoldDuration = 0
	p.MaxActivationDistance = 12
	p.RequiresLineOfSight = false
	p.Parent = anchor
	p.Triggered:Connect(open)
end)

player.CharacterAdded:Connect(function()
	if isOpen then
		close()
	end
end)

return nil
