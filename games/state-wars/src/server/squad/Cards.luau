--!strict
-- Giving cards and rolling card packs. The first pack always starts with a general.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local rng = Random.new()

local Cards = {}

function Cards.hasGeneral(prof: any): boolean
	for _, c in Config.Characters do
		if prof.Heroes[c.id] then
			return true
		end
	end
	return false
end

-- add n cards of an item (a new item counts its first card as the unlock)
function Cards.give(prof: any, id: string, n: number): boolean
	local h = prof.Heroes[id]
	if h then
		h.cards += n
		return false
	end
	prof.Heroes[id] = { lvl = 1, cards = n - 1 }
	return true
end

-- roll a squad pack: cards by rarity odds (generals, units and bases) + tokens;
-- the first pack ever always starts with Captain Boom, so every player gets a general
function Cards.open(prof: any, pack: any)
	local got = {}
	local firstEver = not Cards.hasGeneral(prof)
	for i = 1, pack.cards do
		local item
		if firstEver and i == 1 then
			item = Config.Characters[1]
		else
			local total = 0
			for _, r in Config.RarityOrder do
				total += pack.odds[r] or 0
			end
			local roll, acc, rarity = rng:NextNumber(0, total), 0, "Common"
			for _, r in Config.RarityOrder do
				acc += pack.odds[r] or 0
				if roll <= acc and (pack.odds[r] or 0) > 0 then
					rarity = r
					break
				end
			end
			local pool = {}
			for _, it in Config.AllItems() do
				if it.rarity == rarity then
					pool[#pool + 1] = it
				end
			end
			item = pool[rng:NextInteger(1, #pool)]
		end
		local isNew = Cards.give(prof, item.id, 1)
		got[#got + 1] = { id = item.id, new = isNew }
	end
	prof.Tokens += pack.tokens
	if prof.Char == "" then -- auto-equip the first general
		for _, g in got do
			if Config.Character(g.id) then
				prof.Char = g.id
				break
			end
		end
	end
	return { pack = pack.id, cards = got, tokens = pack.tokens }
end

return Cards
