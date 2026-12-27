--!strict
-- The window for talking to a dummy that follows you.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SkyTree = ReplicatedStorage:WaitForChild("SkyTree")
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit)
local remotes = SkyTree:WaitForChild("Remotes")
local talkRemote = remotes:WaitForChild("DummyTalk", 60) :: RemoteEvent?

local WeaponView = require(script.Parent.WeaponView)

local CrewCommands = {}

-- TALK: a "Talk" prompt (T / tap) on every dummy opens the menu for it
local talk = Instance.new("Frame")
talk.Name = "TalkMenu"
talk.AnchorPoint = Vector2.new(0.5, 1)
talk.Position = UDim2.new(0.5, 0, 1, -150)
talk.Size = UDim2.fromOffset(560, 200)
talk.BackgroundColor3 = WeaponView.rgb(28, 28, 38)
talk.BackgroundTransparency = 0.08
talk.Visible = false
talk.Parent = WeaponView.gui
UIKit.corner(talk, 16)
UIKit.stroke(talk, WeaponView.rgb(255, 255, 255), 2, 0.5)
WeaponView.fitScale(talk, 560, 360)
local talkTitle =
	UIKit.label(talk, "", UDim2.new(1, -70, 0, 34), UDim2.fromOffset(14, 6), 26, 3, WeaponView.rgb(255, 255, 255), 2)
talkTitle.TextXAlignment = Enum.TextXAlignment.Left
local talkClose =
	UIKit.button(talk, WeaponView.rgb(230, 70, 70), UDim2.fromOffset(38, 38), UDim2.new(1, -48, 0, 6), 3, "X", 24)
local tgrid = Instance.new("Frame")
tgrid.BackgroundTransparency = 1
tgrid.Position = UDim2.fromOffset(10, 46)
tgrid.Size = UDim2.new(1, -20, 1, -54)
tgrid.Parent = talk
local tl = Instance.new("UIGridLayout")
tl.CellSize = UDim2.new(0.2, -8, 0.5, -8)
tl.CellPadding = UDim2.fromOffset(8, 8)
tl.SortOrder = Enum.SortOrder.LayoutOrder
tl.Parent = tgrid
local talkTarget: Model? = nil
local COMMANDS = {
	{ "Hello", "👋", "Hello" },
	{ "HowAreYou", "😊", "How are you?" },
	{ "Name", "🏷️", "Your name?" },
	{ "WhatHappened", "❓", "What happened?" },
	{ "Compliment", "💖", "You're cool!" },
	{ "Follow", "🚶", "Follow me" },
	{ "Stay", "🧍", "Stay here" },
	{ "Sit", "🪑", "Sit down" },
	{ "Dance", "💃", "Dance!" },
	{ "Help", "🩺", "Help the hurt one" },
}
for i, c in COMMANDS do
	local b, txt =
		UIKit.button(tgrid, WeaponView.rgb(70, 75, 100), UDim2.fromScale(1, 1), nil, 3, c[2] .. "\n" .. c[3], 17)
	b.LayoutOrder = i
	txt.TextWrapped = true
	b.Activated:Connect(function()
		if talkTarget and talkRemote then
			talkRemote:FireServer(talkTarget, c[1])
		end
	end)
end
talkClose.Activated:Connect(function()
	talk.Visible = false
	talkTarget = nil
end)
local function openTalk(d: Model)
	talkTarget = d
	local kind = d:GetAttribute("Personality")
	local icons = { Fighter = "🥊", Coward = "😨", Medic = "🩺", Joker = "🤡", Pacifist = "🕊️" }
	talkTitle.Text = "💬 Talk to " .. tostring(d:GetAttribute("DummyName") or "Dummy") .. " " .. (icons[kind] or "")
	talk.Visible = true
end
-- close when you walk away / it's gone
RunService.Heartbeat:Connect(function()
	if talk.Visible then
		local _, _, root = WeaponView.charParts()
		local t = talkTarget and talkTarget.Parent and talkTarget:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not (root and t) or (root.Position - t.Position).Magnitude > 13 or talkTarget:GetAttribute("Ragdolled") then
			talk.Visible = false
			talkTarget = nil
		end
	end
end)

-- (the dummies stream in and out: a prompt goes on every UpperTorso that shows up)
local function addPrompt(torso: Instance)
	local d = torso.Parent
	if
		not (torso.Name == "UpperTorso" and torso:IsA("BasePart") and d and d:IsA("Model")) or d:GetAttribute("Boss")
	then
		return -- (the bully doesn't talk)
	end
	task.spawn(function()
		if torso:FindFirstChild("TalkPrompt") then
			return
		end
		local p = Instance.new("ProximityPrompt")
		p.Name = "TalkPrompt"
		p.ActionText = "Talk"
		p.ObjectText = tostring(d:GetAttribute("DummyName") or "")
		p.HoldDuration = 0
		p.MaxActivationDistance = 11
		p.RequiresLineOfSight = false
		p.KeyboardKeyCode = Enum.KeyCode.T
		p.GamepadKeyCode = Enum.KeyCode.ButtonY
		p.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton -- (only the nearest dummy's T; never hides other prompts)
		p.UIOffset = Vector2.new(0, 40)
		p.Parent = torso
		p.Triggered:Connect(function()
			openTalk(d :: Model)
		end)
		d:GetAttributeChangedSignal("DummyName"):Connect(function()
			p.ObjectText = tostring(d:GetAttribute("DummyName") or "")
		end)
		-- no talking to someone lying on the ground
		d:GetAttributeChangedSignal("Ragdolled"):Connect(function()
			p.Enabled = not d:GetAttribute("Ragdolled")
		end)
	end)
end
task.spawn(function()
	local f = workspace:WaitForChild("RagdollDummies", 120)
	if not f then
		return
	end
	for _, d in f:GetDescendants() do
		addPrompt(d)
	end
	f.DescendantAdded:Connect(addPrompt)
end)

return CrewCommands
