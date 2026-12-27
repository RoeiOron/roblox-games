--!strict
-- Builds the Fizz-pad stand: 3 Lego steps, tan (pads 1-4), purple (5-8), maroon (9-11), orange trim.
-- Each pad = white stepped rim + coloured plate (tagged FizzPadsConfig.Tag, attribute PadIndex) + big
-- number + BillboardGui ("Info": walking man, "+N/step", status line). Colours/status text are set per
-- player by FizzPadsController.
-- Numbers: shared/settings/features/FizzPadsConfig. Safe to re-run: it replaces Workspace.Map.FizzPadStand.
--   require(script.Parent.FizzPadsBuilder).Build(origin?)   origin = front-centre of the stand on the ground, stand rises towards -Z

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FizzPadsMod = require(ReplicatedStorage.Shared.settings.features.FizzPadsConfig)
local Format = require(ReplicatedStorage.Shared.logic.Format)

local Builder = {}

local DEFAULT_ORIGIN = Vector3.new(-54, 0, -54)

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function label(
	parent: Instance,
	name: string,
	text: string,
	size: number,
	color: Color3,
	order: number
): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Size = UDim2.new(1, 0, size, 0)
	l.Position = UDim2.new(0, 0, order, 0)
	l.Text = text
	l.TextColor3 = color
	l.TextScaled = true
	l.Font = Enum.Font.FredokaOne
	l.TextStrokeTransparency = 0
	l.TextStrokeColor3 = Color3.new(0, 0, 0)
	l.Parent = parent
	return l
end

function Builder.Build(origin: Vector3?, cfg: any?) -- cfg: pass a fresh FizzPadsConfig clone when testing in Edit (the plugin require cache is stale)
	local FizzPads: any = cfg or FizzPadsMod
	local map = workspace:FindFirstChild("Map")
	local parent: Instance = map or workspace
	local old = parent:FindFirstChild("FizzPadStand")
	if old then
		old:Destroy()
	end
	local o = origin or DEFAULT_ORIGIN
	if not origin then
		local hit = workspace:Raycast(Vector3.new(o.X, 100, o.Z), Vector3.new(0, -300, 0))
		if hit then
			o = Vector3.new(o.X, hit.Position.Y, o.Z)
		end
	end
	local S = FizzPads.Stand
	local model = Instance.new("Model")
	model.Name = "FizzPadStand"
	-- rows are angled (S.RowPitch / S.RowYaw): the near edge of each row meets the far edge of the one in front
	local D = S.StepDepth
	local edge = o + Vector3.new(0, 0.2, 0) -- front edge centre of the next row
	local edgeYaw = 0
	for rowIndex, row in ipairs(S.Rows) do
		local spacing = S.PadSpacing[rowIndex]
		local radius = S.PadRadius[rowIndex]
		local width = 4 * spacing
		local pitch = math.rad(S.RowPitch[rowIndex])
		local yaw = math.rad(-S.RowYaw[rowIndex]) -- negative yaw turns the far side towards +X
		local rise = if rowIndex == 1 then S.StepHeight else 0
		local rotation = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
		local near = edge + Vector3.new(0, rise, 0)
		local topCentre = near + rotation:VectorToWorldSpace(Vector3.new(0, 0, -D / 2))
		local rowCf = CFrame.new(topCentre) * rotation
		local thick = math.max(2, topCentre.Y - o.Y + 1)
		part(
			model,
			"Step" .. rowIndex,
			Vector3.new(width, thick, D),
			rowCf * CFrame.new(0, -thick / 2, 0),
			S.Colors.Floor[rowIndex]
		)
		part(
			model,
			"Trim" .. rowIndex,
			Vector3.new(width + 0.6, 0.5, 0.8),
			rowCf * CFrame.new(0, -0.25, D / 2 + 0.2),
			S.Colors.Trim
		)
		for k, padIndex in ipairs(row) do
			local x = (k - (#row + 1) / 2) * spacing
			local plateCf = rowCf * CFrame.new(x, 0.25, 0)
			local pos = plateCf.Position
			local cylinder = plateCf * CFrame.Angles(0, 0, math.pi / 2)
			part(model, "Rim" .. padIndex, Vector3.new(0.5, radius * 2, radius * 2), cylinder, S.Colors.Rim).Shape =
				Enum.PartType.Cylinder
			local plate = part(
				model,
				"Pad" .. padIndex,
				Vector3.new(0.6, radius * 2 - 1.6, radius * 2 - 1.6),
				cylinder * CFrame.new(0.05, 0, 0),
				S.Colors.Locked
			)
			plate.Shape = Enum.PartType.Cylinder
			plate:SetAttribute("PadIndex", padIndex)
			CollectionService:AddTag(plate, FizzPads.Tag)
			local gui = Instance.new("SurfaceGui")
			gui.Name = "Number"
			gui.Face = Enum.NormalId.Right
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = 40
			gui.Parent = plate
			local n = label(gui, "Text", tostring(padIndex), 1, Color3.new(1, 1, 1), 0)
			n.Rotation = 90
			local anchor = part(
				model,
				"Anchor" .. padIndex,
				Vector3.new(0.2, 0.2, 0.2),
				CFrame.new(pos + Vector3.new(0, 4.2, 0)),
				Color3.new(1, 1, 1)
			)
			anchor.Transparency = 1
			anchor.CanCollide = false
			anchor.CanQuery = false
			anchor.CanTouch = false
			local bb = Instance.new("BillboardGui")
			bb.Name = "Info"
			bb.Size = UDim2.fromScale(FizzPads.Ui.LabelStuds.X, FizzPads.Ui.LabelStuds.Y) -- studs: shrinks with distance like the training pads
			bb.AlwaysOnTop = false
			bb.MaxDistance = FizzPads.Ui.LabelDistance
			bb.Parent = anchor
			label(bb, "Icon", "🥤", 0.3, Color3.fromRGB(255, 220, 40), 0)
			label(
				bb,
				"Step",
				(string.gsub(FizzPads.Ui.Step, "{step}", Format.Number(FizzPads.Pads[padIndex].Step))),
				0.42,
				Color3.new(1, 1, 1),
				0.28
			)
			label(bb, "Status", "", 0.28, Color3.new(1, 1, 1), 0.72)
			plate:SetAttribute("Info", anchor.Name)
		end
		edge = rowCf:PointToWorldSpace(Vector3.new(0, 0, -D / 2)) -- far edge of this row = near edge of the next
	end
	model.Parent = parent
	return model
end

return Builder
