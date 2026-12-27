--!strict
-- Links the hand and fist tools to keys and controller buttons.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local RC = Config.Ragdoll
local player = Players.LocalPlayer

local RagdollState = require(script.Parent.RagdollState)
local Animations = require(script.Parent.Animations)
local MyBody = require(script.Parent.MyBody)
local SelfRagdoll = require(script.Parent.SelfRagdoll)
local Fists = require(script.Parent.Fists)
local Hand = require(script.Parent.Hand)

local HandTools = {}

-- tools + keys
local hooked = setmetatable({}, { __mode = "k" })
local function watchTool(tool: Instance)
	if not tool:IsA("Tool") or hooked[tool] then
		return
	end
	local kind = tool:GetAttribute("Hotbar")
	if kind ~= "Fist" and kind ~= "Hand" then
		return
	end
	hooked[tool] = true
	tool.Activated:Connect(function()
		if kind == "Fist" then
			Fists.doPunch()
		else
			Hand.tryGrab()
		end
	end)
	tool.Unequipped:Connect(function()
		if kind == "Hand" and RagdollState.holding then
			Hand.dropIt(false)
		end
	end)
end
local function watchContainer(c: Instance)
	for _, t in c:GetChildren() do
		watchTool(t)
	end
	c.ChildAdded:Connect(watchTool)
end
player.CharacterAdded:Connect(function(char)
	RagdollState.ragdolled = false
	RagdollState.gettingUp = false
	MyBody.setBusy(false)
	RagdollState.getUpId += 1
	MyBody.clearHold()
	table.clear(Animations.myTracks)
	Fists.guardTrack = nil
	watchContainer(char)
	task.defer(function()
		local bp = player:FindFirstChildOfClass("Backpack")
		if bp then
			watchContainer(bp)
		end
	end)
end)
if player.Character then
	watchContainer(player.Character)
end
do
	local bp = player:FindFirstChildOfClass("Backpack")
	if bp then
		watchContainer(bp)
	end
end

local function handOut(): boolean
	local char = player.Character
	local t = char and char:FindFirstChildOfClass("Tool")
	return t ~= nil and t:GetAttribute("Hotbar") == "Hand"
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	local k = input.KeyCode
	if k == Enum.KeyCode.R or k == Enum.KeyCode.ButtonB then
		SelfRagdoll.doSelf()
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 or k == Enum.KeyCode.ButtonL2 then
		if RagdollState.holding then
			Hand.dropIt(true)
		end
	end
end)
-- while holding, the mouse wheel moves the body nearer / farther (instead of zooming the camera)
local CAS = game:GetService("ContextActionService")
CAS:BindActionAtPriority("SkyTreeHandDistance", function(_, state, input)
	if not (RagdollState.holding and (handOut() or RC.Lite)) then
		return Enum.ContextActionResult.Pass
	end
	if state == Enum.UserInputState.Change then
		RagdollState.holdDist =
			math.clamp(RagdollState.holdDist + input.Position.Z * 1.5, RC.Hand.MinDistance, RC.Hand.MaxDistance)
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.ContextActionPriority.High.Value, Enum.UserInputType.MouseWheel)

return HandTools
