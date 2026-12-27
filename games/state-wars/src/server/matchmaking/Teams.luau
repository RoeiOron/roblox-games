--!strict
-- Friends teaming up for 3v3.

local Players = game:GetService("Players")
local DataService = require(script.Parent.Parent.players.PlayerData)

local Remotes = require(script.Parent.Parent.Remotes)
local ActiveBattles = require(script.Parent.Parent.battle.ActiveBattles)
local Queues = require(script.Parent.Queues)

local Teams = {}

-- TEAM UP: friends form a team of up to 3 for Teams 3v3 (one side). parties[p] = { members = { Player } }, members[1] = host
Teams.parties = {} :: { [Player]: any }
Teams.asks = {} :: { [Player]: { from: Player, t: number } }
local function partyInfo(pt: any): any
	local list = {}
	for _, q in pt.members do
		local pr = DataService.get(q)
		list[#list + 1] = { id = q.UserId, name = q.DisplayName, pic = if pr then pr.Pic else "" }
	end
	return { members = list, host = pt.members[1].UserId }
end
function Teams.pushParty(pt: any)
	local info = partyInfo(pt)
	for _, q in pt.members do
		Remotes.Team:FireClient(q, info)
	end
end
function Teams.leave(p: Player)
	local pt = Teams.parties[p]
	if not pt then
		return
	end
	Teams.parties[p] = nil
	local i = table.find(pt.members, p)
	if i then
		table.remove(pt.members, i)
	end
	Remotes.Team:FireClient(p, nil)
	if #pt.members == 1 then -- a team of one is no team
		Teams.parties[pt.members[1]] = nil
		Remotes.Team:FireClient(pt.members[1], nil)
	elseif #pt.members > 1 then
		Teams.pushParty(pt)
	end
end
function Teams.ask(from: Player, target: Player)
	local pr = DataService.get(from)
	Teams.asks[target] = { from = from, t = os.clock() }
	Remotes.TeamAsk:FireClient(target, { id = from.UserId, name = from.DisplayName, pic = if pr then pr.Pic else "" })
end
Remotes.TeamInvite.OnServerEvent:Connect(function(p: Player, uid: any)
	if typeof(uid) ~= "number" then
		return
	end
	local target = Players:GetPlayerByUserId(uid)
	local pt = Teams.parties[p]
	if not target or target == p or (pt and #pt.members >= 3) or (pt and Teams.parties[target] == pt) then
		return
	end
	Teams.ask(p, target)
end)
Remotes.TeamReply.OnServerEvent:Connect(function(p: Player, accept: any)
	local a = Teams.asks[p]
	Teams.asks[p] = nil
	if accept ~= true or not a or os.clock() - a.t > 120 or a.from.Parent ~= Players then
		return
	end
	local host = a.from
	local pt = Teams.parties[host] or { members = { host } }
	if #pt.members >= 3 or table.find(pt.members, p) then
		return
	end
	if Teams.parties[p] then
		Teams.leave(p)
	end
	Teams.parties[host] = pt
	table.insert(pt.members, p)
	Teams.parties[p] = pt
	Teams.pushParty(pt)
	-- the team is already waiting in the Teams queue: the new member joins that queue right away
	local q = Queues.queues["TVT"]
	if q and not ActiveBattles.byPlayer[p] then
		for _, m2 in pt.members do
			if m2 ~= p and table.find(q.players, m2) then
				Queues.leave(p)
				table.insert(q.players, p)
				break
			end
		end
	end
end)
Remotes.TeamLeave.OnServerEvent:Connect(Teams.leave)

return Teams
