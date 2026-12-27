--!strict
-- Which battles are running and who is in them.

local ActiveBattles: any = {}

ActiveBattles.list = {} :: { [number]: any }
ActiveBattles.byPlayer = {} :: { [Player]: any }
ActiveBattles.lastSend = {} :: { [Player]: number }
ActiveBattles.nextId = 0

return ActiveBattles
