--!strict
-- Auto Rebirth gamepass (Config.Passes.AutoRebirth): while the HUD toggle is ON, the server rebirths the player the moment
-- their Fizz bar is full (Formulas.CanRebirth). Same function as the Rebirth button (RebirthService.Rebirth, not forced),
-- so it waits while a launch is running and only Fizz resets.
--   Remote ToggleAutoRebirth(wanted?: boolean)   nothing = toggle. Refused (toast) without the pass.
--   Session value `autoRebirth` (boolean) is replicated for the HUD button. Turned off when the pass is lost (/pass ... off).
--   AutoRebirthService.IsOn(player) -> boolean

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config: any = require(ReplicatedStorage.Shared.settings)
local Formulas: any = require(ReplicatedStorage.Shared.logic.Formulas)
local DataService = require(script.Parent.Parent.data.DataService)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local StateService = require(script.Parent.Parent.data.StateService)
local MonetizationService = require(script.Parent.Parent.shop.MonetizationService)
local RebirthService = require(script.Parent.RebirthService)

local AutoRebirthService = { Priority = 16 }

local PASS = "AutoRebirth"
local CHECK_SECONDS = 1 -- also retries a rebirth that was blocked by a running launch

local pending: { [Player]: boolean } = {}

function AutoRebirthService.IsOn(player: Player): boolean
	return StateService.GetSession(player, "autoRebirth") == true
end

local function notify(player: Player, text: string, kind: string)
	RemoteService.Fire("Notify", player, text, kind)
end

local function setOn(player: Player, on: boolean)
	if AutoRebirthService.IsOn(player) ~= on then
		StateService.SetSession(player, "autoRebirth", on)
	end
end

-- Rebirths once if everything allows it (deferred, so it never runs inside a DataService.Changed handler).
local function tryRebirth(player: Player)
	if pending[player] or not AutoRebirthService.IsOn(player) or not MonetizationService.HasPass(player, PASS) then
		return
	end
	local profile = DataService.Get(player)
	if
		not profile
		or not Formulas.CanRebirth(profile.fizz, profile.rebirths, profile.level)
		or RebirthService.IsBusy(player)
	then
		return
	end
	pending[player] = true
	task.defer(function()
		pending[player] = nil
		if player.Parent == Players and AutoRebirthService.IsOn(player) then
			RebirthService.Rebirth(player, false, "Auto")
		end
	end)
end

local function onToggle(player: Player, wanted: any)
	local on: boolean
	if RemoteService.Is.Boolean(wanted) then
		on = wanted
	elseif wanted == nil then
		on = not AutoRebirthService.IsOn(player)
	else
		return
	end
	if on and not MonetizationService.HasPass(player, PASS) then
		setOn(player, false)
		notify(player, Config.Toasts.AutoRebirthNeedsPass, "Error")
		return
	end
	setOn(player, on)
	notify(player, if on then Config.Toasts.AutoRebirthOn else Config.Toasts.AutoRebirthOff, "Default")
	tryRebirth(player)
end

function AutoRebirthService:Init() end

function AutoRebirthService:Start()
	DataService.OnLoaded(function(player)
		StateService.SetSession(player, "autoRebirth", false)
	end)
	DataService.Changed:Connect(function(player, changed)
		if changed.fizz or changed.rebirths or changed.level then
			tryRebirth(player)
		end
	end)
	MonetizationService.PassesChanged:Connect(function(player, set)
		if set[PASS] ~= true then
			setOn(player, false)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		pending[player] = nil
	end)
	RemoteService.Connect("ToggleAutoRebirth", onToggle)

	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			for _, player in ipairs(Players:GetPlayers()) do
				tryRebirth(player)
			end
		end
	end)
end

return AutoRebirthService
