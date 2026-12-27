--!strict
-- Shows each message from the server.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UI = require(script.Parent.Parent.UI)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local NotifyRemote = Remotes:WaitForChild("Notify") :: RemoteEvent

local HudParts = require(script.Parent.HudParts)
local NoteList = require(script.Parent.NoteList)
local TopNotices = require(script.Parent.TopNotices)

local Notifications = {}

-- Notifications
local KIND_COLOR = {
	cash = HudParts.MONEY_GREEN,
	ap = UI.ALIEN,
	warn = UI.ORANGE,
	raid = UI.RED,
	win = UI.ALIEN,
	ok = HudParts.WHITE,
	info = HudParts.WHITE,
}

NotifyRemote.OnClientEvent:Connect(function(msg: string, kind: string)
	if kind == "vote" or kind == "upgrade" then
		TopNotices.topNotice(msg, kind)
		return
	end
	NoteList.noteOrder += 1
	local box = UI.make(
		"Frame",
		{
			Size = UDim2.fromOffset(740, 46),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.5,
			BorderSizePixel = 0,
			LayoutOrder = NoteList.noteOrder,
		},
		NoteList.notes
	)
	UI.make(
		"UIGradient",
		{ Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) }) },
		box
	)
	UI.make(
		"UIPadding",
		{ PaddingLeft = UDim.new(0, 10), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) },
		box
	)
	local l = HudParts.label(
		{
			Size = UDim2.fromOffset(720, 38),
			AutomaticSize = Enum.AutomaticSize.Y,
			FontFace = HudParts.SEMI,
			TextSize = 30,
			TextWrapped = true,
			Text = msg,
			TextColor3 = KIND_COLOR[kind] or HudParts.WHITE,
		},
		box
	)
	task.delay(if kind == "raid" or kind == "win" then 8 else 5, function()
		local tw = TweenService:Create(l, TweenInfo.new(0.5), { TextTransparency = 1, TextStrokeTransparency = 1 })
		TweenService:Create(box, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
		tw:Play()
		tw.Completed:Wait()
		box:Destroy()
	end)
	local frames = {}
	for _, c in NoteList.notes:GetChildren() do
		if c:IsA("Frame") then
			table.insert(frames, c)
		end
	end
	if #frames > 5 then
		table.sort(frames, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		frames[1]:Destroy()
	end
	if kind == "raid" or kind == "win" then
		HudParts.flash.BackgroundColor3 = if kind == "raid" then UI.RED else UI.ALIEN
		HudParts.flash.BackgroundTransparency = 0.25
		TweenService:Create(HudParts.flash, TweenInfo.new(2.5), { BackgroundTransparency = 1 }):Play()
	end
end)

return Notifications
