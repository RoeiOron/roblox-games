--!strict
-- ButtonFeedback: a gentle, global finishing layer. It never edits the game's own UI scripts.
-- 1) rounded corners on panels that have none   2) hover / press feedback on every button
-- Opt out on any GuiObject with the attribute NoPolish = true.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local HOVER = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local PRESS = TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local seen: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function optedOut(inst: Instance): boolean
	return inst:GetAttribute("NoPolish") == true
end

local function polishButton(btn: GuiButton)
	if seen[btn] or optedOut(btn) then
		return
	end
	seen[btn] = true
	if btn:FindFirstChildWhichIsA("UIScale") then
		return
	end
	local scale = Instance.new("UIScale")
	scale.Name = "PolishScale"
	scale.Scale = 1
	scale.Parent = btn
	local hovering = false
	btn.MouseEnter:Connect(function()
		hovering = true
		TweenService:Create(scale, HOVER, { Scale = 1.05 }):Play()
	end)
	btn.MouseLeave:Connect(function()
		hovering = false
		TweenService:Create(scale, HOVER, { Scale = 1 }):Play()
	end)
	btn.MouseButton1Down:Connect(function()
		TweenService:Create(scale, PRESS, { Scale = 0.94 }):Play()
	end)
	btn.MouseButton1Up:Connect(function()
		TweenService:Create(scale, PRESS, { Scale = hovering and 1.05 or 1 }):Play()
	end)
end

local function polishPanel(frame: Frame)
	if seen[frame] or optedOut(frame) then
		return
	end
	seen[frame] = true
	if frame:FindFirstChildWhichIsA("UICorner") then
		return
	end
	if frame.BackgroundTransparency > 0.95 then
		return
	end
	task.defer(function()
		if not frame.Parent then
			return
		end
		local size = frame.AbsoluteSize
		local screen = frame:FindFirstAncestorWhichIsA("ScreenGui") :: ScreenGui?
		local screenSize = screen and screen.AbsoluteSize or Vector2.new(1920, 1080)
		if size.X < 24 or size.Y < 24 then
			return
		end -- lines, dividers, bars
		if size.X >= screenSize.X * 0.96 and size.Y >= screenSize.Y * 0.96 then
			return
		end -- full-screen overlays
		local corner = Instance.new("UICorner")
		corner.Name = "PolishCorner"
		corner.CornerRadius = UDim.new(0, math.clamp(math.floor(math.min(size.X, size.Y) * 0.12), 6, 16))
		corner.Parent = frame
	end)
end

local function handle(inst: Instance)
	if inst:IsA("GuiButton") then
		polishButton(inst)
	elseif inst:IsA("Frame") then
		polishPanel(inst)
	end
end

for _, d in ipairs(playerGui:GetDescendants()) do
	handle(d)
end
playerGui.DescendantAdded:Connect(function(d)
	task.defer(handle, d)
end)

return nil
