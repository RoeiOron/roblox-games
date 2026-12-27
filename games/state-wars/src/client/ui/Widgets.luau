--!strict
-- Small building blocks: labels, buttons, panels and icons.

local Theme = require(script.Parent.Theme)

local Widgets = {}

function Widgets.new(class: string, props: { [string]: any }): any
	local o = Instance.new(class)
	local parent = props.Parent
	for k, v in props do
		if k ~= "Parent" then
			(o :: any)[k] = v
		end
	end
	if parent then
		o.Parent = parent
	end
	return o
end
Widgets.CENTER = Vector2.new(0.5, 0.5)
function Widgets.label(props: { [string]: any }, strokeColor: Color3?): TextLabel
	props.BackgroundTransparency = 1
	props.Font = props.Font or Theme.FONT
	props.TextColor3 = props.TextColor3 or Theme.WHITE
	props.TextScaled = true
	local l = Widgets.new("TextLabel", props)
	if strokeColor ~= nil or props.TextColor3 == Theme.WHITE then
		Widgets.new("UIStroke", { Thickness = 2, Color = strokeColor or Theme.DARK, Parent = l })
	end
	return l
end
function Widgets.button(text: string, color: Color3, props: { [string]: any }): TextButton
	props.Text = text
	props.Font = Theme.FONT
	props.TextScaled = true
	props.TextColor3 = Theme.WHITE
	props.BackgroundColor3 = color
	props.AutoButtonColor = true
	local b = Widgets.new("TextButton", props)
	Widgets.new("UICorner", { CornerRadius = UDim.new(0, 12), Parent = b })
	Widgets.new(
		"UIStroke",
		{
			Thickness = 3,
			Color = color:Lerp(Theme.BLACK, 0.3),
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = b,
		}
	)
	Widgets.new("UITextSizeConstraint", { MaxTextSize = 30, Parent = b })
	Widgets.new(
		"UIPadding",
		{
			PaddingTop = UDim.new(0.14, 0),
			PaddingBottom = UDim.new(0.14, 0),
			PaddingLeft = UDim.new(0, 8),
			PaddingRight = UDim.new(0, 8),
			Parent = b,
		}
	)
	return b
end
function Widgets.panel(props: { [string]: any }): Frame
	props.BackgroundColor3 = props.BackgroundColor3 or Theme.WHITE
	local f = Widgets.new("Frame", props)
	Widgets.new("UICorner", { CornerRadius = UDim.new(0, 16), Parent = f })
	Widgets.new("UIStroke", { Thickness = 2, Color = Color3.fromRGB(215, 218, 225), Parent = f })
	return f
end

function Widgets.roundBox(props: { [string]: any }, radius: number?): Frame
	local f = Widgets.new("Frame", props)
	Widgets.new("UICorner", { CornerRadius = UDim.new(0, radius or 12), Parent = f })
	return f
end
-- simple padlock glyph
function Widgets.lockIcon(parent: Instance, size: number, color: Color3, pos: UDim2?)
	local holder = Widgets.new(
		"Frame",
		{
			Size = UDim2.fromOffset(size, size),
			Position = pos or UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Widgets.CENTER,
			BackgroundTransparency = 1,
			Parent = parent,
		}
	)
	local shackle = Widgets.new(
		"Frame",
		{
			Size = UDim2.fromScale(0.56, 0.6),
			Position = UDim2.fromScale(0.5, 0.05),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundTransparency = 1,
			Parent = holder,
		}
	)
	Widgets.new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = shackle })
	Widgets.new("UIStroke", { Thickness = math.max(2, size * 0.11), Color = color, Parent = shackle })
	local body = Widgets.roundBox(
		{
			Size = UDim2.fromScale(0.86, 0.52),
			Position = UDim2.fromScale(0.5, 1),
			AnchorPoint = Vector2.new(0.5, 1),
			BackgroundColor3 = color,
			Parent = holder,
		},
		math.floor(size * 0.12)
	)
	local hole = Widgets.new(
		"Frame",
		{
			Size = UDim2.fromScale(0.16, 0.34),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Widgets.CENTER,
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.25,
			Parent = body,
		}
	)
	Widgets.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = hole })
	return holder
end
function Widgets.coinIcon(parent: Instance, size: number, pos: UDim2)
	local c = Widgets.new(
		"Frame",
		{
			Size = UDim2.fromOffset(size, size),
			Position = pos,
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = Color3.fromRGB(250, 196, 40),
			Parent = parent,
		}
	)
	Widgets.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = c })
	Widgets.new("UIStroke", { Thickness = 2, Color = Color3.fromRGB(214, 140, 20), Parent = c })
	local inner = Widgets.new(
		"Frame",
		{
			Size = UDim2.fromScale(0.55, 0.55),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Widgets.CENTER,
			BackgroundTransparency = 1,
			Parent = c,
		}
	)
	Widgets.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = inner })
	Widgets.new("UIStroke", { Thickness = 2, Color = Color3.fromRGB(214, 140, 20), Parent = inner })
	return c
end

return Widgets
