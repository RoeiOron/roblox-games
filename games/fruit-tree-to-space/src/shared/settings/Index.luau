--!strict
-- The pet index and its bonus.

local Pets = require(script.Parent.Pets)

local Index = {}

-- INDEX (Pets -> Index): every pet you can find, by floor. Ones you've never had show as
-- "???" silhouettes. Finding more gives a PERMANENT bonus to your helpers' income.
--   Pets: the 30 egg pets + the Mystery Fruit pets.   Golden: the 30 golden pets.
--   The two bonuses add up. Found = data key PetsFound (kept even after you use the copies).
Index.Index = {
	Rewards = { -- reach Found -> helpers earn +Bonus (the best one you reached counts)
		{ Found = 8, Bonus = 0.05 },
		{ Found = 16, Bonus = 0.10 },
		{ Found = 24, Bonus = 0.20 },
		{ Found = 0, Bonus = 0.35, All = true }, -- found every single one
	},
	GoldenRewards = {
		{ Found = 3, Bonus = 0.05 },
		{ Found = 10, Bonus = 0.10 },
		{ Found = 20, Bonus = 0.20 },
		{ Found = 0, Bonus = 0.40, All = true },
	},
}
-- the Index in display order: { {title, keys, floor}, ... } (floors first, then Mystery Fruit)
function Index.IndexGroups(golden: boolean?): { { title: string, keys: { string }, floor: number? } }
	local groups = {}
	for f, fl in Pets.EggFloors do
		local keys = {}
		for _, k in Pets.FloorPets[f] do
			table.insert(keys, golden and ("Gold_" .. k) or k)
		end
		table.insert(
			groups,
			{ title = (golden and "✨ Golden " or "") .. fl.Display .. " pets", keys = keys, floor = f }
		)
	end
	if not golden then
		local mystery = {}
		for _, hk in Pets.HelperOrder do
			local h = Pets.Helpers[hk]
			if h.Source == "Mystery" and not h.Retired then
				table.insert(mystery, hk)
			end
		end
		table.insert(groups, { title = "❓ Mystery Fruit (exclusive)", keys = mystery })
	end
	return groups
end
function Index.IndexTotal(golden: boolean?): number
	local n = 0
	for _, g in Index.IndexGroups(golden) do
		n += #g.keys
	end
	return n
end
-- how many Index pets are in a "Ladybug,Snail" found-list (retired ones don't count)
function Index.IndexCount(found: string?, golden: boolean?): number
	local set = {}
	for k in string.gmatch(found or "", "[^,]+") do
		set[k] = true
	end
	local n = 0
	for _, g in Index.IndexGroups(golden) do
		for _, k in g.keys do
			if set[k] then
				n += 1
			end
		end
	end
	return n
end
function Index.IndexBonus(count: number, golden: boolean?): number
	local best = 0
	for _, r in (golden and Index.Index.GoldenRewards or Index.Index.Rewards) do
		local need = r.All and Index.IndexTotal(golden) or r.Found
		if count >= need then
			best = math.max(best, r.Bonus)
		end
	end
	return best
end
-- both Index bonuses together, from the PetsFound list
function Index.IndexBonusTotal(found: string?): number
	return Index.IndexBonus(Index.IndexCount(found)) + Index.IndexBonus(Index.IndexCount(found, true), true)
end

return Index
