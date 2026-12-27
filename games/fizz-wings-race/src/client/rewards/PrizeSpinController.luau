--!strict
-- Prize wheel UI for the race winner: a slot-style strip in the top third of the screen (never the
-- centre). The server decides the prize (PrizeSpinOffer {tiles, winner, token}); this only animates
-- and presses CLAIM (PrizeSpinClaim token).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config: any = require(ReplicatedStorage.Shared.settings)
local PS: any = require(ReplicatedStorage.Shared.settings.features.PrizeSpinConfig)
local FONT = Font.new(Config.UiStyle.Font, Enum.FontWeight.Heavy) -- one font across every menu

local PrizeSpinController = { Priority = 96 }

local TILE_W = 120
local TILE_GAP = 8
local STEP = TILE_W + TILE_GAP

local gui: ScreenGui? = nil
local activeToken = 0

local function close()
	if gui then
		gui:Destroy()
		gui = nil
	end
end

local function makeTile(parent: Instance, tile: any, index: number)
	local f = Instance.new("Frame")
	f.Size = UDim2.new(0, TILE_W, 1, -12)
	f.Position = UDim2.new(0, (index - 1) * STEP, 0, 6)
	f.BackgroundColor3 = PS.TierColors[tile.tier] or Color3.fromRGB(120, 170, 230)
	f.BorderSizePixel = 0
	f.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = f
	local s = Instance.new("UIStroke")
	s.Color = Color3.fromRGB(20, 20, 40)
	s.Thickness = 3
	s.Parent = f
	local icon = Instance.new("TextLabel")
	icon.BackgroundTransparency = 1
	icon.Size = UDim2.new(1, 0, 0.5, 0)
	icon.FontFace = FONT
	icon.TextScaled = true
	icon.Text = tile.icon
	icon.Parent = f
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.new(0, 4, 0.5, 0)
	label.Size = UDim2.new(1, -8, 0.5, -4)
	label.FontFace = FONT
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Text = tile.label
	label.Parent = f
	local ls = Instance.new("UIStroke")
	ls.Thickness = 2
	ls.Color = Color3.fromRGB(20, 20, 40)
	ls.Parent = label
end

local function show(offer: any)
	close()
	activeToken = offer.token
	local tiles: { any } = offer.tiles
	local winnerTile: any
	for _, t in ipairs(tiles) do
		if t.id == offer.winner then
			winnerTile = t
		end
	end
	if not winnerTile then
		return
	end

	local g = Instance.new("ScreenGui")
	g.Name = "PrizeSpinUI"
	g.ResetOnSpawn = false
	g.DisplayOrder = 40
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = g

	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 0)
	card.Position = UDim2.new(0.5, 0, 0, 70)
	card.Size = UDim2.new(0, 560, 0, 250)
	card.BackgroundColor3 = Color3.fromRGB(35, 30, 60)
	card.BorderSizePixel = 0
	card.Parent = g
	local cc = Instance.new("UICorner")
	cc.CornerRadius = UDim.new(0, 16)
	cc.Parent = card
	local cs = Instance.new("UIStroke")
	cs.Color = Color3.fromRGB(255, 200, 60)
	cs.Thickness = 4
	cs.Parent = card
	local scale = Instance.new("UIScale")
	scale.Parent = card

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.new(0, 10, 0, 8)
	title.Size = UDim2.new(1, -20, 0, 34)
	title.FontFace = FONT
	title.TextSize = 28
	title.TextColor3 = Color3.fromRGB(255, 215, 80)
	title.Text = PS.Ui.Title
	title.Parent = card

	local window = Instance.new("Frame")
	window.Position = UDim2.new(0, 14, 0, 50)
	window.Size = UDim2.new(1, -28, 0, 120)
	window.BackgroundColor3 = Color3.fromRGB(20, 18, 38)
	window.BorderSizePixel = 0
	window.ClipsDescendants = true
	window.Parent = card
	local wc = Instance.new("UICorner")
	wc.CornerRadius = UDim.new(0, 12)
	wc.Parent = window

	-- strip: random tiles, the winner at WinnerIndex
	local strip = Instance.new("Frame")
	strip.BackgroundTransparency = 1
	strip.Size = UDim2.new(0, PS.StripTiles * STEP, 1, 0)
	strip.Parent = window
	local rng = Random.new()
	for i = 1, PS.StripTiles do
		local t = if i == PS.WinnerIndex then winnerTile else tiles[rng:NextInteger(1, #tiles)]
		makeTile(strip, t, i)
	end

	local pointer = Instance.new("Frame")
	pointer.AnchorPoint = Vector2.new(0.5, 0)
	pointer.Position = UDim2.new(0.5, 0, 0, 0)
	pointer.Size = UDim2.new(0, 4, 1, 0)
	pointer.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	pointer.BorderSizePixel = 0
	pointer.ZIndex = 5
	pointer.Parent = window

	local button = Instance.new("TextButton")
	button.AnchorPoint = Vector2.new(0.5, 1)
	button.Position = UDim2.new(0.5, 0, 1, -12)
	button.Size = UDim2.new(0, 200, 0, 46)
	button.BackgroundColor3 = Color3.fromRGB(70, 200, 90)
	button.BorderSizePixel = 0
	button.FontFace = FONT
	button.TextSize = 26
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Text = PS.Ui.Spinning
	button.AutoButtonColor = false
	button.Parent = card
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(0, 10)
	bc.Parent = button

	-- start: tile WinnerIndex centred under the pointer at the end; begin ~20 tiles earlier
	local windowW = 560 - 28
	local endX = windowW / 2 - ((PS.WinnerIndex - 1) * STEP + TILE_W / 2)
	local startX = endX + 22 * STEP
	strip.Position = UDim2.new(0, startX, 0, 0)
	local reduced = Players.LocalPlayer:GetAttribute("ReducedMotion") == true
	local token = offer.token
	local function reveal()
		if activeToken ~= token or not g.Parent then
			return
		end
		button.Text = PS.Ui.Claim
		button.AutoButtonColor = true
		local pop = TweenService:Create(
			scale,
			TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = 1.08 }
		)
		pop:Play()
		pop.Completed:Connect(function()
			TweenService:Create(scale, TweenInfo.new(0.15), { Scale = 1 }):Play()
		end)
		title.Text = winnerTile.label
		local claimed = false
		local function claim()
			if claimed then
				return
			end
			claimed = true
			ReplicatedStorage.Remotes.PrizeSpinClaim:FireServer(token)
			task.delay(0.2, function()
				if activeToken == token then
					close()
				end
			end)
		end
		button.Activated:Connect(claim)
		task.delay(PS.AutoClaimSeconds, claim)
	end
	if reduced then
		strip.Position = UDim2.new(0, endX, 0, 0)
		reveal()
	else
		local tween = TweenService:Create(
			strip,
			TweenInfo.new(PS.SpinSeconds, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
			{ Position = UDim2.new(0, endX, 0, 0) }
		)
		tween:Play()
		tween.Completed:Connect(reveal)
	end
end

function PrizeSpinController:Init() end

function PrizeSpinController:Start()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("PrizeSpinOffer") :: RemoteEvent
	remote.OnClientEvent:Connect(show)
end

return PrizeSpinController
