--!strict
-- The only server script: starts every system, then runs the battle loop.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)

require(script.Parent.world.WorldSetup)
local Remotes = require(script.Parent.Remotes)
require(script.Parent.players.Friends)
local ActiveBattles = require(script.Parent.battle.ActiveBattles)
require(script.Parent.matchmaking.Queues)
require(script.Parent.players.Achievements)
require(script.Parent.analytics.Onboarding)
local Journey = require(script.Parent.analytics.Journey)
require(script.Parent.players.Profiles)
require(script.Parent.battle.Fighters)
require(script.Parent.squad.Cards)
require(script.Parent.battle.Results)
require(script.Parent.battle.Battles)
require(script.Parent.tutorial.TutorialSteps)
require(script.Parent.matchmaking.Teams)
require(script.Parent.players.ProfilePictures)
require(script.Parent.battle.BattleRequests)
require(script.Parent.squad.SquadRequests)
require(script.Parent.shop.Upgrades)
require(script.Parent.shop.Shop)
require(script.Parent.players.DebugProfile)
require(script.Parent.shop.PurchasePolicy)
require(script.Parent.shop.Packs)
require(script.Parent.rewards.DailyRewards)
require(script.Parent.shop.Purchases)
require(script.Parent.players.PlayerSession)
local QueueRunner = require(script.Parent.matchmaking.QueueRunner)

-- main loop
local last = os.clock()
while true do
	task.wait(Config.TickRate)
	local now = os.clock()
	local dt = math.min(now - last, 0.5)
	last = now
	for id, m in ActiveBattles.list do
		local ok, err = pcall(function()
			m:step(dt)
			Journey.progress(m)
			if not m.ended then
				local snap = m:snapshot()
				for p in m.humans do
					Remotes.Snapshot:FireClient(p, snap)
				end
			end
		end)
		if not ok then
			warn("[Match] error, aborting match", id, err)
			pcall(function()
				m:_finish(nil)
			end)
			m.ended = true
		end
		if m.ended then
			ActiveBattles.list[id] = nil
		end
	end
	QueueRunner.run(now, dt)
end
