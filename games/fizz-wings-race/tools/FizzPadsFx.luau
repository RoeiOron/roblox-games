--!strict
-- Sparkles on the higher Fizz pads (FizzPadsConfig.Fx). Safe to re-run: replaces the emitters it made.
--   require(script.Parent.FizzPadsFx).Apply(cfg?, stand?)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fx = {}

function Fx.Apply(cfg: any?, stand: Instance?)
	local C: any = cfg or require(ReplicatedStorage.Shared.settings.features.FizzPadsConfig)
	local root: Instance? = stand or (workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("FizzPadStand"))
	if not root then
		return 0
	end
	local count = 0
	for _, d in ipairs(root:GetChildren()) do
		if d.Name:match("^PadRing%d+$") or d.Name:match("^PadBase%d+$") then
			d:Destroy()
		end
	end
	for index = 1, #C.Pads do
		local pad = root:FindFirstChild("Pad" .. index)
		if pad and pad:IsA("BasePart") then
			-- dark base + neon ring under the white rim (the plate is a cylinder: its X axis is the normal)
			local rimPart = root:FindFirstChild("Rim" .. index)
			local diameter = (rimPart and rimPart:IsA("BasePart")) and rimPart.Size.Y or pad.Size.Y
			local R = C.Fx.Ring
			local function disc(
				name: string,
				thick: number,
				extra: number,
				offset: number,
				color: Color3,
				material: Enum.Material
			)
				local d = Instance.new("Part")
				d.Name = name .. index
				d.Shape = Enum.PartType.Cylinder
				d.Size = Vector3.new(thick, diameter + extra, diameter + extra)
				d.CFrame = pad.CFrame * CFrame.new(offset, 0, 0)
				d.Color = color
				d.Material = material
				d.Anchored = true
				d.CanCollide = false
				d.CanQuery = false
				d.CanTouch = false
				d.Parent = root
			end
			local hue = Color3.fromHSV((R.Hue0 + R.HueStep * (index - 1)) % 1, R.Sat, 1)
			disc("PadBase", R.BaseHeight, R.BaseExtra, -0.45, Color3.fromRGB(60, 40, 55), Enum.Material.SmoothPlastic)
			disc("PadRing", R.Height, R.Extra, -0.28, hue, Enum.Material.Neon)
			local old = pad:FindFirstChild("Sparkles")
			if old then
				old:Destroy()
			end
			if index >= C.Fx.MinPad then
				local e = Instance.new("ParticleEmitter")
				e.Name = "Sparkles"
				e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
				local tint = Color3.fromHSV(((index - C.Fx.MinPad) * 0.12 + 0.08) % 1, 0.5, 1)
				e.Color = ColorSequence.new(Color3.new(1, 1, 1), tint)
				e.LightEmission = 0.8
				e.Shape = Enum.ParticleEmitterShape.Box
				e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
				e.EmissionDirection = Enum.NormalId.Right -- the plate is a cylinder lying with its X axis as the normal
				e.Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(0.3, C.Fx.Size),
					NumberSequenceKeypoint.new(1, 0),
				})
				e.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.15, 0.1),
					NumberSequenceKeypoint.new(1, 1),
				})
				e.Lifetime = C.Fx.Lifetime
				e.Speed = C.Fx.RiseSpeed
				e.Rotation = NumberRange.new(0, 360)
				e.RotSpeed = NumberRange.new(-60, 60)
				e.Rate = C.Fx.RateBase + C.Fx.RatePerPad * (index - C.Fx.MinPad)
				e.Parent = pad
				count += 1
			end
		end
	end
	return count
end

return Fx
