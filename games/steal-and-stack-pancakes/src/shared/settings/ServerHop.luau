--!strict
-- Moving a player who is alone to a server with other people.

local ServerHopSettings = {}

ServerHopSettings.ENABLED = true
ServerHopSettings.MAP = "ActiveServers_v1" -- shared list: server id -> player count and time
ServerHopSettings.PUBLISH_EVERY = 15
ServerHopSettings.EXPIRY = 45 -- an older entry means the server is gone
ServerHopSettings.DELAY_AFTER_JOIN = 6
ServerHopSettings.KEEP_FREE = 0
ServerHopSettings.LOAD_DELAY = 4 -- wait before loading, so the previous server finishes saving

return ServerHopSettings
