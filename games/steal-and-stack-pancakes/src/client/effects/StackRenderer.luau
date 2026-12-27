--!strict
-- Draws the stack on every player's head. It runs on each client, so a tall tower can bend and wobble
-- smoothly without sending anything over the network. The server only sends the list of pancakes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local CarryingSettings = require(Shared.settings.Carrying)
local InterfaceSettings = require(Shared.settings.Interface)
local PancakeSettings = require(Shared.settings.Pancakes)
local Characters = require(Shared.logic.Characters)
local PancakeKinds = require(Shared.logic.PancakeKinds)
local WorldSigns = require(Shared.logic.WorldSigns)
local PancakeLook = require(Shared.visuals.PancakeLook)

local StackRenderer = {}

local THICK = PancakeSettings.THICKNESS
local LYING = CFrame.Angles(0, 0, math.rad(90))
local POP_TIME = 0.18

type Pancake = { part: BasePart, kind: string, bornAt: number, offset: CFrame }
type Stack = {
	pancakes: { Pancake },
	lean: Vector3, -- smoothed, in world space
	counter: BillboardGui?,
	beacon: BasePart?, -- shown while this player carries a legendary
}

local stacks: { [Player]: Stack } = {}
local container = Instance.new("Folder")
container.Name = "ClientStacks"

local function createPancake(kind: string, index: number): Pancake
	local color, material, scale = PancakeKinds.style(kind)
	local diameter = PancakeSettings.RADIUS * 2 * scale
	local p = Instance.new("Part")
	p.Name = kind
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(THICK * scale, diameter, diameter)
	p.Color = PancakeKinds.tone(color, index)
	p.Material = material
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	PancakeLook.addPicture(p, kind)
	p.Parent = container
	-- The offset depends only on the place in the stack, so it looks random but never jumps around.
	local x, z = math.sin(index * 12.9898) * 0.09, math.cos(index * 78.233) * 0.09
	return {
		part = p,
		kind = kind,
		bornAt = os.clock(),
		offset = CFrame.new(x, 0, z) * CFrame.Angles(0, index * 0.7, 0) * LYING,
	}
end

local function stackOf(player: Player): Stack
	local stack = stacks[player]
	if not stack then
		stack = { pancakes = {}, lean = Vector3.zero, counter = nil, beacon = nil }
		stacks[player] = stack
	end
	return stack
end

local function clear(player: Player)
	local stack = stacks[player]
	if not stack then
		return
	end
	stacks[player] = nil
	for _, pancake in ipairs(stack.pancakes) do
		pancake.part:Destroy()
	end
	if stack.counter then
		stack.counter:Destroy()
	end
	if stack.beacon then
		stack.beacon:Destroy()
	end
end

local function floatingText(
	text: string,
	size: UDim2,
	color: Color3,
	outlineColor: Color3,
	outline: number
): BillboardGui
	local bb = Instance.new("BillboardGui")
	bb.Size = size
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	local l = Instance.new("TextLabel")
	l.Name = "Text"
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Text = text
	l.Font = InterfaceSettings.FONT_WORLD
	l.TextScaled = true
	l.TextColor3 = color
	l.TextStrokeColor3 = outlineColor
	l.TextStrokeTransparency = outline
	l.Parent = bb
	return bb
end

-- Everyone sees who carries a legendary, so there is someone to chase.
local function buildBeacon(): BasePart
	local beam = Instance.new("Part")
	beam.Name = "LegendaryBeacon"
	beam.Shape = Enum.PartType.Cylinder
	beam.Size = Vector3.new(60, 0.6, 0.6)
	beam.Color = Color3.fromRGB(255, 200, 60)
	beam.Material = Enum.Material.Neon
	beam.Transparency = 0.35
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CanTouch = false
	beam.CastShadow = false
	local bb = floatingText(
		"👑 HAS A LEGENDARY",
		WorldSigns.size(200, 40),
		Color3.fromRGB(255, 215, 80),
		Color3.fromRGB(60, 30, 10),
		0
	)
	bb.StudsOffset = Vector3.new(0, 4, 0)
	bb.MaxDistance = 90
	bb.Parent = beam
	beam.Parent = container
	return beam
end

local function syncBeacon(player: Player)
	local stack = stackOf(player)
	local hasLegendary = player:GetAttribute("Legendary") == true
	if hasLegendary and not stack.beacon then
		stack.beacon = buildBeacon()
	elseif not hasLegendary and stack.beacon then
		stack.beacon:Destroy()
		stack.beacon = nil
	end
end

local function syncCounter(stack: Stack, total: number)
	if total > 0 and not stack.counter then
		local bb =
			floatingText("", WorldSigns.size(100, 30), Color3.fromRGB(255, 240, 200), Color3.fromRGB(70, 40, 20), 0.2)
		bb.Name = "StackCount"
		bb.MaxDistance = 50
		bb.Parent = container
		stack.counter = bb
	end
	if stack.counter then
		local text = stack.counter:FindFirstChild("Text") :: TextLabel
		text.Text = "x" .. total
		stack.counter.Enabled = total > 0
	end
end

-- Only the top usually changes, so keep everything below the first difference.
local function syncStack(player: Player)
	local data = player:GetAttribute("StackData")
	local kinds = if type(data) == "string" and data ~= "" then string.split(data, ",") else {}
	local hidden = math.max(0, #kinds - CarryingSettings.MAX_DRAWN) -- very tall stacks show only their top
	local shown = table.move(kinds, hidden + 1, #kinds, 1, {})
	local stack = stackOf(player)
	local pancakes = stack.pancakes
	local same = 0
	while pancakes[same + 1] and pancakes[same + 1].kind == shown[same + 1] do
		same += 1
	end
	for i = #pancakes, same + 1, -1 do
		pancakes[i].part:Destroy()
		table.remove(pancakes, i)
	end
	for i = same + 1, #shown do
		table.insert(pancakes, createPancake(shown[i], i))
	end
	syncCounter(stack, #kinds)
end

-- Leans the stack away from the direction of travel. Taller stacks lean more and settle more slowly.
local function updateLean(stack: Stack, velocity: Vector3, dt: number)
	local n = #stack.pancakes
	local target = -Vector3.new(velocity.X, 0, velocity.Z) * (0.012 + n * 0.0006)
	local stiffness = math.clamp(10 - n * 0.08, 3, 10)
	stack.lean = stack.lean:Lerp(target, math.min(1, dt * stiffness))
end

local function placePancakes(player: Player, stack: Stack, head: BasePart, t: number)
	local n = #stack.pancakes
	local amount = stack.lean.Magnitude
	local direction = if amount > 1e-4 then stack.lean.Unit else Vector3.xAxis
	local axis = direction:Cross(Vector3.yAxis)
	local maxAngle = math.min(amount, 0.9)
	local wobble = math.sin(t * 2.4 + player.UserId % 7) * 0.025 * math.min(n, 30) / 30
	local position = (head.CFrame * CFrame.new(0, 0.75, 0)).Position
	local right = head.CFrame.RightVector
	for i, pancake in ipairs(stack.pancakes) do
		local f = i / n -- the bend grows towards the top
		local angle = maxAngle * f * f + wobble * f
		local up = CFrame.fromAxisAngle(axis, -angle):VectorToWorldSpace(Vector3.yAxis)
		local halfHeight = pancake.part.Size.X / 2
		position += up * halfHeight
		local side = right - up * right:Dot(up)
		side = if side.Magnitude > 1e-3 then side.Unit else Vector3.xAxis
		pancake.part.CFrame = CFrame.fromMatrix(position, side, up) * pancake.offset
		local age = t - pancake.bornAt
		pancake.part.Transparency = if age < POP_TIME then 0.7 * (1 - age / POP_TIME) else 0
		position += up * halfHeight
	end
end

local function hide(stack: Stack)
	for _, pancake in ipairs(stack.pancakes) do
		pancake.part.CFrame = CFrame.new(0, -500, 0)
	end
	if stack.counter then
		stack.counter.Enabled = false
	end
end

local function draw(player: Player, stack: Stack, dt: number)
	local head = player.Character and player.Character:FindFirstChild("Head") :: BasePart?
	local root = Characters.root(player)
	if not head or not root then
		hide(stack)
		return
	end
	local n = #stack.pancakes
	if stack.counter then
		stack.counter.Adornee = head
		stack.counter.Enabled = n > 0
		stack.counter.StudsOffset = Vector3.new(0, 2.4 + n * THICK, 0)
	end
	if stack.beacon then
		stack.beacon.CFrame = CFrame.new(head.Position + Vector3.new(0, 32 + n * THICK, 0)) * LYING
	end
	if n > 0 then
		updateLean(stack, root.AssemblyLinearVelocity, dt)
		placePancakes(player, stack, head, os.clock())
	end
end

local function track(player: Player)
	player:GetAttributeChangedSignal("StackData"):Connect(function()
		syncStack(player)
	end)
	player:GetAttributeChangedSignal("Legendary"):Connect(function()
		syncBeacon(player)
	end)
	player.CharacterRemoving:Connect(function()
		clear(player)
	end)
	player.CharacterAdded:Connect(function()
		task.defer(syncStack, player)
	end)
	syncStack(player)
	syncBeacon(player)
end

function StackRenderer.init()
	container.Parent = workspace.CurrentCamera
	Players.PlayerAdded:Connect(track)
	Players.PlayerRemoving:Connect(clear)
	for _, player in ipairs(Players:GetPlayers()) do
		track(player)
	end
	RunService.RenderStepped:Connect(function(dt: number)
		for player, stack in pairs(stacks) do
			draw(player, stack, dt)
		end
	end)
end

return StackRenderer
