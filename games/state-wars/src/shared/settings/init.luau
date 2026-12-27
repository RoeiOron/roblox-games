--!strict
-- All game settings in one table. Each file next to this one holds one topic.

local TOPICS = {
	require(script.World),
	require(script.Battle),
	require(script.Bots),
	require(script.Difficulty),
	require(script.ProfilePictures),
	require(script.Economy),
	require(script.Squad),
	require(script.HeroModels),
	require(script.Shop),
	require(script.Artwork),
	require(script.Upgrades),
	require(script.Cosmetics),
	require(script.Tutorial),
	require(script.DailyRewards),
}

local Config: any = {}
for _, topic in TOPICS do
	for key, value in topic :: any do
		Config[key] = value
	end
end

return Config
