--!strict
-- All game settings in one table. Each file next to this one holds one topic.
-- Money is stored in cents, as whole numbers, so change is always exact.

local TOPICS = {
	require(script.General),
	require(script.DayLength),
	require(script.Suspicion),
	require(script.Customers),
	require(script.Products),
	require(script.Fuel),
	require(script.Disguises),
	require(script.Testing),
	require(script.Deliveries),
	require(script.Photos),
	require(script.Cleaning),
	require(script.Upgrades),
	require(script.Sounds),
	require(script.StartAndCare),
	require(script.Saving),
	require(script.Crew),
	require(script.Tutorial),
	require(script.Missions),
	require(script.Passes),
}

local Products = require(script.Products)
local Upgrades = require(script.Upgrades)
export type Product = Products.Product
export type Upgrade = Upgrades.Upgrade

local Config: any = {}
for _, topic in TOPICS do
	for key, value in topic :: any do
		Config[key] = value
	end
end

return Config
