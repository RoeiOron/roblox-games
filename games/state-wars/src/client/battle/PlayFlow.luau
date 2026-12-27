--!strict
-- Play, leave and waiting for players.

local Remotes = require(script.Parent.Parent.Remotes)
local UI = require(script.Parent.Parent.ui.UI)
local MenuFrame = require(script.Parent.Parent.menu.MenuFrame)
local Lobby = require(script.Parent.Parent.menu.Lobby)
local Tabs = require(script.Parent.Parent.menu.Tabs)
local WaitingPopups = require(script.Parent.Parent.menu.WaitingPopups)
local BattleHud = require(script.Parent.BattleHud)
local BattleState = require(script.Parent.BattleState)
local BattleView = require(script.Parent.BattleView)

local PlayFlow: any = {}

BattleHud.abilityBtn.Activated:Connect(function()
	if BattleState.current and BattleState.current.cd <= 0 then
		Remotes.Ability:FireServer()
		UI.Tut.ability()
	end
end)
BattleHud.backBtn.Activated:Connect(function()
	Remotes.Leave:FireServer()
	BattleView.showMenu()
end)

PlayFlow.lastMode = "SOLO"
function PlayFlow.play(mode: string)
	PlayFlow.lastMode = mode
	Remotes.Play:FireServer(mode)
	if mode ~= "SOLO" then
		WaitingPopups.queue.Visible = true
		WaitingPopups.queueLbl.Text = "Finding players..."
	end
end
Lobby.playBtn.Activated:Connect(function()
	PlayFlow.play("SOLO")
end)
MenuFrame.playMode = function(m: string)
	Tabs.setTab(nil)
	PlayFlow.play(m)
end
WaitingPopups.cancelBtn.Activated:Connect(function()
	Remotes.Play:FireServer("CANCEL")
	WaitingPopups.queue.Visible = false
end)

Remotes.QueueStatus.OnClientEvent:Connect(function(mode: string?, count: number?, slots: number?, secs: number?)
	UI.Stats.queue(WaitingPopups.queue, mode)
	if not mode then
		WaitingPopups.queue.Visible = false
		return
	end
	WaitingPopups.queue.Visible = true
	WaitingPopups.queueLbl.Text = string.format(
		"%s\nPlayers %d/%d · starting in %ds\n(bots fill empty seats)",
		if mode == "FFA" then "FREE FOR ALL" else "TEAMS 3v3",
		count or 0,
		slots or 6,
		secs or 0
	)
end)

return PlayFlow
