--!strict
-- Weather and what it does to fruit.

local Fruit = require(script.Parent.Fruit)

local Weather = {}

-- SKY WEATHER (WorldEventService): every 15-20 min ONE server-wide event runs for a few
-- minutes. The sky changes for everyone, a banner shows, and weather mutations can grow.
--   SpawnMult = tree fruit grows this much faster   LuckMult = Golden/Rainbow chance x this
--   Admin = never random: an admin starts it (weekly live event: /weather <name> in chat)
Weather.Weather = {
	MinGap = 15 * 60,
	MaxGap = 20 * 60,
	-- every weather event lasts 60 s
	Events = {
		-- Rain: never random any more. Admin only.
		{
			Name = "Rain",
			Display = "🌧️ Rain",
			Duration = 60,
			Weight = 4,
			Admin = true,
			SpawnMult = 2,
			Color = Color3.fromRGB(120, 170, 255),
		},
		{
			Name = "Thunderstorm",
			Display = "⛈️ Thunderstorm",
			Duration = 60,
			Weight = 2,
			SpawnMult = 1.5,
			Color = Color3.fromRGB(255, 240, 90),
		},
		{
			Name = "Snow",
			Display = "❄️ Snowfall",
			Duration = 60,
			Weight = 3,
			Color = Color3.fromRGB(190, 235, 255),
		},
		{
			Name = "Meteors",
			Display = "☄️ Meteor Shower",
			Duration = 60,
			Weight = 1,
			Color = Color3.fromRGB(255, 150, 60),
		},
		{
			Name = "GoldenHour",
			Display = "🌅 Golden Hour",
			Duration = 60,
			Weight = 2,
			LuckMult = 3,
			Color = Color3.fromRGB(255, 200, 60),
		},
		{
			Name = "RainbowStorm",
			Display = "🌈 Rainbow Storm",
			Duration = 60,
			Admin = true,
			LuckMult = 5,
			SpawnMult = 2,
			Color = Color3.fromRGB(255, 90, 220),
		},
		{
			Name = "CosmicRain",
			Display = "🌌 Cosmic Rain",
			Duration = 60,
			Admin = true,
			SpawnMult = 3,
			Color = Color3.fromRGB(150, 90, 255),
		},
	},
}
function Weather.WeatherByName(name: string)
	for _, w in Weather.Weather.Events do
		if w.Name == name then
			return w
		end
	end
	return nil
end
-- the weather mutation a weather event can grow (or nil)
function Weather.WeatherMutation(weatherName: string)
	for _, m in Fruit.Mutations do
		if m.Weather == weatherName then
			return m
		end
	end
	return nil
end

return Weather
