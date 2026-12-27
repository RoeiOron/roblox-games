--!strict
-- Who sees the testing panel.

local Testing = {}

-- Dev panel (testing): only these accounts get it, in Studio and live servers
Testing.DevUserIds = {} :: { number } -- Roblox user ids; left empty in this copy
Testing.DevCashGrant = 100000000 -- cents per press ($1,000,000)
Testing.DevApGrant = 100000

return Testing
