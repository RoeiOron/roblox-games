--!strict
--[[
	AdRewardService — REWARDED VIDEO ADS ("Watch an ad → free Cash Shake").

	OFF until Config.Ads.Enabled = true AND Config.Products.AdReward has a real id (see Config
	for the eligibility rules). While off, the button is hidden and the remote does nothing.

	HOW IT WORKS (Roblox's flow):
	  1. the client checks AdService:GetAdAvailabilityNowAsync (is there an ad for me?) and
	     shows the button; the player taps it -> remote "WatchAd"
	  2. the server checks cooldown + daily limit, then AdService:ShowRewardedVideoAdAsync
	     with an AdReward made from our Developer Product
	  3. when the ad was watched, Roblox sends a RECEIPT for that product (ProcessReceipt in
	     MonetizationService, purchase channel = AdReward) -> grant() gives the drink.
	  The player never pays for this product; the receipt is just Roblox's proof of the ad.

	STUDIO: with no product id yet, a fake 1-second "ad" grants the reward so the flow can be
	tested (dev command {"cmd":"ads","a":true} turns the button on in a test session).

	SERVER-SIDE VALIDATION (remote "WatchAd"): ads on, not already watching, cooldown over,
	daily limit not reached.
]]

local AdService = game:GetService("AdService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local ItemService = require(script.Parent.Parent.gear.ItemService)
local MonetizationService = require(script.Parent.Parent.shop.MonetizationService)

local AdRewardService = {}

local notify: RemoteEvent?
local busy: { [Player]: boolean } = {}

local function say(player: Player, text: string)
	if notify then
		notify:FireClient(player, text)
	end
end

local function today(): number
	return Config.PlayDay(os.time())
end

-- ads watched today (resets at midnight UTC, like the daily gifts)
local function countToday(player: Player): number
	if DataService.Get(player, "AdDay") ~= today() then
		DataService.Set(player, "AdDay", today())
		DataService.Set(player, "AdCount", 0)
	end
	return DataService.Get(player, "AdCount")
end

local function publish(player: Player)
	player:SetAttribute("AdsLeft", math.max(0, Config.Ads.DailyMax - countToday(player)))
end

-- the reward (called by ProcessReceipt for the AdReward product, or the Studio fake ad)
local function grant(player: Player): boolean
	local item = Config.Items[Config.Ads.Item]
	if not item then
		return false
	end
	ItemService.Give(player, Config.Ads.Item, 1)
	DataService.Set(player, "AdCount", countToday(player) + 1)
	player:SetAttribute("AdReadyAt", workspace:GetServerTimeNow() + Config.Ads.Cooldown)
	publish(player)
	say(player, "📺 Thanks for watching! +1 " .. item.Name .. " (in your Items)")
	return true
end

local function watch(player: Player)
	if not workspace:GetAttribute("AdsEnabled") or busy[player] then
		return
	end
	if workspace:GetServerTimeNow() < (player:GetAttribute("AdReadyAt") or 0) then
		return
	end
	if countToday(player) >= Config.Ads.DailyMax then
		say(player, "📺 That's all the free drinks for today. Come back tomorrow!")
		return
	end
	busy[player] = true
	task.spawn(function()
		local id = Config.Products.AdReward
		if id > 0 then
			local ok, result = pcall(function()
				local reward = AdService:CreateAdRewardFromDevProductId(id)
				return AdService:ShowRewardedVideoAdAsync(player, reward)
			end)
			-- on ShowCompleted the reward arrives as a receipt (grant() via ProcessReceipt)
			if not ok or result ~= Enum.ShowAdResult.ShowCompleted then
				say(player, "📺 No ad right now — try again in a bit!")
			end
		elseif RunService:IsStudio() then
			task.wait(1) -- TEST ONLY: pretend an ad played
			if player.Parent then
				grant(player)
			end
		end
		busy[player] = nil
	end)
end

function AdRewardService.OnPlayerAdded(player: Player)
	publish(player)
end

-- STUDIO TEST HOOK: show/hide the ad button in this test session
function AdRewardService.DevSetEnabled(on: boolean)
	workspace:SetAttribute("AdsEnabled", on == true)
end

function AdRewardService.Start(remotes: Folder)
	notify = remotes:WaitForChild("Notify") :: RemoteEvent
	local remote = Instance.new("RemoteEvent")
	remote.Name = "WatchAd"
	remote.Parent = remotes
	remote.OnServerEvent:Connect(watch)
	MonetizationService.RegisterProduct(Config.Products.AdReward, grant)
	workspace:SetAttribute("AdsEnabled", Config.Ads.Enabled and (Config.Products.AdReward > 0 or RunService:IsStudio()))
	workspace:SetAttribute("AdCooldown", Config.Ads.Cooldown)
	Players.PlayerRemoving:Connect(function(p)
		busy[p] = nil
	end)
end

return AdRewardService
