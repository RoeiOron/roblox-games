--!strict
-- FirstPerson: when you zoom all the way in (or the photo camera locks first person), your own alien head,
-- mask, paper and antennae sit right on the camera and the held box fills the middle of the screen. Here, on
-- your client only: your head / body / accessories go invisible, your arms stay, whatever you're carrying fades
-- to see-through, and a small dot marks the centre of the screen (what you're looking at = what E uses).
-- Runs after the camera each frame so it wins over Roblox's own transparency controller if there is one.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Game" then
	return nil
end

local player = Players.LocalPlayer

local FIRST_PERSON_DIST = 1.6 -- studs between the camera and the head that count as first person
local CARRIED_FADE = 0.6 -- LocalTransparencyModifier of the held item in first person

local ARMS = {
	RightUpperArm = true,
	RightLowerArm = true,
	RightHand = true,
	LeftUpperArm = true,
	LeftLowerArm = true,
	LeftHand = true,
	["Right Arm"] = true,
	["Left Arm"] = true,
}

local gui = Instance.new("ScreenGui")
gui.Name = "Crosshair"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 1
gui.Parent = player:WaitForChild("PlayerGui")
local dot = Instance.new("Frame")
dot.AnchorPoint = Vector2.new(0.5, 0.5)
dot.Position = UDim2.fromScale(0.5, 0.5)
dot.Size = UDim2.fromOffset(6, 6)
dot.BackgroundColor3 = Color3.new(1, 1, 1)
dot.BorderSizePixel = 0
dot.Visible = false
dot.Parent = gui
Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
local ring = Instance.new("UIStroke")
ring.Thickness = 1.5
ring.Color = Color3.new(0, 0, 0)
ring.Transparency = 0.3
ring.Parent = dot

local touched: { [Instance]: boolean } = {} -- parts/decals we've changed, so we can put them back

local function setMod(d: Instance, v: number)
	if d:IsA("BasePart") or d:IsA("Decal") then
		(d :: any).LocalTransparencyModifier = v
		touched[d] = true
	end
end

local function restore()
	for d in touched do
		if d.Parent then
			(d :: any).LocalTransparencyModifier = 0
		end
	end
	table.clear(touched)
end

local wasFirst = false
RunService:BindToRenderStep("FirstPersonHide", Enum.RenderPriority.Camera.Value + 2, function()
	local char = player.Character
	local head = char and char:FindFirstChild("Head") :: BasePart?
	local cam = Workspace.CurrentCamera
	local first = head ~= nil and cam ~= nil and (cam.CFrame.Position - head.Position).Magnitude < FIRST_PERSON_DIST
	dot.Visible = first
	if not first then
		if wasFirst then
			restore()
		end
		wasFirst = false
		return
	end
	wasFirst = true
	for _, d in (char :: Model):GetDescendants() do
		if not (d:IsA("BasePart") or d:IsA("Decal")) then
			continue
		end
		if d:FindFirstAncestor("Carried") then
			setMod(d, CARRIED_FADE)
		elseif d:IsA("BasePart") and ARMS[d.Name] then
			setMod(d, 0)
		elseif d:IsA("Decal") and d.Parent and ARMS[d.Parent.Name] then
			setMod(d, 0)
		else
			setMod(d, 1)
		end
	end
end)

return nil
