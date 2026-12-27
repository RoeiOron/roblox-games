--!strict
-- The FRIENDS page.

local StatsBasics = require(script.Parent.StatsBasics)
local Friends = require(script.Parent.Friends)
local StatsParts = require(script.Parent.StatsParts)

local FriendsPage = {}

function FriendsPage.renderFriends()
	StatsParts.teamBar(2)
	local d = StatsBasics.view.data
	if not d or os.clock() - d.t > 30 then
		Friends.fetch()
	end
	local playing, others = {}, {}
	local s = StatsBasics.myStats()
	playing[1] =
		{ id = StatsBasics.me.UserId, dn = StatsBasics.me.DisplayName, s = s, known = true, me = true, online = true }
	if d then
		for _, f in d.list do
			if f.s then
				playing[#playing + 1] = f
			else
				others[#others + 1] = f
			end
		end
	end
	local key = StatsBasics.view.sort
	table.sort(playing, function(a, b)
		local va, vb = a.s[key] or 0, b.s[key] or 0
		if va ~= vb then
			return va > vb
		end
		return (a.s.lv or 0) > (b.s.lv or 0)
	end)
	StatsParts.header(3, "PLAYING", true)
	for i, f in playing do
		StatsParts.row(10 + i, f, i, f.me == true)
	end
	local o = 400
	if not d then
		local l = StatsBasics.ctx.section(o, 30)
		StatsBasics.text(
			{
				Text = "LOADING FRIENDS…",
				Size = UDim2.new(0.6, 0, 0, 20),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = StatsBasics.CENTER,
				TextColor3 = StatsBasics.MUTED,
				Parent = l,
			},
			nil
		)
		return
	end
	if d.pending > 0 then
		local l = StatsBasics.ctx.section(o, 26)
		StatsBasics.text(
			{
				Text = "CHECKING " .. d.pending .. " MORE FRIENDS…",
				Size = UDim2.new(0.7, 0, 0, 18),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = StatsBasics.CENTER,
				TextColor3 = StatsBasics.MUTED,
				Parent = l,
			},
			nil
		)
	end
	-- friends who never played (online first), then ones still loading
	table.sort(others, function(a, b)
		if a.known ~= b.known then
			return a.known
		end
		if a.online ~= b.online then
			return a.online
		end
		return string.lower(a.dn or a.name or "") < string.lower(b.dn or b.name or "")
	end)
	local shown = 0
	StatsParts.header(o + 1, "INVITE FRIENDS", false)
	for i, f in others do
		if f.known and shown < 60 then
			shown += 1
			StatsParts.row(o + 1 + i, f, nil, false)
		end
	end
	if #d.list == 0 then
		local l = StatsBasics.ctx.section(o + 2, 40)
		StatsBasics.text(
			{
				Text = "No Roblox friends found yet",
				Size = UDim2.new(0.7, 0, 0, 20),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = StatsBasics.CENTER,
				TextColor3 = StatsBasics.MUTED,
				Parent = l,
			},
			nil
		)
	end
end

return FriendsPage
