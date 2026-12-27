--!strict
-- Puts a 3D picture on a card and points the camera at it.

local Parts = require(script.Parent.Parts)
local Items = require(script.Parent.Items)

local Mount = {}

-- World-space box round the model (every part's eight corners): its centre and its size.
local function bounds(model: Model): (Vector3, Vector3)
	local lo = Vector3.new(math.huge, math.huge, math.huge)
	local hi = Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			local h = d.Size * 0.5
			for _, sx in ipairs({ -1, 1 }) do
				for _, sy in ipairs({ -1, 1 }) do
					for _, sz in ipairs({ -1, 1 }) do
						local p = d.CFrame:PointToWorldSpace(Vector3.new(h.X * sx, h.Y * sy, h.Z * sz))
						lo = Vector3.new(math.min(lo.X, p.X), math.min(lo.Y, p.Y), math.min(lo.Z, p.Z))
						hi = Vector3.new(math.max(hi.X, p.X), math.max(hi.Y, p.Y), math.max(hi.Z, p.Z))
					end
				end
			end
		end
	end
	return (lo + hi) * 0.5, hi - lo
end

function Mount.mount(parent: Instance, kind: string, color: Color3?, n: number?): ViewportFrame?
	local build = Items.builders[kind]
	if not build then
		return nil
	end
	local vf = Instance.new("ViewportFrame")
	vf.Name = "Art3d"
	vf.BackgroundTransparency = 1
	vf.BorderSizePixel = 0
	vf.Ambient = Parts.A.Ambient
	vf.LightColor = Parts.A.LightColor
	vf.LightDirection = Parts.A.LightDirection
	local model = build(color or Parts.A.DefaultColor, n or 1)
	model.Parent = vf
	local cam = Instance.new("Camera")
	cam.FieldOfView = Parts.A.Fov
	vf.CurrentCamera = cam
	cam.Parent = vf
	local centre, size = bounds(model)
	local half = math.max(size.X, size.Y) * 0.5 -- the camera looks along -Z, so width and height decide the fit
	local dist = half / math.tan(math.rad(Parts.A.Fov / 2)) * Parts.A.Margin + size.Z * 0.5
	cam.CFrame = CFrame.lookAt(centre + Vector3.new(0, 0, dist), centre)
	vf.Parent = parent
	return vf
end

return Mount
