--!strict
-- The buttons for the daily reward and the lucky wheel.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Shared.settings)

local RewardsBasics = require(script.Parent.rewards.RewardsBasics)
local LuckyWheel = require(script.Parent.rewards.LuckyWheel)
local DailyReward = require(script.Parent.rewards.DailyReward)

local Wheel = {}

function Wheel.init(c: any)
	RewardsBasics.ctx = c
	-- home button (top-left): the wheel, with a red dot when a spin is ready
	RewardsBasics.btn = RewardsBasics.new(
		"TextButton",
		{
			Text = "",
			AutoButtonColor = true,
			Visible = false,
			Size = UDim2.fromOffset(84, 84),
			Position = UDim2.new(0, 44, 0, 14),
			BackgroundColor3 = RewardsBasics.WHITE,
			ZIndex = 6,
			Parent = RewardsBasics.ctx.home,
		}
	)
	RewardsBasics.corner(RewardsBasics.btn, 42)
	RewardsBasics.new(
		"UIStroke",
		{
			Thickness = 3,
			Color = RewardsBasics.GOLD,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = RewardsBasics.btn,
		}
	)
	local ic = RewardsBasics.new(
		"ImageLabel",
		{
			Image = "rbxassetid://96950506078568",
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromScale(0.86, 0.86),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = RewardsBasics.CENTER,
			ZIndex = 7,
			Parent = RewardsBasics.btn,
		}
	)
	RewardsBasics.btnSub = RewardsBasics.text(
		{
			Text = "SPIN",
			Size = UDim2.fromOffset(120, 28),
			Position = UDim2.new(0.5, 0, 1, 4),
			AnchorPoint = Vector2.new(0.5, 0),
			ZIndex = 7,
			Parent = RewardsBasics.btn,
		},
		RewardsBasics.DARK
	)
	RewardsBasics.btnBadge = RewardsBasics.new(
		"Frame",
		{
			Visible = false,
			Size = UDim2.fromOffset(22, 22),
			Position = UDim2.new(1, 2, 0, -2),
			AnchorPoint = Vector2.new(1, 0),
			BackgroundColor3 = Color3.fromRGB(232, 52, 52),
			ZIndex = 8,
			Parent = RewardsBasics.btn,
		}
	)
	RewardsBasics.corner(RewardsBasics.btnBadge, 11)
	RewardsBasics.new("UIStroke", { Thickness = 2, Color = RewardsBasics.WHITE, Parent = RewardsBasics.btnBadge })
	RewardsBasics.text(
		{
			Text = "!",
			Size = UDim2.fromScale(0.8, 0.8),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = RewardsBasics.CENTER,
			ZIndex = 9,
			Parent = RewardsBasics.btnBadge,
		},
		nil
	)
	RewardsBasics.btn.Activated:Connect(LuckyWheel.openPopup)

	RewardsBasics.ctx.R.Spin.OnClientEvent:Connect(function(res: any)
		task.spawn(LuckyWheel.onSpinResult, res)
	end)
	RewardsBasics.ctx.R.Daily.OnClientEvent:Connect(function(res: any)
		if not res.pack then
			RewardsBasics.toast("+" .. res.text, RewardsBasics.GOLD)
		end
		RewardsBasics.ctx.sfx("coin", 1.1)
	end)
	RewardsBasics.ctx.R.Granted.OnClientEvent:Connect(
		function(what: any) -- a bought spin: spin right away if the wheel is open
			if typeof(what) == "table" and what.kind == "Spin" then
				task.delay(0.4, function()
					if RewardsBasics.overlay then
						LuckyWheel.doSpin()
					else
						RewardsBasics.toast("+1 SPIN!", RewardsBasics.GOLD)
					end
				end)
			end
		end
	)

	local wob = 0
	RunService.RenderStepped:Connect(function(dt: number)
		local show = RewardsBasics.unlocked()
			and RewardsBasics.ctx.menu.Visible
			and RewardsBasics.ctx.getActiveTab() == nil
			and RewardsBasics.ctx.getG() == nil
		RewardsBasics.btn.Visible = show
		if show then
			local free, played, spins, freeUsed = RewardsBasics.state()
			local ready = free or spins > 0
			RewardsBasics.btnBadge.Visible = ready
			wob += dt
			ic.Rotation = if ready then 12 * math.sin(wob * 3) else 0
			if ready then
				RewardsBasics.btnSub.Text = "SPIN!"
			elseif freeUsed then
				RewardsBasics.btnSub.Text = "TOMORROW"
			else
				RewardsBasics.btnSub.Text = RewardsBasics.clock(Config.Wheel.FreeAfter - played)
			end
		end
	end)
	-- popups that wait for a calm lobby (no battle, no pack reveal, no tutorial step)
	-- + journey analytics: tell the server which screen the player is on (only when it changes)
	local lastWhere = ""
	local function where(): string
		if RewardsBasics.ctx.getG() ~= nil then
			return "Battle"
		end
		if RewardsBasics.ctx.result.Visible then
			return "Result"
		end
		if RewardsBasics.ctx.packPop.Visible then
			return "PackReveal"
		end
		if RewardsBasics.dailyPop and RewardsBasics.dailyPop.Parent then
			return "Daily"
		end
		if RewardsBasics.overlay then
			return "Wheel"
		end
		if RewardsBasics.ctx.queue.Visible then
			return "Queue"
		end
		if RewardsBasics.ctx.tutBusy() then
			return "Tutorial"
		end
		local tab = RewardsBasics.ctx.getActiveTab()
		if tab == "Battle" then
			return "ModeMenu"
		end -- the FFA / Teams picker (not a battle)
		if tab == "Shop" or tab == "Squad" or tab == "Upgrades" or tab == "Stats" then
			return tab
		end
		return "Home"
	end
	task.spawn(function()
		while true do
			task.wait(0.5)
			local w = where()
			if w ~= lastWhere then
				lastWhere = w
				RewardsBasics.ctx.R.Where:FireServer(w)
			end
			local calm = RewardsBasics.ctx.menu.Visible
				and RewardsBasics.ctx.getG() == nil
				and not RewardsBasics.ctx.packPop.Visible
				and not RewardsBasics.ctx.result.Visible
				and not RewardsBasics.ctx.queue.Visible
				and not RewardsBasics.ctx.tutBusy()
			if calm then
				pcall(DailyReward.showDaily)
			end
			if RewardsBasics.overlay then
				pcall(LuckyWheel.refreshPopup)
			end
		end
	end)
end

return Wheel
