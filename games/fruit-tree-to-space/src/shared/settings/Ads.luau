--!strict
-- Rewarded video ads.

local Purchases = require(script.Parent.Purchases)

local Ads = {}

-- REWARDED VIDEO ADS (AdRewardService) — OFF until the game is eligible:
--   game: public, 2,000+ unique visitors a month, Maturity questionnaire done
--   you:  13+, ID-verified, 2-step verification on
-- To turn on: create a Developer Product "Free Cash Shake (ad)" on the Creator Dashboard,
-- put its id in Config.Products.AdReward, then set Ads.Enabled = true.
-- Roblox rules we follow: opt-in only (a clear "Watch an ad" button), the reward is a
-- DEVELOPER PRODUCT worth ~3-10 Robux, never random, and given right after the ad.
Purchases.Products.AdReward = 3715986133
Ads.Ads = {
	Enabled = false,
	Item = "CashShake", -- the reward: one drink (Config.Items)
	Cooldown = 15 * 60, -- seconds between ads for one player
	DailyMax = 6, -- ads per player per day (UTC)
}

return Ads
