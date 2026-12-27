--!strict
-- FuelScreen: shown while your nozzle is in a car.
--   pick the fuel type the driver asked for -> HOLD the trigger until the green bar
--   reaches the line -> DETACH. Works with touch (hold the button) and mouse.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Game" then
	return nil -- lobby server: this script only runs at the gas station
end

local Config = require(ReplicatedStorage.Shared.settings) :: any
local UI = require(script.Parent.UI)
local FuelRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Fuel") :: RemoteEvent

local gui = UI.screen("FuelUI", 4)
local win = UI.panel(gui, UDim2.fromScale(0.42, 0.42), UDim2.fromScale(0.5, 0.97), Vector2.new(0.5, 1))
win.BackgroundColor3 = Color3.fromRGB(26, 28, 34)
UI.make("UISizeConstraint", { MinSize = Vector2.new(320, 230), MaxSize = Vector2.new(620, 380) }, win)

local want = UI.text({ Position = UDim2.fromScale(0.04, 0.03), Size = UDim2.fromScale(0.92, 0.13), Text = "" }, win, 24)
local types = UI.make(
	"Frame",
	{ Position = UDim2.fromScale(0.04, 0.18), Size = UDim2.fromScale(0.92, 0.2), BackgroundTransparency = 1 },
	win
)
UI.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0.02, 0) }, types)
local typeBtns: { [string]: TextButton } = {}
local track = UI.make(
	"Frame",
	{
		Position = UDim2.fromScale(0.04, 0.43),
		Size = UDim2.fromScale(0.92, 0.12),
		BackgroundColor3 = Color3.fromRGB(50, 52, 58),
	},
	win
)
UI.corner(track, 0.4)
local fill = UI.make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = UI.GREEN }, track)
UI.corner(fill, 0.4)
local line = UI.make(
	"Frame",
	{
		Size = UDim2.new(0, 3, 1.4, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.8, 0.5),
		BackgroundColor3 = UI.WHITE,
	},
	track
)
local litres = UI.text(
	{ Position = UDim2.fromScale(0.04, 0.56), Size = UDim2.fromScale(0.92, 0.1), Font = UI.MONO, Text = "" },
	win,
	20
)
local hold = UI.button("HOLD TO PUMP", Color3.fromRGB(200, 110, 40), win, 26)
hold.Position = UDim2.fromScale(0.04, 0.7)
hold.Size = UDim2.fromScale(0.5, 0.27)
-- DETACH: big and red so it's an easy thumb target on phones
local detach = UI.button("✋ DETACH", Color3.fromRGB(190, 55, 55), win, 26)
detach.AnchorPoint = Vector2.new(1, 0)
detach.Position = UDim2.fromScale(0.96, 0.7)
detach.Size = UDim2.fromScale(0.4, 0.27)

local pump = 0
local holding = false
local lockedTo: string? = nil -- the first-day cars: only the fuel the driver wants can be picked

for _, ft in Config.FuelTypes do
	local info = Config.FuelInfo[ft]
	local b = UI.button(ft, info.color, types, 24)
	b.Size = UDim2.fromScale(0.235, 1)
	b.Activated:Connect(function()
		if lockedTo and lockedTo ~= ft then
			return
		end
		FuelRemote:FireServer({ op = "select", pump = pump, ft = ft })
	end)
	typeBtns[ft] = b
end

-- release ALWAYS tells the server to stop (a state update arriving mid-hold used to clear `holding`, so letting go
-- sent nothing and the pump kept running until the next press)
local function setHold(on: boolean)
	if on and holding then
		return
	end
	holding = on
	FuelRemote:FireServer({ op = "hold", pump = pump, on = on })
end
hold.MouseButton1Down:Connect(function()
	setHold(true)
end)
hold.MouseButton1Up:Connect(function()
	setHold(false)
end)
hold.MouseLeave:Connect(function()
	if holding then
		setHold(false)
	end
end)
-- letting go anywhere on the screen stops too
game:GetService("UserInputService").InputEnded:Connect(function(input)
	if
		holding
		and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch)
	then
		setHold(false)
	end
end)
detach.Activated:Connect(function()
	setHold(false)
	FuelRemote:FireServer({ op = "detach", pump = pump })
end)

FuelRemote.OnClientEvent:Connect(function(v: { [string]: any })
	if not v.open then
		win.Visible = false
		holding = false
		return
	end
	win.Visible = true
	pump = v.pump
	local info = Config.FuelInfo[v.want]
	want.Text = string.format("Driver wants: %s · %d L", if info then info.name else v.want, v.target)
	lockedTo = if v.guided then v.want else nil
	for ft, b in typeBtns do
		local selected = v.selected == ft
		local locked = lockedTo ~= nil and lockedTo ~= ft
		b.Text = if locked
			then string.format("🔒 %s", ft)
			else string.format("%s\n%dL", ft, math.floor(v.tanks[ft] or 0))
		b.AutoButtonColor = not locked
		b.BackgroundTransparency = if locked then 0.85 elseif selected then 0 else 0.55
		local stroke = b:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Color = if selected then UI.WHITE else Color3.new(0, 0, 0)
			stroke.Thickness = if selected then 4 else 2
		end
	end
	-- bar scale: target sits at 80% so slight overfill is visible
	local max = v.target / 0.8
	fill.Size = UDim2.fromScale(math.clamp(v.dispensed / max, 0, 1), 1)
	fill.BackgroundColor3 = if v.dispensed >= v.target then UI.GREEN else UI.YELLOW
	line.Position = UDim2.fromScale(0.8, 0.5)
	litres.Text =
		string.format("%.1f / %d L%s", v.dispensed, v.target, if v.selected then "" else "  — pick a fuel type")
	hold.TextTransparency = if v.selected then 0 else 0.5
	-- the first-day car: say exactly what to press next
	if v.guided then
		litres.Text = if not v.selected
			then ("👆 Tap " .. tostring(v.want) .. " (what the driver wants)")
			elseif v.dispensed < v.target then string.format(
				"👇 HOLD to pump: %.1f / %d L",
				v.dispensed,
				v.target
			)
			else "✅ Full! Press DETACH →"
	end
	detach.BackgroundTransparency = if v.guided and v.dispensed < v.target * 0.95 then 0.7 else 0
	-- the player's own press / release decides; if the server still thinks we're pumping after we let go, tell it again
	if v.holding and not holding then
		FuelRemote:FireServer({ op = "hold", pump = pump, on = false })
	end
end)

return nil
