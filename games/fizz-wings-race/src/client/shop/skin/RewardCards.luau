--!strict
-- Reward panel, day cards, progress bar and the big button.

local UiKit = require(script.Parent.Parent.Parent.ui.UiKit)

export type Bar = { frame: Frame, fill: Frame, label: TextLabel }

export type Panel = { frame: Frame, from: TextLabel, to: TextLabel }

export type DayParts = {
	frame: Frame,
	name: TextLabel,
	icon: TextLabel,
	sub: TextLabel,
	mark: TextLabel,
	paint: (state: string) -> (),
	kind: (kind: string) -> (),
}

local Basics = require(script.Parent.Basics)
local Cards = require(script.Parent.Cards)

local RewardCards = {}

-- Big chunky button (Rebirth, Claim ...): gradient with a dark outline and a white stroked label; the caller recolours it with UiKit.SetGradient.
function RewardCards.bigButton(
	parent: Instance,
	ui: any,
	text: string,
	colors: { Color3 },
	size: UDim2,
	onClick: () -> ()
): (TextButton, TextLabel)
	local b = Instance.new("TextButton")
	b.Name = "Big"
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundColor3 = Color3.new(1, 1, 1)
	b.BorderSizePixel = 0
	b.Size = size
	b.Parent = parent
	Basics.corner(b, ui.ButtonCorner + 2)
	Basics.outline(b, ui.Ink, 3)
	Basics.gradient(b, colors[1], colors[2], 90)
	local label = Basics.text(b, ui, text, nil, 30)
	label.Name = "Label"
	label.Size = UDim2.new(1, -12, 1, -10)
	label.Position = UDim2.fromOffset(6, 5)
	UiKit.Press(b, onClick)
	return b, label
end

-- Orange progress bar with the label centred on it (Rebirth). The caller tweens fill.Size and recolours the fill with UiKit.SetGradient.
function RewardCards.bar(parent: Instance, ui: any, height: number, order: number): Bar
	local g = ui.Rebirth
	local f = Instance.new("Frame")
	f.Name = "Bar"
	f.LayoutOrder = order
	f.Size = UDim2.new(1, 0, 0, height)
	f.BackgroundColor3 = g.BarBack
	f.BorderSizePixel = 0
	f.Parent = parent
	Basics.corner(f, ui.BarCorner)
	Basics.outline(f, ui.Ink, 3)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.BorderSizePixel = 0
	fill.Parent = f
	Basics.corner(fill, ui.BarCorner)
	Basics.gradient(fill, g.BarFill[1], g.BarFill[2], 90)
	local label = Basics.text(f, ui, "", nil, 22)
	label.Name = "Label"
	label.Size = UDim2.new(1, -12, 1, -6)
	label.Position = UDim2.fromOffset(6, 3)
	label.ZIndex = 3
	return { frame = f, fill = fill, label = label }
end

-- Dark teal reward panel: small caption over "current -> next" (Rebirth: Fizz bar and Multiplier).
function RewardCards.rewardPanel(parent: Instance, ui: any, title: string, size: UDim2, order: number): Panel
	local g = ui.Rebirth
	local p = Instance.new("Frame")
	p.Name = "Reward"
	p.LayoutOrder = order
	p.Size = size
	p.BackgroundColor3 = Color3.new(1, 1, 1)
	p.BorderSizePixel = 0
	p.Parent = parent
	Basics.corner(p, ui.Corner)
	Basics.outline(p, ui.Ink, 3)
	Basics.gradient(p, g.PanelTop, g.PanelBottom, 90)
	local cap = Basics.text(p, ui, title, g.CaptionColor, 16)
	cap.Position = UDim2.fromScale(0, 0.06)
	cap.Size = UDim2.fromScale(1, 0.26)
	local from = Basics.text(p, ui, "", g.FromColor, 30)
	from.Position = UDim2.fromScale(0.03, 0.36)
	from.Size = UDim2.fromScale(0.4, 0.56)
	local arrow = Basics.text(p, ui, "→", nil, 28)
	arrow.Position = UDim2.fromScale(0.43, 0.36)
	arrow.Size = UDim2.fromScale(0.14, 0.56)
	local to = Basics.text(p, ui, "", g.ToColor, 34)
	to.Position = UDim2.fromScale(0.57, 0.36)
	to.Size = UDim2.fromScale(0.4, 0.56)
	return { frame = p, from = from, to = to }
end

-- Daily reward card: DAY n on top, 3D icon by reward kind, reward text under it, green check when claimed.
-- paint("done" | "today" | "later") recolours it; kind("Fizz" | "Wins" | "Boost" | "Pet") swaps the 3D icon. The controller keeps the text.
function RewardCards.dayCard(parent: Instance, ui: any, dayText: string, order: number, big: boolean): DayParts
	local d = ui.DailyCard
	local f = Instance.new("Frame")
	f.Name = "Day"
	f.LayoutOrder = order
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BorderSizePixel = 0
	f.Parent = parent
	Basics.corner(f, ui.Corner)
	Basics.outline(f, ui.Ink, 3)
	local later = if big then d.BigLater else d.Later
	local g = Basics.gradient(f, later[1], later[2], 90)
	Cards.shine(f, ui)
	local name = Basics.text(f, ui, dayText, nil, 20)
	name.Position = UDim2.fromScale(0, 0.03)
	name.Size = UDim2.fromScale(1, 0.2)
	local icon = Basics.text(f, ui, "", nil, 44)
	icon.Position = UDim2.fromScale(0, 0.24)
	icon.Size = UDim2.fromScale(1, 0.46)
	local sub = Basics.text(f, ui, "", d.SubColor, 18)
	sub.Position = UDim2.fromScale(0.02, 0.72)
	sub.Size = UDim2.fromScale(0.96, 0.25)
	local mark = Basics.text(f, ui, "✔", d.MarkColor, 60)
	mark.Name = "Mark"
	mark.Size = UDim2.fromScale(1, 1)
	mark.ZIndex = 4
	mark.Visible = false

	local holder: GuiObject? = nil
	local current = ""
	local state = "later"
	local function dim()
		local vf = if holder then holder:FindFirstChildOfClass("ViewportFrame") else nil
		if vf then
			vf.ImageTransparency = if state == "done" then 0.55 else 0
		end
	end
	return {
		frame = f,
		name = name,
		icon = icon,
		sub = sub,
		mark = mark,
		paint = function(s: string)
			state = s
			local colors = if s == "done" then d.Done elseif s == "today" then d.Today else later
			g.Color = ColorSequence.new(colors[1], colors[2])
			dim()
		end,
		kind = function(k: string)
			if k == current then
				return
			end
			current = k
			if holder then
				holder:Destroy()
				holder = nil
			end
			local def = d.Art[k]
			if def then
				local made = Basics.art(f, ui, def, "", 40)
				if made:IsA("Frame") then
					made.Position = UDim2.fromScale(0.1, 0.22)
					made.Size = UDim2.fromScale(0.8, 0.5)
					holder = made
				else
					made:Destroy()
				end
			end
			icon.Visible = holder == nil
			dim()
		end,
	}
end

return RewardCards
