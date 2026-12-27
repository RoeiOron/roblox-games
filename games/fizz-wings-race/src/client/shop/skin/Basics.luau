--!strict
-- Text, pictures, outlines and gradients that every shop card uses.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local UiKit = require(script.Parent.Parent.Parent.ui.UiKit)
local ShopArt = require(script.Parent.Parent.ShopArt)
local FONT = Font.new(Config.UiStyle.Font) -- one font across every menu
export type ArtDef = { Kind: string, Color: Color3?, N: number?, Image: string? } -- 3D icon (ShopArt); Tile.Art stays the emoji fallback

local Basics = {}

-- Primitives
function Basics.corner(inst: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = inst
end

function Basics.outline(inst: Instance, color: Color3, thickness: number): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.LineJoinMode = Enum.LineJoinMode.Miter -- sharp outline corners
	s.Parent = inst
	return s
end

function Basics.gradient(inst: Instance, top: Color3, bottom: Color3, rotation: number): UIGradient
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(top, bottom)
	g.Rotation = rotation
	g.Parent = inst
	return g
end

-- White text, dark stroke, scaled to its box (max size keeps short words from getting huge).
function Basics.text(parent: Instance, ui: any, text: string, color: Color3?, maxSize: number?): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.FontFace = FONT
	t.Text = text
	t.TextScaled = true
	t.TextColor3 = color or Color3.new(1, 1, 1)
	local s = Instance.new("UIStroke")
	s.Color = ui.Ink
	s.Thickness = if (maxSize or 24) >= 20 then ui.TextStroke else ui.TextStroke * 0.6 -- thick on big words, lighter on the small lines
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.Parent = t
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize or 24
	limit.MinTextSize = 8
	limit.Parent = t
	t.Parent = parent
	return t
end

-- Card art: a 3D icon (ShopArt, in a ViewportFrame kept square and centred in the box) or, when the key has no 3D art or the build fails,
-- the emoji. Either way one GuiObject the caller sizes with place(). faint = ImageTransparency (big watermark icon behind other content).
function Basics.art(parent: Instance, ui: any, art: ArtDef?, emoji: string, maxSize: number, faint: number?): GuiObject
	local petId = art and (art :: any).Pet
	local petModels = ReplicatedStorage:FindFirstChild("PetModels")
	local petTemplate = if petId and petModels then petModels:FindFirstChild(petId) else nil
	if petTemplate and petTemplate:IsA("Model") then -- a pet tile shows the HD pet model itself, from the front
		local holder = Instance.new("Frame")
		holder.Name = "Art"
		holder.BackgroundTransparency = 1
		holder.BorderSizePixel = 0
		holder.Parent = parent
		local vf = Instance.new("ViewportFrame")
		vf.BackgroundTransparency = 1
		vf.AnchorPoint = Vector2.new(0.5, 0.5)
		vf.Position = UDim2.fromScale(0.5, 0.5)
		vf.Size = UDim2.fromScale(1, 1)
		vf.Ambient = Color3.fromRGB(200, 200, 200)
		vf.LightDirection = Vector3.new(-0.4, -1, 0.7)
		if faint then
			vf.ImageTransparency = faint
		end
		local model = petTemplate:Clone()
		model:PivotTo(CFrame.new())
		model.Parent = vf
		local cam = Instance.new("Camera")
		cam.FieldOfView = 30
		UiKit.FitCamera(cam, model, Vector3.new(0.3, 0.15, -1), 1.06) -- the whole pet fits (no cut ears / crowns)
		cam.Parent = vf
		vf.CurrentCamera = cam
		local ratio = Instance.new("UIAspectRatioConstraint")
		ratio.AspectRatio = 1
		ratio.Parent = vf
		vf.Parent = holder
		return holder
	end
	if art and art.Image and art.Image ~= "" then -- an uploaded picture (ShopUiConfig.Images) instead of the 3D icon
		local holder = Instance.new("Frame")
		holder.Name = "Art"
		holder.BackgroundTransparency = 1
		holder.BorderSizePixel = 0
		holder.Parent = parent
		-- N pictures side by side (2 / 3 bottles for the 30 min / 1 hour cards), a little tilted and overlapping
		local count = math.max(1, (art :: any).N or 1)
		for i = 1, count do
			local image = Instance.new("ImageLabel")
			image.Name = "Picture"
			image.BackgroundTransparency = 1
			image.Image = art.Image
			image.ScaleType = Enum.ScaleType.Fit
			image.ImageTransparency = faint or 0
			image.AnchorPoint = Vector2.new(0.5, 0.5)
			local spread = if count == 1 then 0 else (i - (count + 1) / 2) * 0.3
			image.Position = UDim2.fromScale(0.5 + spread, 0.5)
			local s = if count == 1 then 1 else 0.82
			image.Size = UDim2.fromScale(s, s)
			image.Rotation = if count == 1 then 0 else (i - (count + 1) / 2) * 10
			local ratio = Instance.new("UIAspectRatioConstraint")
			ratio.AspectRatio = 1
			ratio.Parent = image
			image.Parent = holder
		end
		return holder
	end
	if art then
		local holder = Instance.new("Frame")
		holder.Name = "Art"
		holder.BackgroundTransparency = 1
		holder.BorderSizePixel = 0
		holder.Parent = parent
		local built, vf = pcall(ShopArt.mount, holder, art.Kind, art.Color, art.N)
		if built and vf then
			vf.AnchorPoint = Vector2.new(0.5, 0.5)
			vf.Position = UDim2.fromScale(0.5, 0.5)
			vf.Size = UDim2.fromScale(1, 1)
			if faint then
				vf.ImageTransparency = faint
			end
			local ratio = Instance.new("UIAspectRatioConstraint")
			ratio.AspectRatio = 1
			ratio.Parent = vf
			return holder
		end
		holder:Destroy()
	end
	return Basics.text(parent, ui, emoji, nil, maxSize)
end

function Basics.place(inst: GuiObject, x: number, y: number, w: number, h: number)
	inst.Position = UDim2.fromScale(x, y)
	inst.Size = UDim2.fromScale(w, h)
end

function Basics.left(t: TextLabel)
	t.TextXAlignment = Enum.TextXAlignment.Left
end

function Basics.right(t: TextLabel)
	t.TextXAlignment = Enum.TextXAlignment.Right
end

return Basics
