--!strict
-- A turning 3D picture of a pet.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local PetModels = require(ReplicatedStorage.SkyTree.Shared.visuals.PetModels) -- 3D pets (golden = gold skin)

local PetCards = require(script.Parent.PetCards)

local PetPictures = {}

-- 3D pet viewports
local spinning: { { vf: ViewportFrame, model: Model, speed: number } } = {}

-- silhouette = a pet you haven't found yet: drawn all black (no light), with a "?" on top
function PetPictures.petViewport(
	parent: Instance,
	key: string,
	size: UDim2,
	pos: UDim2,
	speed: number?,
	silhouette: boolean?
): ViewportFrame
	local vf = Instance.new("ViewportFrame")
	vf.BackgroundTransparency = 1
	vf.Size = size
	vf.Position = pos
	vf.Ambient = silhouette and Color3.new(0, 0, 0) or PetCards.rgb(170, 170, 180)
	vf.LightColor = silhouette and Color3.new(0, 0, 0) or PetCards.rgb(255, 250, 240)
	if silhouette then
		vf.ImageColor3 = PetCards.rgb(25, 20, 40)
		local q = PetCards.label(parent, "?", size, pos, 70, PetCards.rgb(255, 235, 120))
		q.ZIndex = 6
	end
	vf.LightDirection = Vector3.new(-0.6, -1, 0.8)
	vf.ZIndex = 3
	vf.Parent = parent
	local cam = Instance.new("Camera")
	cam.FieldOfView = 32
	cam.Parent = vf
	vf.CurrentCamera = cam
	local m = PetModels.Get(key)
	if m then
		for _, d in m:GetDescendants() do
			if d:IsA("ParticleEmitter") then
				d:Destroy()
			end
		end
		m:PivotTo(CFrame.new())
		m.Parent = vf
		local _, sz = m:GetBoundingBox()
		local h = math.max(sz.Y, sz.X * 0.9, sz.Z * 0.6)
		local mid = Vector3.new(0, sz.Y / 2, 0)
		-- front of every pet is -Z: look at it from the front, a little from above
		cam.CFrame = CFrame.lookAt(mid + Vector3.new(0, h * 0.3, -h * 2.25), mid)
		table.insert(spinning, { vf = vf, model = m, speed = speed or 0.9 })
	else
		local l = PetCards.label(vf, Config.Helpers[key].Icon, UDim2.fromScale(1, 1), UDim2.new(), 80)
		l.TextStrokeTransparency = 1
	end
	return vf
end

-- spin the pets that are on screen (a gentle swing so the face stays mostly visible)
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for i = #spinning, 1, -1 do
		local s = spinning[i]
		if not s.vf.Parent then
			table.remove(spinning, i)
		elseif
			s.vf.Visible
			and s.vf:FindFirstAncestorWhichIsA("LayerCollector")
			and s.vf:FindFirstAncestorWhichIsA("LayerCollector").Enabled
		then
			local a = math.sin(t * s.speed) * 0.7
			s.model:PivotTo(CFrame.Angles(0, a, 0) * CFrame.new(0, math.abs(math.sin(t * 2.2)) * 0.15, 0))
		end
	end
end)

return PetPictures
