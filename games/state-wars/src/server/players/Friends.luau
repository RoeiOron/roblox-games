--!strict
-- Friends list with saved stats, loaded slowly to stay within the DataStore budget.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataService = require(script.Parent.PlayerData)

local Friends = {}

local getFriends = (ReplicatedStorage:WaitForChild("Remotes") :: Folder):FindFirstChild("GetFriends") :: RemoteFunction?
if not getFriends then
	getFriends = Instance.new("RemoteFunction");
	(getFriends :: RemoteFunction).Name = "GetFriends"
	(getFriends :: RemoteFunction).Parent = ReplicatedStorage:WaitForChild("Remotes")
end

-- friends list (STATS > FRIENDS): Roblox friends + their saved stats, loaded in the background within the DataStore budget
Friends.lists = {} :: { [Player]: { t: number, list: { any } } }
local statCache: { [number]: { t: number, d: any } } = {}
local friendLoading: { [Player]: boolean } = {}
local function liveStats(uid: number): any
	local q = Players:GetPlayerByUserId(uid)
	local pr = q and DataService.get(q)
	if pr then
		return { lv = pr.Level, ffa = pr.FfaWins, team = pr.TeamWins, pic = pr.Pic }
	end
	return nil
end
local function friendsReply(p: Player): any
	local fl = Friends.lists[p]
	if not fl or os.clock() - fl.t > 120 then
		local list = {}
		local ok, pages = pcall(function()
			return Players:GetFriendsAsync(p.UserId)
		end)
		if ok and pages then
			while #list < 200 do
				for _, f in pages:GetCurrentPage() do
					list[#list + 1] = { id = f.Id, name = f.Username, dn = f.DisplayName, online = f.IsOnline }
				end
				if pages.IsFinished then
					break
				end
				if not pcall(function()
					pages:AdvanceToNextPageAsync()
				end) then
					break
				end
			end
		end
		fl = { t = os.clock(), list = list }
		Friends.lists[p] = fl
	end
	if not friendLoading[p] then
		friendLoading[p] = true
		task.spawn(function()
			for _, f in (fl :: any).list do
				if p.Parent ~= Players then
					break
				end
				local c = statCache[f.id]
				if not liveStats(f.id) and (not c or os.clock() - c.t > 600) then
					local ok, d = DataService.peek(f.id)
					local tries = 0
					while not ok and tries < 10 and p.Parent == Players do
						task.wait(3)
						tries += 1
						ok, d = DataService.peek(f.id)
					end
					if ok then
						statCache[f.id] = { t = os.clock(), d = d }
					end
				end
			end
			friendLoading[p] = nil
		end)
	end
	local out, pending = {}, 0
	for _, f in (fl :: any).list do
		local here = Players:GetPlayerByUserId(f.id) ~= nil
		local d = liveStats(f.id)
		local known = d ~= nil
		if not known and statCache[f.id] then
			d = statCache[f.id].d
			known = true
		end
		if not known then
			pending += 1
		end
		out[#out + 1] =
			{ id = f.id, name = f.name, dn = f.dn, online = f.online or here, here = here, s = d, known = known }
	end
	return { list = out, pending = pending }
end
(getFriends :: RemoteFunction).OnServerInvoke = function(p: Player)
	local ok, res = pcall(friendsReply, p)
	if ok then
		return res
	end
	warn("[Friends]", res)
	return { list = {}, pending = 0 }
end

return Friends
