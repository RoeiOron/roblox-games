--!strict
-- The turning rainbow outline around a highlighted button. It only runs while its window is open.

local RainbowBorder: any = {}

-- Rainbow animation (one loop, only while the shop is open)
RainbowBorder.rainbows = {} :: { UIGradient }
local running = false
local token = 0
RainbowBorder.spinPerStep = 3 -- degrees per 1/15 s; set from ui.RainbowDegreesPerSecond when the first rainbow card is built

function RainbowBorder.rainbowSequence(ui: any): ColorSequence
	local colors: { Color3 } = ui.Rainbow
	local points: { ColorSequenceKeypoint } = {}
	local n = #colors
	for i, c in ipairs(colors) do
		table.insert(points, ColorSequenceKeypoint.new((i - 1) / n, c))
	end
	table.insert(points, ColorSequenceKeypoint.new(1, colors[1])) -- wraps round
	return ColorSequence.new(points)
end

function RainbowBorder.setActive(on: boolean)
	token += 1
	if not on then
		running = false
		return
	end
	if running then
		return
	end
	running = true
	local mine = token
	task.spawn(function()
		local step = 1 / 15
		while running and token == mine do
			for _, g in ipairs(RainbowBorder.rainbows) do
				if g.Parent then
					g.Rotation = (g.Rotation + RainbowBorder.spinPerStep) % 360
				end
			end
			task.wait(step)
		end
	end)
end

-- Rainbow outline that keeps turning (HUD "ONLY R$3" button): one gradient on the button's UIStroke, ~15 Hz.
function RainbowBorder.rainbowBorder(stroke: UIStroke, ui: any)
	if stroke:FindFirstChild("Rainbow") then
		return
	end
	stroke.Color = Color3.new(1, 1, 1) -- the gradient colours the stroke
	local g = Instance.new("UIGradient")
	g.Name = "Rainbow"
	g.Color = RainbowBorder.rainbowSequence(ui)
	g.Parent = stroke
	local step = ui.RainbowDegreesPerSecond / 15
	task.spawn(function()
		while g.Parent do
			g.Rotation = (g.Rotation + step) % 360
			task.wait(1 / 15)
		end
	end)
end

return RainbowBorder
