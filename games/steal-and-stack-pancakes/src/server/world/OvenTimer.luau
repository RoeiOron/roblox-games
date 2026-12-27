--!strict
-- The board on the oven: when the next guaranteed legendary and mythic come out.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ConveyorSettings = require(Shared.settings.Conveyor)
local InterfaceSettings = require(Shared.settings.Interface)

local Server = script.Parent.Parent
local Parts = require(Server.world.Parts)

local OvenTimer = {}
local rgb = Color3.fromRGB

local LINES = {
	{
		name = "LEGENDARY",
		icon = "👑",
		color = rgb(255, 200, 60),
		openAttr = "LegendaryOpenUntil",
		nextAttr = "LegendaryAt",
	},
	{ name = "MYTHIC", icon = "💜", color = rgb(255, 120, 255), openAttr = "MythicOpenUntil", nextAttr = "MythicAt" },
}

local function secondsLeft(attribute: string): number
	local t = workspace:GetAttribute(attribute)
	return if typeof(t) == "number" then math.max(0, t - os.time()) else 0
end

local function lineText(line): string
	local open = secondsLeft(line.openAttr)
	if open > 0 then
		return ("%s %s ON THE BELT! %ds"):format(line.icon, line.name, open)
	end
	local left = secondsLeft(line.nextAttr)
	return ("%s %s in %d:%02d"):format(line.icon, line.name, left // 60, left % 60)
end

local function buildFace(board: BasePart, face: Enum.NormalId): { TextLabel }
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local layout = Instance.new("UIListLayout")
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Parent = gui
	local labels = {}
	for _, line in ipairs(LINES) do
		local l = Instance.new("TextLabel")
		l.Name = line.name
		l.Size = UDim2.fromScale(1, 0.42)
		l.BackgroundTransparency = 1
		l.Font = InterfaceSettings.FONT_WORLD
		l.TextScaled = true
		l.TextColor3 = line.color
		l.TextStrokeTransparency = 0.6
		l.Parent = gui
		table.insert(labels, l)
	end
	gui.Parent = board
	return labels
end

function OvenTimer.build(oven: Model, cframe: CFrame)
	local board = Parts.part({
		Name = "TimerBoard",
		Size = Vector3.new(0.6, 5, ConveyorSettings.WIDTH + 2),
		CFrame = cframe,
		Color = rgb(28, 24, 22),
		Material = Enum.Material.SmoothPlastic,
		Parent = oven,
	})
	local faces = { buildFace(board, Enum.NormalId.Right), buildFace(board, Enum.NormalId.Left) }
	task.spawn(function()
		while board.Parent do
			for i, line in ipairs(LINES) do
				local text = lineText(line)
				for _, labels in ipairs(faces) do
					labels[i].Text = text
				end
			end
			task.wait(1)
		end
	end)
end

return OvenTimer
