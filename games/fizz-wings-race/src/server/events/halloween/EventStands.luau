--!strict
-- The event board and the egg stand.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Config: any = require(ReplicatedStorage.Shared.settings)
local K: any = require(script.Parent.Parent.LegoKit)

local KitBasics = require(script.Parent.KitBasics)
local HalloweenProps = require(script.Parent.HalloweenProps)

local EventStands = {}

-- The lobby event board: title, countdown line, sub line (EventService updates them through SetBoard)
function EventStands.eventBoard(parent: Instance, cf: CFrame, ui: any): Model
	local m = KitBasics.model(parent, "EventBoard")
	local w, h = 26, 12
	for side = -1, 1, 2 do
		K.Part(
			m,
			{
				Name = "Post",
				Size = Vector3.new(1.4, h + 5, 1.4),
				CFrame = cf * CFrame.new(side * (w / 2 - 1.5), (h + 5) / 2, 0.8),
				Color = KitBasics.BARK,
			}
		)
	end
	K.Part(
		m,
		{
			Name = "Frame",
			Size = Vector3.new(w + 2, h + 2, 1),
			CFrame = cf * CFrame.new(0, 5 + h / 2, 0.5),
			Color = KitBasics.ORANGE,
		}
	)
	local face = K.Part(
		m,
		{
			Name = "Board",
			Size = Vector3.new(w, h, 1),
			CFrame = cf * CFrame.new(0, 5 + h / 2, -0.3),
			Color = KitBasics.rgb(40, 24, 64),
		}
	)
	for _, edge in ipairs({ { 0, h / 2, w, 0.4 }, { 0, -h / 2, w, 0.4 }, { -w / 2, 0, 0.4, h }, { w / 2, 0, 0.4, h } }) do
		KitBasics.led(
			m,
			cf * CFrame.new(edge[1], 5 + h / 2 + edge[2], -0.85),
			Vector3.new(edge[3], edge[4], 0.15),
			KitBasics.ORANGE
		)
	end
	HalloweenProps.jack(m, cf * CFrame.new(-w / 2 - 1, 5 + h + 1, 0), 3)
	HalloweenProps.jack(m, cf * CFrame.new(w / 2 + 1, 5 + h + 1, 0), 3)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 24
	gui.LightInfluence = 0
	gui.MaxDistance = 300
	gui.Parent = face
	type BoardRow = { name: string, y: number, h: number, text: string, color: Color3 }
	local rows: { BoardRow } = {
		{ name = "Title", y = 0.06, h = 0.34, text = ui.BoardTitle, color = KitBasics.ORANGE },
		{ name = "Line", y = 0.44, h = 0.26, text = ui.BoardLine, color = KitBasics.rgb(255, 255, 255) },
		{ name = "Sub", y = 0.74, h = 0.18, text = ui.BoardSub, color = KitBasics.rgb(200, 180, 255) },
	}
	for _, row in ipairs(rows) do
		local label = Instance.new("TextLabel")
		label.Name = row.name
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(0.04, row.y)
		label.Size = UDim2.fromScale(0.92, row.h)
		label.Font = K.Font
		label.TextScaled = true
		label.Text = row.text
		label.TextColor3 = row.color
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 4
		stroke.Color = KitBasics.P.Ink
		stroke.Parent = label
		label.Parent = gui
		KitBasics.board[row.name] = label
	end
	return m
end

-- The Haunted Egg stand: same build as the plaza stands (Base tagged EggStand + EggId, Step, Pedestal, Egg, odds board)
function EventStands.eggStand(parent: Instance, cfg: any, ui: any): Model?
	local egg: any = nil
	for _, e in ipairs(Config.Eggs) do
		if e.Id == "HauntedEgg" then
			egg = e
		end
	end
	if not egg then
		return nil
	end
	local m = KitBasics.model(parent, "EggStand_HauntedEgg")
	local at = cfg.At
	local base = K.Part(
		m,
		{
			Name = "Base",
			Size = Vector3.new(14, 2, 14),
			CFrame = CFrame.new(at + Vector3.new(0, 1, 0)),
			Color = KitBasics.PURPLE,
		}
	)
	base:SetAttribute("EggId", egg.Id)
	K.Part(
		m,
		{
			Name = "Step",
			Size = Vector3.new(11, 1, 11),
			CFrame = CFrame.new(at + Vector3.new(0, 2.5, 0)),
			Color = KitBasics.BLACK,
		}
	)
	K.Part(
		m,
		{
			Name = "Pedestal",
			Size = Vector3.new(6, 4, 6),
			CFrame = CFrame.new(at + Vector3.new(0, 5, 0)),
			Color = KitBasics.PURPLE,
		}
	)
	for i = 0, 3 do
		local a = i * math.pi / 2 + math.pi / 4
		HalloweenProps.jack(
			m,
			CFrame.new(at + Vector3.new(math.cos(a) * 6, 2, math.sin(a) * 6)) * CFrame.Angles(0, -a - math.pi / 2, 0),
			2
		)
	end
	local models = ServerStorage:FindFirstChild("EggModels")
	local template = models and models:FindFirstChild(egg.Id)
	if template and template:IsA("Model") then
		local shown = template:Clone()
		shown.Name = "Egg"
		shown:ScaleTo(2)
		shown:PivotTo(CFrame.new(at + Vector3.new(0, 12, 0)))
		shown.Parent = m
	end
	-- the odds board: the same BillboardGui as the plaza stands (cloned for the style), new lines
	local plaza = Workspace:FindFirstChild("Map")
	local source = plaza and plaza:FindFirstChild("EggStand_" .. cfg.Template, true)
	local sourceBase = source and source:FindFirstChild("Base")
	local label = sourceBase and sourceBase:FindFirstChild("Label")
	if label then
		local gui = label:Clone()
		local lines: { string } = { `{ui.EggStandTitle} · {egg.Price} 🎃` }
		for i = 2, 8 do
			local extra = gui:FindFirstChild("Line" .. i)
			if extra then
				extra:Destroy()
			end
		end
		local first = gui:FindFirstChild("Line1")
		if first and first:IsA("TextLabel") then
			first.Text = lines[1]
			first.Size = UDim2.fromScale(0.94, 1)
		end
		gui.Size = UDim2.fromScale(13, 2.4) -- studs (the same billboard style as the plaza stands, one line high)
		gui.Adornee = base -- the clone kept the Soda stand as its Adornee
		gui.Parent = base
	end
	CollectionService:AddTag(base, Config.Tags.EggStand)
	return m
end

return EventStands
