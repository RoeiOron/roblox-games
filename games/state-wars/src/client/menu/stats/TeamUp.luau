--!strict
-- "Join my team?" and the team while it waits for a match.

local StatsBasics = require(script.Parent.StatsBasics)
local PicturePicker = require(script.Parent.PicturePicker)

local TeamUp = {}

function TeamUp.showAsk(info: any)
	if StatsBasics.askGui then
		StatsBasics.askGui:Destroy()
	end
	local gui = PicturePicker.popupGui("TeamAsk", 40)
	StatsBasics.askGui = gui
	local box = StatsBasics.new(
		"Frame",
		{
			Size = UDim2.new(0.86, 0, 0, 250),
			Position = UDim2.fromScale(0.5, 0.45),
			AnchorPoint = StatsBasics.CENTER,
			BackgroundColor3 = Color3.fromRGB(38, 48, 63),
			Parent = gui,
		}
	)
	StatsBasics.corner(box, 20)
	StatsBasics.new("UISizeConstraint", { MaxSize = Vector2.new(380, 250), Parent = box })
	StatsBasics.bubble(box, UDim2.fromOffset(76, 76), UDim2.new(0.5, 0, 0, 52), info.pic, info.id, nil)
	StatsBasics.text(
		{
			Text = tostring(info.name) .. " wants to team up!",
			Size = UDim2.new(0.9, 0, 0, 26),
			Position = UDim2.new(0.5, 0, 0, 98),
			AnchorPoint = Vector2.new(0.5, 0),
			Parent = box,
		},
		nil
	)
	StatsBasics.text(
		{
			Text = "Teams 3v3 · you'll be on the same side",
			Size = UDim2.new(0.86, 0, 0, 16),
			Position = UDim2.new(0.5, 0, 0, 130),
			AnchorPoint = Vector2.new(0.5, 0),
			TextColor3 = Color3.fromRGB(185, 195, 215),
			Font = Enum.Font.GothamBold,
			Parent = box,
		},
		nil
	)
	local yes = StatsBasics.btn(
		"JOIN",
		StatsBasics.GREEN,
		{
			Size = UDim2.new(0.38, 0, 0, 50),
			Position = UDim2.new(0.28, 0, 1, -18),
			AnchorPoint = Vector2.new(0.5, 1),
			Parent = box,
		}
	)
	local no = StatsBasics.btn(
		"NO",
		StatsBasics.OFF,
		{
			Size = UDim2.new(0.38, 0, 0, 50),
			Position = UDim2.new(0.72, 0, 1, -18),
			AnchorPoint = Vector2.new(0.5, 1),
			Parent = box,
		}
	)
	local function reply(ok: boolean)
		StatsBasics.ctx.R.TeamReply:FireServer(ok)
		if StatsBasics.askGui == gui then
			StatsBasics.askGui = nil
		end
		gui:Destroy()
	end
	yes.Activated:Connect(function()
		reply(true)
	end)
	no.Activated:Connect(function()
		reply(false)
	end)
	task.delay(60, function()
		if gui.Parent then
			reply(false)
		end
	end)
end

-- the teams queue screen shows your team's heads under the text
function TeamUp.queue(queueFrame: Frame, mode: string?)
	if not StatsBasics.queueRow or StatsBasics.queueRow.Parent ~= queueFrame then
		StatsBasics.queueRow = StatsBasics.new(
			"Frame",
			{
				Name = "TeamHeads",
				Size = UDim2.new(0.6, 0, 0, 60),
				Position = UDim2.fromScale(0.5, 0.58),
				AnchorPoint = StatsBasics.CENTER,
				BackgroundTransparency = 1,
				Parent = queueFrame,
			}
		)
	end
	local qr = StatsBasics.queueRow :: Frame
	for _, ch in qr:GetChildren() do
		ch:Destroy()
	end
	qr.Visible = mode == "TVT" and StatsBasics.view.team ~= nil
	if not qr.Visible then
		return
	end
	for k, m in StatsBasics.view.team.members do
		StatsBasics.bubble(
			qr,
			UDim2.fromOffset(52, 52),
			UDim2.new(0.5, (k - (#StatsBasics.view.team.members + 1) / 2) * 62, 0.5, 0),
			m.pic,
			m.id,
			StatsBasics.GREEN
		)
	end
end

return TeamUp
