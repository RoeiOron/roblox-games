--!strict
-- Builders shared by the pet UIs (HatchController, PetsController). No state, no Init/Start.
--   PetUi.Label(parent, text, size, position?, align?) -> TextLabel    clone of the HUD counter label (same font + stroke)
--   PetUi.Button(parent, text, colors, size, onActivated?) -> (GuiButton, TextLabel)   clone of the HUD's PassAd button
--   PetUi.Card(parent, colors?) -> Frame   rounded frame with the HUD panel gradient (or `colors` = { top, bottom }) + stroke
--   PetUi.RarityColor(petId) -> Color3
--   PetUi.BonusText(petId) -> string       "+80%"
--   PetUi.Viewport(parent, petId) -> ViewportFrame?   the pet model (ReplicatedStorage.PetModels) in a viewport
--   PetUi.PlaySound(key)                   Config.Sounds key; respects the SFX setting; 0 = silent

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local SoundController = require(script.Parent.Parent.audio.SoundController)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local STYLE = Config.UiStyle
local localPlayer = Players.LocalPlayer

local PetUi = {}

local labelTemplate: TextLabel? = nil
local buttonTemplate: GuiButton? = nil
local gradientTemplate: UIGradient? = nil

local function ensure()
	if labelTemplate then
		return
	end
	local hud = localPlayer:WaitForChild("PlayerGui"):WaitForChild("MainHUD")
	local root = hud:WaitForChild("Root")
	labelTemplate = root:WaitForChild("Left"):WaitForChild("Counters"):WaitForChild("RebirthCount") :: TextLabel
	buttonTemplate = root:WaitForChild("Right"):WaitForChild("PassAd") :: GuiButton
	local titleBar = root:WaitForChild("Window_Bottles"):WaitForChild("TitleBar")
	gradientTemplate = titleBar:FindFirstChildOfClass("UIGradient")
end

function PetUi.Label(
	parent: Instance,
	text: string,
	size: UDim2,
	position: UDim2?,
	align: Enum.TextXAlignment?
): TextLabel
	ensure()
	local label = (labelTemplate :: TextLabel):Clone()
	label.Name = "Text"
	label.AnchorPoint = Vector2.zero
	label.AutomaticSize = Enum.AutomaticSize.None
	label.LayoutOrder = 0
	label.Visible = true
	label.Position = position or UDim2.new()
	label.Size = size
	label.Text = text
	label.TextScaled = true
	for _, name in ipairs({ "RebirthIcon", "RebirthIconPad" }) do -- the template is the rebirth counter: drop its rebirth picture
		local extra = label:FindFirstChild(name)
		if extra then
			extra:Destroy()
		end
	end
	label.TextXAlignment = align or Enum.TextXAlignment.Center
	local limit = label:FindFirstChildOfClass("UITextSizeConstraint") or Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = Config.PetPanel.MaxTextSize
	limit.Parent = label
	label.Parent = parent
	return label
end

function PetUi.Button(
	parent: Instance,
	text: string,
	colors: { Color3 },
	size: UDim2,
	onActivated: (() -> ())?
): (GuiButton, TextLabel)
	ensure()
	local button = (buttonTemplate :: GuiButton):Clone()
	button.Name = "Action"
	button.AnchorPoint = Vector2.zero
	button.LayoutOrder = 0
	button.Visible = true
	button.Size = size
	button.Parent = parent
	local label = button:WaitForChild("Label") :: TextLabel
	label.Visible = true
	label.Text = text
	for _, child in ipairs(button:GetChildren()) do
		if child:IsA("GuiObject") and child ~= label then
			child.Visible = false -- any extra line the HUD button carries (price, icon...)
		end
	end
	UiKit.SetGradient(button, colors)
	UiKit.Press(button, onActivated)
	return button, label
end

function PetUi.Card(parent: Instance, colors: { Color3 }?): Frame
	ensure()
	local frame = Instance.new("Frame")
	frame.BackgroundColor3 = Color3.new(1, 1, 1)
	frame.BorderSizePixel = 0
	if colors and colors[1] and colors[2] then
		-- own colors (top, bottom): the default HUD panel gradient is the yellow title bar, which hides yellow text
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = 90
		gradient.Color = ColorSequence.new(colors[1], colors[2])
		gradient.Parent = frame
	elseif gradientTemplate then
		gradientTemplate:Clone().Parent = frame
	end
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, STYLE.CornerRadius)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Color = STYLE.StrokeColor
	stroke.Thickness = STYLE.StrokeThickness
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = frame
	frame.Parent = parent
	return frame
end

function PetUi.RarityColor(petId: string): Color3
	local pet = Config.Pets[petId]
	local rarity = pet and Config.Rarities[pet.Rarity]
	return if rarity then rarity.Color else Color3.new(1, 1, 1)
end

function PetUi.BonusText(petId: string): string
	local pet = Config.Pets[petId]
	return Format.Times(1 + (if pet then pet.Bonus else 0))
end

function PetUi.Viewport(parent: Instance, petId: string): ViewportFrame?
	local models = ReplicatedStorage:FindFirstChild("PetModels")
	local template = models and models:FindFirstChild(petId)
	if not (template and template:IsA("Model")) then
		return nil
	end
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "Preview"
	viewport.BackgroundTransparency = 1
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.Ambient = Color3.fromRGB(190, 190, 190)
	viewport.LightColor = Color3.new(1, 1, 1)
	viewport.LightDirection = Vector3.new(-0.5, -1, 0.7)

	local model = template:Clone()
	model:PivotTo(CFrame.new())
	model.Parent = viewport

	local camera = Instance.new("Camera")
	camera.FieldOfView = 35
	-- fitted to every corner of the model: ears, crowns and tails are never cut (pets face -Z)
	UiKit.FitCamera(camera, model, Vector3.new(0.55, 0.3, -1), 1.06)
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	viewport.Parent = parent
	return viewport
end

-- the egg of a stand (ReplicatedStorage.EggModels.<EggId>, a copy of ServerStorage.EggModels) in a
-- viewport, seen from the front
function PetUi.EggViewport(parent: Instance, eggId: string): ViewportFrame?
	local models = ReplicatedStorage:FindFirstChild("EggModels")
	local template = models and models:FindFirstChild(eggId)
	if not (template and template:IsA("Model")) then
		return nil
	end
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "EggPreview"
	viewport.BackgroundTransparency = 1
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.Ambient = Color3.fromRGB(200, 200, 200)
	viewport.LightColor = Color3.new(1, 1, 1)
	viewport.LightDirection = Vector3.new(-0.5, -1, 0.6)
	local model = template:Clone()
	model:PivotTo(CFrame.new())
	model.Parent = viewport
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	local boxCFrame, boxSize = model:GetBoundingBox()
	local distance = math.max(boxSize.X, boxSize.Y, boxSize.Z) * 0.62 / math.tan(math.rad(camera.FieldOfView / 2))
	camera.CFrame = CFrame.lookAt(boxCFrame.Position + Vector3.new(0.35, 0.25, -1).Unit * distance, boxCFrame.Position)
	camera.Parent = viewport
	viewport.CurrentCamera = camera
	viewport.Parent = parent
	return viewport
end

function PetUi.PlaySound(key: string)
	SoundController.Play(key) -- SFX group, SFX setting and volume are handled there
end

return PetUi
