--!strict
-- The YOU page.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)

local StatsBasics = require(script.Parent.StatsBasics)
local StatsParts = require(script.Parent.StatsParts)
local PicturePicker = require(script.Parent.PicturePicker)

local YouPage = {}

function YouPage.renderYou()
	local s = StatsBasics.myStats()
	local f = StatsBasics.ctx.section(2, 196)
	local c = StatsParts.whiteCard(f)
	local b = StatsBasics.bubble(
		c,
		UDim2.fromOffset(104, 104),
		UDim2.new(0.5, 0, 0, 66),
		s.pic,
		StatsBasics.me.UserId,
		StatsBasics.ORANGE
	)
	local tap = StatsBasics.new(
		"TextButton",
		{ Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = b }
	)
	tap.Activated:Connect(function()
		PicturePicker.openPicker()
	end)
	local pen = StatsBasics.new(
		"Frame",
		{
			Size = UDim2.fromOffset(30, 30),
			Position = UDim2.new(1, 2, 1, 2),
			AnchorPoint = Vector2.new(1, 1),
			BackgroundColor3 = StatsBasics.ORANGE,
			ZIndex = 4,
			Parent = b,
		}
	)
	StatsBasics.corner(pen)
	StatsBasics.text(
		{
			Text = "✏️",
			Font = Enum.Font.BuilderSansBold,
			Size = UDim2.fromScale(0.62, 0.62),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = StatsBasics.CENTER,
			ZIndex = 4,
			Parent = pen,
		},
		nil
	)
	StatsBasics.text(
		{
			Text = StatsBasics.me.DisplayName,
			Size = UDim2.new(0.8, 0, 0, 26),
			Position = UDim2.new(0.5, 0, 0, 128),
			AnchorPoint = Vector2.new(0.5, 0),
			TextColor3 = StatsBasics.DARK,
			Parent = c,
		},
		nil
	)
	StatsBasics.text(
		{
			Text = "@" .. StatsBasics.me.Name,
			Size = UDim2.new(0.8, 0, 0, 16),
			Position = UDim2.new(0.5, 0, 0, 156),
			AnchorPoint = Vector2.new(0.5, 0),
			TextColor3 = StatsBasics.MUTED,
			Font = Enum.Font.GothamBold,
			Parent = c,
		},
		nil
	)
	StatsParts.tiles(3, s)
	local p = StatsBasics.ctx.profile()
	local have, total = 1, 1
	for _, list in { Config.Pics.Plain, Config.Pics.General, Config.Pics.Ach, Config.Pics.Animals } do
		for _, e in list do
			total += 1
			if Config.PicOwned(p, e.id) then
				have += 1
			end
		end
	end
	local bf = StatsBasics.ctx.section(4, 54)
	local cb = StatsBasics.btn(
		"CHANGE PICTURE  " .. have .. "/" .. total,
		StatsBasics.ORANGE,
		{
			Size = UDim2.new(0.8, 0, 0, 48),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = StatsBasics.CENTER,
			Parent = bf,
		}
	)
	cb.Activated:Connect(function()
		PicturePicker.openPicker()
	end)
	if StatsBasics.view.team then
		StatsParts.teamBar(5)
	end
end

return YouPage
