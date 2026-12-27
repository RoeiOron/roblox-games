--!strict
-- UI: tiny builders shared by the client screens (one font, one palette, scale-based).

local UI = {}

UI.FONT = Enum.Font.Montserrat -- one font HUD
UI.FACE = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)
UI.MONO = Enum.Font.Code
UI.WHITE = Color3.new(1, 1, 1)
UI.INK = Color3.fromRGB(30, 30, 34)
UI.PANEL = Color3.fromRGB(22, 26, 32)
UI.GREEN = Color3.fromRGB(90, 220, 110)
UI.ALIEN = Color3.fromRGB(120, 255, 140)
UI.YELLOW = Color3.fromRGB(255, 205, 70)
UI.ORANGE = Color3.fromRGB(255, 150, 60)
UI.RED = Color3.fromRGB(235, 70, 60)
UI.BLUE = Color3.fromRGB(70, 120, 210)

function UI.make(className: string, props: { [string]: any }, parent: Instance?): any
	local inst = Instance.new(className)
	for k, v in props do
		(inst :: any)[k] = v
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

function UI.corner(parent: Instance, r: number?)
	UI.make("UICorner", { CornerRadius = UDim.new(r or 0.2, 0) }, parent)
end

function UI.text(props: { [string]: any }, parent: Instance, maxSize: number?): TextLabel
	local l = UI.make("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = UI.FACE,
		TextColor3 = UI.WHITE,
		TextScaled = true,
	}, parent)
	for k, v in props do
		(l :: any)[k] = v
	end
	UI.make("UITextSizeConstraint", { MaxTextSize = maxSize or 28 }, l)
	return l
end

function UI.button(label: string, color: Color3, parent: Instance, maxSize: number?): TextButton
	local b = UI.make("TextButton", {
		Text = label,
		FontFace = UI.FACE,
		TextScaled = true,
		TextColor3 = UI.WHITE,
		BackgroundColor3 = color,
		AutoButtonColor = true,
	}, parent)
	UI.corner(b, 0.22)
	UI.make(
		"UIStroke",
		{ Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Color3.new(0, 0, 0), Transparency = 0.4 },
		b
	)
	UI.make("UITextSizeConstraint", { MaxTextSize = maxSize or 26 }, b)
	UI.make(
		"UIPadding",
		{
			PaddingLeft = UDim.new(0.06, 0),
			PaddingRight = UDim.new(0.06, 0),
			PaddingTop = UDim.new(0.08, 0),
			PaddingBottom = UDim.new(0.08, 0),
		},
		b
	)
	return b
end

-- shift lock: while this popup is visible a Modal button frees the mouse (no need to leave shift lock to click it)
function UI.freeMouse(f: GuiObject)
	local b = Instance.new("TextButton")
	b.Name = "FreeMouse"
	b.Size = UDim2.fromOffset(0, 0)
	b.BackgroundTransparency = 1
	b.Text = ""
	b.Selectable = false
	b.Modal = f.Visible
	b.Parent = f
	f:GetPropertyChangedSignal("Visible"):Connect(function()
		b.Modal = f.Visible
	end)
end

function UI.panel(parent: Instance, size: UDim2, pos: UDim2, anchor: Vector2?): Frame
	local f = UI.make("Frame", {
		Size = size,
		Position = pos,
		AnchorPoint = anchor or Vector2.new(0.5, 0.5),
		BackgroundColor3 = UI.PANEL,
		BackgroundTransparency = 0.04,
		Visible = false,
	}, parent)
	UI.corner(f, 0.04)
	UI.make("UIStroke", { Thickness = 2, Color = UI.ALIEN, Transparency = 0.5 }, f)
	UI.freeMouse(f)
	return f
end

function UI.screen(name: string, order: number?): ScreenGui
	local pg = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	return UI.make(
		"ScreenGui",
		{
			Name = name,
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
			DisplayOrder = order or 0,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		},
		pg
	)
end

return UI
