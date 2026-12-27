--!strict
-- The guided first day.

local Tutorial = {}

-- The guided first day (Tutorial.luau): the order the shop's arrows walk you through (must include
-- fuel), the day-1 customers, the 2 guided cars (one after the other), how long day run at most, and
-- the trash shown after it. Total order = $18.00 + $12.00 + $26.64 = $56.64 of the $100 start cash.
Tutorial.TutorialOrder = {
	{ key = "Box:Cereal", qty = 1 },
	{ key = "Box:BlackTea", qty = 1 },
	{ key = "Can:87", qty = 1 },
}
-- what shelf 1 starts with on a new station, so the first thing you do is serve customers: 12 units
-- covers the 3 guided customers at their most (3 items each = 9) and leaves the shelf low enough that
-- restocking makes sense
Tutorial.TutorialStartStock = {
	{ slot = 1, product = "Cereal", units = 6 },
	{ slot = 2, product = "BlackTea", units = 6 },
}
Tutorial.TutorialCustomers = 3
Tutorial.TutorialCustomerInterval = 8 -- seconds between the day-1 customers (the first comes right away)
Tutorial.TutorialItemsPerCustomer = { 1, 2 } -- day-1 customers: fewer items, no toilet trip -> at the register sooner
Tutorial.TutorialCars = { { want = "87", target = 12 }, { want = "87", target = 10 } }
Tutorial.TutorialDayMax = 900 -- seconds; day 1 normally ends as soon as the guided cars are done
Tutorial.TutorialTrash = 3 -- pieces dropped by the front door after day 1

return Tutorial
