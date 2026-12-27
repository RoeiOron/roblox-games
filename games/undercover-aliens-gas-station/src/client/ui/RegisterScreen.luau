--!strict
-- RegisterScreen: draws the register's monitor (a SurfaceGui adorned to
-- Counter.CashRegister.RegisterDisplay, so its buttons are clickable in the world) checkout screen:
-- white "Checkout" header over a lime-green panel.
--   Scanning  the customer's items with ✓ when scanned + running total
--   Handing   "take the cash / card"      Swipe  "swipe the card in the reader"
--   Cash      Total · Money Received · Money To Return (blue) · Current Amount (red) · Back / Ok
--   Card      Total · Amount typed (red) · keypad 1–9 0 Del Ok
-- The drawer, items, cash and card reader are ClickDetectors handled by the server (Register).
-- Paying: whoever took the cash / swiped the card gets the register APP: a phone-style screen in the middle of
-- their screen with the change to give back and the change picked so far. While it's open the mouse is free
-- and the character and camera don't move. ✕ closes it; the register's "Use register" prompt reopens it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Game" then
	return nil -- lobby server: this script only runs at the gas station
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.settings) :: any
local UI = require(script.Parent.UI)
local RegisterRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Register") :: RemoteEvent

local player = Players.LocalPlayer
local display = Workspace:WaitForChild("Station")
	:WaitForChild("Counter")
	:WaitForChild("CashRegister")
	:WaitForChild("RegisterDisplay") :: BasePart

local BOLD = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)
local HEAVY = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
local INK = Color3.fromRGB(20, 20, 24)
local WHITE = Color3.new(1, 1, 1)
local LIME = Color3.fromRGB(122, 190, 36)
local LIME_DARK = Color3.fromRGB(70, 150, 30)
local RED = Color3.fromRGB(205, 30, 30)
local BLUE = Color3.fromRGB(30, 100, 220)

local gui = Instance.new("SurfaceGui")
gui.Name = "RegisterScreen"
gui.Adornee = display
gui.Face = Enum.NormalId.Right
gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
gui.PixelsPerStud = 220
gui.LightInfluence = 0
gui.Brightness = 1.4
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local root = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, gui)
UI.make(
	"TextLabel",
	{
		Size = UDim2.fromScale(1, 0.15),
		BackgroundTransparency = 1,
		FontFace = HEAVY,
		TextScaled = true,
		TextColor3 = INK,
		Text = "Checkout",
	},
	root
)
local panel = UI.make(
	"Frame",
	{
		Position = UDim2.fromScale(0.03, 0.16),
		Size = UDim2.fromScale(0.94, 0.82),
		BackgroundColor3 = LIME,
		BorderSizePixel = 0,
	},
	root
)

local function clear()
	for _, c in panel:GetChildren() do
		c:Destroy()
	end
end

local function label(text: string, pos: UDim2, size: UDim2, props: { [string]: any }?): TextLabel
	local l = UI.make(
		"TextLabel",
		{
			Position = pos,
			Size = size,
			BackgroundTransparency = 1,
			FontFace = BOLD,
			TextScaled = true,
			TextColor3 = INK,
			Text = text,
		},
		panel
	)
	for k, v in props or {} do
		(l :: any)[k] = v
	end
	return l
end

local function titleBar(text: string)
	UI.make(
		"TextLabel",
		{
			Size = UDim2.fromScale(1, 0.16),
			BackgroundColor3 = LIME_DARK,
			BorderSizePixel = 0,
			FontFace = HEAVY,
			TextScaled = true,
			TextColor3 = WHITE,
			Text = text,
		},
		panel
	)
end

-- a white row: name on the left, value on the right
local function row(y: number, name: string, value: string, valueColor: Color3?, fill: Color3?, w: number?): Frame
	local f = UI.make(
		"Frame",
		{
			Position = UDim2.fromScale(0.05, y),
			Size = UDim2.fromScale(w or 0.9, 0.12),
			BackgroundColor3 = fill or WHITE,
			BorderSizePixel = 0,
		},
		panel
	)
	local txt = if fill then WHITE else INK
	UI.make(
		"TextLabel",
		{
			Position = UDim2.fromScale(0.03, 0.08),
			Size = UDim2.fromScale(0.6, 0.84),
			BackgroundTransparency = 1,
			FontFace = BOLD,
			TextScaled = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = txt,
			Text = name,
		},
		f
	)
	UI.make(
		"TextLabel",
		{
			Position = UDim2.fromScale(0.6, 0.08),
			Size = UDim2.fromScale(0.37, 0.84),
			BackgroundTransparency = 1,
			FontFace = HEAVY,
			TextScaled = true,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = valueColor or txt,
			Text = value,
		},
		f
	)
	return f
end

local function button(text: string, pos: UDim2, size: UDim2, op: { [string]: any }, color: Color3?)
	local b = UI.make(
		"TextButton",
		{
			Position = pos,
			Size = size,
			BackgroundColor3 = color or WHITE,
			BorderSizePixel = 0,
			FontFace = HEAVY,
			TextScaled = true,
			TextColor3 = INK,
			Text = text,
			AutoButtonColor = true,
		},
		panel
	)
	UI.make("UIPadding", { PaddingTop = UDim.new(0.12, 0), PaddingBottom = UDim.new(0.12, 0) }, b)
	b.Activated:Connect(function()
		RegisterRemote:FireServer(op)
	end)
end

local fmt = Config.fmt

local function draw(v: { [string]: any })
	clear()
	local phase = v.phase
	if phase == "Idle" or phase == nil then
		label(
			"Waiting for a customer…",
			UDim2.fromScale(0.05, 0.35),
			UDim2.fromScale(0.9, 0.2),
			{ TextColor3 = WHITE }
		)
		return
	end
	if phase == "Scanning" then
		titleBar("Scan")
		local y = 0.2
		for i, it in v.items do
			if i > 4 then
				break
			end
			row(
				y,
				(if it.scanned then "✓ " else "") .. it.name,
				if it.scanned then fmt(it.price) else "…",
				nil,
				nil
			)
			y += 0.135
		end
		row(0.76, "Total", fmt(v.scannedTotal))
		label(
			"Click the products to drop them in the blue basket",
			UDim2.fromScale(0.05, 0.89),
			UDim2.fromScale(0.9, 0.09),
			{ TextColor3 = WHITE }
		)
		return
	end
	local cash = v.method == "Cash"
	titleBar(if cash then "Cash" else "Card")
	if phase == "Handing" then
		row(0.24, "Total", fmt(v.total))
		label(
			if cash
				then "The customer is holding out cash — take it"
				else "The customer is holding out a card — take it",
			UDim2.fromScale(0.05, 0.45),
			UDim2.fromScale(0.9, 0.2),
			{ TextColor3 = WHITE }
		)
		return
	end
	if phase == "Swipe" then
		row(0.24, "Total", fmt(v.total))
		label(
			"Swipe the card in the card reader",
			UDim2.fromScale(0.05, 0.45),
			UDim2.fromScale(0.9, 0.2),
			{ TextColor3 = WHITE }
		)
		return
	end
	if cash then
		row(0.2, "Total", fmt(v.total))
		row(0.35, "Money Received:", fmt(v.paid))
		row(0.5, "Money To Return:", fmt(v.change), BLUE)
		UI.make(
			"Frame",
			{
				Position = UDim2.fromScale(0.05, 0.645),
				Size = UDim2.fromScale(0.9, 0.012),
				BackgroundColor3 = WHITE,
				BorderSizePixel = 0,
			},
			panel
		)
		row(0.68, "Current Amount:", fmt(v.current), nil, RED)
		button("Back", UDim2.fromScale(0.05, 0.85), UDim2.fromScale(0.36, 0.13), { op = "back" })
		button("Ok", UDim2.fromScale(0.59, 0.85), UDim2.fromScale(0.36, 0.13), { op = "ok" })
	else
		row(0.22, "Total", fmt(v.total), nil, nil, 0.5)
		row(0.4, "Amount", fmt(tonumber(v.typed) or 0), nil, RED, 0.5)
		label("Type the total, then Ok", UDim2.fromScale(0.05, 0.58), UDim2.fromScale(0.5, 0.1), { TextColor3 = WHITE })
		local keys = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "Del", "0", "Ok" }
		for i, k in keys do
			local col, r = (i - 1) % 3, (i - 1) // 3
			local op = if k == "Del"
				then { op = "back" }
				elseif k == "Ok" then { op = "ok" }
				else { op = "key", key = k }
			button(
				k,
				UDim2.fromScale(0.6 + col * 0.13, 0.2 + r * 0.19),
				UDim2.fromScale(0.12, 0.17),
				op,
				if k == "Ok" then Color3.fromRGB(220, 255, 200) else nil
			)
		end
	end
end

-- The register app
local appGui = Instance.new("ScreenGui")
appGui.Name = "RegisterApp"
appGui.ResetOnSpawn = false
appGui.IgnoreGuiInset = true
appGui.DisplayOrder = 30
appGui.Enabled = false
appGui.Parent = player:WaitForChild("PlayerGui")

-- dim everything behind; Active so clicks never fall through to the world
UI.make(
	"TextButton",
	{
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		Text = "",
		AutoButtonColor = false,
		Active = true,
	},
	appGui
)
local phone = UI.make(
	"Frame",
	{
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.9, 0.86),
		BackgroundColor3 = Color3.fromRGB(28, 30, 36),
		BorderSizePixel = 0,
	},
	appGui
)
UI.make("UIAspectRatioConstraint", { AspectRatio = 1.45 }, phone)
UI.make("UISizeConstraint", { MaxSize = Vector2.new(820, 566) }, phone)
UI.make("UICorner", { CornerRadius = UDim.new(0.05, 0) }, phone)
UI.make("UIStroke", { Thickness = 4, Color = Color3.fromRGB(60, 64, 72) }, phone)
local screen = UI.make(
	"Frame",
	{
		Position = UDim2.fromScale(0.025, 0.035),
		Size = UDim2.fromScale(0.95, 0.93),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	},
	phone
)
UI.make("UICorner", { CornerRadius = UDim.new(0.03, 0) }, screen)
local header = UI.make(
	"TextLabel",
	{
		Size = UDim2.fromScale(1, 0.12),
		BackgroundColor3 = LIME_DARK,
		BorderSizePixel = 0,
		FontFace = HEAVY,
		TextScaled = true,
		TextColor3 = WHITE,
		Text = "Checkout",
	},
	screen
)
UI.make("UIPadding", { PaddingTop = UDim.new(0.15, 0), PaddingBottom = UDim.new(0.15, 0) }, header)
local closeBtn = UI.make(
	"TextButton",
	{
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(0.99, 0.015),
		Size = UDim2.fromScale(0.07, 0.09),
		BackgroundColor3 = Color3.fromRGB(190, 40, 40),
		BorderSizePixel = 0,
		FontFace = HEAVY,
		TextScaled = true,
		TextColor3 = WHITE,
		Text = "✕",
	},
	screen
)
UI.make("UICorner", { CornerRadius = UDim.new(0.3, 0) }, closeBtn)
local body = UI.make(
	"Frame",
	{
		Position = UDim2.fromScale(0, 0.12),
		Size = UDim2.fromScale(1, 0.88),
		BackgroundColor3 = LIME,
		BorderSizePixel = 0,
	},
	screen
)

local function appClear()
	for _, c in body:GetChildren() do
		c:Destroy()
	end
end

local function appRow(y: number, name: string, value: string, valueColor: Color3?, fill: Color3?)
	local f = UI.make(
		"Frame",
		{
			Position = UDim2.fromScale(0.03, y),
			Size = UDim2.fromScale(0.44, 0.115),
			BackgroundColor3 = fill or WHITE,
			BorderSizePixel = 0,
		},
		body
	)
	UI.make("UICorner", { CornerRadius = UDim.new(0.15, 0) }, f)
	local txt = if fill then WHITE else INK
	UI.make(
		"TextLabel",
		{
			Position = UDim2.fromScale(0.04, 0.15),
			Size = UDim2.fromScale(0.55, 0.7),
			BackgroundTransparency = 1,
			FontFace = BOLD,
			TextScaled = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = txt,
			Text = name,
		},
		f
	)
	UI.make(
		"TextLabel",
		{
			Position = UDim2.fromScale(0.58, 0.12),
			Size = UDim2.fromScale(0.38, 0.76),
			BackgroundTransparency = 1,
			FontFace = HEAVY,
			TextScaled = true,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = valueColor or txt,
			Text = value,
		},
		f
	)
end

local function appButton(
	text: string,
	pos: UDim2,
	size: UDim2,
	color: Color3,
	textColor: Color3,
	onClick: () -> (),
	round: boolean?
): TextButton
	local b = UI.make(
		"TextButton",
		{
			Position = pos,
			Size = size,
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			FontFace = HEAVY,
			TextScaled = true,
			TextColor3 = textColor,
			Text = text,
			AutoButtonColor = true,
		},
		body
	)
	UI.make("UICorner", { CornerRadius = if round then UDim.new(0.5, 0) else UDim.new(0.18, 0) }, b)
	UI.make(
		"UIPadding",
		{
			PaddingTop = UDim.new(0.18, 0),
			PaddingBottom = UDim.new(0.18, 0),
			PaddingLeft = UDim.new(0.06, 0),
			PaddingRight = UDim.new(0.06, 0),
		},
		b
	)
	if round then
		UI.make("UIAspectRatioConstraint", { AspectRatio = 1 }, b)
	end
	b.Activated:Connect(onClick)
	return b
end

local function money(d: number): string
	return if d >= 100 then "$" .. (d // 100) else d .. "¢"
end

local BILL = Color3.fromRGB(150, 196, 120)
local COPPER = Color3.fromRGB(196, 125, 70)
local SILVER = Color3.fromRGB(200, 202, 208)

local function drawApp(v: { [string]: any })
	appClear()
	local cash = v.method == "Cash"
	header.Text = if cash then "Give change" else "Card payment"
	if cash then
		appRow(0.04, "Total", fmt(v.total))
		appRow(0.17, "Received", fmt(v.paid))
		appRow(0.30, "To return", fmt(v.change), BLUE)
		appRow(0.43, "Your change", fmt(v.current), nil, if v.current == v.change then LIME_DARK else RED)
		-- what you've picked so far
		local tray = UI.make(
			"Frame",
			{
				Position = UDim2.fromScale(0.03, 0.57),
				Size = UDim2.fromScale(0.44, 0.24),
				BackgroundColor3 = Color3.fromRGB(245, 245, 240),
				BorderSizePixel = 0,
			},
			body
		)
		UI.make("UICorner", { CornerRadius = UDim.new(0.08, 0) }, tray)
		UI.make(
			"UIGridLayout",
			{
				CellSize = UDim2.fromScale(0.3, 0.42),
				CellPadding = UDim2.fromScale(0.03, 0.06),
				SortOrder = Enum.SortOrder.LayoutOrder,
			},
			tray
		)
		UI.make("UIPadding", { PaddingTop = UDim.new(0.06, 0), PaddingLeft = UDim.new(0.03, 0) }, tray)
		local picks = v.picks or {}
		if #picks == 0 then
			UI.make(
				"TextLabel",
				{
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					FontFace = BOLD,
					TextScaled = true,
					TextColor3 = Color3.fromRGB(150, 150, 150),
					Text = "tap money →",
				},
				tray
			)
		end
		for i, pk in picks do
			local d, n = pk[1], pk[2]
			local chip = UI.make(
				"TextLabel",
				{
					LayoutOrder = i,
					BackgroundColor3 = if d >= 100 then BILL elseif d == 1 then COPPER else SILVER,
					BorderSizePixel = 0,
					FontFace = HEAVY,
					TextScaled = true,
					TextColor3 = INK,
					Text = money(d) .. " ×" .. n,
				},
				tray
			)
			UI.make("UICorner", { CornerRadius = UDim.new(0.2, 0) }, chip)
		end
		appButton("Clear", UDim2.fromScale(0.03, 0.84), UDim2.fromScale(0.2, 0.12), WHITE, INK, function()
			RegisterRemote:FireServer({ op = "back" })
		end)
		appButton("Give ✓", UDim2.fromScale(0.25, 0.84), UDim2.fromScale(0.22, 0.12), LIME_DARK, WHITE, function()
			RegisterRemote:FireServer({ op = "ok" })
		end)
		-- the drawer: bills on top, coins below
		local bills = { 2000, 1000, 500, 100 }
		for i, d in bills do
			local col, r = (i - 1) % 2, (i - 1) // 2
			appButton(
				money(d),
				UDim2.fromScale(0.52 + col * 0.235, 0.04 + r * 0.17),
				UDim2.fromScale(0.215, 0.15),
				BILL,
				Color3.fromRGB(30, 70, 30),
				function()
					RegisterRemote:FireServer({ op = "take", denom = d })
				end
			)
		end
		local coins = { 50, 25, 10, 5, 1 }
		for i, d in coins do
			local col, r = (i - 1) % 3, (i - 1) // 3
			appButton(
				money(d),
				UDim2.fromScale(0.53 + col * 0.155, 0.40 + r * 0.22),
				UDim2.fromScale(0.14, 0.2),
				if d == 1 then COPPER else SILVER,
				INK,
				function()
					RegisterRemote:FireServer({ op = "take", denom = d })
				end,
				true
			)
		end
	else
		appRow(0.06, "Total", fmt(v.total))
		appRow(0.21, "Amount", fmt(tonumber(v.typed) or 0), nil, RED)
		UI.make(
			"TextLabel",
			{
				Position = UDim2.fromScale(0.03, 0.38),
				Size = UDim2.fromScale(0.44, 0.1),
				BackgroundTransparency = 1,
				FontFace = BOLD,
				TextScaled = true,
				TextColor3 = WHITE,
				Text = "Type the total, then Ok",
			},
			body
		)
		local keys = { "1", "2", "3", "4", "5", "6", "7", "8", "9", "Del", "0", "Ok" }
		for i, k in keys do
			local col, r = (i - 1) % 3, (i - 1) // 3
			local op = if k == "Del"
				then { op = "back" }
				elseif k == "Ok" then { op = "ok" }
				else { op = "key", key = k }
			appButton(
				k,
				UDim2.fromScale(0.52 + col * 0.155, 0.04 + r * 0.235),
				UDim2.fromScale(0.14, 0.21),
				if k == "Ok" then LIME_DARK else WHITE,
				if k == "Ok" then WHITE else INK,
				function()
					RegisterRemote:FireServer(op)
				end
			)
		end
	end
end

-- while the app is open: no walking, the camera stays put, the mouse is free
local appOpen = false
local savedCamType: Enum.CameraType? = nil
local function controls(): any?
	-- (never wait for it: some setups have no PlayerModule; the WalkSpeed freeze below covers that)
	local ps = player:FindFirstChild("PlayerScripts")
	local mod = ps and ps:FindFirstChild("PlayerModule")
	if not mod or not mod:IsA("ModuleScript") then
		return nil
	end
	local ok, pm = pcall(require, mod)
	return if ok and pm then (pm :: any):GetControls() else nil
end
local frozen: { hum: Humanoid, speed: number, jump: number, height: number }? = nil
local function setApp(open: boolean)
	if open == appOpen then
		return
	end
	appOpen = open
	appGui.Enabled = open
	local fm = appGui:FindFirstChild("FreeMouse") :: TextButton?
	if not fm then
		local nb = Instance.new("TextButton")
		nb.Name = "FreeMouse"
		nb.Size = UDim2.fromOffset(0, 0)
		nb.BackgroundTransparency = 1
		nb.Text = ""
		nb.Selectable = false
		nb.Parent = appGui
		fm = nb
	end
	(fm :: TextButton).Modal = open
	local cam = Workspace.CurrentCamera
	local c = controls()
	if open then
		if c then
			c:Disable()
		end
		-- belt and braces: no walking or jumping even if the control module didn't stop
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			frozen = { hum = hum, speed = hum.WalkSpeed, jump = hum.JumpPower, height = hum.JumpHeight }
			hum.WalkSpeed, hum.JumpPower, hum.JumpHeight = 0, 0, 0
		end
		savedCamType = cam.CameraType
		local hold = cam.CFrame
		RunService:BindToRenderStep("RegisterAppMouse", Enum.RenderPriority.Last.Value, function()
			-- the camera stays exactly where it was, and the mouse is free to click the app
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = hold
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		end)
	else
		RunService:UnbindFromRenderStep("RegisterAppMouse")
		if c then
			c:Enable()
		end
		local f = frozen
		if f and f.hum.Parent then
			f.hum.WalkSpeed, f.hum.JumpPower, f.hum.JumpHeight = f.speed, f.jump, f.height
		end
		frozen = nil
		cam.CameraType = if savedCamType and savedCamType ~= Enum.CameraType.Scriptable
			then savedCamType
			else Enum.CameraType.Custom
	end
end
closeBtn.Activated:Connect(function()
	setApp(false)
	RegisterRemote:FireServer({ op = "close" })
end)
player.CharacterAdded:Connect(function()
	setApp(false)
end)

local function onView(v: { [string]: any })
	draw(v)
	local mine = v.phase == "Paying" and v.operator == player.UserId
	if mine then
		drawApp(v)
	end
	setApp(mine)
end

RegisterRemote.OnClientEvent:Connect(onView)
draw({ phase = "Idle" })
RegisterRemote:FireServer({ op = "hello" })

return nil
