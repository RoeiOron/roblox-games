--!strict
-- The in-game feedback window.

local FeedbackSettings = {}

FeedbackSettings.STORE = "PancakeFeedback_v1"
FeedbackSettings.MAX_CHARS = 300
FeedbackSettings.COOLDOWN = 600 -- seconds between two notes from one player
FeedbackSettings.ASK_AFTER = 900 -- seconds of play before we ask once

return FeedbackSettings
