--!strict
-- The screen an egg hatches on: egg, cracks, light and the result.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit) -- shared window look
local player = Players.LocalPlayer

local PetCards = require(script.Parent.PetCards)
local PetPictures = require(script.Parent.PetPictures)
local PetWindow = require(script.Parent.PetWindow)

local HatchStage: any = {}

-- HATCH REVEAL  (server -> "Hatch")
--   1 egg : (eggKey, helperKey)          the 3D egg wobbles, cracks, POPS, the helper appears
--   many  : (eggKey, {keys}, {newKinds})  the same egg show (with "x10"), then a SUMMARY screen
--                                         with every kind you got, how many, and NEW! tags
-- It can't be skipped: while it plays, taps do nothing and the keys that could skip it or move
-- you on (E, Space, Enter, gamepad A/B/X/Y) are swallowed, and the E prompts are switched off.
-- You can close it only after the result has been on screen for Config.HatchReveal.MinShowSeconds.
-- Hatches that arrive while one is playing wait in a queue (none get lost).
HatchStage.HR = Config.HatchReveal
HatchStage.eggModels = ReplicatedStorage.SkyTree:FindFirstChild("EggModels")

HatchStage.reveal = Instance.new("ScreenGui")
HatchStage.reveal.Name = "SkyTreeHatch"
HatchStage.reveal.ResetOnSpawn = false
HatchStage.reveal.DisplayOrder = 40
HatchStage.reveal.IgnoreGuiInset = true
HatchStage.reveal.Enabled = false
HatchStage.reveal.Parent = player.PlayerGui
-- dark backdrop; it's also the "tap to continue" target (ignored until the result is shown)
local dim = Instance.new("TextButton")
dim.Name = "Backdrop"
dim.Text = ""
dim.AutoButtonColor = false
dim.Size = UDim2.fromScale(1, 1)
dim.BackgroundColor3 = Color3.new(0, 0, 0)
dim.BackgroundTransparency = 0.3
dim.Parent = HatchStage.reveal
HatchStage.stage = Instance.new("Frame") -- everything is laid out inside a square that fits the screen
HatchStage.stage.AnchorPoint = Vector2.new(0.5, 0.5)
HatchStage.stage.Position = UDim2.fromScale(0.5, 0.47)
HatchStage.stage.Size = UDim2.fromScale(0.8, 0.8)
HatchStage.stage.BackgroundTransparency = 1
HatchStage.stage.Parent = HatchStage.reveal
local ar = Instance.new("UIAspectRatioConstraint")
ar.AspectRatio = 1
ar.Parent = HatchStage.stage
-- sunburst behind the helper: 12 long thin beams that turn slowly
HatchStage.rays = Instance.new("Frame")
HatchStage.rays.AnchorPoint = Vector2.new(0.5, 0.5)
HatchStage.rays.Position = UDim2.fromScale(0.5, 0.45)
HatchStage.rays.Size = UDim2.fromScale(1, 1)
HatchStage.rays.BackgroundTransparency = 1
HatchStage.rays.Visible = false
HatchStage.rays.Parent = HatchStage.stage
HatchStage.beams = {}
for i = 1, 12 do
	local b = Instance.new("Frame")
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.fromScale(0.5, 0.5)
	b.Size = UDim2.fromScale(0.07, 1.3)
	b.BackgroundColor3 = Color3.new(1, 1, 1)
	b.BackgroundTransparency = 0.55
	b.BorderSizePixel = 0
	b.Rotation = i * 15
	b.Parent = HatchStage.rays
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = b
	HatchStage.beams[i] = b
end
HatchStage.glow = Instance.new("Frame")
HatchStage.glow.AnchorPoint = Vector2.new(0.5, 0.5)
HatchStage.glow.Position = UDim2.fromScale(0.5, 0.5)
HatchStage.glow.Size = UDim2.fromScale(0.55, 0.55)
HatchStage.glow.BackgroundColor3 = Color3.new(1, 1, 1)
HatchStage.glow.BackgroundTransparency = 0.6
HatchStage.glow.Parent = HatchStage.rays
PetCards.corner(HatchStage.glow, 400)

-- THE EGG: the cartoon 3D egg (ReplicatedStorage.SkyTree.EggModels.<EggKey>) in a ViewportFrame.
-- Wobbling = turning the picture (cheap). A soft shadow sits under it.
HatchStage.EGG_SIZE = UDim2.fromScale(0.46, 0.56)
HatchStage.EGG_ASPECT = 0.46 / 0.56
HatchStage.eggShadow = Instance.new("Frame")
HatchStage.eggShadow.AnchorPoint = Vector2.new(0.5, 0.5)
HatchStage.eggShadow.Position = UDim2.fromScale(0.5, 0.73)
HatchStage.eggShadow.Size = UDim2.fromScale(0.26, 0.045)
HatchStage.eggShadow.BackgroundColor3 = Color3.new(0, 0, 0)
HatchStage.eggShadow.BackgroundTransparency = 0.55
HatchStage.eggShadow.Visible = false
HatchStage.eggShadow.Parent = HatchStage.stage
PetCards.corner(HatchStage.eggShadow, 200)
HatchStage.eggVF = Instance.new("ViewportFrame")
HatchStage.eggVF.Name = "Egg"
HatchStage.eggVF.AnchorPoint = Vector2.new(0.5, 0.5)
HatchStage.eggVF.Position = UDim2.fromScale(0.5, 0.45)
HatchStage.eggVF.Size = HatchStage.EGG_SIZE
HatchStage.eggVF.BackgroundTransparency = 1
HatchStage.eggVF.Ambient = PetCards.rgb(195, 195, 205)
HatchStage.eggVF.LightColor = PetCards.rgb(255, 250, 240)
HatchStage.eggVF.LightDirection = Vector3.new(-0.6, -1, 0.8)
HatchStage.eggVF.ZIndex = 3
HatchStage.eggVF.Visible = false
HatchStage.eggVF.Parent = HatchStage.stage
HatchStage.eggCam = Instance.new("Camera")
HatchStage.eggCam.FieldOfView = 30
HatchStage.eggCam.Parent = HatchStage.eggVF
HatchStage.eggVF.CurrentCamera = HatchStage.eggCam
-- (no model for an egg = a plain colored oval, so a missing model never breaks hatching)
HatchStage.fallbackEgg = Instance.new("Frame")
HatchStage.fallbackEgg.AnchorPoint = Vector2.new(0.5, 0.5)
HatchStage.fallbackEgg.Position = UDim2.fromScale(0.5, 0.5)
HatchStage.fallbackEgg.Size = UDim2.fromScale(0.62, 0.8)
HatchStage.fallbackEgg.ZIndex = 3
HatchStage.fallbackEgg.Visible = false
HatchStage.fallbackEgg.Parent = HatchStage.eggVF
PetCards.corner(HatchStage.fallbackEgg, 200)
PetCards.stroke(HatchStage.fallbackEgg, PetCards.INK, 5)

-- CRACKS: zigzag lines in a 300x360 box over the egg; one more set after each wobble round
HatchStage.cracks = Instance.new("Frame")
HatchStage.cracks.AnchorPoint = Vector2.new(0.5, 0.5)
HatchStage.cracks.Position = HatchStage.eggVF.Position
HatchStage.cracks.Size = UDim2.fromOffset(300, 360)
HatchStage.cracks.BackgroundTransparency = 1
HatchStage.cracks.ZIndex = 4
HatchStage.cracks.Parent = HatchStage.stage
HatchStage.crackScale = Instance.new("UIScale")
HatchStage.crackScale.Parent = HatchStage.cracks
local CRACKS = { -- each round: a list of zigzag lines (points in the 300x360 box)
	{ { { 150, 78 }, { 138, 104 }, { 158, 130 }, { 142, 160 } } },
	{ { { 84, 192 }, { 106, 174 }, { 128, 196 }, { 150, 174 }, { 172, 198 }, { 194, 174 }, { 216, 192 } } },
	{
		{ { 158, 130 }, { 184, 142 }, { 200, 132 } },
		{ { 128, 196 }, { 120, 226 }, { 134, 252 } },
		{ { 194, 174 }, { 208, 206 } },
	},
}
HatchStage.crackGroups = {}
for round, lines in CRACKS do
	local grp = Instance.new("Frame")
	grp.Size = UDim2.fromScale(1, 1)
	grp.BackgroundTransparency = 1
	grp.Visible = false
	grp.ZIndex = 4
	grp.Parent = HatchStage.cracks
	for _, pts in lines do
		for i = 1, #pts - 1 do
			local a, b = Vector2.new(pts[i][1], pts[i][2]), Vector2.new(pts[i + 1][1], pts[i + 1][2])
			local seg = Instance.new("Frame")
			seg.AnchorPoint = Vector2.new(0.5, 0.5)
			seg.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
			seg.Size = UDim2.fromOffset((b - a).Magnitude + 5, 6)
			seg.Rotation = math.deg(math.atan2(b.Y - a.Y, b.X - a.X))
			seg.BackgroundColor3 = PetCards.rgb(45, 28, 20)
			seg.BorderSizePixel = 0
			seg.ZIndex = 4
			seg.Parent = grp
			PetCards.corner(seg, 3)
		end
	end
	HatchStage.crackGroups[round] = grp
end

-- "x10" on a multi-hatch
HatchStage.countLabel = PetCards.label(
	HatchStage.stage,
	"",
	UDim2.fromScale(0.36, 0.11),
	UDim2.fromScale(0.58, 0.64),
	72,
	PetCards.rgb(255, 230, 70)
)
HatchStage.countLabel.Rotation = -10
HatchStage.countLabel.ZIndex = 6

HatchStage.flash = Instance.new("Frame")
HatchStage.flash.Size = UDim2.fromScale(1, 1)
HatchStage.flash.BackgroundColor3 = Color3.new(1, 1, 1)
HatchStage.flash.BackgroundTransparency = 1
HatchStage.flash.ZIndex = 10
HatchStage.flash.Parent = HatchStage.reveal
HatchStage.petHolder = Instance.new("Frame")
HatchStage.petHolder.BackgroundTransparency = 1
HatchStage.petHolder.AnchorPoint = Vector2.new(0.5, 0.5)
HatchStage.petHolder.Position = UDim2.fromScale(0.5, 0.42)
HatchStage.petHolder.Size = UDim2.fromScale(0.72, 0.72)
HatchStage.petHolder.Parent = HatchStage.stage
HatchStage.resultName = PetCards.label(HatchStage.stage, "", UDim2.fromScale(1, 0.1), UDim2.fromScale(0, 0.78), 64)
HatchStage.resultRarity = PetCards.label(HatchStage.stage, "", UDim2.fromScale(1, 0.07), UDim2.fromScale(0, 0.875), 40)
HatchStage.tapText = PetCards.label(
	HatchStage.stage,
	"",
	UDim2.fromScale(1, 0.045),
	UDim2.fromScale(0, 0.955),
	22,
	PetCards.rgb(220, 220, 230)
)

-- SUMMARY (multi-hatch): every kind you got as a card, rarest first, "x3" bubbles + NEW! tags
HatchStage.SUM_W, HatchStage.SUM_H = 800, 430 -- room for one row of 6 cards (an egg has 6 kinds)
HatchStage.summary = Instance.new("Frame")
HatchStage.summary.Name = "Summary"
HatchStage.summary.AnchorPoint = Vector2.new(0.5, 0.5)
HatchStage.summary.Position = UDim2.fromScale(0.5, 0.5)
HatchStage.summary.Size = UDim2.fromOffset(HatchStage.SUM_W, HatchStage.SUM_H)
HatchStage.summary.Visible = false
HatchStage.summary.Parent = HatchStage.reveal
PetCards.corner(HatchStage.summary, 18)
PetCards.stroke(HatchStage.summary, PetCards.INK, 5)
UIKit.skin(HatchStage.summary, { top = 100 }) -- blue glossy frame + LEGO-stud panel
HatchStage.sumScale = Instance.new("UIScale")
HatchStage.sumScale.Parent = HatchStage.summary
HatchStage.sumTitle = PetCards.label(HatchStage.summary, "", UDim2.new(1, -24, 0, 50), UDim2.fromOffset(12, 6), 44)
HatchStage.sumSub = PetCards.label(
	HatchStage.summary,
	"",
	UDim2.new(1, -24, 0, 30),
	UDim2.fromOffset(12, 58),
	26,
	PetCards.rgb(255, 235, 140)
)
HatchStage.sumGrid = Instance.new("ScrollingFrame")
HatchStage.sumGrid.BackgroundTransparency = 1
HatchStage.sumGrid.BorderSizePixel = 0
HatchStage.sumGrid.Position = UDim2.fromOffset(24, 112)
HatchStage.sumGrid.Size = UDim2.new(1, -48, 1, -204)
HatchStage.sumGrid.ScrollBarThickness = 8
HatchStage.sumGrid.AutomaticCanvasSize = Enum.AutomaticSize.Y
HatchStage.sumGrid.CanvasSize = UDim2.new()
HatchStage.sumGrid.Parent = HatchStage.summary
do
	local g = Instance.new("UIGridLayout")
	g.CellSize = UDim2.fromOffset(116, 186)
	g.CellPadding = UDim2.fromOffset(10, 10)
	g.HorizontalAlignment = Enum.HorizontalAlignment.Center
	g.SortOrder = Enum.SortOrder.LayoutOrder
	g.Parent = HatchStage.sumGrid
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, 6)
	p.Parent = HatchStage.sumGrid
end
HatchStage.okBtn, HatchStage.okText = PetCards.button(
	HatchStage.summary,
	"Awesome!",
	PetCards.rgb(70, 215, 60),
	UDim2.fromOffset(260, 58),
	UDim2.new(0.5, -130, 1, -74),
	32
)
HatchStage.okBtn.Name = "Ok"

function HatchStage.summaryCard(hk: string, count: number, isNew: boolean, order: number)
	local h = Config.Helpers[hk]
	local secret = h.Rarity == "Secret"
	local card = Instance.new("Frame")
	card.LayoutOrder = order
	card.BackgroundColor3 = Color3.new(1, 1, 1)
	card.Parent = HatchStage.sumGrid
	PetCards.corner(card, 14)
	PetCards.stroke(card, secret and PetCards.rgb(255, 255, 255) or PetCards.INK, 3)
	PetCards.rarityGradient(card, h.Rarity)
	PetCards.studs(card)
	PetPictures.petViewport(card, hk, UDim2.new(1, -8, 0, 98), UDim2.fromOffset(4, 8), 0.8)
	PetCards.label(card, h.Name, UDim2.new(1, -8, 0, 24), UDim2.fromOffset(4, 108), 20)
	PetCards.label(
		card,
		secret and "SECRET" or h.Rarity,
		UDim2.new(1, -8, 0, 18),
		UDim2.fromOffset(4, 134),
		16,
		PetCards.rgb(255, 255, 230)
	)
	PetCards.label(
		card,
		"💰 x" .. PetWindow.powerText(Config.HelperPower(hk, 1)),
		UDim2.new(1, -8, 0, 18),
		UDim2.fromOffset(4, 156),
		16,
		PetCards.rgb(255, 235, 90)
	)
	-- how many: a big yellow bubble in the corner
	local bubble = Instance.new("Frame")
	bubble.AnchorPoint = Vector2.new(1, 0)
	bubble.Position = UDim2.new(1, 6, 0, -6)
	bubble.Size = UDim2.fromOffset(48, 48)
	bubble.BackgroundColor3 = PetCards.rgb(255, 215, 50)
	bubble.ZIndex = 5
	bubble.Parent = card
	PetCards.corner(bubble, 24)
	PetCards.stroke(bubble, PetCards.INK, 3)
	PetCards.label(bubble, "x" .. count, UDim2.new(1, -6, 1, -6), UDim2.fromOffset(3, 3), 26).ZIndex = 6
	if isNew then
		local tag = Instance.new("Frame")
		tag.Position = UDim2.fromOffset(-8, -6)
		tag.Size = UDim2.fromOffset(60, 26)
		tag.Rotation = -12
		tag.BackgroundColor3 = PetCards.rgb(235, 45, 60)
		tag.ZIndex = 5
		tag.Parent = card
		PetCards.corner(tag, 8)
		PetCards.stroke(tag, PetCards.INK, 3)
		PetCards.label(tag, "NEW!", UDim2.new(1, -6, 1, -4), UDim2.fromOffset(3, 2), 24).ZIndex = 6
	end
end

-- closing: only once `closable` is on (after the minimum show time)
local closable = false
local closeEvent = Instance.new("BindableEvent")
local function tryClose()
	if closable then
		closeEvent:Fire()
	end
end
dim.Activated:Connect(tryClose)
HatchStage.okBtn.Activated:Connect(tryClose)
function HatchStage.waitClose(autoAfter: number?)
	closable = true
	local done = false
	local conn = closeEvent.Event:Connect(function()
		done = true
	end)
	local t0 = os.clock()
	while not done and not (autoAfter and os.clock() - t0 >= autoAfter) do
		task.wait(0.05)
	end
	conn:Disconnect()
	closable = false
end

-- swallow the keys that could skip the show or walk you off (and hide the E prompts)
local LOCK_KEYS = {
	Enum.KeyCode.E,
	Enum.KeyCode.F,
	Enum.KeyCode.Q,
	Enum.KeyCode.Space,
	Enum.KeyCode.Return,
	Enum.KeyCode.KeypadEnter,
	Enum.KeyCode.ButtonA,
	Enum.KeyCode.ButtonB,
	Enum.KeyCode.ButtonX,
	Enum.KeyCode.ButtonY,
}
function HatchStage.lockInput(on: boolean)
	if on then
		ContextActionService:BindActionAtPriority("SkyTreeHatchLock", function()
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value + 1, table.unpack(LOCK_KEYS))
	else
		ContextActionService:UnbindAction("SkyTreeHatchLock")
	end
	ProximityPromptService.Enabled = not on
end

-- the camera distance that fits a model in a viewport of this aspect (FOV 30)
function HatchStage.fitCamera(cam: Camera, m: Model, aspect: number, margin: number)
	local cf, size = m:GetBoundingBox()
	local s = math.max(size.Y, size.X / aspect)
	local d = (s / 2) / math.tan(math.rad(15)) * margin
	cam.CFrame = CFrame.lookAt(cf.Position + Vector3.new(0, s * 0.1, -d), cf.Position)
end

HatchStage.eggModel = nil :: Model?

return HatchStage
