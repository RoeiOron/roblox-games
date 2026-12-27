--!strict
-- All game settings in one table. Each file next to this one holds one topic.

local TOPICS = {
	require(script.Trees),
	require(script.Units),
	require(script.Economy),
	require(script.Gear),
	require(script.Drinks),
	require(script.Rewards),
	require(script.Fruit),
	require(script.FruitOdds),
	require(script.Weather),
	require(script.ServerBoosts),
	require(script.Social),
	require(script.Pets),
	require(script.Eggs),
	require(script.Index),
	require(script.PetIncome),
	require(script.Decorations),
	require(script.Admins),
	require(script.Baskets),
	require(script.Purchases),
	require(script.Ads),
	require(script.Look),
	require(script.Sounds),
	require(script.Replant),
	require(script.SkySteps),
	require(script.MenuIcons),
	require(script.BaseStyles),
	require(script.Dive),
	require(script.Quests),
	require(script.NewPlayers),
	require(script.Christmas),
	require(script.Thieves),
	require(script.Ragdoll),
	require(script.Bugs),
	require(script.Weapons),
	require(script.Toys),
}

local Config: any = {}
for _, topic in TOPICS do
	for key, value in topic :: any do
		Config[key] = value
	end
end

return Config
