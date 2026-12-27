--!strict
-- Starts a multiplayer battle when a queue is full, or fills empty seats with bots after a wait.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local rng = Random.new()

local Remotes = require(script.Parent.Parent.Remotes)
local ActiveBattles = require(script.Parent.Parent.battle.ActiveBattles)
local Queues = require(script.Parent.Queues)
local Fighters = require(script.Parent.Parent.battle.Fighters)
local Battles = require(script.Parent.Parent.battle.Battles)
local Teams = require(script.Parent.Teams)

local QueueRunner = {}

-- queues: start when full, or after FillWait with bots in empty seats
local statusAcc = 0
function QueueRunner.run(now: number, dt: number)
	statusAcc += dt
	local sendStatus = statusAcc >= 0.5
	if sendStatus then
		statusAcc = 0
	end
	for mode, q in Queues.queues do
		local spec = Config.Modes[mode]
		for i = #q.players, 1, -1 do
			if q.players[i].Parent ~= Players or ActiveBattles.byPlayer[q.players[i]] then
				table.remove(q.players, i)
			end
		end
		-- full queue: if more than FullCountdown seconds are left, cut the wait to FullCountdown
		if #q.players >= spec.slots then
			q.startAt = math.min(q.startAt or math.huge, now + Config.FullCountdown)
		end
		if #q.players == 0 then
			q.startAt = nil
		elseif q.startAt and now >= q.startAt then
			local group = {}
			if spec.teams then -- teamed-up friends stay together on one side
				local half = spec.slots // 2
				local cnt, taken = { 0, 0 }, {}
				for _, qp in q.players do
					if not taken[qp] and #group < spec.slots then
						local members = { qp }
						if Teams.parties[qp] then
							members = {}
							for _, m2 in Teams.parties[qp].members do
								-- every teammate who is free (in the server, not in a match) comes along, even if they never got into the queue
								local free = table.find(q.players, m2)
									or (m2.Parent == Players and not ActiveBattles.byPlayer[m2])
								if free and not taken[m2] then
									members[#members + 1] = m2
								end
							end
						end
						local t = if cnt[1] <= cnt[2] then 1 else 2
						if cnt[t] + #members > half then
							t = 3 - t
						end
						if cnt[t] + #members <= half then
							for _, m2 in members do
								taken[m2] = true
								local e = Fighters.forPlayer(m2)
								e.team = t
								group[#group + 1] = e
								cnt[t] += 1
							end
						end
					end
				end
				for i = #q.players, 1, -1 do
					if taken[q.players[i]] then
						table.remove(q.players, i)
					end
				end
				for tp in taken do
					Queues.leave(tp)
				end -- a teammate pulled in from another queue leaves it
			else
				for _ = 1, math.min(#q.players, spec.slots) do
					group[#group + 1] = Fighters.forPlayer(table.remove(q.players, 1) :: Player)
				end
			end
			q.startAt = if #q.players > 0 then now + Config.FillWait else nil
			Battles.start(mode, spec, group, rng:NextInteger(1, 2 ^ 30))
		end
		if sendStatus then
			for _, p in q.players do
				Remotes.QueueStatus:FireClient(
					p,
					mode,
					#q.players,
					spec.slots,
					math.max(0, math.ceil((q.startAt or now) - now))
				)
			end
		end
	end
end

return QueueRunner
