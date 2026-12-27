--!strict
-- The end-of-day report.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings) :: any
local UI = require(script.Parent.Parent.UI)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ReportRemote = Remotes:WaitForChild("Report") :: RemoteEvent

local HudParts = require(script.Parent.HudParts)

local DayReport = {}

-- End-of-day report
local report = UI.make(
	"Frame",
	{
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(620, 600),
		BackgroundColor3 = Color3.fromRGB(34, 44, 30),
		Visible = false,
	},
	HudParts.root
)
UI.freeMouse(report)
UI.make("UIStroke", { Thickness = 3, Color = Color3.fromRGB(120, 160, 105) }, report)
local reportTitle = HudParts.label(
	{
		Position = UDim2.fromOffset(0, 18),
		Size = UDim2.new(1, 0, 0, 50),
		TextSize = 40,
		TextXAlignment = Enum.TextXAlignment.Center,
		Text = "END OF DAY",
	},
	report
)
local reportBody = HudParts.label(
	{
		Position = UDim2.fromOffset(60, 90),
		Size = UDim2.new(1, -120, 0, 400),
		FontFace = HudParts.SEMI,
		TextSize = 28,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		RichText = true,
		Text = "",
	},
	report
)
local reportOk = UI.make(
	"TextButton",
	{
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24),
		Size = UDim2.fromOffset(220, 56),
		BackgroundColor3 = Color3.fromRGB(78, 110, 66),
		FontFace = HudParts.BOLD,
		TextSize = 26,
		TextColor3 = Color3.fromRGB(210, 245, 200),
		Text = "Continue",
	},
	report
)
UI.make(
	"UIStroke",
	{ Thickness = 2, Color = Color3.fromRGB(150, 190, 130), ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
	reportOk
)
reportOk.Activated:Connect(function()
	report.Visible = false
end)

ReportRemote.OnClientEvent:Connect(function(r: { [string]: number })
	reportTitle.Text = string.format("Day %d complete", r.day)
	local net = r.sales + r.fuel - r.spent
	local function row(name: string, value: string): string
		return string.format('%s <font color="#7AEC54">%s</font>', name, value)
	end
	reportBody.Text = table.concat({
		row("Shop sales:", Config.fmt(r.sales)),
		row("Fuel sales:", Config.fmt(r.fuel)),
		row("Spent:", Config.fmt(-r.spent)),
		row("Profit:", Config.fmt(net)),
		"",
		row("Customers served:", tostring(r.customers)),
		row("Didn't find a product:", tostring(r.notFound or 0)),
		row("Too expensive:", tostring(r.tooExpensive or 0)),
		row("Alien Points:", tostring(r.ap)),
	}, "\n") .. (if type((r :: any).next) == "string"
		then '\n\n<font color="#FFD060" size="23">' .. (r :: any).next .. "</font>"
		else "")
	report.Visible = true
end)

return DayReport
