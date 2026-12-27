--!strict
-- Builds a pet's model.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local PetModels = require(ReplicatedStorage.SkyTree.Shared.visuals.PetModels)

local PetBody = {}

-- Models
function PetBody.plainPart(name: string, size: Vector3, color: Color3, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Shape = shape or Enum.PartType.Block
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	return p
end

-- used only if a helper has no model in HelperModels yet
local function placeholder(key: string, color: Color3): Model
	local m = Instance.new("Model")
	m.Name = key
	local root = PetBody.plainPart("Root", Vector3.one * 0.4, color)
	root.Transparency = 1
	root.CFrame = CFrame.new()
	root.Parent = m
	local body = PetBody.plainPart("Body", Vector3.new(2.8, 2.8, 2.8), color, Enum.PartType.Ball)
	body.CFrame = CFrame.new(0, 1.4, 0)
	body.Parent = m
	for _, s in { -1, 1 } do
		local eye = PetBody.plainPart("Eye", Vector3.one * 0.5, Color3.fromRGB(25, 25, 30), Enum.PartType.Ball)
		eye.CFrame = CFrame.new(s * 0.5, 1.8, -1.25)
		eye.Parent = m
	end
	m.PrimaryPart = root
	m:SetAttribute("Height", 2.8)
	return m
end

function PetBody.buildModel(key: string)
	local h = Config.Helpers[key]
	local m = PetModels.Get(key) or placeholder(key, h.Color)
	local root = m.PrimaryPart or m:FindFirstChild("Root")
	m:PivotTo(CFrame.new()) -- offsets below are measured with the root at the origin
	local rest = {}
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			if p ~= root then
				table.insert(rest, {
					part = p,
					offset = root.CFrame:ToObjectSpace(p.CFrame),
					hinge = p:GetAttribute("Hinge"),
					side = (p.Name == "WingL" and -1) or (p.Name == "WingR" and 1) or 0,
				})
			end
		end
	end
	-- Epic / Legendary helpers sparkle in their rarity color, golden ones in gold (always)
	local order = Config.Rarities[h.Rarity].Order
	local body = m:FindFirstChild("Body")
	if body and (order >= Config.Rarities.Epic.Order or h.Golden) then
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(h.Golden and Config.GoldenPet.Color or Config.Rarities[h.Rarity].Color)
		e.LightEmission = 1
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
		e.Lifetime = NumberRange.new(0.6, 1)
		e.Rate = (order >= Config.Rarities.Legendary.Order or h.Golden) and 8 or 4
		e.Speed = NumberRange.new(1, 2)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Parent = body
	end
	-- wingless flyers (Space Monkey) get a small jetpack flame on the back (+Z = back),
	-- pointing down, so flying reads as "jetpack" instead of floating
	if body and h.Jetpack then
		local a = Instance.new("Attachment")
		a.Name = "Jetpack"
		a.Position = Vector3.new(0, -body.Size.Y * 0.15, body.Size.Z * 0.45)
		a.Parent = body
		local f = Instance.new("ParticleEmitter")
		f.Texture = "rbxasset://textures/particles/fire_main.dds"
		f.Color = ColorSequence.new(Color3.fromRGB(255, 220, 90), Color3.fromRGB(255, 90, 30))
		f.LightEmission = 1
		f.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
		f.Lifetime = NumberRange.new(0.2, 0.35)
		f.Rate = 30
		f.Speed = NumberRange.new(5, 7)
		f.EmissionDirection = Enum.NormalId.Bottom
		f.SpreadAngle = Vector2.new(8, 8)
		f.Parent = a
	end
	return m, root, rest
end

return PetBody
