--!strict
-- Friends list from the server, and invites.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local StatsBasics = require(script.Parent.StatsBasics)

local Friends = {}

function Friends.fetch()
	if StatsBasics.fetching then
		return
	end
	StatsBasics.fetching = true
	task.spawn(function()
		local rf = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("GetFriends", 10) :: RemoteFunction?
		local ok, res = false, nil
		if rf then
			ok, res = pcall(function()
				return rf:InvokeServer()
			end)
		end
		StatsBasics.fetching = false
		if ok and type(res) == "table" then
			StatsBasics.view.data = { list = res.list or {}, pending = res.pending or 0, t = os.clock() }
			if StatsBasics.ctx and StatsBasics.ctx.activeTab() == "Stats" and StatsBasics.view.tab == "Friends" then
				StatsBasics.ctx.renderPage()
			end
			-- stats still loading on the server: ask again in a few seconds while the page is open
			if StatsBasics.view.data.pending > 0 and not StatsBasics.polling then
				StatsBasics.polling = true
				task.delay(3, function()
					StatsBasics.polling = false
					if
						StatsBasics.ctx
						and StatsBasics.ctx.activeTab() == "Stats"
						and StatsBasics.view.tab == "Friends"
					then
						Friends.fetch()
					end
				end)
			end
		end
	end)
end

function Friends.invite(uid: number, kind: string)
	local opts = Instance.new("ExperienceInviteOptions")
	opts.InviteUser = uid
	opts.LaunchData = kind .. ":" .. tostring(StatsBasics.me.UserId)
	opts.PromptMessage = if kind == "team"
		then "Team up with me in State Conquest!"
		else "Come conquer the world with me!"
	local okC, can = pcall(function()
		return SocialService:CanSendGameInviteAsync(StatsBasics.me, uid)
	end)
	if okC and can == false then
		StatsBasics.tip("CAN'T INVITE THIS FRIEND")
		return
	end
	local ok = pcall(function()
		SocialService:PromptGameInvite(StatsBasics.me, opts)
	end)
	if not ok then
		StatsBasics.tip("INVITES DON'T WORK HERE")
	end
end

return Friends
