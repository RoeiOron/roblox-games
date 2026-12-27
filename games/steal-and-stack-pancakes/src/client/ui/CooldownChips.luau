--!strict
-- Small countdowns above the hotbar for gear that is recharging. Pans recharge too fast to need one.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local GearSettings = require(Shared.settings.Gear)

local Client = script.Parent.Parent
local GearInput = require(Client.input.GearInput)
local Screen = require(Client.ui.Screen)
local Theme = require(Client.ui.Theme)
local Widgets = require(Client.ui.Widgets)

local CooldownChips = {}

local LONG_COOLDOWN = 3
local chips: { [string]: TextLabel } = {}

local function refresh(row: Frame)
	for _, gear in ipairs(GearSettings.List) do
		local left = GearInput.cooldownLeft(gear)
		local chip = chips[gear.key]
		if gear.kind ~= "pan" and gear.cooldown >= LONG_COOLDOWN and left > 0 then
			if not chip then
				chip = Widgets.label(
					row,
					"CD_" .. gear.key,
					"",
					UDim2.fromOffset(78, 28),
					UDim2.new(),
					17,
					Theme.CREAM,
					Enum.TextXAlignment.Center
				)
				chip.BackgroundTransparency = 0.25
				chip.BackgroundColor3 = Theme.BROWN
				Widgets.corner(chip, 8)
				chips[gear.key] = chip
			end
			chip.Text = ("%s %ds"):format(gear.icon, math.ceil(left))
		elseif chip then
			chip:Destroy()
			chips[gear.key] = nil
		end
	end
end

function CooldownChips.init()
	local row = Instance.new("Frame")
	row.Name = "Cooldowns"
	row.AnchorPoint = Vector2.new(0.5, 1)
	row.Position = UDim2.new(0.5, 0, 1, -84)
	row.Size = UDim2.fromOffset(520, 30)
	row.BackgroundTransparency = 1
	row.Parent = Screen.gui
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, 6)
	layout.Parent = row
	task.spawn(function()
		while true do
			task.wait(0.1)
			refresh(row)
		end
	end)
end

return CooldownChips
