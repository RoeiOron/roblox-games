--!strict
-- Fills the result screen and shows won packs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)

local Remotes = require(script.Parent.Parent.Remotes)
local Theme = require(script.Parent.Parent.ui.Theme)
local UI = require(script.Parent.Parent.ui.UI)
local PackOpening = require(script.Parent.Parent.menu.PackOpening)
local ResultScreen = require(script.Parent.ResultScreen)
local BattleState = require(script.Parent.BattleState)
local Selection = require(script.Parent.Selection)
local BattleView = require(script.Parent.BattleView)
local PlayFlow = require(script.Parent.PlayFlow)

local BattleEnd = {}

local lastWon = false
Remotes.MatchEnd.OnClientEvent:Connect(function(info: any)
	Selection.clearSelection()
	BattleState.inputMode = "none"
	ResultScreen.result.Visible = true
	lastWon = info.won
	PlayFlow.lastMode = info.mode
	ResultScreen.resTitle.Text = if info.regionCleared
		then "REGION CLEARED"
		elseif info.won then "VICTORY"
		elseif info.mode == "FFA" and info.place then "ELIMINATED"
		else "DEFEAT"
	ResultScreen.ribbon.BackgroundColor3 = if info.won then Theme.GREEN else Color3.fromRGB(225, 70, 70)
	ResultScreen.resNext.Text = if info.nextRegion
		then ("NEXT REGION: " .. string.upper(info.nextRegion))
		elseif info.mode == "FFA" and info.place then ("#" .. info.place .. " of " .. info.total)
		else ""
	for _, c in ResultScreen.rewardRow:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	ResultScreen.rewardTile(tostring(info.coins or 0), "coin", Theme.GOLD)
	if info.won then
		UI.sfx("win")
	end
	if (info.coins or 0) > 0 then -- coin ticks, a little higher each time
		task.spawn(function()
			task.wait(if info.won then 0.9 else 0.3)
			for i = 0, 4 do
				UI.sfx("coin", 1 + 0.06 * i)
				task.wait(0.13)
			end
		end)
	end
	if (info.gems or 0) > 0 then
		ResultScreen.rewardTile(tostring(info.gems), "gem", Theme.GEM)
	end
	for _, pk in info.packs or {} do
		local def = Config.Pack(pk.pack)
		local gift = pk.pack == "Gift" and Config.Item(pk.cards[1].id)
		if gift then
			ResultScreen.rewardTile(gift.name, "card", Config.Rarity[gift.rarity], gift.id)
		else
			ResultScreen.rewardTile("1 PACK", "card", if def then def.color else Theme.TOKEN)
		end
		table.insert(PackOpening.packQueue, pk)
	end
	local unl = {}
	for _, k in info.unlocked or {} do
		unl[#unl + 1] = string.upper(k)
	end
	ResultScreen.resSub.Text = if #unl > 0 then ("UNLOCKED: " .. table.concat(unl, " + ")) else ""
	ResultScreen.resMain.Text = if info.mode ~= "SOLO" then "PLAY AGAIN" elseif info.won then "CONTINUE" else "RETRY"
	ResultScreen.resMenu.Visible = info.mode ~= "SOLO" or not info.won
end)

ResultScreen.resMain.Activated:Connect(function()
	if PlayFlow.lastMode == "SOLO" and lastWon then
		BattleView.showMenu() -- back to the world map: see the newly conquered chunk, then PLAY the next level
		if #PackOpening.packQueue > 0 and not PackOpening.packPop.Visible then
			PackOpening.showNextPack()
		end
	else
		BattleView.showMenu()
		PlayFlow.play(PlayFlow.lastMode)
	end
end)
ResultScreen.resMenu.Activated:Connect(BattleView.showMenu)

return BattleEnd
