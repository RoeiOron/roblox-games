--!strict
-- Cards, tiles, rows and the team bar.

local StatsBasics = require(script.Parent.StatsBasics)
local Friends = require(script.Parent.Friends)

local StatsParts = {}

function StatsParts.segment(order: number)
	local f = StatsBasics.ctx.section(order, 46)
	local bg =
		StatsBasics.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = StatsBasics.MINT, Parent = f })
	StatsBasics.corner(bg, 12)
	StatsBasics.new(
		"UIPadding",
		{
			PaddingLeft = UDim.new(0, 4),
			PaddingRight = UDim.new(0, 4),
			PaddingTop = UDim.new(0, 4),
			PaddingBottom = UDim.new(0, 4),
			Parent = bg,
		}
	)
	StatsBasics.new(
		"UIListLayout",
		{ FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), Parent = bg }
	)
	for i, k in { "You", "Friends" } do
		local on = StatsBasics.view.tab == k
		local b = StatsBasics.new(
			"TextButton",
			{
				Text = "",
				LayoutOrder = i,
				AutoButtonColor = true,
				Size = UDim2.new(0.5, -2, 1, 0),
				BackgroundColor3 = if on then StatsBasics.ORANGE else StatsBasics.MINT,
				Parent = bg,
			}
		)
		StatsBasics.corner(b, 10)
		StatsBasics.text(
			{
				Text = string.upper(k),
				Size = UDim2.fromScale(0.6, 0.62),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = StatsBasics.CENTER,
				TextColor3 = if on then StatsBasics.WHITE else StatsBasics.TEAL,
				Parent = b,
			},
			nil
		)
		b.Activated:Connect(function()
			StatsBasics.view.tab = k
			StatsBasics.ctx.renderPage()
		end)
	end
end

function StatsParts.whiteCard(f: Frame): Frame
	local c =
		StatsBasics.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = StatsBasics.WHITE, Parent = f })
	StatsBasics.corner(c, 14)
	StatsBasics.new("UIStroke", { Thickness = 2, Color = StatsBasics.LINE, Parent = c })
	return c
end

function StatsParts.tiles(order: number, s: any)
	local f = StatsBasics.ctx.section(order, 92)
	StatsBasics.new(
		"UIListLayout",
		{ FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), Parent = f }
	)
	for i, t in { { s.lv, "LEVEL" }, { s.ffa, "FFA WINS" }, { s.team, "TEAM WINS" } } do
		local c = StatsBasics.new(
			"Frame",
			{ LayoutOrder = i, Size = UDim2.new(1 / 3, -6, 1, 0), BackgroundColor3 = StatsBasics.WHITE, Parent = f }
		)
		StatsBasics.corner(c, 14)
		StatsBasics.new("UIStroke", { Thickness = 2, Color = StatsBasics.LINE, Parent = c })
		StatsBasics.text(
			{
				Text = tostring(t[1]),
				Size = UDim2.new(0.8, 0, 0, 44),
				Position = UDim2.new(0.5, 0, 0, 8),
				AnchorPoint = Vector2.new(0.5, 0),
				TextColor3 = StatsBasics.DARK,
				Font = Enum.Font.GothamBlack,
				Parent = c,
			},
			nil
		)
		StatsBasics.text(
			{
				Text = t[2],
				Size = UDim2.new(0.86, 0, 0, 18),
				Position = UDim2.new(0.5, 0, 1, -10),
				AnchorPoint = Vector2.new(0.5, 1),
				TextColor3 = StatsBasics.MUTED,
				Parent = c,
			},
			nil
		)
	end
end

function StatsParts.teamBar(order: number)
	local f = StatsBasics.ctx.section(order, 64)
	local c = StatsParts.whiteCard(f)
	StatsBasics.text(
		{
			Text = "YOUR TEAM\n"
				.. tostring(if StatsBasics.view.team then #StatsBasics.view.team.members else 1)
				.. "/3",
			Size = UDim2.new(0, 70, 0.7, 0),
			Position = UDim2.new(0, 10, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			TextColor3 = StatsBasics.TEAL,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = c,
		},
		nil
	)
	local members = if StatsBasics.view.team
		then StatsBasics.view.team.members
		else { { id = StatsBasics.me.UserId, pic = StatsBasics.myStats().pic } }
	for k = 1, 3 do
		local m = members[k]
		local pos = UDim2.new(0, 104 + (k - 1) * 50, 0.5, 0)
		if m then
			StatsBasics.bubble(
				c,
				UDim2.fromScale(0.72, 0.72),
				pos,
				m.pic,
				m.id,
				if m.id == StatsBasics.me.UserId then StatsBasics.GREEN else StatsBasics.WHITE
			)
		else
			local e = StatsBasics.new(
				"Frame",
				{
					Size = UDim2.fromScale(0.66, 0.66),
					SizeConstraint = Enum.SizeConstraint.RelativeYY,
					Position = pos,
					AnchorPoint = StatsBasics.CENTER,
					BackgroundTransparency = 1,
					Parent = c,
				}
			)
			StatsBasics.corner(e)
			StatsBasics.new("UIStroke", { Thickness = 2, Color = StatsBasics.LINE, Parent = e })
			StatsBasics.text(
				{
					Text = "+",
					Size = UDim2.fromScale(0.6, 0.6),
					Position = UDim2.fromScale(0.5, 0.5),
					AnchorPoint = StatsBasics.CENTER,
					TextColor3 = StatsBasics.LINE,
					Parent = e,
				},
				nil
			)
		end
	end
	local play = StatsBasics.btn(
		"PLAY TEAMS",
		StatsBasics.GREEN,
		{
			Size = UDim2.new(0, 112, 0, 40),
			Position = UDim2.new(1, if StatsBasics.view.team then -48 else -8, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			Parent = c,
		}
	)
	play.Activated:Connect(function()
		StatsBasics.ctx.playMode("TVT")
	end)
	if StatsBasics.view.team then
		local x = StatsBasics.btn(
			"X",
			Color3.fromRGB(226, 85, 85),
			{
				Size = UDim2.fromOffset(34, 34),
				Position = UDim2.new(1, -8, 0.5, 0),
				AnchorPoint = Vector2.new(1, 0.5),
				Parent = c,
			}
		)
		x.Activated:Connect(function()
			StatsBasics.ctx.R.TeamLeave:FireServer()
		end)
	end
end

function StatsParts.header(order: number, title: string, chips: boolean)
	local f = StatsBasics.ctx.section(order, 34)
	StatsBasics.text(
		{
			Text = title,
			Size = UDim2.new(0.4, 0, 0, 22),
			Position = UDim2.new(0, 2, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = StatsBasics.TEAL,
			Parent = f,
		},
		nil
	)
	if not chips then
		return
	end
	local row = StatsBasics.new(
		"Frame",
		{
			Size = UDim2.new(0.6, 0, 0, 26),
			Position = UDim2.new(1, 0, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundTransparency = 1,
			Parent = f,
		}
	)
	StatsBasics.new(
		"UIListLayout",
		{
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			Padding = UDim.new(0, 6),
			Parent = row,
		}
	)
	for i, k in { { "lv", "LEVEL" }, { "ffa", "FFA" }, { "team", "TEAM" } } do
		local on = StatsBasics.view.sort == k[1]
		local b = StatsBasics.new(
			"TextButton",
			{
				Text = "",
				LayoutOrder = i,
				Size = UDim2.new(0, if i == 1 then 64 else 50, 1, 0),
				BackgroundColor3 = if on then StatsBasics.GREEN else StatsBasics.MINT,
				Parent = row,
			}
		)
		StatsBasics.corner(b, 9)
		StatsBasics.text(
			{
				Text = k[2],
				Size = UDim2.fromScale(0.8, 0.6),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = StatsBasics.CENTER,
				TextColor3 = if on then StatsBasics.WHITE else StatsBasics.TEAL,
				Parent = b,
			},
			nil
		)
		b.Activated:Connect(function()
			StatsBasics.view.sort = k[1]
			StatsBasics.ctx.renderPage()
		end)
	end
end

-- one friend row: [rank] pic name (online dot) / stats line, and a button on the right
function StatsParts.row(order: number, f: any, rank: number?, isMe: boolean)
	local sec = StatsBasics.ctx.section(order, 58)
	local c = StatsParts.whiteCard(sec)
	if isMe then
		(c:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = StatsBasics.GREEN
	end
	local x = 8
	if rank then
		StatsBasics.text(
			{
				Text = tostring(rank),
				Size = UDim2.new(0, 22, 0, 24),
				Position = UDim2.new(0, 8, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
				TextColor3 = StatsBasics.GOLD,
				Parent = c,
			},
			Color3.fromRGB(200, 150, 20)
		)
		x = 36
	end
	StatsBasics.bubble(c, UDim2.fromScale(0.74, 0.74), UDim2.new(0, x + 21, 0.5, 0), f.s and f.s.pic or "", f.id, nil)
	local nameL = StatsBasics.text(
		{
			Text = (f.dn or f.name or "?") .. (if isMe then " (you)" else ""),
			Size = UDim2.new(0.5, 0, 0, 20),
			Position = UDim2.new(0, x + 50, 0, 8),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = StatsBasics.DARK,
			Parent = c,
		},
		nil
	)
	if f.online and not isMe then
		local d = StatsBasics.new(
			"Frame",
			{
				Size = UDim2.fromOffset(10, 10),
				Position = UDim2.new(0, x + 46, 0, 13),
				AnchorPoint = Vector2.new(1, 0),
				BackgroundColor3 = StatsBasics.GREEN,
				Parent = c,
			}
		)
		StatsBasics.corner(d)
	end
	local sub = if f.s
		then string.format("LVL %d · FFA %d · TEAM %d", f.s.lv or 1, f.s.ffa or 0, f.s.team or 0)
		elseif f.known then "hasn't played yet"
		else "loading…"
	StatsBasics.text(
		{
			Text = sub,
			Size = UDim2.new(0.5, 0, 0, 14),
			Position = UDim2.new(0, x + 50, 1, -10),
			AnchorPoint = Vector2.new(0, 1),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = StatsBasics.MUTED,
			Font = Enum.Font.GothamBold,
			Parent = c,
		},
		nil
	)
	local _ = nameL
	if isMe then
		return
	end
	local bsize = {
		Size = UDim2.new(0, 92, 0, 36),
		Position = UDim2.new(1, -8, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		Parent = c,
	}
	if not f.s then
		local b = StatsBasics.btn("INVITE", StatsBasics.BLUE, bsize)
		b.Activated:Connect(function()
			Friends.invite(f.id, "inv")
		end)
	elseif StatsBasics.inTeam(f.id) then
		StatsBasics.btn("IN TEAM", StatsBasics.OFF, bsize)
	elseif not f.online then
		StatsBasics.btn("OFFLINE", StatsBasics.OFF, bsize)
	elseif StatsBasics.view.team and #StatsBasics.view.team.members >= 3 then
		StatsBasics.btn("TEAM FULL", StatsBasics.OFF, bsize)
	else
		local b = StatsBasics.btn("TEAM UP", StatsBasics.GREEN, bsize)
		b.Activated:Connect(function()
			if f.here then
				StatsBasics.ctx.R.TeamInvite:FireServer(f.id)
				StatsBasics.tip("TEAM-UP SENT TO " .. string.upper(f.dn or f.name or ""))
			else
				Friends.invite(f.id, "team") -- brings them into this server, then they get the team-up popup
			end
		end)
	end
end

return StatsParts
