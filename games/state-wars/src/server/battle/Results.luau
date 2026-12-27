--!strict
-- What a player earns when a battle ends, and the help after losing the same level.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local Campaign = require(ReplicatedStorage.Shared.Campaign)
local DataService = require(script.Parent.Parent.players.PlayerData)
local Track = require(script.Parent.Parent.analytics.Track)

local Remotes = require(script.Parent.Parent.Remotes)
local ActiveBattles = require(script.Parent.ActiveBattles)
local Achievements = require(script.Parent.Parent.players.Achievements)
local Onboarding = require(script.Parent.Parent.analytics.Onboarding)
local Journey = require(script.Parent.Parent.analytics.Journey)
local Profiles = require(script.Parent.Parent.players.Profiles)
local Cards = require(script.Parent.Parent.squad.Cards)

local Results = {}

-- comeback help (session only): consecutive losses on the same campaign level
Results.lossStreak = {} :: { [Player]: { level: number, n: number } }
Players.PlayerRemoving:Connect(function(p: Player)
	Results.lossStreak[p] = nil
end)

function Results.handle(m: any, p: Player, won: boolean, place: number?, slot: any?)
	if ActiveBattles.byPlayer[p] == m then
		ActiveBattles.byPlayer[p] = nil
	end
	local prof = DataService.get(p)
	local coins = if won then Config.WinCoins(m.level) else Config.CoinsLose
	if prof and prof.CoinBoost then
		coins = math.floor(coins * (1 + Config.CoinBoost))
	end
	local info: any =
		{ won = won, mode = m.mode, level = m.level, place = place, total = #m.slots, coins = coins, gems = 0 }
	do -- journey: battle result
		local res = if won then "Won" else "Lost"
		Track.custom(
			p,
			"BattleEnd",
			math.floor(m.t or 0),
			res,
			Journey.modeName(m),
			Track.levelBand(m.level or (prof and prof.Level))
		)
		if won then
			Track.step(p, "Battle", Journey.mid(p, m), 4, "Won")
		end
		Journey.lastResult[p] = res
		Journey.battles[p] = (Journey.battles[p] or 0) + 1
		Journey.lastEnd[p] = { t = os.clock(), mid = Journey.mid(p, m), won = won }
	end
	if prof then
		prof.Coins += coins
		Track.econ(p, true, "Coins", coins, prof.Coins, Track.T.Gameplay, if won then "BattleWin" else "BattleLoss")
		if m.tut and won then -- the guided first battle is done
			prof.Tut.match = true
			Onboarding.step(p, 6)
		end
		-- stats + achievements
		if slot then
			prof.Captures += slot.caps or 0
			prof.Sent += slot.sent or 0
		end
		if won then
			if m.mode == "FFA" then
				prof.FfaWins += 1
			elseif m.mode == "TVT" then
				prof.TeamWins += 1
			end
			if (m.t or 999) < 60 then
				Achievements.grant(p, prof, "sock")
			end
			if prof.LossRow >= 3 then
				Achievements.grant(p, prof, "cactus")
			end
			prof.LossRow = 0
		else
			prof.LossRow += 1
		end
		if won then
			prof.Wins += 1
			info.gems = Config.GiveFreeGems(prof, Config.GemsPerWin) -- daily cap on free gems
			if m.mode == "SOLO" and m.level and m.level >= prof.Level then
				prof.Level = m.level + 1
				-- last chunk of a continent area: REGION CLEARED (+gems +squad pack)
				local chunk = Campaign.chunkForLevel(m.level)
				local nextChunk = Campaign.chunkForLevel(m.level + 1)
				local packs = {}
				if nextChunk.area ~= chunk.area then
					info.regionCleared = true
					info.gems += Config.GiveFreeGems(prof, Config.RegionClearGems)
					for _, a in Campaign.Areas do
						if a.id == nextChunk.area then
							info.nextRegion = a.name
						end
					end
					packs[#packs + 1] = Config.Packs[1]
				end
				if prof.Level == Config.FirstHeroLevel and not Cards.hasGeneral(prof) and #packs == 0 then
					packs[#packs + 1] = Config.Packs[1] -- first hero gift
				end
				info.packs = {}
				for _, pk in packs do
					info.packs[#info.packs + 1] = Cards.open(prof, pk)
				end
				-- guaranteed unit/base gift at set levels (shown as its own card reveal)
				local giftId = Config.LevelGifts[prof.Level]
				if giftId and Config.Item(giftId) then
					local isNew = Cards.give(prof, giftId, 1)
					info.packs[#info.packs + 1] =
						{ pack = "Gift", cards = { { id = giftId, new = isNew, n = 1 } }, tokens = 0 }
				end
				info.unlocked = {}
				for k, lv in Config.Unlocks do
					if lv == prof.Level then
						table.insert(info.unlocked, k)
					end
				end
			end
		end
		if m.mode == "SOLO" and m.level then
			if won then
				Results.lossStreak[p] = nil
			else
				local s = Results.lossStreak[p]
				if s and s.level == m.level then
					s.n += 1
				else
					Results.lossStreak[p] = { level = m.level, n = 1 }
				end
				info.easier = true
			end
		end
		if m.tut and won then -- STARTER PACK: exactly enough for the first base upgrade (the lobby guide shows how)
			Cards.give(prof, Config.DefaultBase, 1)
			Cards.give(prof, Config.DefaultUnit, 1)
			prof.Tokens += Config.StarterPack.tokens
			info.packs = info.packs or {}
			table.insert(
				info.packs,
				1,
				{
					pack = "Starter",
					cards = { { id = Config.DefaultBase, new = false }, { id = Config.DefaultUnit, new = false } },
					tokens = Config.StarterPack.tokens,
				}
			)
		end
		if (info.gems or 0) > 0 then
			Track.econ(p, true, "Gems", info.gems, prof.Gems, Track.T.Gameplay, "BattleWin")
		end
		task.spawn(DataService.save, p)
	end
	Remotes.MatchEnd:FireClient(p, info)
	Profiles.push(p)
end

return Results
