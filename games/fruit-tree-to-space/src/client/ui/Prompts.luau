--!strict
--[[
	every ProximityPrompt in the game drawn
	in OUR style (Nunito + ink outline, chunky key badge) and right for every device:
	  PC     -> a white "E" key cap      (press E, or click the prompt)
	  Phone  -> a green round TAP button (tap it; keep holding for hold prompts)
	  Xbox   -> the controller button picture (UserInputService:GetImageForKeyCode)
	It also rewrites "Press E" texts in the world (CollectionService tag "InputHint") with
	InputText.fix: "Tap" on phones, "Press X" on Xbox.

	HOW: prompts are switched to Style = Custom on THIS client only (a local override), so if
	this script ever breaks, Roblox's default prompts still show. ProximityPromptService tells
	us when a prompt should appear (PromptShown) and disappear (PromptHidden); we build a
	BillboardGui in PlayerGui (it must live there to receive taps). Keys still trigger the
	prompt by themselves; taps and clicks call prompt:InputHoldBegin() / InputHoldEnd().
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local InputText = require(ReplicatedStorage.SkyTree.Shared.logic.InputText)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)

local INK = Color3.fromRGB(15, 15, 22)
local FONT = Config.FONT -- the game font (Nunito ExtraBold), like every other text
local ACTION_SIZE = 28
local OBJECT_SIZE = 17
local BADGE = 60

-- 1) Our style for every prompt (client-only override)
local function adopt(d: Instance)
	if d:IsA("ProximityPrompt") then
		d.Style = Enum.ProximityPromptStyle.Custom
	end
end
for _, d in workspace:GetDescendants() do
	adopt(d)
end
workspace.DescendantAdded:Connect(adopt)

-- small UI helpers (same look as the rest of the HUD)
local function corner(parent: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end
local function stroke(parent: Instance, color: Color3, t: number, border: boolean?)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = t
	if border then
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	end
	s.Parent = parent
	return s
end
local function text(parent: Instance, str: string, size: number, color: Color3, outline: number?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = FONT
	l.TextSize = size
	l.TextColor3 = color
	l.Text = str
	l.Parent = parent
	if outline and outline > 0 then
		stroke(l, INK, outline)
	end
	return l
end
-- text width in pixels (GetTextBoundsAsync understands Font objects with weights)
local widthCache: { [string]: number } = {}
local function width(str: string, size: number): number
	local key = size .. "|" .. str
	if widthCache[key] then
		return widthCache[key]
	end
	local params = Instance.new("GetTextBoundsParams")
	params.Text = str
	params.Font = FONT
	params.Size = size
	params.Width = 1000
	local ok, v = pcall(function()
		return TextService:GetTextBoundsAsync(params)
	end)
	local w = ok and v.X or #str * size * 0.6
	widthCache[key] = w
	return w
end

-- 2) The prompt UI
local shown: { [ProximityPrompt]: () -> () } = {} -- prompt -> cleanup function

local function keyBadge(parent: Instance, prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType): Frame
	local badge = Instance.new("Frame")
	badge.Name = "Key"
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, 0, 0.5, 0)
	badge.Size = UDim2.fromOffset(BADGE, BADGE)
	badge.ZIndex = 3
	badge.Parent = parent
	if inputType == Enum.ProximityPromptInputType.Touch then
		-- a big green round button: you tap the prompt itself
		badge.BackgroundColor3 = Color3.fromRGB(60, 200, 80)
		corner(badge, BADGE / 2)
		stroke(badge, INK, 3, true)
		local t = text(badge, prompt.HoldDuration > 0 and "HOLD" or "TAP", 19, Color3.new(1, 1, 1), 2)
		t.Size = UDim2.fromScale(1, 1)
		t.ZIndex = 5
	elseif inputType == Enum.ProximityPromptInputType.Gamepad then
		badge.BackgroundTransparency = 1
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromScale(1, 1)
		img.Image = UserInputService:GetImageForKeyCode(prompt.GamepadKeyCode)
		img.ZIndex = 5
		img.Parent = badge
	else
		-- a white key cap with the key on it
		badge.BackgroundColor3 = Color3.new(1, 1, 1)
		corner(badge, 12)
		stroke(badge, INK, 3, true)
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 205, 215))
		g.Parent = badge
		local key = UserInputService:GetStringForKeyCode(prompt.KeyboardKeyCode)
		if key == "" then
			key = prompt.KeyboardKeyCode.Name
		end
		local t = text(badge, key, 34, INK, 0)
		t.Size = UDim2.fromScale(1, 1)
		t.ZIndex = 5
	end
	-- hold progress: a golden fill rising inside the badge
	local clip = Instance.new("Frame")
	clip.Name = "HoldClip"
	clip.BackgroundTransparency = 1
	clip.ClipsDescendants = true
	clip.Size = UDim2.fromScale(1, 1)
	clip.ZIndex = 4
	clip.Parent = badge
	local fill = Instance.new("Frame")
	fill.Name = "HoldFill"
	fill.AnchorPoint = Vector2.new(0, 1)
	fill.Position = UDim2.fromScale(0, 1)
	fill.Size = UDim2.fromScale(1, 0)
	fill.BackgroundColor3 = Color3.fromRGB(255, 205, 40)
	fill.BackgroundTransparency = 0.25
	fill.ZIndex = 4
	fill.Parent = clip
	corner(fill, inputType == Enum.ProximityPromptInputType.Touch and BADGE / 2 or 12)
	return badge
end

local function show(prompt: ProximityPrompt, inputType: Enum.ProximityPromptInputType)
	if shown[prompt] then
		shown[prompt]()
	end
	local adornee = prompt.Parent
	if not adornee or not (adornee:IsA("BasePart") or adornee:IsA("Attachment") or adornee:IsA("Model")) then
		return
	end

	local gui = Instance.new("BillboardGui")
	gui.Name = "SkyTreePrompt"
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.Active = true
	gui.Adornee = adornee
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Global

	local button = Instance.new("TextButton") -- the whole prompt can be tapped / clicked
	button.Name = "Hit"
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundTransparency = 1
	button.Size = UDim2.fromScale(1, 1)
	button.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = button

	-- the words, on a dark-blue pill (like our windows)
	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0, 0.5)
	panel.Position = UDim2.new(0, BADGE - 14, 0.5, 0)
	panel.BackgroundColor3 = Color3.fromRGB(28, 40, 82)
	panel.BackgroundTransparency = 0.12
	panel.ZIndex = 1
	panel.Parent = button
	corner(panel, 14)
	stroke(panel, INK, 3, true)
	local action = text(panel, "", ACTION_SIZE, Color3.new(1, 1, 1), 2.5)
	action.TextXAlignment = Enum.TextXAlignment.Left
	action.ZIndex = 2
	local object = text(panel, "", OBJECT_SIZE, Color3.fromRGB(185, 215, 255), 2)
	object.TextXAlignment = Enum.TextXAlignment.Left
	object.ZIndex = 2

	local badge = keyBadge(button, prompt, inputType)
	local fill = badge:FindFirstChild("HoldFill", true) :: Frame

	local function layout()
		local a, o = prompt.ActionText, prompt.ObjectText
		action.Text, object.Text = a, o
		object.Visible = o ~= ""
		local w = math.max(width(a, ACTION_SIZE), o ~= "" and width(o, OBJECT_SIZE) or 0)
		local panelW = math.ceil(w) + 14 + 30
		local h = o ~= "" and 58 or 46
		panel.Size = UDim2.fromOffset(panelW, h)
		if o ~= "" then
			object.Position = UDim2.fromOffset(30, 5)
			object.Size = UDim2.new(1, -34, 0, 18)
			action.Position = UDim2.fromOffset(30, 23)
			action.Size = UDim2.new(1, -34, 0, 30)
		else
			action.Position = UDim2.fromOffset(30, 8)
			action.Size = UDim2.new(1, -34, 0, 30)
		end
		local total = BADGE - 14 + panelW
		gui.Size = UDim2.fromOffset(total, BADGE + 6)
		gui.SizeOffset = Vector2.new(prompt.UIOffset.X / total, prompt.UIOffset.Y / (BADGE + 6))
	end
	layout()

	local conns: { RBXScriptConnection } = {}
	local holding = false
	table.insert(
		conns,
		button.InputBegan:Connect(function(input)
			local t = input.UserInputType
			if
				(t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1)
				and input.UserInputState ~= Enum.UserInputState.Change
				and prompt.Enabled
			then
				holding = true
				prompt:InputHoldBegin()
			end
		end)
	)
	table.insert(
		conns,
		button.InputEnded:Connect(function(input)
			local t = input.UserInputType
			if holding and (t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1) then
				holding = false
				prompt:InputHoldEnd()
			end
		end)
	)
	table.insert(
		conns,
		prompt.PromptButtonHoldBegan:Connect(function()
			if prompt.HoldDuration > 0 then
				fill.Size = UDim2.fromScale(1, 0)
				TweenService:Create(
					fill,
					TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear),
					{ Size = UDim2.fromScale(1, 1) }
				):Play()
			end
		end)
	)
	table.insert(
		conns,
		prompt.PromptButtonHoldEnded:Connect(function()
			TweenService:Create(fill, TweenInfo.new(0.15), { Size = UDim2.fromScale(1, 0) }):Play()
		end)
	)
	table.insert(
		conns,
		prompt.Triggered:Connect(function()
			-- a little "press" pop
			scale.Scale = 0.86
			TweenService
				:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
				:Play()
		end)
	)
	table.insert(conns, prompt:GetPropertyChangedSignal("ActionText"):Connect(layout))
	table.insert(conns, prompt:GetPropertyChangedSignal("ObjectText"):Connect(layout))

	local function cleanup()
		if shown[prompt] ~= cleanup then
			return
		end
		shown[prompt] = nil
		for _, c in conns do
			c:Disconnect()
		end
		if holding and prompt.Parent then
			holding = false
			pcall(function()
				prompt:InputHoldEnd()
			end)
		end
		gui:Destroy()
	end
	shown[prompt] = cleanup
	table.insert(conns, prompt.PromptHidden:Connect(cleanup))
	table.insert(conns, prompt.Destroying:Connect(cleanup))
	table.insert(
		conns,
		prompt.AncestryChanged:Connect(function()
			if not prompt:IsDescendantOf(workspace) then
				cleanup()
			end
		end)
	)

	gui.Parent = playerGui
	-- pop in
	scale.Scale = 0.6
	TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
end

ProximityPromptService.PromptShown:Connect(function(prompt, inputType)
	if prompt.Style == Enum.ProximityPromptStyle.Custom then
		show(prompt, inputType)
	end
end)

-- 3) World texts that say "Press E" (tag "InputHint"): the right words for this device
local raw: { [Instance]: string } = {}
local function relabel(label: Instance)
	if not (label:IsA("TextLabel") or label:IsA("TextButton")) then
		return
	end
	local l = label :: TextLabel
	if raw[l] == nil then
		raw[l] = l.Text
		l:GetPropertyChangedSignal("Text"):Connect(function()
			-- the server changed it: that's the new original text
			if l.Text ~= InputText.fix(raw[l] or "") then
				raw[l] = l.Text
				l.Text = InputText.fix(l.Text)
			end
		end)
		l.Destroying:Connect(function()
			raw[l] = nil
		end)
	end
	l.Text = InputText.fix(raw[l])
end
for _, l in CollectionService:GetTagged("InputHint") do
	relabel(l)
end
CollectionService:GetInstanceAddedSignal("InputHint"):Connect(relabel)
InputText.changed(function()
	for l in raw do
		if l.Parent then
			l.Text = InputText.fix(raw[l])
		end
	end
end)

return nil
