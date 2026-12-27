--!strict
-- Window_Settings: Music, SFX, Hide pets, Reduce effects toggles + Codes box.
--   SettingsController.Get(key) -> boolean      key = "music" | "sfx" | "hidePets" | "lowFx"
--   SettingsController.Changed  Signal(key, value)
-- A toggle sends SetSetting(key, value) and shows the new value at once; the server's `settings` state
-- takes over when it arrives. Codes go to RedeemCode(code); the answer comes back as a Notify toast.
-- Server handlers: SettingsService (SetSetting, saved in profile.settings) and RewardsService (RedeemCode).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config: any = require(ReplicatedStorage.Shared.settings)
local Signal = require(ReplicatedStorage.Shared.logic.Signal)
local StateController = require(script.Parent.Parent.state.StateController)
local UiKit = require(script.Parent.UiKit)

local SettingsController = { Priority = 35 }
SettingsController.Changed = Signal.new()

local HUD = Config.Hud
local localPlayer = Players.LocalPlayer

local setSettingRemote: RemoteEvent
local redeemRemote: RemoteEvent

type Row = { key: string, toggle: GuiButton, label: TextLabel }
local rows: { Row } = {}
local pending: { [string]: boolean } = {} -- choices made here that the server has not confirmed yet

function SettingsController.Get(key: string): boolean
	local chosen = pending[key]
	if chosen ~= nil then
		return chosen
	end
	local saved = StateController.GetValue("settings")
	if type(saved) == "table" and type(saved[key]) == "boolean" then
		return saved[key]
	end
	return Config.DefaultSettings[key] == true
end

local function refreshRow(row: Row)
	local on = SettingsController.Get(row.key)
	row.label.Text = if on then HUD.ToggleOn else HUD.ToggleOff
	UiKit.SetGradient(row.toggle, if on then HUD.AutoOnColors else HUD.AutoOffColors)
end

local function refreshAll()
	for _, row in ipairs(rows) do
		refreshRow(row)
	end
end

local function toggle(row: Row)
	local value = not SettingsController.Get(row.key)
	pending[row.key] = value
	setSettingRemote:FireServer(row.key, value)
	refreshRow(row)
	SettingsController.Changed:Fire(row.key, value)
end

local function redeem(box: TextBox)
	local code = string.upper((string.gsub(box.Text, "%s", "")))
	if code == "" then
		return
	end
	redeemRemote:FireServer(string.sub(code, 1, HUD.CodeMaxLength))
	box.Text = ""
end

function SettingsController:Init()
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	setSettingRemote = remotes:WaitForChild("SetSetting") :: RemoteEvent
	redeemRemote = remotes:WaitForChild("RedeemCode") :: RemoteEvent
end

function SettingsController:Start()
	local hud = localPlayer:WaitForChild("PlayerGui"):WaitForChild("MainHUD")
	local content = hud:WaitForChild("Root"):WaitForChild("Window_Settings"):WaitForChild("Content")

	for _, spec in ipairs(HUD.SettingRows) do
		local frame = content:WaitForChild(spec.Row)
		local button = frame:WaitForChild("Toggle") :: GuiButton
		local label = button:WaitForChild("Label") :: TextLabel
		local row: Row = { key = spec.Key, toggle = button, label = label }
		table.insert(rows, row)
		UiKit.Press(button, function()
			toggle(row)
		end)
	end
	refreshAll()

	local codeRow = content:WaitForChild("Row_Codes")
	local box = codeRow:WaitForChild("CodeBox") :: TextBox
	local redeemButton = codeRow:WaitForChild("Redeem") :: GuiButton
	box.ClearTextOnFocus = false
	box:GetPropertyChangedSignal("Text"):Connect(function()
		if #box.Text > HUD.CodeMaxLength then
			box.Text = string.sub(box.Text, 1, HUD.CodeMaxLength)
		end
	end)
	box.FocusLost:Connect(function(enterPressed)
		if enterPressed then
			redeem(box)
		end
	end)
	UiKit.Press(redeemButton, function()
		redeem(box)
	end)

	StateController.Changed:Connect(function(changed)
		if changed.settings then
			table.clear(pending) -- the server has spoken
			refreshAll()
		end
	end)
end

return SettingsController
