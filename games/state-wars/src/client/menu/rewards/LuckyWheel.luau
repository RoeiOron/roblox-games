--!strict
-- The lucky wheel.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")
local Config = require(ReplicatedStorage.Shared.settings)

local RewardsBasics = require(script.Parent.RewardsBasics)

local LuckyWheel = {}

local starts: { number } = {} -- slice start angles (deg, clockwise from the top)
local widths: { number } = {}
do
	local total = 0
	for _, s in Config.Wheel.slices do
		total += s.w
	end
	local a = 0
	for i, s in Config.Wheel.slices do
		starts[i] = a
		widths[i] = s.w / total * 360
		a += widths[i]
	end
end
local function sliceAt(angle: number): number
	angle %= 360
	for i = #starts, 1, -1 do
		if angle >= starts[i] then
			return i
		end
	end
	return 1
end

local function buildDisc(parent: Instance): CanvasGroup
	local d = RewardsBasics.new(
		"CanvasGroup",
		{
			Size = UDim2.fromOffset(RewardsBasics.R_PX * 2, RewardsBasics.R_PX * 2),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = RewardsBasics.CENTER,
			BackgroundColor3 = RewardsBasics.WHITE,
			ZIndex = 63,
			Parent = parent,
		}
	)
	RewardsBasics.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = d })
	-- filled with thin spokes from the centre (a GUI has no pie shapes). GUI rotation turns a frame around its own
	-- middle, so each spoke is a see-through bar across the whole wheel with the colour in its top half only.
	local function spoke(width: number, angle: number, col: Color3, z: number)
		local bar = RewardsBasics.new(
			"Frame",
			{
				Size = UDim2.fromOffset(width, RewardsBasics.R_PX * 2 + 4),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = RewardsBasics.CENTER,
				Rotation = angle,
				BackgroundTransparency = 1,
				ZIndex = z,
				Parent = d,
			}
		)
		RewardsBasics.new(
			"Frame",
			{ Size = UDim2.fromScale(1, 0.5), BackgroundColor3 = col, BorderSizePixel = 0, ZIndex = z, Parent = bar }
		)
	end
	local STEP = 1.5
	local w = math.ceil(2 * RewardsBasics.R_PX * math.tan(math.rad(STEP / 2)) * 1.7)
	local a = STEP / 2
	while a < 360 do
		local i = sliceAt(a)
		local s = Config.Wheel.slices[i]
		local col = if i % 2 == 0 then s.color else s.color:Lerp(RewardsBasics.WHITE, 0.12)
		spoke(w, a, col, 63)
		a += STEP
	end
	for i, s in Config.Wheel.slices do
		-- white divider + the prize on each slice
		spoke(3, starts[i], RewardsBasics.WHITE, 64)
		local mid = starts[i] + widths[i] / 2
		local rad = math.rad(mid)
		local holder = RewardsBasics.new(
			"Frame",
			{
				Size = UDim2.fromOffset(64, 64),
				Position = UDim2.new(
					0.5,
					math.sin(rad) * RewardsBasics.R_PX * 0.66,
					0.5,
					-math.cos(rad) * RewardsBasics.R_PX * 0.66
				),
				AnchorPoint = RewardsBasics.CENTER,
				Rotation = if mid > 90 and mid < 270 then mid - 180 else mid,
				BackgroundTransparency = 1,
				ZIndex = 65,
				Parent = d,
			}
		) -- lower half flipped so it never reads upside down
		if s.kind == "Jackpot" then
			local st = RewardsBasics.text(
				{
					Text = "\u{2605}",
					Size = UDim2.fromOffset(30, 30),
					Position = UDim2.fromScale(0.5, 0.3),
					AnchorPoint = RewardsBasics.CENTER,
					Font = Enum.Font.BuilderSansBold,
					TextColor3 = RewardsBasics.GOLD,
					ZIndex = 66,
					Parent = holder,
				},
				nil
			)
			local _ = st
		else
			local ic = RewardsBasics.rewardIcon(holder, s, 28)
			ic.Position = UDim2.fromScale(0.5, 0.18)
			ic.AnchorPoint = Vector2.new(0.5, 0)
			ic.ZIndex = 66
			for _, c in ic:GetDescendants() do
				if c:IsA("GuiObject") then
					c.ZIndex = 66
				end
			end
			RewardsBasics.text(
				{
					Text = RewardsBasics.shortText(s),
					Size = UDim2.fromOffset(60, 20),
					Position = UDim2.fromScale(0.5, 0.66),
					AnchorPoint = RewardsBasics.CENTER,
					ZIndex = 66,
					Parent = holder,
				},
				RewardsBasics.DARK
			)
		end
	end
	return d
end

function LuckyWheel.refreshPopup()
	if
		not RewardsBasics.overlay
		or not RewardsBasics.statusLbl
		or not RewardsBasics.spinBtn
		or not RewardsBasics.buyBtn
	then
		return
	end
	local free, played, spins, freeUsed = RewardsBasics.state()
	if RewardsBasics.spinning then
		RewardsBasics.statusLbl.Text = "GOOD LUCK!"
	elseif free then
		RewardsBasics.statusLbl.Text = "FREE SPIN READY!"
	elseif spins > 0 then
		RewardsBasics.statusLbl.Text = spins .. " SPIN" .. (if spins > 1 then "S" else "") .. " READY"
	elseif freeUsed then
		RewardsBasics.statusLbl.Text = "Free spin used today - come back tomorrow!"
	else
		RewardsBasics.statusLbl.Text = "\u{23F1} " .. RewardsBasics.clock(Config.Wheel.FreeAfter - played)
	end
	local can = (free or spins > 0) and not RewardsBasics.spinning
	RewardsBasics.spinBtn.BackgroundColor3 = if can then RewardsBasics.GREEN else Color3.fromRGB(170, 180, 190)
	RewardsBasics.spinBtn.Text = if free then "FREE SPIN" else "SPIN"
	RewardsBasics.buyBtn.Visible = RewardsBasics.paidAllowed()
	RewardsBasics.buyBtn.Active = not RewardsBasics.spinning
end

local function closePopup()
	if RewardsBasics.overlay then
		RewardsBasics.overlay:Destroy()
	end
	RewardsBasics.overlay, RewardsBasics.disc, RewardsBasics.statusLbl, RewardsBasics.spinBtn, RewardsBasics.buyBtn =
		nil, nil, nil, nil, nil
	RewardsBasics.spinning = false
end

function LuckyWheel.doSpin()
	if RewardsBasics.spinning or not RewardsBasics.overlay then
		return
	end
	local free, _, spins = RewardsBasics.state()
	if not (free or spins > 0) then
		if RewardsBasics.paidAllowed() then
			MarketplaceService:PromptProductPurchase(RewardsBasics.player, Config.Wheel.product)
		end
		return
	end
	RewardsBasics.spinning = true
	LuckyWheel.refreshPopup()
	RewardsBasics.ctx.R.Spin:FireServer()
	local startRot = if RewardsBasics.disc then RewardsBasics.disc.Rotation else 0
	task.delay(6, function() -- no answer from the server: unlock the button again
		if RewardsBasics.spinning and RewardsBasics.disc and RewardsBasics.disc.Rotation == startRot then
			RewardsBasics.spinning = false
			LuckyWheel.refreshPopup()
		end
	end)
end

function LuckyWheel.openPopup()
	if RewardsBasics.overlay then
		return
	end
	local o = RewardsBasics.new(
		"TextButton",
		{
			Text = "",
			AutoButtonColor = false,
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(20, 26, 40),
			BackgroundTransparency = 0.35,
			ZIndex = 60,
			Parent = RewardsBasics.ctx.uiRoot,
		}
	)
	RewardsBasics.overlay = o
	local box = RewardsBasics.new(
		"Frame",
		{
			Size = UDim2.fromOffset(440, 620),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = RewardsBasics.CENTER,
			BackgroundColor3 = Color3.fromRGB(226, 247, 239),
			ZIndex = 61,
			Parent = o,
		}
	)
	RewardsBasics.corner(box, 22)
	RewardsBasics.new("UIStroke", { Thickness = 4, Color = RewardsBasics.GOLD, Parent = box })
	local fit = RewardsBasics.new("UIScale", { Parent = box })
	local function doFit()
		local s = RewardsBasics.ctx.uiRoot.AbsoluteSize
		local k = RewardsBasics.ctx.uiRoot:FindFirstChildOfClass("UIScale")
		local sc = if k then k.Scale else 1
		fit.Scale = math.min(1, (s.Y / sc - 30) / 620, (s.X / sc - 20) / 440)
	end
	doFit()
	RewardsBasics.text(
		{
			Text = "LUCKY WHEEL",
			Size = UDim2.new(0.8, 0, 0, 40),
			Position = UDim2.new(0.5, 0, 0, 12),
			AnchorPoint = Vector2.new(0.5, 0),
			TextColor3 = RewardsBasics.GOLD,
			ZIndex = 62,
			Parent = box,
		},
		RewardsBasics.DARK
	)
	local close = RewardsBasics.bigButton(
		"X",
		Color3.fromRGB(225, 70, 70),
		{
			Size = UDim2.fromOffset(42, 42),
			Position = UDim2.new(1, -10, 0, 10),
			AnchorPoint = Vector2.new(1, 0),
			ZIndex = 70,
			Parent = box,
		}
	)
	close.Activated:Connect(function()
		if not RewardsBasics.spinning then
			closePopup()
		end
	end)
	local area = RewardsBasics.new(
		"Frame",
		{
			Size = UDim2.fromOffset(RewardsBasics.R_PX * 2 + 24, RewardsBasics.R_PX * 2 + 24),
			Position = UDim2.new(0.5, 0, 0, 64),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = RewardsBasics.DARK,
			ZIndex = 62,
			Parent = box,
		}
	)
	RewardsBasics.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = area })
	for k = 0, 15 do -- rim lights
		local a = math.rad(k * 22.5)
		local dot = RewardsBasics.new(
			"Frame",
			{
				Size = UDim2.fromOffset(8, 8),
				Position = UDim2.new(
					0.5,
					math.sin(a) * (RewardsBasics.R_PX + 6),
					0.5,
					-math.cos(a) * (RewardsBasics.R_PX + 6)
				),
				AnchorPoint = RewardsBasics.CENTER,
				BackgroundColor3 = RewardsBasics.GOLD,
				ZIndex = 63,
				Parent = area,
			}
		)
		RewardsBasics.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = dot })
	end
	RewardsBasics.disc = buildDisc(area)
	local hub = RewardsBasics.bigButton(
		"SPIN",
		RewardsBasics.GREEN,
		{
			Size = UDim2.fromOffset(70, 70),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = RewardsBasics.CENTER,
			ZIndex = 68,
			Parent = area,
		}
	);
	(hub:FindFirstChildOfClass("UICorner") :: UICorner).CornerRadius = UDim.new(1, 0)
	hub.Activated:Connect(LuckyWheel.doSpin)
	local pointer = RewardsBasics.text(
		{
			Text = "\u{25BC}",
			Size = UDim2.fromOffset(44, 44),
			Position = UDim2.new(0.5, 0, 0, -16),
			AnchorPoint = Vector2.new(0.5, 0),
			Font = Enum.Font.BuilderSansBold,
			TextColor3 = Color3.fromRGB(232, 52, 52),
			ZIndex = 69,
			Parent = area,
		},
		RewardsBasics.WHITE
	)
	local _ = pointer
	RewardsBasics.statusLbl = RewardsBasics.text(
		{
			Text = "",
			Size = UDim2.new(0.9, 0, 0, 40),
			Position = UDim2.new(0.5, 30, 0, 394),
			AnchorPoint = Vector2.new(0.5, 0),
			TextColor3 = RewardsBasics.DARK,
			TextWrapped = true,
			ZIndex = 62,
			Parent = box,
		},
		nil
	)
	RewardsBasics.spinBtn = RewardsBasics.bigButton(
		"SPIN",
		RewardsBasics.GREEN,
		{
			Size = UDim2.fromOffset(190, 56),
			Position = UDim2.new(0.5, -100, 0, 438),
			AnchorPoint = Vector2.new(0.5, 0),
			ZIndex = 62,
			Parent = box,
		}
	);
	(RewardsBasics.spinBtn :: TextButton).Activated:Connect(LuckyWheel.doSpin)
	RewardsBasics.buyBtn = RewardsBasics.bigButton(
		"+1 SPIN  R$" .. Config.Wheel.robux,
		Color3.fromRGB(245, 166, 35),
		{
			Size = UDim2.fromOffset(190, 56),
			Position = UDim2.new(0.5, 100, 0, 438),
			AnchorPoint = Vector2.new(0.5, 0),
			ZIndex = 62,
			Parent = box,
		}
	);
	(RewardsBasics.buyBtn :: TextButton).Activated:Connect(function()
		if not RewardsBasics.spinning and RewardsBasics.paidAllowed() then
			MarketplaceService:PromptProductPurchase(RewardsBasics.player, Config.Wheel.product)
		end
	end)
	-- odds (required for random rewards bought with Robux)
	local total = 0
	for _, s in Config.Wheel.slices do
		total += s.w
	end
	local parts = {}
	for _, s in Config.Wheel.slices do
		parts[#parts + 1] = string.format(
			"%s %g%%",
			if s.kind == "Jackpot" then "JACKPOT (MEGA PACK + " .. s.n .. " GEMS)" else Config.RewardText(s),
			math.floor(s.w / total * 1000 + 0.5) / 10
		)
	end
	local odds = RewardsBasics.text(
		{
			Text = "CHANCES: " .. table.concat(parts, "  \u{00B7}  "),
			Size = UDim2.new(0.92, 0, 0, 92),
			Position = UDim2.new(0.5, 0, 0, 506),
			AnchorPoint = Vector2.new(0.5, 0),
			TextColor3 = Color3.fromRGB(90, 110, 130),
			TextWrapped = true,
			Font = Enum.Font.GothamBold,
			ZIndex = 62,
			Parent = box,
		},
		nil
	)
	RewardsBasics.new("UITextSizeConstraint", { MaxTextSize = 13, Parent = odds })
	LuckyWheel.refreshPopup()
end

function LuckyWheel.onSpinResult(res: any)
	if not RewardsBasics.disc then -- popup closed meanwhile: just give the result
		RewardsBasics.spinning = false
		RewardsBasics.toast("+" .. res.text, RewardsBasics.GOLD)
		if res.pack then
			RewardsBasics.ctx.queuePack(res.pack)
		end
		return
	end
	local d = RewardsBasics.disc :: CanvasGroup
	local i = res.index or 1
	local target = starts[i] + widths[i] * (0.5 + (math.random() - 0.5) * 0.6) -- somewhere inside the slice
	local cur = d.Rotation
	local goal = cur - (cur % 360) + 360 * 6 + (360 - target) -- the slice ends under the top pointer
	local tw = TweenService:Create(
		d,
		TweenInfo.new(4.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
		{ Rotation = goal }
	)
	local lastTick = cur
	local conn = RunService.RenderStepped:Connect(function()
		if math.abs(d.Rotation - lastTick) >= 18 then
			lastTick = d.Rotation
			RewardsBasics.ctx.sfx("click", 1.5, 0.25)
		end
	end)
	tw:Play()
	tw.Completed:Wait()
	conn:Disconnect()
	d.Rotation = goal % 360
	RewardsBasics.spinning = false
	if res.kind == "Jackpot" then
		RewardsBasics.ctx.sfx("win")
	else
		RewardsBasics.ctx.sfx("coin", 1.1)
	end
	if res.kind == "Jackpot" then
		RewardsBasics.toast("JACKPOT!!! +" .. res.n .. " GEMS", RewardsBasics.GOLD)
	elseif not res.pack then
		RewardsBasics.toast("YOU WON " .. res.text .. "!", RewardsBasics.WHITE)
	end -- a pack shows its own reveal
	LuckyWheel.refreshPopup()
	if res.pack then
		task.wait(1.2)
		closePopup()
		RewardsBasics.ctx.queuePack(res.pack)
	end
end

return LuckyWheel
