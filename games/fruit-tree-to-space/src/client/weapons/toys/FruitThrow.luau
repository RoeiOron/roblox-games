--!strict
-- Throwing fruit.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SkyTree = ReplicatedStorage:WaitForChild("SkyTree")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local remotes = SkyTree:WaitForChild("Remotes")
local toysRemote = remotes:WaitForChild("Toys") :: RemoteEvent
local player = Players.LocalPlayer
local mouse = player:GetMouse()
local camera = workspace.CurrentCamera
local T = Config.Toys
local RC = Config.Ragdoll

local ToyParts = require(script.Parent.ToyParts)
local BatSwing = require(script.Parent.BatSwing)

local FruitThrow = {}

-- the throw
local lastThrow = 0
function FruitThrow.throwFruit(tool: Tool)
	local char, hum, root = ToyParts.charParts()
	if not (char and hum and root) or hum.Health <= 0 then
		return
	end
	if os.clock() - lastThrow < T.Throw.Cooldown then
		return
	end
	lastThrow = os.clock()
	local head = char:FindFirstChild("Head") :: BasePart?
	local from = head and head.Position or root.Position
	local target = mouse.Hit and mouse.Hit.Position or (from + camera.CFrame.LookVector * 50)
	-- aim help: a bug of mine or a dummy near where you pointed (on screen) = right at it
	local mp = Vector2.new(mouse.X, mouse.Y)
	local best, bestD = nil, 70
	local function consider(p: Vector3)
		local sp, on = camera:WorldToScreenPoint(p)
		if on then
			local dd = (Vector2.new(sp.X, sp.Y) - mp).Magnitude
			if dd < bestD and (p - from).Magnitude <= T.Throw.Range then
				best, bestD = p, dd
			end
		end
	end
	for _, b in BatSwing.myBugs() do
		consider(b:GetPivot().Position)
	end
	for _, t in BatSwing.dummyTorsos() do
		consider(t.Position)
	end
	if best then
		target = best
	end
	toysRemote:FireServer("Throw", target)
	BatSwing.playSwing()
	ToyParts.sound(RC.Sfx.Throw, root, 0.5, 1.2)
	-- the fruit leaves your hand until you can throw again
	for _, p in tool:GetDescendants() do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = 1
		end
	end
	task.delay(T.Throw.Cooldown, function()
		for _, p in tool:GetDescendants() do
			if p:IsA("BasePart") then
				p.LocalTransparencyModifier = 0
			end
		end
	end)
end

return FruitThrow
