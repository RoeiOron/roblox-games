--!strict
-- Shows a new player the next step, on the ground and on the screen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local InputText = require(ReplicatedStorage.SkyTree.Shared.logic.InputText) -- "Press E" -> "Tap" on phones
local player = Players.LocalPlayer

local GuideState = require(script.Parent.GuideState)
require(script.Parent.PlotFinder)
local NextStep = require(script.Parent.NextStep)
local GroundArrows = require(script.Parent.GroundArrows)
local Spotlight = require(script.Parent.Spotlight)

-- Main loop (20 Hz is plenty for arrows)
local accumulator = 0
RunService.Heartbeat:Connect(function(dt)
	accumulator += dt
	if accumulator < 0.05 then
		return
	end
	accumulator = 0
	local t = os.clock()

	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local goal = root and NextStep.currentGoal(root.Position)
	if goal then
		GroundArrows.drawArrows(GroundArrows.route(root.Position, goal.pos), t)
		GroundArrows.markerPart.Position = goal.pos + Vector3.new(0, 9 + math.sin(t * 4) * 1.2, 0)
		GroundArrows.marker.Enabled = true
		GroundArrows.goalLabel.Text = InputText.fix(goal.text)
		GroundArrows.goalLabel.Visible = true
	else
		GroundArrows.hideArrows()
		GroundArrows.marker.Enabled = false
		GroundArrows.goalLabel.Visible = false
	end

	local button, hint, tip = Spotlight.currentButtonHint()
	if button and button.Visible and button.Parent and button.Parent.Visible then
		local p, s = button.AbsolutePosition, button.AbsoluteSize
		local bounce = math.abs(math.sin(t * 5)) * 12
		if hint == "AutoPick" then
			-- the fruit panel hugs the right edge: point at the row from its LEFT, tip text left of the hand
			Spotlight.pointer.Text = "👉"
			Spotlight.pointer.AnchorPoint = Vector2.new(1, 0.5)
			Spotlight.pointer.Position = UDim2.fromOffset(p.X - 4 - bounce, p.Y + s.Y / 2)
			Spotlight.pointerTip.AnchorPoint = Vector2.new(1, 0.5)
			Spotlight.pointerTip.Position = UDim2.new(0, -4, 0.5, 0)
			Spotlight.pointerTip.TextXAlignment = Enum.TextXAlignment.Right
		else
			Spotlight.pointer.Text = "👇"
			Spotlight.pointer.AnchorPoint = Vector2.new(0.5, 1)
			Spotlight.pointer.Position = UDim2.fromOffset(p.X + s.X / 2, p.Y - 4 - bounce)
			Spotlight.pointerTip.AnchorPoint = Vector2.new(0.5, 1)
			Spotlight.pointerTip.Position = UDim2.new(0.5, 0, 0, 0)
			Spotlight.pointerTip.TextXAlignment = Enum.TextXAlignment.Center
		end
		Spotlight.pointerTip.Text = tip
		Spotlight.pointer.Visible = true
		if hint == "AutoPick" then
			-- the "Climb your tree!" line is the same lesson as this pointer, so only the pointer talks; the floor
			-- arrows to a tree fruit stay
			GroundArrows.goalLabel.Visible = false
		end
		Spotlight.showSpotlight(
			hint == "Grow" and Spotlight.growAffordable and not Spotlight.windowOpen() and button or nil,
			t
		)
	else
		Spotlight.pointer.Visible = false
		Spotlight.showSpotlight(nil, t)
	end
end)

-- Clicking the pointed button also counts as "seen"
task.spawn(function()
	local hud = player.PlayerGui:WaitForChild("SkyTreeHUD")
	for _, pair in { { "GrowButton", "Grow" } } do
		local b = hud:FindFirstChild(pair[1], true)
		while not b do
			task.wait(0.5)
			b = hud:FindFirstChild(pair[1], true)
		end
		b.Activated:Connect(function()
			local _, hint = Spotlight.currentButtonHint()
			if hint == pair[2] and Spotlight.growAffordable then -- (not yet: the Grow pointer stays until a real Grow)
				GuideState.markSeen(pair[2])
			end
		end)
	end
end)

return nil
