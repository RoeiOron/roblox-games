--!strict
-- Weapons: who owns what, and what a hit does.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local MonetizationService = require(script.Parent.Parent.shop.MonetizationService)

local WeaponState = require(script.Parent.WeaponState)
local WeaponTools = require(script.Parent.WeaponTools)
local Swinging = require(script.Parent.Swinging)
local WeaponBooth = require(script.Parent.WeaponBooth)

require(script.Parent.Shooting)

local WeaponService = {}

function WeaponService.Start(remotes: Folder)
	WeaponState.remote = Instance.new("RemoteEvent")
	WeaponState.remote.Name = "Weapons"
	WeaponState.remote.Parent = remotes
	WeaponState.fx = Instance.new("RemoteEvent")
	WeaponState.fx.Name = "WeaponsFx"
	WeaponState.fx.Parent = remotes
	WeaponState.flying = Instance.new("Folder")
	WeaponState.flying.Name = "SkyTreeShots"
	WeaponState.flying.Parent = workspace

	local last = {}
	WeaponState.remote.OnServerEvent:Connect(function(player, action, a, b, c)
		if action == "Use" then
			Swinging.use(player, a, b)
		elseif action == "Melee" then
			Swinging.melee(player, a, b, c)
		elseif action == "HotbarOrder" then
			-- the player's own hotbar order (SellBar): item keys only
			if typeof(a) == "string" and #a <= 400 and a:match("^[%w,]*$") then
				DataService.Set(player, "HotbarOrder", a)
			end
		elseif action == "Buy" or action == "Equip" then
			if os.clock() - (last[player] or 0) < 0.4 or typeof(a) ~= "string" then
				return
			end
			last[player] = os.clock()
			if action == "Buy" then
				WeaponTools.buy(player, a)
			else
				WeaponTools.select(player, a)
			end
		end
	end)

	-- a pass bought (or owned on join): give the tool, and pick it if they just bought it
	for _, k in WeaponState.W.Order do
		local w = WeaponState.W[k]
		if w.Pass then
			MonetizationService.OnPassGranted(w.Pass, function(p)
				WeaponTools.give(p)
				if p:GetAttribute("PassesLoaded") then
					WeaponState.logEvent(p, "Weapon_Buy_" .. k)
					WeaponTools.select(p, k)
				end
			end)
		end
	end

	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(function()
			task.wait(0.5)
			WeaponTools.give(player)
		end)
		task.spawn(function()
			local t0 = os.clock()
			while player.Parent and not DataService.IsLoaded(player) and os.clock() - t0 < 30 do
				task.wait(0.5)
			end
			if player.Parent then
				WeaponTools.give(player)
			end
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in Players:GetPlayers() do
		onPlayer(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		WeaponState.lastUse[p] = nil
		last[p] = nil
	end)
	for i, deg in Config.Weapons.Booths or { 200 } do
		task.spawn(WeaponBooth.buildBooth, deg, i)
	end
end

WeaponService.Owns = WeaponTools.Owns

return WeaponService
