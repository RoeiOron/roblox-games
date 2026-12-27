--!strict
-- The daily reward window.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)

local RewardsBasics = require(script.Parent.RewardsBasics)

local DailyReward = {}

function DailyReward.showDaily()
	local p = RewardsBasics.ctx.getProfile()
	local idx = p.DailyPending or 0
	if idx <= 0 or RewardsBasics.dailyPop then
		return
	end
	local pop = RewardsBasics.new(
		"Frame",
		{
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(20, 26, 40),
			BackgroundTransparency = 0.35,
			Active = true,
			ZIndex = 80,
			Parent = RewardsBasics.ctx.uiRoot,
		}
	)
	RewardsBasics.dailyPop = pop
	local box = RewardsBasics.new(
		"Frame",
		{
			Size = UDim2.fromOffset(460, 330),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = RewardsBasics.CENTER,
			BackgroundColor3 = Color3.fromRGB(226, 247, 239),
			ZIndex = 81,
			Parent = pop,
		}
	)
	RewardsBasics.corner(box, 22)
	RewardsBasics.new("UIStroke", { Thickness = 4, Color = RewardsBasics.GOLD, Parent = box })
	local k = RewardsBasics.ctx.uiRoot:FindFirstChildOfClass("UIScale")
	local sc = if k then k.Scale else 1
	RewardsBasics.new(
		"UIScale",
		{ Scale = math.min(1, (RewardsBasics.ctx.uiRoot.AbsoluteSize.X / sc - 20) / 460), Parent = box }
	)
	RewardsBasics.text(
		{
			Text = "DAILY REWARD",
			Size = UDim2.new(0.8, 0, 0, 40),
			Position = UDim2.new(0.5, 0, 0, 14),
			AnchorPoint = Vector2.new(0.5, 0),
			TextColor3 = RewardsBasics.GOLD,
			ZIndex = 82,
			Parent = box,
		},
		RewardsBasics.DARK
	)
	RewardsBasics.text(
		{
			Text = (p.Streak or 2) .. " DAYS IN A ROW!  COME BACK TOMORROW FOR MORE",
			Size = UDim2.new(0.9, 0, 0, 20),
			Position = UDim2.new(0.5, 0, 0, 56),
			AnchorPoint = Vector2.new(0.5, 0),
			TextColor3 = RewardsBasics.DARK,
			ZIndex = 82,
			Parent = box,
		},
		nil
	)
	local row = RewardsBasics.new(
		"Frame",
		{
			Size = UDim2.new(1, -24, 0, 130),
			Position = UDim2.new(0.5, 0, 0, 92),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundTransparency = 1,
			ZIndex = 82,
			Parent = box,
		}
	)
	RewardsBasics.new(
		"UIListLayout",
		{
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 6),
			Parent = row,
		}
	)
	for i, r in Config.DailyRewards do
		local on = i == idx
		local t = RewardsBasics.new(
			"Frame",
			{
				LayoutOrder = i,
				Size = UDim2.fromOffset(66, if on then 128 else 116),
				BackgroundColor3 = if on then RewardsBasics.WHITE else Color3.fromRGB(200, 225, 216),
				ZIndex = 83,
				Parent = row,
			}
		)
		RewardsBasics.corner(t, 12)
		RewardsBasics.new(
			"UIStroke",
			{
				Thickness = if on then 4 else 2,
				Color = if on then RewardsBasics.GREEN else Color3.fromRGB(160, 200, 186),
				Parent = t,
			}
		)
		RewardsBasics.text(
			{
				Text = "DAY " .. (i + 1),
				Size = UDim2.new(0.9, 0, 0, 18),
				Position = UDim2.new(0.5, 0, 0, 6),
				AnchorPoint = Vector2.new(0.5, 0),
				TextColor3 = RewardsBasics.DARK,
				ZIndex = 84,
				Parent = t,
			},
			nil
		)
		local ic = RewardsBasics.rewardIcon(t, r, 36)
		ic.Position = UDim2.new(0.5, 0, 0, 30)
		ic.AnchorPoint = Vector2.new(0.5, 0)
		ic.ZIndex = 84
		for _, c in ic:GetDescendants() do
			if c:IsA("GuiObject") then
				c.ZIndex = 84
			end
		end
		RewardsBasics.text(
			{
				Text = if r.kind == "Pack" then "BIG PACK" else (r.n .. ""),
				Size = UDim2.new(0.9, 0, 0, 20),
				Position = UDim2.new(0.5, 0, 0, 72),
				AnchorPoint = Vector2.new(0.5, 0),
				TextColor3 = RewardsBasics.DARK,
				Font = Enum.Font.GothamBold,
				ZIndex = 84,
				Parent = t,
			},
			nil
		)
		if i < idx then
			RewardsBasics.text(
				{
					Text = "\u{2713}",
					Size = UDim2.fromOffset(24, 24),
					Position = UDim2.new(0.5, 0, 1, -6),
					AnchorPoint = Vector2.new(0.5, 1),
					TextColor3 = RewardsBasics.GREEN,
					ZIndex = 84,
					Parent = t,
				},
				nil
			)
		end
	end
	local b = RewardsBasics.bigButton(
		"COLLECT",
		RewardsBasics.GREEN,
		{
			Size = UDim2.fromOffset(220, 60),
			Position = UDim2.new(0.5, 0, 1, -16),
			AnchorPoint = Vector2.new(0.5, 1),
			ZIndex = 85,
			Parent = box,
		}
	)
	b.Activated:Connect(function()
		RewardsBasics.ctx.R.Daily:FireServer()
		pop:Destroy()
		task.delay(3, function()
			RewardsBasics.dailyPop = nil
		end) -- the profile push clears DailyPending meanwhile
	end)
end

return DailyReward
