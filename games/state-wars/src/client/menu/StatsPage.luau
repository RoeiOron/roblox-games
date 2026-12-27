--!strict
-- The STATS tab: your numbers, profile pictures and friends.

local StatsBasics = require(script.Parent.stats.StatsBasics)
local StatsParts = require(script.Parent.stats.StatsParts)
local YouPage = require(script.Parent.stats.YouPage)
local FriendsPage = require(script.Parent.stats.FriendsPage)
local TeamUp = require(script.Parent.stats.TeamUp)

local PicturePicker = require(script.Parent.stats.PicturePicker)
require(script.Parent.stats.Friends)

local Stats = {}

function Stats.render(c: any)
	StatsBasics.ctx = c
	StatsBasics.ctx.pageTitle.Text = "STATS"
	StatsParts.segment(1)
	if StatsBasics.view.tab == "You" then
		YouPage.renderYou()
	else
		FriendsPage.renderFriends()
	end
end

function Stats.init(c: any)
	StatsBasics.ctx = c
	StatsBasics.ctx.R.Team.OnClientEvent:Connect(function(info: any)
		StatsBasics.view.team = info
		if StatsBasics.ctx.activeTab() == "Stats" then
			StatsBasics.ctx.renderPage()
		end
	end)
	StatsBasics.ctx.R.TeamAsk.OnClientEvent:Connect(function(info: any)
		if typeof(info) == "table" then
			TeamUp.showAsk(info)
		end
	end)
end

Stats.bubble = StatsBasics.bubble
Stats.openPicker = PicturePicker.openPicker
Stats.buyPic = PicturePicker.buyPic
Stats.queue = TeamUp.queue

return Stats
