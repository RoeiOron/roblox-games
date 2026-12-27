--!strict
-- Extra looks for a pancake part, used by the server (belt, plates) and the client (head stacks).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local PancakeSettings = require(Shared.settings.Pancakes)
local PancakeKinds = require(Shared.logic.PancakeKinds)

local PancakeLook = {}

local SPARKLES = {
	S = { color = Color3.fromRGB(230, 235, 255), rate = 5 },
	G = { color = Color3.fromRGB(255, 215, 60), rate = 7 },
}

-- Silver and Golden pancakes sparkle. Not used for head stacks: up to 60 emitters each would be too much.
function PancakeLook.addSparkles(part: BasePart, kind: string)
	local old = part:FindFirstChild("Fx")
	if old then
		old:Destroy()
	end
	local _, code = PancakeKinds.parse(kind)
	local fx = code and SPARKLES[code]
	if not fx then
		return
	end
	local e = Instance.new("ParticleEmitter")
	e.Name = "Fx"
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(fx.color)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 0.8) })
	e.Lifetime = NumberRange.new(0.6, 1.2)
	e.Rate = fx.rate
	e.Speed = NumberRange.new(0.5, 1.5)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Parent = part
end

-- Draws a legendary's picture on the top face (a cylinder lies on its side, so the top is Right).
function PancakeLook.addPicture(part: BasePart, kind: string)
	local id = PancakeKinds.decal(kind)
	local old = part:FindFirstChild("Face")
	if old then
		old:Destroy()
	end
	if id then
		local gui = Instance.new("SurfaceGui")
		gui.Name = "Face"
		gui.Face = Enum.NormalId.Right
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 40
		gui.LightInfluence = 1
		gui.AlwaysOnTop = false
		local img = Instance.new("ImageLabel")
		img.Name = "Img"
		img.BackgroundTransparency = 1
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.fromScale(0.5, 0.5)
		img.Size = UDim2.fromScale(PancakeSettings.DECAL_SCALE, PancakeSettings.DECAL_SCALE)
		img.Image = "rbxassetid://" .. id
		img.ScaleType = Enum.ScaleType.Fit
		img.Parent = gui
		gui.Parent = part
	end
end

return PancakeLook
