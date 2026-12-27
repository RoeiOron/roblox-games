--!strict
-- Paying to retry from the last ring.

local ShopSettings = require(script.Parent.Parent.shop.ShopSettings)

local Retry = {}

-- RETRY: after a failed run you can pay Robux, wait TimerSeconds, and restart from the last
-- ring/checkpoint.
-- The price rises with the tier: tier 1 = 3 R$, tier 2 = 4 R$ ... never above MaxRobux. Price(tier) = min(MaxRobux, FirstTierRobux + tier - 1).
-- One dev product per price (ProductId 0 = not created yet; the retry button stays hidden until the id is set).
Retry.Retry = {
	FirstTierRobux = 3,
	MaxRobux = 15,
	TimerSeconds = 3,
	EventRobux = 9, -- the 15-minute race event
	Products = { -- price -> dev product id (create these in the Creator Dashboard, then paste the ids)
		[3] = 3723249639,
		[4] = 3723249665,
		[5] = 3723249704,
		[6] = 3723249733,
		[7] = 3723250230,
		[8] = 3723249795,
		[9] = 3723249819,
		[10] = 3723249950,
		[11] = 3723249976,
		[12] = 3723249997,
		[13] = 3723250009,
		[14] = 3723250036,
		[15] = 3723250049,
	},
}
for price, id in pairs(Retry.Retry.Products) do -- the dev product of each price (settings/shop/Products makes FlightRetry<price> with Id 0)
	local product = ShopSettings.Products["FlightRetry" .. price]
	if product then
		product.Id = id
	end
end

return Retry
