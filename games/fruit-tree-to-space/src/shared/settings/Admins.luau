--!strict
-- Who may use admin tools. The ids are left out of this copy.

local Admins = {}

-- Who may start admin weather in a LIVE server (/weather <name>). The game owner always can.
Admins.AdminUserIds = {} :: { number }

-- Dev tools (money pad) also work in live servers for these UserIds
Admins.DevUserIds = {}
-- The green dev money pads outside every plot (DevService). Off.
Admins.DevPads = false

return Admins
