--!strict
--[[
	CodesService — redeem CODES (Config.Codes) + the one-time Roblox GROUP reward.

	Remote "Redeem" (action, text):
	  ("Code", "release")  -> once per player per code (saved in data key Codes)
	  ("Group")            -> if you're in Config.Group.Id, once ever (data key GroupReward)
	Returns nothing: the result is a Notify message.

	SERVER-SIDE VALIDATION: text length/type checked, codes compared in UPPER case on the
	server, rate limit, group membership asked from Roblox (IsInGroup), all saved.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local RewardUtil = require(script.Parent.RewardUtil)
local HelperService = require(script.Parent.Parent.pets.HelperService) -- free egg hatches from codes

local CodesService = {}

local notify: RemoteEvent?
local remotesFolder: Folder?
local last: { [Player]: number } = {}

local function say(player: Player, text: string)
	if notify then
		notify:FireClient(player, text)
	end
end

local function redeemCode(player: Player, text: any)
	if typeof(text) ~= "string" or #text < 1 or #text > 30 then
		return
	end
	local code = text:upper():gsub("%s", "")
	local reward = Config.Codes[code]
	if not reward then
		say(player, "❌ That code doesn't exist (or it expired).")
		return
	end
	if DataService.ListHas(player, "Codes", code) then
		say(player, "✅ You already used this code.")
		return
	end
	DataService.ListAdd(player, "Codes", code)
	local text = RewardUtil.Grant(player, reward)
	-- free egg hatches (Config.Codes Eggs = { "SproutEgg", ... }): the normal hatch reveal for each
	local hatch = remotesFolder and remotesFolder:FindFirstChild("Hatch")
	for _, egg in reward.Eggs or {} do
		local key = Config.Eggs[egg] and HelperService.RollEgg(egg, player)
		if key and HelperService.Grant(player, key, "free " .. Config.Eggs[egg].Name) then
			if hatch then
				hatch:FireClient(player, egg, key)
			end
			text ..= (text == "" and "" or ", ") .. "🥚 " .. Config.Eggs[egg].Name
		end
	end
	say(player, "🎟️ Code " .. code .. "! " .. text)
end

local function groupReward(player: Player)
	local id = Config.Group.Id
	if id <= 0 then
		say(player, "👥 The group reward is coming soon!")
		return
	end
	if DataService.Get(player, "GroupReward") == 1 then
		say(player, "✅ You already got the group reward. Thanks for joining!")
		return
	end
	local ok, inGroup = pcall(player.IsInGroup, player, id)
	if not (ok and inGroup) then
		say(player, "👥 Join our Roblox group first, then press the button again!")
		return
	end
	DataService.Set(player, "GroupReward", 1)
	say(player, "👥 Thanks for joining the group! " .. RewardUtil.Grant(player, { Items = Config.Group.Items }))
end

function CodesService.Start(remotes: Folder)
	notify = remotes:WaitForChild("Notify") :: RemoteEvent
	remotesFolder = remotes
	local remote = Instance.new("RemoteEvent")
	remote.Name = "Redeem"
	remote.Parent = remotes
	remote.OnServerEvent:Connect(function(player, action, text)
		local t = os.clock()
		if last[player] and t - last[player] < 1.5 then
			return
		end
		last[player] = t
		if action == "Code" then
			redeemCode(player, text)
		elseif action == "Group" then
			groupReward(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
	end)
end

return CodesService
