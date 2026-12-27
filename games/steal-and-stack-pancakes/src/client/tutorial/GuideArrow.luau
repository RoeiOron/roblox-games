--!strict
-- The first minute: an arrow on the ground leads a new player through one full loop, then disappears.
-- Collect a pancake, bank it, lock the plate.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local InterfaceSettings = require(Shared.settings.Interface)
local PlateSettings = require(Shared.settings.Plates)
local Characters = require(Shared.logic.Characters)

local Client = script.Parent.Parent
local PlayerStats = require(Client.ui.PlayerStats)
local PlateFinder = require(Client.world.PlateFinder)

local GuideArrow = {}

local player = Players.LocalPlayer
local COLOR = Color3.fromRGB(255, 200, 40)

type Step = {
	text: string,
	arriveAt: number, -- closer than this, only the text shows
	target: (plate: BasePart) -> Vector3?,
	isDone: () -> boolean,
}

local function firstGriddle(): Vector3?
	local zones = workspace:FindFirstChild("Zones")
	local zone = zones and zones:FindFirstChild("Zone1")
	if not zone then
		return nil
	end
	return Vector3.new(
		zone:GetAttribute("CenterX") :: number,
		zone:GetAttribute("SpawnY") :: number,
		zone:GetAttribute("CenterZ") :: number
	)
end

local STEPS: { Step } = {
	{
		text = "GRAB A PANCAKE FROM THE GRIDDLE",
		arriveAt = 9,
		target = firstGriddle,
		isDone = function()
			return PlayerStats.number("Stack") > 0
		end,
	},
	{
		text = "PUT IT ON YOUR PLATE",
		arriveAt = PlateSettings.RADIUS + 3,
		target = function(plate)
			return plate.Position
		end,
		isDone = function()
			return PlayerStats.number("Stack") == 0 and PlayerStats.number("Carry") == 0
		end,
	},
	{
		text = "STEP ON THE RED PAD TO LOCK",
		arriveAt = 3,
		target = function(plate)
			local pad = plate:FindFirstChild("LockButton") :: BasePart?
			return if pad then pad.Position else plate.Position
		end,
		isDone = function()
			return PlayerStats.number("PlateLockedUntil") > os.time()
		end,
	},
}

local function isNewPlayer(): boolean
	local startedAt = os.clock()
	while player:GetAttribute("Rebirths") == nil and os.clock() - startedAt < 20 do
		task.wait(0.25)
	end
	return PlayerStats.number("Rebirths") == 0 and #PlayerStats.list("SlotsData") < 3
end

local function arrowPart(size: Vector3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Size = size
	p.Color = COLOR
	p.Material = Enum.Material.Neon
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function buildText(shaft: BasePart): (BillboardGui, TextLabel)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(280, 36)
	bb.StudsOffset = Vector3.new(0, 4.5, 0)
	bb.LightInfluence = 0
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Font = InterfaceSettings.FONT_UI
	text.TextScaled = true
	text.TextColor3 = Color3.fromRGB(255, 225, 90)
	text.TextStrokeColor3 = Color3.fromRGB(60, 30, 10)
	text.TextStrokeTransparency = 0.2
	text.Parent = bb
	bb.Adornee = shaft
	bb.Parent = player:WaitForChild("PlayerGui")
	return bb, text
end

local function run()
	local folder = Instance.new("Folder")
	folder.Name = "GuideArrow"
	folder.Parent = workspace
	local shaft = arrowPart(Vector3.new(0.8, 0.25, 3.2), folder)
	local tip = arrowPart(Vector3.new(2.4, 0.25, 2.4), folder)
	local bb, text = buildText(shaft)

	local function show(isTextVisible: boolean, isArrowVisible: boolean)
		bb.Enabled = isTextVisible
		shaft.Transparency = if isArrowVisible then 0.1 else 1
		tip.Transparency = shaft.Transparency
	end

	local current = 1
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local root = Characters.root(player)
		local plate = PlateFinder.mine()
		if not root or not plate then
			show(false, false)
			return
		end
		while STEPS[current] and STEPS[current].isDone() do
			current += 1
		end
		local step = STEPS[current]
		if not step then
			connection:Disconnect()
			folder:Destroy()
			bb:Destroy()
			return
		end
		local target = step.target(plate)
		if not target then
			show(false, false)
			return
		end
		text.Text = step.text
		local feet = root.Position - Vector3.new(0, 2.6, 0)
		local toTarget = Vector3.new(target.X - feet.X, 0, target.Z - feet.Z)
		if toTarget.Magnitude < step.arriveAt then
			show(true, false)
			shaft.CFrame = CFrame.new(feet)
			return
		end
		show(true, true)
		local direction = toTarget.Unit
		local bob = math.sin(os.clock() * 5) * 0.6
		local base = feet + direction * (7.5 + bob)
		shaft.CFrame = CFrame.lookAt(base, base + direction)
		tip.CFrame = shaft.CFrame * CFrame.new(0, 0, -1.9) * CFrame.Angles(0, math.rad(45), 0)
	end)
end

function GuideArrow.init()
	if isNewPlayer() then
		run()
	end
end

return GuideArrow
